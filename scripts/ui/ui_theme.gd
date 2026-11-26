extends RefCounted
class_name UITheme

const BG_DARK := Color(0.020, 0.039, 0.078, 1.0)       # #050A14
const SURFACE := Color(0.035, 0.067, 0.125, 0.92)      # #091120
const BORDER_SUBTLE := Color(0.14, 0.58, 0.85, 0.55)
const TEXT_PRIMARY := Color(0.92, 0.97, 1.00, 1.0)
const TEXT_MUTED := Color(0.55, 0.70, 0.84, 1.0)
const ACCENT_CYAN := Color(0.13, 0.83, 0.96, 1.0)      # #22D3EE
const ACCENT_GREEN := Color(0.20, 0.87, 0.55, 1.0)     # #34D399
const ACCENT_AMBER := Color(0.98, 0.75, 0.14, 1.0)     # #FBBF24
const ACCENT_CORAL := Color(0.98, 0.30, 0.38, 1.0)     # #FA4D61
const ACCENT_VIOLET := Color(0.85, 0.28, 0.94, 1.0)    # #D946EF

static var _shared_tint_shader: Shader = null
static var _shared_key_shader: Shader = null

static func get_tint_shader() -> Shader:
	if _shared_tint_shader == null:
		_shared_tint_shader = Shader.new()
		_shared_tint_shader.code = "shader_type canvas_item;\nuniform vec4 tint_color : source_color = vec4(1.0);\nvoid fragment() {\n\tvec4 tex = texture(TEXTURE, UV);\n\tCOLOR = vec4(tint_color.rgb, tex.a * tint_color.a);\n}\n"
	return _shared_tint_shader

static func make_tint_material(col: Color) -> ShaderMaterial:
	var smat := ShaderMaterial.new()
	smat.shader = get_tint_shader()
	smat.set_shader_parameter("tint_color", col)
	return smat

static func make_sprite_key_material(status_tint: Color = Color.WHITE) -> ShaderMaterial:
	if _shared_key_shader == null:
		_shared_key_shader = Shader.new()
		_shared_key_shader.code = "shader_type canvas_item;\nuniform vec4 status_tint : source_color = vec4(1.0);\nvoid fragment() {\n\tvec4 tex = texture(TEXTURE, UV);\n\tfloat luma = max(tex.r, max(tex.g, tex.b));\n\tfloat alpha = smoothstep(0.05, 0.18, luma);\n\tCOLOR = vec4(tex.rgb * status_tint.rgb, alpha * status_tint.a);\n}\n"
	var smat := ShaderMaterial.new()
	smat.shader = _shared_key_shader
	smat.set_shader_parameter("status_tint", status_tint)
	return smat

static func draw_pcb_background(canvas: CanvasItem, vp_size: Vector2, anim_time: float = 0.0) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, vp_size), BG_DARK)
	var c := vp_size * 0.5
	# Subtle radial center glow
	canvas.draw_circle(c, vp_size.y * 0.48, Color(0.04, 0.14, 0.28, 0.22))
	var trace_col := Color(0.08, 0.28, 0.48, 0.34)
	var bright_col := Color(0.13, 0.72, 0.96, 0.45)

	# Symmetric horizontal + 45-degree PCB traces from left & right edges
	for i in range(6):
		var y := vp_size.y * (0.14 + float(i) * 0.145)
		var inset := 110.0 + float((i * 53) % 140)
		var jog := 36.0 if i % 2 == 0 else -36.0
		# Left trace
		var l_pts := PackedVector2Array([Vector2(0, y), Vector2(inset, y), Vector2(inset + 38.0, y + jog), Vector2(inset + 120.0, y + jog)])
		canvas.draw_polyline(l_pts, trace_col, 1.4, true)
		var pulse := 0.25 + 0.35 * sin(anim_time * 2.2 + float(i))
		canvas.draw_circle(l_pts[-1], 3.0, Color(bright_col.r, bright_col.g, bright_col.b, pulse))
		# Right trace (mirrored)
		var r_pts := PackedVector2Array([Vector2(vp_size.x, y), Vector2(vp_size.x - inset, y), Vector2(vp_size.x - inset - 38.0, y + jog), Vector2(vp_size.x - inset - 120.0, y + jog)])
		canvas.draw_polyline(r_pts, trace_col, 1.4, true)
		canvas.draw_circle(r_pts[-1], 3.0, Color(bright_col.r, bright_col.g, bright_col.b, pulse))

static func style_button(btn: Button, accent: Color = ACCENT_CYAN, primary: bool = false) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(accent.r * 0.24, accent.g * 0.28, accent.b * 0.36, 0.95) if primary else Color(0.05, 0.09, 0.17, 0.90)
	normal.border_color = Color(accent.r, accent.g, accent.b, 0.92 if primary else 0.48)
	normal.set_border_width_all(2 if primary else 1)
	normal.set_corner_radius_all(5)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	if primary:
		normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.28)
		normal.shadow_size = 8

	var hover := normal.duplicate()
	hover.bg_color = Color(accent.r * 0.36, accent.g * 0.40, accent.b * 0.50, 0.98)
	hover.border_color = Color.WHITE.lerp(accent, 0.45)
	hover.set_border_width_all(2)

	var pressed := normal.duplicate()
	pressed.bg_color = Color(accent.r * 0.14, accent.g * 0.16, accent.b * 0.22, 1.0)
	pressed.border_color = TEXT_PRIMARY

	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.03, 0.05, 0.09, 0.55)
	disabled.border_color = Color(0.16, 0.24, 0.34, 0.32)
	disabled.shadow_size = 0

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", accent)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.52, 0.62, 0.65))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func style_panel(panel: PanelContainer, border: Color = BORDER_SUBTLE, bg: Color = SURFACE, pad: int = 16) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(border.r, border.g, border.b, maxf(border.a, 0.55))
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0.0, 0.45, 0.75, 0.14)
	sb.shadow_size = 10
	panel.add_theme_stylebox_override("panel", sb)

static func apply_icon(btn: Button, icon_path: String) -> void:
	if ResourceLoader.exists(icon_path):
		var img := load(icon_path)
		if img is Texture2D:
			var image := (img as Texture2D).get_image()
			if image != null:
				image = image.duplicate()
				for y in range(image.get_height()):
					for x in range(image.get_width()):
						var px := image.get_pixel(x, y)
						if px.a > 0.01:
							image.set_pixel(x, y, Color(0.92, 0.97, 1.0, px.a))
				btn.icon = ImageTexture.create_from_image(image)
			else:
				btn.icon = img
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_constant_override("icon_max_width", 18)
		btn.add_theme_constant_override("h_separation", 8)
