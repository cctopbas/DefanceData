extends Control

const UIThemeScript = preload("res://scripts/ui/ui_theme.gd")
const PlatterSelectorScript = preload("res://scripts/ui/sector_platter_selector.gd")

var _title_lbl: Label
var _subtitle_lbl: Label
var _lang_lbl: Label
var _btn_tr: Button
var _btn_en: Button
var _btn_play: Button
var _btn_settings: Button
var _btn_quit: Button

var _sector_modal: PanelContainer
var _settings_modal: PanelContainer
var _platter_selector: Control
var _sector_info_name: Label
var _sector_info_desc: Label
var _sector_info_meta: Label
var _sector_launch_btn: Button
var _sector_skill_btn: Button

var _reset_confirm_armed: bool = false
var _reset_btn: Button
var _vol_labels: Dictionary = {}
var _mute_check: CheckBox

var _anim_time: float = 0.0
var _particles: Array[Dictionary] = []

func _ready() -> void:
	for i in range(28):
		_particles.append({
			"angle": randf() * TAU,
			"radius": randf_range(120.0, 460.0),
			"speed": randf_range(0.08, 0.28),
			"size": randf_range(1.5, 3.5),
			"alpha": randf_range(0.15, 0.55)
		})
	_build_ui()
	LocalizationManager.locale_changed.connect(_on_locale_changed)
	_refresh_texts()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		if _sector_modal.visible or _settings_modal.visible:
			AudioManager.play_sfx("ui_click")
			_sector_modal.visible = false
			_settings_modal.visible = false
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_anim_time += delta
	for p in _particles:
		p["angle"] = float(p["angle"]) + float(p["speed"]) * delta
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	draw_arc(c, 270.0, _anim_time * 0.35, _anim_time * 0.35 + 1.2, 36, Color(0.18, 1.2, 1.5, 0.35), 2.5)
	draw_arc(c, 355.0, -_anim_time * 0.22, -_anim_time * 0.22 + 0.9, 36, Color(0.18, 1.1, 1.4, 0.22), 2.0)
	for p in _particles:
		var pos := c + Vector2.RIGHT.rotated(float(p["angle"])) * float(p["radius"])
		draw_circle(pos, float(p["size"]), Color(0.22, 1.15, 1.45, float(p["alpha"])))

func _build_ui() -> void:
	# 2D Bloom / Glow Environment
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.60
	env.glow_bloom = 0.18
	env.glow_hdr_threshold = 0.95
	world_env.environment = env
	add_child(world_env)

	# Real 2D Cyber-Corridor Background
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_tex.show_behind_parent = true
	if ResourceLoader.exists("res://assets/art/menu_bg.jpg"):
		bg_tex.texture = load("res://assets/art/menu_bg.jpg")
		bg_tex.modulate = Color(0.90, 0.95, 1.0, 0.92)
	add_child(bg_tex)

	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 28
	top_bar.offset_right = -28
	top_bar.offset_top = 20
	top_bar.offset_bottom = 60
	add_child(top_bar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)

	var lang_box := HBoxContainer.new()
	lang_box.add_theme_constant_override("separation", 6)
	top_bar.add_child(lang_box)

	_lang_lbl = Label.new()
	_lang_lbl.add_theme_font_size_override("font_size", 14)
	_lang_lbl.add_theme_color_override("font_color", Color(0.65, 0.78, 0.90, 1.0))
	lang_box.add_child(_lang_lbl)

	_btn_tr = Button.new()
	_btn_tr.text = "TR"
	_btn_tr.custom_minimum_size = Vector2(48, 32)
	UIThemeScript.style_button(_btn_tr)
	_btn_tr.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		LocalizationManager.set_locale("tr")
	)
	lang_box.add_child(_btn_tr)

	_btn_en = Button.new()
	_btn_en.text = "EN"
	_btn_en.custom_minimum_size = Vector2(48, 32)
	UIThemeScript.style_button(_btn_en)
	_btn_en.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		LocalizationManager.set_locale("en")
	)
	lang_box.add_child(_btn_en)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	UIThemeScript.style_panel(card, Color(0.18, 0.88, 0.96, 0.35), Color(0.04, 0.07, 0.12, 0.82), 34)
	center.add_child(card)

	var menu_box := VBoxContainer.new()
	menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_box.add_theme_constant_override("separation", 14)
	card.add_child(menu_box)

	var emblem_center := CenterContainer.new()
	menu_box.add_child(emblem_center)
	var emblem_frame := Control.new()
	emblem_frame.custom_minimum_size = Vector2(96, 96)
	emblem_frame.draw.connect(func():
		var ec := Vector2(48, 48)
		emblem_frame.draw_circle(ec, 44.0, Color(0.13, 0.83, 0.96, 0.12))
		emblem_frame.draw_arc(ec, 42.0, 0.0, TAU, 48, Color(0.22, 1.2, 1.45, 0.85), 2.0)
		emblem_frame.draw_arc(ec, 34.0, 0.0, TAU, 36, Color(0.13, 0.83, 0.96, 0.40), 1.2)
	)
	emblem_center.add_child(emblem_frame)
	var emblem := TextureRect.new()
	emblem.position = Vector2(20, 20)
	emblem.size = Vector2(56, 56)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://1x1/delapouite/cross-shield.png"):
		emblem.texture = load("res://1x1/delapouite/cross-shield.png")
	emblem.material = UIThemeScript.make_tint_material(Color(0.25, 1.25, 1.5, 1.0))
	emblem_frame.add_child(emblem)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 50)
	_title_lbl.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0, 1.0))
	menu_box.add_child(_title_lbl)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 10)
	menu_box.add_child(sub_row)

	var l_line := ColorRect.new()
	l_line.custom_minimum_size = Vector2(36, 1)
	l_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l_line.color = Color(0.13, 0.83, 0.96, 0.55)
	sub_row.add_child(l_line)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 14)
	_subtitle_lbl.add_theme_color_override("font_color", UIThemeScript.ACCENT_CYAN)
	sub_row.add_child(_subtitle_lbl)

	var r_line := ColorRect.new()
	r_line.custom_minimum_size = Vector2(36, 1)
	r_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r_line.color = Color(0.13, 0.83, 0.96, 0.55)
	sub_row.add_child(r_line)

	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 14)
	menu_box.add_child(pad)

	_btn_play = _make_menu_button(func(): _open_modal(_sector_modal); _refresh_sector_view(), true, Color(0.18, 1.05, 1.35, 1.0))
	UIThemeScript.apply_icon(_btn_play, "res://1x1/delapouite/player-next.png")
	menu_box.add_child(_btn_play)

	_btn_settings = _make_menu_button(func(): _open_modal(_settings_modal))
	UIThemeScript.apply_icon(_btn_settings, "res://1x1/lorc/cog.png")
	menu_box.add_child(_btn_settings)

	_btn_quit = _make_menu_button(func(): get_tree().quit(), false, Color(0.95, 0.35, 0.42, 1.0))
	UIThemeScript.apply_icon(_btn_quit, "res://1x1/delapouite/exit-door.png")
	menu_box.add_child(_btn_quit)

	_build_sector_modal()
	_build_settings_modal()

func _make_menu_button(cb: Callable, primary: bool = false, accent: Color = Color(0.18, 0.88, 0.96, 1.0)) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(320, 50 if primary else 44)
	b.add_theme_font_size_override("font_size", 19 if primary else 16)
	UIThemeScript.style_button(b, accent, primary)
	b.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		cb.call()
	)
	return b

func _create_modal_shell(width: float, height: float) -> Dictionary:
	var panel := PanelContainer.new()
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -width * 0.5
	panel.offset_right = width * 0.5
	panel.offset_top = -height * 0.5
	panel.offset_bottom = height * 0.5
	UIThemeScript.style_panel(panel, Color(0.18, 0.82, 0.96, 0.7), Color(0.05, 0.08, 0.14, 0.98), 24)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.18, 0.88, 0.96, 1.0))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 36)
	UIThemeScript.style_button(close_btn, Color(0.95, 0.35, 0.42, 1.0))
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		panel.visible = false
	)
	header.add_child(close_btn)

	return {"panel": panel, "vbox": vbox, "title": title}

func _build_sector_modal() -> void:
	var m := _create_modal_shell(740, 520)
	_sector_modal = m["panel"]
	_sector_modal.set_meta("title_lbl", m["title"])

	var hbox := HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 20)
	m["vbox"].add_child(hbox)

	# Left: Circular HDD Platter Sector Selector
	_platter_selector = PlatterSelectorScript.new()
	_platter_selector.custom_minimum_size = Vector2(340, 340)
	_platter_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_platter_selector.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_platter_selector.sector_selected.connect(func(_sid: String): _update_selected_sector_info())
	_platter_selector.sector_activated.connect(func(sid: String): _launch_sector(sid))
	hbox.add_child(_platter_selector)

	# Right: Selected Sector Info & Launch
	var info_panel := PanelContainer.new()
	info_panel.custom_minimum_size = Vector2(310, 0)
	UIThemeScript.style_panel(info_panel, Color(0.18, 0.82, 0.96, 0.35), Color(0.07, 0.11, 0.18, 0.95), 18)
	hbox.add_child(info_panel)

	var info_vbox := VBoxContainer.new()
	info_vbox.add_theme_constant_override("separation", 12)
	info_panel.add_child(info_vbox)

	_sector_info_name = Label.new()
	_sector_info_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sector_info_name.add_theme_font_size_override("font_size", 18)
	info_vbox.add_child(_sector_info_name)

	_sector_info_desc = Label.new()
	_sector_info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sector_info_desc.add_theme_font_size_override("font_size", 14)
	_sector_info_desc.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92, 1.0))
	info_vbox.add_child(_sector_info_desc)

	_sector_info_meta = Label.new()
	_sector_info_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sector_info_meta.add_theme_font_size_override("font_size", 14)
	_sector_info_meta.add_theme_color_override("font_color", Color(0.95, 0.78, 0.30, 1.0))
	info_vbox.add_child(_sector_info_meta)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_vbox.add_child(sp)

	_sector_launch_btn = Button.new()
	_sector_launch_btn.custom_minimum_size = Vector2(0, 48)
	_sector_launch_btn.add_theme_font_size_override("font_size", 17)
	_sector_launch_btn.pressed.connect(func(): _launch_sector(_platter_selector.selected_id))
	info_vbox.add_child(_sector_launch_btn)

	_sector_skill_btn = Button.new()
	_sector_skill_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_sector_skill_btn, Color(0.98, 0.76, 0.25, 1.0))
	_sector_skill_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		get_tree().change_scene_to_file("res://scenes/SkillTree.tscn")
	)
	m["vbox"].add_child(_sector_skill_btn)

func _refresh_sector_view() -> void:
	_platter_selector.refresh_sectors()
	var has_played := int(SaveManager.data.get("total_runs", 0)) > 0 or SaveManager.get_remnants() > 0
	_sector_skill_btn.visible = has_played
	_update_selected_sector_info()

func _update_selected_sector_info() -> void:
	var sid: String = _platter_selector.selected_id
	var s := SectorData.get_sector(sid)
	var unlocked := SaveManager.is_sector_unlocked(sid)
	var cleared := SaveManager.is_sector_cleared(sid)
	var best := SaveManager.get_best_wave(sid)

	var badge := ""
	if cleared:
		badge = " [" + LocalizationManager.tr_key("sector_cleared") + "]"
	elif not unlocked:
		badge = " [" + LocalizationManager.tr_key("sector_locked") + "]"

	_sector_info_name.text = LocalizationManager.tr_key(s["name_key"]) + badge
	_sector_info_name.add_theme_color_override("font_color", s["accent_color"] if unlocked else Color(0.55, 0.60, 0.70, 1.0))
	_sector_info_desc.text = LocalizationManager.tr_key(s["desc_key"])
	_sector_info_meta.text = LocalizationManager.tr_key("sector_target", [s["target_waves"]]) + "\n" + LocalizationManager.tr_key("sector_best", [best])

	_sector_launch_btn.text = LocalizationManager.tr_key("sector_start")
	_sector_launch_btn.disabled = not unlocked
	UIThemeScript.style_button(_sector_launch_btn, s["accent_color"], unlocked)

func _launch_sector(sid: String) -> void:
	if not SaveManager.is_sector_unlocked(sid):
		return
	AudioManager.play_sfx("ui_click")
	SectorData.active_sector_id = sid
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _build_settings_modal() -> void:
	var m := _create_modal_shell(480, 380)
	_settings_modal = m["panel"]
	_settings_modal.set_meta("title_lbl", m["title"])

	var vols: Dictionary = SaveManager.data.get("volumes", {})
	for bus in ["Master", "Music", "SFX"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		m["vbox"].add_child(row)

		var lbl := Label.new()
		lbl.custom_minimum_size = Vector2(170, 0)
		row.add_child(lbl)
		_vol_labels[bus] = lbl

		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(vols.get(bus.to_lower(), 0.8))
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(v: float): AudioManager.set_bus_volume(bus, v))
		row.add_child(slider)

	_mute_check = CheckBox.new()
	_mute_check.button_pressed = bool(vols.get("muted", false))
	_mute_check.toggled.connect(func(pressed: bool): AudioManager.set_muted(pressed))
	m["vbox"].add_child(_mute_check)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m["vbox"].add_child(sp)

	_reset_btn = Button.new()
	_reset_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_reset_btn, Color(0.95, 0.35, 0.42, 1.0))
	_reset_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		if not _reset_confirm_armed:
			_reset_confirm_armed = true
			_reset_btn.text = LocalizationManager.tr_key("reset_confirm")
		else:
			_reset_confirm_armed = false
			SaveManager.reset_progress()
			_refresh_texts()
	)
	m["vbox"].add_child(_reset_btn)

func _open_modal(modal: PanelContainer) -> void:
	_sector_modal.visible = false
	_settings_modal.visible = false
	_reset_confirm_armed = false
	modal.visible = true

func _on_locale_changed(_new_locale: String) -> void:
	_refresh_texts()
	if _sector_modal.visible:
		_refresh_sector_view()

func _refresh_texts() -> void:
	_title_lbl.text = LocalizationManager.tr_key("game_title")
	_subtitle_lbl.text = LocalizationManager.tr_key("game_subtitle")
	_lang_lbl.text = LocalizationManager.tr_key("lang_label")

	var loc := LocalizationManager.get_locale()
	UIThemeScript.style_button(_btn_tr, UIThemeScript.ACCENT_CYAN, loc == "tr")
	UIThemeScript.style_button(_btn_en, UIThemeScript.ACCENT_CYAN, loc == "en")

	_btn_play.text = LocalizationManager.tr_key("play")
	_btn_settings.text = LocalizationManager.tr_key("settings")
	_btn_quit.text = LocalizationManager.tr_key("quit")
	_sector_skill_btn.text = LocalizationManager.tr_key("skill_tree") + " (" + LocalizationManager.tr_key("remnants") + ": " + str(SaveManager.get_remnants()) + ")"

	(_sector_modal.get_meta("title_lbl") as Label).text = LocalizationManager.tr_key("sector_select_title")
	(_settings_modal.get_meta("title_lbl") as Label).text = LocalizationManager.tr_key("settings_title")

	_vol_labels["Master"].text = LocalizationManager.tr_key("vol_master")
	_vol_labels["Music"].text = LocalizationManager.tr_key("vol_music")
	_vol_labels["SFX"].text = LocalizationManager.tr_key("vol_sfx")
	_mute_check.text = LocalizationManager.tr_key("mute_all")
	_reset_confirm_armed = false
	_reset_btn.text = LocalizationManager.tr_key("reset_save")
