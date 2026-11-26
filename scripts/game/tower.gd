extends Node2D
class_name Tower

const UIThemeScript = preload("res://scripts/ui/ui_theme.gd")
const ProjectileScript = preload("res://scripts/game/projectile.gd")

const TOWER_DEFS := {
	"firewall": {
		"name_key": "tower_firewall",
		"desc_key": "tower_firewall_desc",
		"icon": "res://1x1/delapouite/attached-shield.png",
		"sprite": "res://assets/art/tower_firewall.jpg",
		"cost": 50,
		"watt": 60,
		"range": 165.0,
		"fire_rate": 1.5,
		"damage": 24.0,
		"heat_per_shot": 7.5,
		"cool_rate": 8.5,
		"color": Color(0.22, 0.74, 0.97, 1.0),
		"sfx": "shoot_firewall",
		"splash": 0.0
	},
	"laser": {
		"name_key": "tower_laser",
		"desc_key": "tower_laser_desc",
		"icon": "res://1x1/delapouite/laser-turret.png",
		"sprite": "res://assets/art/tower_laser.jpg",
		"cost": 75,
		"watt": 85,
		"range": 150.0,
		"fire_rate": 5.0,
		"damage": 11.0,
		"heat_per_shot": 4.4,
		"cool_rate": 14.5,
		"color": Color(0.98, 0.75, 0.14, 1.0),
		"sfx": "shoot_laser",
		"splash": 0.0
	},
	"mortar": {
		"name_key": "tower_mortar",
		"desc_key": "tower_mortar_desc",
		"icon": "res://1x1/delapouite/mortar.png",
		"sprite": "res://assets/art/tower_mortar.jpg",
		"cost": 100,
		"watt": 115,
		"range": 225.0,
		"fire_rate": 0.72,
		"damage": 58.0,
		"heat_per_shot": 18.5,
		"cool_rate": 9.0,
		"color": Color(0.97, 0.44, 0.44, 1.0),
		"sfx": "shoot_mortar",
		"splash": 82.0
	},
	"emp": {
		"name_key": "tower_emp",
		"desc_key": "tower_emp_desc",
		"icon": "res://1x1/caro-asercion/tesla-coil.png",
		"sprite": "res://assets/art/tower_emp.jpg",
		"cost": 85,
		"watt": 90,
		"range": 170.0,
		"fire_rate": 1.25,
		"damage": 16.0,
		"heat_per_shot": 9.5,
		"cool_rate": 8.5,
		"color": Color(0.72, 0.48, 1.0, 1.0),
		"sfx": "shoot_laser",
		"splash": 0.0
	}
}

var tower_type: String = "firewall"
var slot_idx: int = -1
var build_cost_paid: int = 50
var watt_cost: int = 60
var effective_range: float = 155.0
var heatsink_level: int = 0

var heat: float = 0.0
var is_throttled: bool = false
var is_overheated: bool = false
var external_cooling_bonus: float = 0.0
var brownout_mult: float = 1.0

var _cooldown: float = 0.0
var _aim_angle: float = 0.0
var _stats: Dictionary = {}
var _projectile_parent: Node2D
var _virus_parent: Node2D
var _sprite: Sprite2D
var _arc_targets: Array[Vector2] = []
var _arc_timer: float = 0.0

func setup(p_type: String, p_slot: int, p_cost_paid: int, p_stats: Dictionary, p_proj_parent: Node2D, p_virus_parent: Node2D) -> void:
	tower_type = p_type
	slot_idx = p_slot
	build_cost_paid = p_cost_paid
	_stats = p_stats
	_projectile_parent = p_proj_parent
	_virus_parent = p_virus_parent
	refresh_stats(p_stats)

	if _sprite == null:
		_sprite = Sprite2D.new()
		add_child(_sprite)
	var d: Dictionary = TOWER_DEFS[tower_type]
	var sp_path: String = str(d.get("sprite", d["icon"]))
	if ResourceLoader.exists(sp_path):
		var tex: Texture2D = load(sp_path)
		_sprite.texture = tex
		var max_dim := maxf(1.0, maxf(tex.get_width(), tex.get_height()))
		var s := 46.0 / max_dim
		_sprite.scale = Vector2(s, s)
		_sprite.material = UIThemeScript.make_sprite_key_material(Color.WHITE)
	queue_redraw()

func refresh_stats(p_stats: Dictionary) -> void:
	_stats = p_stats
	var d: Dictionary = TOWER_DEFS[tower_type]
	watt_cost = roundi(float(d["watt"]) * float(_stats.get("watt_cost_mult", 1.0))) + heatsink_level * 10
	effective_range = float(d["range"]) * float(_stats.get("range_mult", 1.0))
	queue_redraw()

func attach_heatsink(cost: int) -> void:
	if heatsink_level >= 2:
		return
	heatsink_level += 1
	build_cost_paid += cost
	refresh_stats(_stats)

func add_heat(amount: float) -> void:
	heat = clampf(heat + amount, 0.0, 100.0)
	if heat >= 100.0 and not is_overheated:
		is_overheated = true
		AudioManager.play_sfx("overheat")

func _process(delta: float) -> void:
	var d: Dictionary = TOWER_DEFS[tower_type]
	if _arc_timer > 0.0:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_targets.clear()

	# Cooling (base + heatsink module feature)
	var base_cool := (float(d["cool_rate"]) + float(heatsink_level) * 12.0) * float(_stats.get("cooling_mult", 1.0))
	var total_cool := base_cool + external_cooling_bonus
	if is_overheated:
		var dur_mult := maxf(0.3, float(_stats.get("overheat_duration_mult", 1.0)))
		total_cool /= dur_mult

	heat = clampf(heat - total_cool * delta, 0.0, 100.0)
	if is_overheated and heat <= 40.0:
		is_overheated = false
	is_throttled = (not is_overheated) and (heat >= 80.0)

	if is_overheated:
		queue_redraw()
		return

	_cooldown -= delta
	if _cooldown <= 0.0:
		var target := _find_target()
		if target != null:
			_fire_at(target)
			var rate := float(d["fire_rate"]) * float(_stats.get("fire_rate_mult", 1.0))
			if is_throttled:
				rate *= 0.6
			rate *= brownout_mult
			_cooldown = 1.0 / maxf(0.15, rate)
		else:
			_cooldown = 0.05

	queue_redraw()

func _find_target() -> Node2D:
	if _virus_parent == null:
		return null
	var best: Node2D = null
	var best_prog := -1.0
	for v in _virus_parent.get_children():
		if not is_instance_valid(v) or v.is_queued_for_deletion():
			continue
		var dist := global_position.distance_to(v.global_position)
		if dist <= effective_range:
			if v.progress_dist > best_prog:
				best_prog = v.progress_dist
				best = v
	return best

func _fire_at(target: Node2D) -> void:
	var d: Dictionary = TOWER_DEFS[tower_type]
	_aim_angle = (target.global_position - global_position).angle()

	var dmg := float(d["damage"]) * float(_stats.get("damage_mult", 1.0)) * brownout_mult
	var is_crit := randf() < float(_stats.get("crit_chance", 0.05))
	if is_crit:
		dmg *= float(_stats.get("crit_mult", 1.75))

	if tower_type == "emp":
		_fire_emp_arcs(dmg)
	else:
		var splash := float(d["splash"]) * float(_stats.get("splash_mult", 1.0))
		_spawn_projectile(target, dmg, splash, is_crit, d["color"])
		if randf() < float(_stats.get("split_shot_chance", 0.0)):
			var second := _find_secondary_target(target)
			if second != null:
				_spawn_projectile(second, dmg * 0.65, splash * 0.7, false, d["color"])

	var heatsink_heat_red := 1.0 - float(heatsink_level) * 0.15
	add_heat(float(d["heat_per_shot"]) * float(_stats.get("heat_gen_mult", 1.0)) * heatsink_heat_red)
	if d["sfx"] != "":
		AudioManager.play_sfx(d["sfx"])

func _fire_emp_arcs(dmg: float) -> void:
	_arc_targets.clear()
	var hit_count := 0
	var pierce := float(_stats.get("armor_pierce", 0.0))
	for v in _virus_parent.get_children():
		if not is_instance_valid(v) or v.is_queued_for_deletion():
			continue
		if global_position.distance_to(v.global_position) <= effective_range:
			_arc_targets.append(to_local(v.global_position))
			v.take_damage(dmg, pierce)
			if v.has_method("apply_slow"):
				v.apply_slow(0.55, 1.8)
			hit_count += 1
			if hit_count >= 3:
				break
	if hit_count > 0:
		_arc_timer = 0.14

func _find_secondary_target(primary: Node2D) -> Node2D:
	for v in _virus_parent.get_children():
		if not is_instance_valid(v) or v == primary or v.is_queued_for_deletion():
			continue
		if global_position.distance_to(v.global_position) <= effective_range:
			return v
	return null

func _spawn_projectile(target: Node2D, dmg: float, splash: float, is_crit: bool, col: Color) -> void:
	var proj := ProjectileScript.new()
	proj.position = position + Vector2.RIGHT.rotated(_aim_angle) * 14.0
	proj.setup(target, dmg, splash, is_crit, col, _virus_parent, float(_stats.get("armor_pierce", 0.0)))
	_projectile_parent.add_child(proj)

func _draw() -> void:
	var d: Dictionary = TOWER_DEFS[tower_type]
	var col: Color = d["color"]
	var st_tint := Color.WHITE
	if is_overheated:
		col = Color(0.95, 0.22, 0.22, 0.85)
		st_tint = Color(1.0, 0.35, 0.35, 0.85)
	elif is_throttled:
		col = col.lerp(Color(0.98, 0.55, 0.15, 1.0), 0.55)
		st_tint = Color(1.0, 0.72, 0.45, 1.0)

	if _sprite != null and _sprite.material is ShaderMaterial:
		(_sprite.material as ShaderMaterial).set_shader_parameter("status_tint", st_tint)

	draw_circle(Vector2.ZERO, 17.0, Color(0.04, 0.07, 0.12, 0.80))
	draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 24, col, 1.5)

	# EMP Electric Arcs
	for target_local in _arc_targets:
		var mid := target_local * 0.5 + Vector2(randf_range(-8, 8), randf_range(-8, 8))
		draw_polyline(PackedVector2Array([Vector2.ZERO, mid, target_local]), Color(0.82, 0.65, 1.4, 0.95), 2.2, true)

	if tower_type != "emp":
		var dir := Vector2.RIGHT.rotated(_aim_angle)
		draw_line(dir * 11.0, dir * 18.0, col, 2.5)

	# Heatsink module dots (top-right)
	for h in range(heatsink_level):
		draw_circle(Vector2(12 - h * 6, -13), 2.5, Color(0.22, 0.92, 0.98, 1.0))

	# Circular Sci-Fi Heat Gauge Arc
	var hr := clampf(heat / 100.0, 0.0, 1.0)
	if hr > 0.01:
		var bar_col := Color(0.22, 0.85, 0.98) if hr < 0.5 else (Color(1.15, 0.78, 0.14) if hr < 0.8 else Color(1.45, 0.25, 0.35))
		draw_arc(Vector2.ZERO, 20.0, -PI * 0.5, -PI * 0.5 + TAU * hr, 28, bar_col, 2.5)
