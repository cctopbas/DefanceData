extends Node2D
class_name HDDMap

const UIThemeScript = preload("res://scripts/ui/ui_theme.gd")

signal slot_selected(slot_idx: int)

var sector_def: Dictionary = {}
var paths: Array = []
var slots: Array[Vector2] = []
var slot_towers: Dictionary = {}
var selected_slot: int = -1
var hovered_slot: int = -1

var core_hp: float = 100.0
var core_max_hp: float = 100.0
var brownout: bool = false
var _anim_time: float = 0.0
var _core_sprite: Sprite2D

func setup(p_sector_def: Dictionary, p_core_max_hp: float) -> void:
	if _core_sprite == null:
		_core_sprite = Sprite2D.new()
		_core_sprite.z_index = 2
		add_child(_core_sprite)
		if ResourceLoader.exists("res://assets/art/data_core.jpg"):
			var tex: Texture2D = load("res://assets/art/data_core.jpg")
			_core_sprite.texture = tex
			var s := 64.0 / maxf(1.0, maxf(tex.get_width(), tex.get_height()))
			_core_sprite.scale = Vector2(s, s)
			_core_sprite.material = UIThemeScript.make_sprite_key_material(Color.WHITE)
	sector_def = p_sector_def
	paths = sector_def.get("paths", [])
	slots.clear()
	for pt in sector_def.get("slots", []):
		slots.append(pt)
	slot_towers.clear()
	selected_slot = -1
	hovered_slot = -1
	core_max_hp = p_core_max_hp
	core_hp = p_core_max_hp
	queue_redraw()

func _process(delta: float) -> void:
	_anim_time += delta
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var local_pos := to_local(event.position)
		var new_hover := _find_slot_at(local_pos)
		if new_hover != hovered_slot:
			hovered_slot = new_hover
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local_pos := to_local(event.position)
		var clicked := _find_slot_at(local_pos)
		if clicked != -1:
			selected_slot = clicked
			slot_selected.emit(clicked)
			get_viewport().set_input_as_handled()
			queue_redraw()
		elif selected_slot != -1:
			selected_slot = -1
			slot_selected.emit(-1)
			queue_redraw()

func _find_slot_at(local_pos: Vector2) -> int:
	for i in range(slots.size()):
		if local_pos.distance_to(slots[i]) <= 24.0:
			return i
	return -1

func _draw() -> void:
	var accent: Color = sector_def.get("accent_color", Color(0.13, 0.83, 0.96, 1.0))
	var hdr_accent := Color(accent.r * 1.45, accent.g * 1.45, accent.b * 1.45, 1.0)

	# Glowing multi-pass cyber data paths + red spawn nodes with drifting digital squares
	for p in paths:
		var pts := PackedVector2Array(p)
		draw_polyline(pts, Color(accent.r, accent.g, accent.b, 0.16), 16.0, true)
		draw_polyline(pts, Color(accent.r, accent.g, accent.b, 0.45), 6.0, true)
		draw_polyline(pts, hdr_accent, 2.2, true)
		if pts.size() >= 2:
			var sp := pts[0]
			var dir := (pts[1] - sp).normalized()
			var perp := Vector2(-dir.y, dir.x)
			var pulse := 0.7 + 0.3 * sin(_anim_time * 4.5)
			var hdr_red := Color(1.6, 0.22, 0.32, 1.0)
			draw_circle(sp, 18.0, Color(1.0, 0.18, 0.28, 0.16 * pulse))
			draw_arc(sp, 11.0, 0.0, TAU, 24, hdr_red, 2.2)
			draw_circle(sp, 4.5, Color(1.8, 0.55, 0.60, 1.0))
			# Drifting red digital squares along spawn
			for k in range(8):
				var t := fmod(_anim_time * 0.65 + float(k) * 0.125, 1.0)
				var jitter := sin(float(k) * 2.7 + _anim_time * 3.0) * 14.0
				var sq_pos := sp + dir * (t * 85.0) + perp * jitter
				var sz := 4.0 + float(k % 3) * 2.0
				var a := (1.0 - t) * 0.85
				draw_rect(Rect2(sq_pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Color(1.4, 0.25, 0.35, a), false, 1.4)

	# Glowing build slots with crisp '+' inside empty slots
	for i in range(slots.size()):
		var pos := slots[i]
		var occupied := slot_towers.has(i) and is_instance_valid(slot_towers[i])
		var is_sel := (i == selected_slot)
		var is_hov := (i == hovered_slot)

		if (is_sel or is_hov) and occupied:
			var t = slot_towers[i]
			draw_circle(pos, t.effective_range, Color(accent.r, accent.g, accent.b, 0.08))
			draw_arc(pos, t.effective_range, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.55), 1.5)

		var ring_col := Color(1.4, 0.95, 0.20, 1.0) if is_sel else (hdr_accent if is_hov else Color(0.22, 0.78, 1.05, 0.85))
		draw_circle(pos, 20.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.12))
		draw_circle(pos, 16.0, Color(0.035, 0.067, 0.135, 0.92))
		draw_arc(pos, 16.0, 0.0, TAU, 24, ring_col, 2.2 if (is_sel or is_hov) else 1.6)
		if not occupied:
			draw_line(pos + Vector2(-5, 0), pos + Vector2(5, 0), ring_col, 2.0)
			draw_line(pos + Vector2(0, -5), pos + Vector2(0, 5), ring_col, 2.0)

	# Glowing Holographic Central Data Core
	var hp_ratio := clampf(core_hp / maxf(1.0, core_max_hp), 0.0, 1.0)
	var core_col := Color(0.25, 1.45, 0.88, 1.0) if hp_ratio > 0.5 else (Color(1.45, 0.95, 0.20, 1.0) if hp_ratio > 0.25 else Color(1.5, 0.28, 0.38, 1.0))
	draw_circle(Vector2.ZERO, 38.0, Color(core_col.r * 0.6, core_col.g * 0.6, core_col.b * 0.6, 0.16))
	draw_arc(Vector2.ZERO, 32.0, -PI * 0.5, -PI * 0.5 + TAU * hp_ratio, 36, core_col, 3.8)

	if brownout:
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 36, Color(0.98, 0.45, 0.20, 0.35 + 0.2 * sin(_anim_time * 8.0)), 2.0)
