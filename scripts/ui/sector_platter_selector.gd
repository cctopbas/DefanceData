extends Control

signal sector_selected(sector_id: String)
signal sector_activated(sector_id: String)

var selected_id: String = "boot"
var _hovered_id: String = ""
var _sectors: Array[Dictionary] = []
var _anim: float = 0.0

const TRACK_COUNT := 3
const WEDGE_COUNT := 4

func refresh_sectors() -> void:
	_sectors = SectorData.get_all_sectors()
	if selected_id == "":
		selected_id = "boot"
	queue_redraw()

func _process(delta: float) -> void:
	_anim += delta
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if _sectors.is_empty():
		return
	var c := size * 0.5
	var max_r := minf(size.x, size.y) * 0.46
	var spindle_r := max_r * 0.22

	if event is InputEventMouseMotion:
		_hovered_id = _hit_test(event.position, c, spindle_r, max_r)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hovered_id != "" else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var sid := _hit_test(event.position, c, spindle_r, max_r)
		if sid != "":
			if sid == selected_id and SaveManager.is_sector_unlocked(sid):
				sector_activated.emit(sid)
			else:
				selected_id = sid
				AudioManager.play_sfx("ui_click")
				sector_selected.emit(sid)
			queue_redraw()

func _hit_test(pos: Vector2, center: Vector2, spindle_r: float, max_r: float) -> String:
	var v := pos - center
	var dist := v.length()
	if dist < spindle_r or dist > max_r:
		return ""
	var track_w := (max_r - spindle_r) / float(TRACK_COUNT)
	var track := clampi(int((dist - spindle_r) / track_w), 0, TRACK_COUNT - 1)
	var ang := fposmod(v.angle() + PI * 0.5, TAU)
	var slice := TAU / float(WEDGE_COUNT)
	var wedge := clampi(int(ang / slice), 0, WEDGE_COUNT - 1)
	for s in _sectors:
		if int(s.get("track", 0)) == track and int(s.get("wedge", 0)) == wedge:
			return str(s["id"])
	return ""

func _draw() -> void:
	if _sectors.is_empty():
		return
	var c := size * 0.5
	var max_r := minf(size.x, size.y) * 0.46
	var spindle_r := max_r * 0.22
	var track_w := (max_r - spindle_r) / float(TRACK_COUNT)
	var slice := TAU / float(WEDGE_COUNT)
	var gap_a := 0.045
	var gap_r := 3.0

	draw_circle(c, max_r + 10.0, Color(0.025, 0.048, 0.095, 0.96))
	draw_arc(c, max_r + 10.0, 0.0, TAU, 72, Color(0.13, 0.83, 0.96, 0.58), 2.2)
	draw_arc(c, max_r + 16.0, _anim * 0.3, _anim * 0.3 + PI * 0.8, 36, Color(0.13, 0.83, 0.96, 0.25), 2.0)

	var font := ThemeDB.fallback_font
	for idx in range(_sectors.size()):
		var s := _sectors[idx]
		var sid: String = s["id"]
		var track := int(s.get("track", 0))
		var wedge := int(s.get("wedge", 0))
		var unlocked := SaveManager.is_sector_unlocked(sid)
		var cleared := SaveManager.is_sector_cleared(sid)
		var is_sel := (sid == selected_id)
		var is_hov := (sid == _hovered_id)
		var accent: Color = s["accent_color"]

		var r_in := spindle_r + float(track) * track_w + gap_r
		var r_out := spindle_r + float(track + 1) * track_w - gap_r
		var a0 := -PI * 0.5 + float(wedge) * slice + gap_a * 0.5
		var a1 := -PI * 0.5 + float(wedge + 1) * slice - gap_a * 0.5

		var fill_col := Color(0.07, 0.10, 0.16, 0.72)
		var border_col := Color(0.24, 0.30, 0.40, 0.45)
		if unlocked:
			var alpha := 0.38 if is_sel else (0.26 if is_hov else 0.14)
			fill_col = Color(accent.r, accent.g, accent.b, alpha)
			if is_sel or is_hov:
				border_col = accent
			elif cleared:
				border_col = Color(0.29, 0.87, 0.50, 0.75)
			else:
				border_col = Color(accent.r, accent.g, accent.b, 0.55)

		_draw_ring_wedge(c, r_in, r_out, a0, a1, fill_col, border_col, 2.8 if is_sel else 1.2)

		var mid_a := (a0 + a1) * 0.5
		var label_r := (r_in + r_out) * 0.5
		var lpos := c + Vector2.RIGHT.rotated(mid_a) * label_r
		var tag := str(idx + 1)
		var txt_col := Color.WHITE if unlocked else Color(0.38, 0.44, 0.54, 0.55)
		draw_string(font, lpos - Vector2(14, -5), tag, HORIZONTAL_ALIGNMENT_CENTER, 28, 13, txt_col)

	# Central HDD Spindle
	draw_circle(c, spindle_r, Color(0.05, 0.08, 0.14, 1.0))
	draw_arc(c, spindle_r, 0.0, TAU, 48, Color(0.18, 0.88, 0.96, 0.75), 2.5)
	draw_arc(c, spindle_r * 0.55, _anim * 0.8, _anim * 0.8 + PI * 1.4, 32, Color(0.18, 0.88, 0.96, 0.4), 2.0)
	draw_string(font, c - Vector2(18, -5), "HDD", HORIZONTAL_ALIGNMENT_CENTER, 36, 12, Color(0.18, 0.88, 0.96, 0.9))

func _draw_ring_wedge(center: Vector2, r_in: float, r_out: float, a0: float, a1: float, fill: Color, border: Color, bw: float) -> void:
	var steps := 20
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		var a := lerpf(a0, a1, float(i) / float(steps))
		pts.append(center + Vector2.RIGHT.rotated(a) * r_out)
	for i in range(steps, -1, -1):
		var a := lerpf(a0, a1, float(i) / float(steps))
		pts.append(center + Vector2.RIGHT.rotated(a) * r_in)
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, border, bw, true)
