extends Control

signal closed

const UIThemeScript = preload("res://scripts/ui/ui_theme.gd")

const BRANCH_COLORS := {
	"cpu": Color(0.22, 0.74, 0.97, 1.0),
	"psu": Color(0.98, 0.75, 0.14, 1.0),
	"gpu": Color(0.75, 0.42, 0.96, 1.0),
	"ram": Color(0.29, 0.87, 0.50, 1.0)
}

var embedded_mode: bool = false

var _title_lbl: Label
var _remnants_lbl: Label
var _respec_btn: Button
var _play_btn: Button
var _back_btn: Button

var _graph_area: Control
var _pan_offset: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _hovered_id: String = ""
var _node_buttons: Dictionary = {}

var _tooltip_panel: PanelContainer
var _tt_name: Label
var _tt_rank: Label
var _tt_pos: Label
var _tt_neg: Label
var _tt_cost: Label
var _icon_shader: Shader

func _ready() -> void:
	_build_ui()
	resized.connect(func():
		_layout_nodes()
		_graph_area.queue_redraw()
	)
	LocalizationManager.locale_changed.connect(func(_l): _refresh())
	SkillTreeManager.tree_updated.connect(_refresh)
	_refresh()

func _build_ui() -> void:
	_icon_shader = Shader.new()
	_icon_shader.code = "shader_type canvas_item;\nuniform vec4 tint_color : source_color = vec4(1.0);\nvoid fragment() {\n\tvec4 tex = texture(TEXTURE, UV);\n\tCOLOR = vec4(tint_color.rgb, tex.a * tint_color.a);\n}\n"

	var bg := ColorRect.new()
	bg.color = UIThemeScript.BG_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Interactive 2D Node Graph Canvas
	_graph_area = Control.new()
	_graph_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_graph_area.draw.connect(_draw_graph_lines)
	_graph_area.gui_input.connect(_on_graph_gui_input)
	add_child(_graph_area)

	for n in SkillTreeManager.NODES:
		var nid: String = n["id"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(64, 64)
		btn.size = Vector2(64, 64)

		var tex_rect := TextureRect.new()
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.position = Vector2(14, 10)
		tex_rect.size = Vector2(36, 36)
		if ResourceLoader.exists(n["icon"]):
			tex_rect.texture = load(n["icon"])
		var smat := ShaderMaterial.new()
		smat.shader = _icon_shader
		tex_rect.material = smat
		btn.add_child(tex_rect)
		btn.set_meta("icon_rect", tex_rect)

		var rank_lbl := Label.new()
		rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rank_lbl.position = Vector2(4, 44)
		rank_lbl.size = Vector2(56, 18)
		rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rank_lbl.add_theme_font_size_override("font_size", 11)
		btn.add_child(rank_lbl)
		btn.set_meta("rank_lbl", rank_lbl)

		btn.mouse_entered.connect(func():
			_hovered_id = nid
			_update_tooltip()
		)
		btn.mouse_exited.connect(func():
			if _hovered_id == nid:
				_hovered_id = ""
				_tooltip_panel.visible = false
		)
		btn.pressed.connect(func():
			if SkillTreeManager.upgrade_node(nid):
				AudioManager.play_sfx("skill_unlock")
				_update_tooltip()
		)
		_graph_area.add_child(btn)
		_node_buttons[nid] = btn

	# Top Minimal HUD Bar
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 20
	top_bar.offset_right = -20
	top_bar.offset_top = 16
	top_bar.offset_bottom = 58
	top_bar.add_theme_constant_override("separation", 14)
	add_child(top_bar)

	_back_btn = Button.new()
	_back_btn.custom_minimum_size = Vector2(96, 38)
	UIThemeScript.style_button(_back_btn)
	_back_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		if embedded_mode:
			closed.emit()
		else:
			get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	top_bar.add_child(_back_btn)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", UIThemeScript.ACCENT_CYAN)
	top_bar.add_child(_title_lbl)

	_remnants_lbl = Label.new()
	_remnants_lbl.add_theme_font_size_override("font_size", 18)
	_remnants_lbl.add_theme_color_override("font_color", UIThemeScript.ACCENT_AMBER)
	top_bar.add_child(_remnants_lbl)

	_respec_btn = Button.new()
	_respec_btn.custom_minimum_size = Vector2(210, 38)
	UIThemeScript.style_button(_respec_btn, UIThemeScript.ACCENT_AMBER)
	_respec_btn.pressed.connect(func():
		AudioManager.play_sfx("respec")
		SkillTreeManager.respec_all()
		_update_tooltip()
	)
	top_bar.add_child(_respec_btn)

	_play_btn = Button.new()
	_play_btn.custom_minimum_size = Vector2(160, 38)
	UIThemeScript.style_button(_play_btn, UIThemeScript.ACCENT_GREEN, true)
	_play_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		if embedded_mode:
			closed.emit()
		else:
			get_tree().change_scene_to_file("res://scenes/Game.tscn")
	)
	top_bar.add_child(_play_btn)

	# Floating Tooltip Card
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.visible = false
	_tooltip_panel.custom_minimum_size = Vector2(280, 0)
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIThemeScript.style_panel(_tooltip_panel, UIThemeScript.ACCENT_CYAN, Color(0.05, 0.07, 0.11, 0.96), 14)
	add_child(_tooltip_panel)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 5)
	_tooltip_panel.add_child(tv)

	_tt_name = Label.new()
	_tt_name.add_theme_font_size_override("font_size", 16)
	tv.add_child(_tt_name)

	_tt_rank = Label.new()
	_tt_rank.add_theme_font_size_override("font_size", 13)
	_tt_rank.add_theme_color_override("font_color", UIThemeScript.ACCENT_CYAN)
	tv.add_child(_tt_rank)

	_tt_pos = Label.new()
	_tt_pos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tt_pos.add_theme_font_size_override("font_size", 13)
	_tt_pos.add_theme_color_override("font_color", UIThemeScript.ACCENT_GREEN)
	tv.add_child(_tt_pos)

	_tt_neg = Label.new()
	_tt_neg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tt_neg.add_theme_font_size_override("font_size", 13)
	_tt_neg.add_theme_color_override("font_color", UIThemeScript.ACCENT_CORAL)
	tv.add_child(_tt_neg)

	_tt_cost = Label.new()
	_tt_cost.add_theme_font_size_override("font_size", 13)
	_tt_cost.add_theme_color_override("font_color", UIThemeScript.ACCENT_AMBER)
	tv.add_child(_tt_cost)

func _on_graph_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_pan_offset += event.relative
		_pan_offset.x = clampf(_pan_offset.x, -300.0, 300.0)
		_pan_offset.y = clampf(_pan_offset.y, -200.0, 200.0)
		_layout_nodes()
		_graph_area.queue_redraw()

func _process(_delta: float) -> void:
	if _tooltip_panel.visible:
		var mp := get_viewport().get_mouse_position()
		var vp := get_viewport_rect().size
		var ts := _tooltip_panel.size
		_tooltip_panel.position = Vector2(
			clampf(mp.x + 18.0, 14.0, maxf(14.0, vp.x - ts.x - 14.0)),
			clampf(mp.y + 18.0, 68.0, maxf(68.0, vp.y - ts.y - 14.0))
		)

func _draw_graph_lines() -> void:
	UIThemeScript.draw_pcb_background(_graph_area, size, 0.0)
	var center := size * 0.5 + _pan_offset + Vector2(0, 16)
	var font := ThemeDB.fallback_font
	# Crisp branch quadrant labels
	_graph_area.draw_string(font, center + Vector2(-340, -235), "CPU", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UIThemeScript.ACCENT_CYAN)
	_graph_area.draw_string(font, center + Vector2(290, -235), "PSU", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UIThemeScript.ACCENT_AMBER)
	_graph_area.draw_string(font, center + Vector2(-340, 245), "GPU", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UIThemeScript.ACCENT_VIOLET)
	_graph_area.draw_string(font, center + Vector2(290, 245), "RAM", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UIThemeScript.ACCENT_GREEN)

	for n in SkillTreeManager.NODES:
		var nid: String = n["id"]
		var p1 := center + (n["pos"] as Vector2)
		var prereq: String = str(n.get("prereq", ""))
		var p0 := center
		if prereq != "":
			var pdef := SkillTreeManager.get_node_def(prereq)
			p0 = center + (pdef["pos"] as Vector2)

		var col: Color = BRANCH_COLORS.get(n["branch"], UIThemeScript.ACCENT_CYAN)
		var rank := SkillTreeManager.get_node_rank(nid)
		var unlocked := SkillTreeManager.is_prereq_met(nid)
		var line_col := col if rank > 0 else (Color(col.r, col.g, col.b, 0.65) if unlocked else Color(0.24, 0.34, 0.48, 0.45))

		# Orthogonal PCB elbow trace
		var mid_x := p0.x + (p1.x - p0.x) * 0.5
		var elbow_a := Vector2(mid_x, p0.y)
		var elbow_b := Vector2(mid_x, p1.y)
		var pts := PackedVector2Array([p0, elbow_a, elbow_b, p1])
		if rank > 0:
			_graph_area.draw_polyline(pts, Color(col.r, col.g, col.b, 0.22), 7.0, true)
		_graph_area.draw_polyline(pts, line_col, 2.5 if rank > 0 else 1.6, true)

	# Glowing Central CPU Hub
	_graph_area.draw_circle(center, 34.0, Color(0.13, 0.83, 0.96, 0.14))
	_graph_area.draw_circle(center, 25.0, Color(0.035, 0.067, 0.125, 1.0))
	_graph_area.draw_arc(center, 25.0, 0.0, TAU, 36, UIThemeScript.ACCENT_CYAN, 2.5)
	_graph_area.draw_arc(center, 18.0, 0.0, TAU, 28, Color(0.13, 0.83, 0.96, 0.5), 1.2)
	_graph_area.draw_rect(Rect2(center - Vector2(8, 8), Vector2(16, 16)), UIThemeScript.ACCENT_CYAN, false, 2.0)

func _layout_nodes() -> void:
	var center := size * 0.5 + _pan_offset + Vector2(0, 16)
	for n in SkillTreeManager.NODES:
		var nid: String = n["id"]
		var btn: Button = _node_buttons[nid]
		btn.position = center + (n["pos"] as Vector2) - btn.size * 0.5

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		AudioManager.play_sfx("ui_click")
		if embedded_mode:
			closed.emit()
		else:
			get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
		get_viewport().set_input_as_handled()

func _refresh() -> void:
	_title_lbl.text = LocalizationManager.tr_key("skill_tree_title")
	_remnants_lbl.text = LocalizationManager.tr_key("remnants") + ": " + str(SaveManager.get_remnants())
	_respec_btn.text = LocalizationManager.tr_key("respec_all")
	_play_btn.text = LocalizationManager.tr_key("play_sector_now")
	_back_btn.text = LocalizationManager.tr_key("back")

	_layout_nodes()
	_graph_area.queue_redraw()

	for n in SkillTreeManager.NODES:
		var nid: String = n["id"]
		var btn: Button = _node_buttons[nid]
		var rank := SkillTreeManager.get_node_rank(nid)
		var max_r: int = int(n["max_rank"])
		var prereq_ok := SkillTreeManager.is_prereq_met(nid)
		var can_buy := SkillTreeManager.can_upgrade(nid)
		var col: Color = BRANCH_COLORS.get(n["branch"], UIThemeScript.ACCENT_CYAN)

		var rank_lbl: Label = btn.get_meta("rank_lbl")
		rank_lbl.text = str(rank) + "/" + str(max_r)
		var icon_rect: TextureRect = btn.get_meta("icon_rect")
		var tint_col := UIThemeScript.ACCENT_GREEN if rank >= max_r else (col if prereq_ok else Color(0.45, 0.50, 0.58, 0.45))
		if icon_rect.material is ShaderMaterial:
			(icon_rect.material as ShaderMaterial).set_shader_parameter("tint_color", tint_col)

		btn.disabled = (not prereq_ok) or (rank < max_r and not can_buy)
		if rank >= max_r:
			UIThemeScript.style_button(btn, UIThemeScript.ACCENT_GREEN, true)
		elif rank > 0 or can_buy:
			UIThemeScript.style_button(btn, col, can_buy)
		else:
			UIThemeScript.style_button(btn, Color(0.30, 0.35, 0.45, 0.5), false)

func _update_tooltip() -> void:
	if _hovered_id == "":
		_tooltip_panel.visible = false
		return
	var n := SkillTreeManager.get_node_def(_hovered_id)
	if n.is_empty():
		return
	var rank := SkillTreeManager.get_node_rank(_hovered_id)
	var max_r: int = int(n["max_rank"])
	var cost := SkillTreeManager.get_upgrade_cost(_hovered_id)
	var prereq_ok := SkillTreeManager.is_prereq_met(_hovered_id)

	_tt_name.text = LocalizationManager.tr_key(n["name_key"])
	_tt_name.add_theme_color_override("font_color", BRANCH_COLORS.get(n["branch"], UIThemeScript.ACCENT_CYAN))
	_tt_rank.text = LocalizationManager.tr_key("rank_label", [rank, max_r])
	_tt_pos.text = "+ " + LocalizationManager.tr_key(n["pos_key"])
	_tt_neg.text = "- " + LocalizationManager.tr_key(n["neg_key"])
	if rank >= max_r:
		_tt_cost.text = LocalizationManager.tr_key("max_rank")
	elif not prereq_ok:
		_tt_cost.text = LocalizationManager.tr_key("locked_prereq")
	else:
		_tt_cost.text = LocalizationManager.tr_key("cost_label", [cost])

	_tooltip_panel.visible = true
	_tooltip_panel.size = _tooltip_panel.get_combined_minimum_size()
	_tooltip_panel.reset_size()
