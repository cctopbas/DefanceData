extends Node2D
class_name Virus

const UIThemeScript = preload("res://scripts/ui/ui_theme.gd")

signal died(virus: Node2D, killed_by_player: bool)
signal reached_core(virus: Node2D)
signal spawn_minion(v_type: String, path_pts: Array, seg_idx: int, pos: Vector2)

const VIRUS_DEFS := {
	"trojan": {"hp": 40.0, "speed": 58.0, "armor": 0.0, "bytes": 14, "remnants": 2, "core_dmg": 10.0, "radius": 11.0, "color": Color(0.97, 0.44, 0.44, 1.0), "icon": "res://1x1/lorc/virus.png"},
	"worm": {"hp": 22.0, "speed": 94.0, "armor": 0.0, "bytes": 10, "remnants": 2, "core_dmg": 7.0, "radius": 9.0, "color": Color(0.98, 0.65, 0.20, 1.0), "icon": "res://1x1/delapouite/alien-bug.png"},
	"ransomware": {"hp": 130.0, "speed": 36.0, "armor": 3.5, "bytes": 28, "remnants": 5, "core_dmg": 18.0, "radius": 14.5, "color": Color(0.75, 0.42, 0.96, 1.0), "icon": "res://1x1/lorc/cog-lock.png"},
	"memory_leak": {"hp": 55.0, "speed": 54.0, "armor": 1.0, "bytes": 20, "remnants": 4, "core_dmg": 12.0, "radius": 12.0, "color": Color(0.98, 0.84, 0.22, 1.0), "icon": "res://1x1/carl-olsen/flame.png"},
	"kernel_panic": {"hp": 420.0, "speed": 28.0, "armor": 5.0, "bytes": 85, "remnants": 20, "core_dmg": 35.0, "radius": 21.0, "color": Color(1.0, 0.22, 0.38, 1.0), "icon": "res://1x1/lorc/virus.png"}
}

var virus_type: String = "trojan"
var hp: float = 42.0
var max_hp: float = 42.0
var speed: float = 62.0
var armor: float = 0.0
var byte_reward: int = 12
var remnant_reward: int = 2
var core_damage: float = 10.0
var radius: float = 10.5
var color: Color = Color.RED

var progress_dist: float = 0.0
var _path_pts: Array = []
var _seg_idx: int = 0
var _tower_parent: Node2D
var _leak_timer: float = 1.5
var _boss_stage: int = 0
var _hit_flash: float = 0.0
var _slow_mult: float = 1.0
var _slow_timer: float = 0.0
var _sprite: Sprite2D

func setup(p_type: String, p_path: Array, hp_scale: float, p_tower_parent: Node2D, start_seg: int = 0, start_pos: Vector2 = Vector2.INF) -> void:
	virus_type = p_type
	var d: Dictionary = VIRUS_DEFS[virus_type]
	max_hp = float(d["hp"]) * hp_scale
	hp = max_hp
	speed = float(d["speed"])
	armor = float(d["armor"])
	byte_reward = int(d["bytes"])
	remnant_reward = int(d["remnants"])
	core_damage = float(d["core_dmg"])
	radius = float(d["radius"])
	color = d["color"]

	_path_pts = p_path
	_seg_idx = start_seg
	_tower_parent = p_tower_parent
	if start_pos != Vector2.INF:
		position = start_pos
	elif _path_pts.size() > 0:
		position = _path_pts[0]

	if _sprite == null:
		_sprite = Sprite2D.new()
		add_child(_sprite)
	if ResourceLoader.exists(d["icon"]):
		_sprite.texture = load(d["icon"])
		var s := (radius * 2.1) / 512.0
		_sprite.scale = Vector2(s, s)
		_sprite.material = UIThemeScript.make_tint_material(color)
	queue_redraw()

func apply_slow(mult: float, duration: float) -> void:
	_slow_mult = minf(_slow_mult, clampf(mult, 0.25, 1.0))
	_slow_timer = maxf(_slow_timer, duration)

func _process(delta: float) -> void:
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 6.0)
	if _slow_timer > 0.0:
		_slow_timer -= delta
		if _slow_timer <= 0.0:
			_slow_mult = 1.0

	if virus_type == "memory_leak" and _tower_parent != null:
		_leak_timer -= delta
		if _leak_timer <= 0.0:
			_leak_timer = 1.5
			_pulse_heat(8.0)

	if _seg_idx + 1 >= _path_pts.size():
		reached_core.emit(self)
		queue_free()
		return

	var target_pt: Vector2 = _path_pts[_seg_idx + 1]
	var step := speed * _slow_mult * delta
	var dist := position.distance_to(target_pt)
	if dist <= step:
		position = target_pt
		progress_dist += dist
		_seg_idx += 1
		if _seg_idx + 1 >= _path_pts.size():
			reached_core.emit(self)
			queue_free()
			return
	else:
		position += (target_pt - position).normalized() * step
		progress_dist += step

	queue_redraw()

func take_damage(amount: float, armor_pierce: float = 0.0) -> void:
	var eff_armor := maxf(0.0, armor - armor_pierce)
	var final_dmg := maxf(1.0, amount - eff_armor)
	hp -= final_dmg
	_hit_flash = 1.0

	if virus_type == "kernel_panic":
		var ratio := hp / maxf(1.0, max_hp)
		if _boss_stage == 0 and ratio <= 0.66:
			_boss_stage = 1
			spawn_minion.emit("worm", _path_pts, _seg_idx, position)
			spawn_minion.emit("worm", _path_pts, _seg_idx, position + Vector2(10, -10))
		if _boss_stage == 1 and ratio <= 0.33:
			_boss_stage = 2
			spawn_minion.emit("worm", _path_pts, _seg_idx, position)
			spawn_minion.emit("worm", _path_pts, _seg_idx, position + Vector2(-10, 10))

	if hp <= 0.0:
		if virus_type == "memory_leak":
			_pulse_heat(16.0)
		died.emit(self, true)
		queue_free()

func _pulse_heat(amount: float) -> void:
	if _tower_parent == null:
		return
	for t in _tower_parent.get_children():
		if is_instance_valid(t) and t.has_method("add_heat"):
			if global_position.distance_to(t.global_position) <= 115.0:
				t.add_heat(amount)

func _draw() -> void:
	var draw_col := color.lerp(Color.WHITE, _hit_flash * 0.8)
	if _sprite != null and _sprite.material is ShaderMaterial:
		(_sprite.material as ShaderMaterial).set_shader_parameter("tint_color", draw_col)
	draw_circle(Vector2.ZERO, radius + 1.0, Color(0.05, 0.07, 0.12, 0.85))
	draw_arc(Vector2.ZERO, radius + 1.5, 0.0, TAU, 20, draw_col, 1.8)

	if hp < max_hp:
		var hr := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		var w := radius * 2.2
		draw_rect(Rect2(-w * 0.5, -radius - 8.0, w, 3.5), Color(0.05, 0.08, 0.12, 0.9))
		draw_rect(Rect2(-w * 0.5, -radius - 8.0, w * hr, 3.5), Color(0.95, 0.30, 0.35, 1.0))
