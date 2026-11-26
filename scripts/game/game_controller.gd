extends Node2D

const UIThemeScript = preload("res://scripts/ui/ui_theme.gd")
const HDDMapScript = preload("res://scripts/game/hdd_map.gd")
const TowerScript = preload("res://scripts/game/tower.gd")
const VirusScript = preload("res://scripts/game/virus.gd")

var _hdd_map: Node2D
var _bg_pcb: TextureRect
var _core_seg_bar: Control
var _eq_bars: Control
var _tower_layer: Node2D
var _virus_layer: Node2D
var _projectile_layer: Node2D

var _sector_def: Dictionary = {}
var _stats: Dictionary = {}

var _sector_bytes: int = 120
var _run_remnants: int = 0
var _run_kills: int = 0
var _current_wave: int = 0
var _target_waves: int = 8
var _max_watts: int = 300
var _used_watts: int = 0
var _endless_mode: bool = false
var _run_ended: bool = false
var _speed_mult: float = 1.0
var _stats_recorded_for_run: bool = false
var _kills_recorded_offset: int = 0
var _skill_overlay: Control = null

var _spawn_queue: Array[Dictionary] = []
var _spawn_timer: float = 0.0
var _wave_active: bool = false

# UI References
var _ui_layer: CanvasLayer
var _lbl_sector: Label
var _lbl_wave: Label
var _lbl_core: Label
var _lbl_psu: Label
var _lbl_brownout: Label
var _lbl_bytes: Label
var _lbl_remnants: Label
var _btn_speed: Button
var _btn_skills: Button
var _btn_next_wave: Button
var _btn_pause: Button

var _slot_popup: PanelContainer
var _slot_popup_box: VBoxContainer
var _slot_info_lbl: Label = null
var _selected_slot: int = -1

var _pause_overlay: Control
var _pause_title: Label
var _pause_resume_btn: Button
var _pause_skills_btn: Button
var _pause_restart_btn: Button
var _pause_menu_btn: Button
var _pause_tr_btn: Button
var _pause_en_btn: Button
var _pause_vol_labels: Dictionary = {}
var _pause_mute_chk: CheckBox

var _summary_overlay: Control
var _summary_title: Label
var _summary_waves: Label
var _summary_kills: Label
var _summary_remnants: Label
var _summary_endless_btn: Button
var _summary_next_btn: Button
var _summary_skills_btn: Button
var _summary_retry_btn: Button
var _summary_menu_btn: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_sector_def = SectorData.get_sector(SectorData.active_sector_id)
	_stats = SkillTreeManager.get_aggregated_stats()

	_target_waves = int(_sector_def.get("target_waves", 8))
	_max_watts = maxi(100, int((300.0 + float(_stats["max_watt_bonus"])) * float(_stats["max_watt_mult"])))
	_sector_bytes = maxi(60, 120 + int(_stats["start_bytes_bonus"]))
	var core_max_hp := 100.0 * float(_stats["core_hp_mult"])

	# 2D Bloom / Glow Environment
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.20
	env.glow_hdr_threshold = 0.95
	world_env.environment = env
	add_child(world_env)

	# Real 2D PCB Motherboard Background
	_bg_pcb = TextureRect.new()
	_bg_pcb.position = Vector2.ZERO
	_bg_pcb.size = get_viewport_rect().size
	_bg_pcb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_pcb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_pcb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/art/pcb_bg.jpg"):
		_bg_pcb.texture = load("res://assets/art/pcb_bg.jpg")
		_bg_pcb.modulate = Color(0.85, 0.92, 1.0, 0.88)
	add_child(_bg_pcb)

	_hdd_map = HDDMapScript.new()
	_hdd_map.position = Vector2(755, 360)
	_hdd_map.scale = Vector2(0.88, 0.88)
	_hdd_map.setup(_sector_def, core_max_hp)
	_hdd_map.slot_selected.connect(_on_slot_selected)
	add_child(_hdd_map)

	_tower_layer = Node2D.new()
	_hdd_map.add_child(_tower_layer)

	_virus_layer = Node2D.new()
	_hdd_map.add_child(_virus_layer)

	_projectile_layer = Node2D.new()
	_hdd_map.add_child(_projectile_layer)

	_build_hud()
	_build_pause_overlay()
	_build_summary_overlay()

	LocalizationManager.locale_changed.connect(_on_locale_changed)
	_refresh_hud()
	_refresh_slot_popup()
	_refresh_pause_texts()

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		if not _run_ended:
			_toggle_pause()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		if not _run_ended and not _wave_active and not get_tree().paused:
			AudioManager.play_sfx("ui_click")
			_start_next_wave()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _run_ended:
		return

	if _wave_active:
		if not _spawn_queue.is_empty():
			_spawn_timer -= delta
			if _spawn_timer <= 0.0:
				var next_item: Dictionary = _spawn_queue.pop_front()
				_spawn_virus(next_item["type"], int(next_item["path_idx"]))
				if not _spawn_queue.is_empty():
					_spawn_timer = float(_spawn_queue[0]["delay"])
		elif _virus_layer.get_child_count() == 0:
			_on_wave_cleared()

	# Refresh selected tower heat text in-place (never rebuild Sell button every frame!)
	if _eq_bars != null:
		_eq_bars.queue_redraw()
	if _selected_slot != -1 and _slot_popup.visible and _slot_info_lbl != null and is_instance_valid(_slot_info_lbl) and _hdd_map.slot_towers.has(_selected_slot):
		var t: Node2D = _hdd_map.slot_towers[_selected_slot]
		if is_instance_valid(t):
			_slot_info_lbl.text = _format_tower_info(t)

func _start_next_wave() -> void:
	if _wave_active or _run_ended:
		return
	_current_wave += 1
	_wave_active = true
	_spawn_queue = SectorData.get_wave_spawns(_sector_def["id"], _current_wave)
	if not _spawn_queue.is_empty():
		_spawn_timer = 0.2
	_refresh_hud()

func _on_wave_cleared() -> void:
	_wave_active = false
	SaveManager.record_best_wave(_sector_def["id"], _current_wave)
	SaveManager.save_game()
	if not _endless_mode and _current_wave >= _target_waves:
		_end_run(true)
		return
	_refresh_hud()

func _spawn_virus(v_type: String, path_idx: int, seg_idx: int = 0, custom_pos: Vector2 = Vector2.INF) -> void:
	var paths: Array = _sector_def["paths"]
	var p: Array = paths[path_idx % paths.size()]
	var hp_scale := float(_sector_def.get("hp_scale", 1.0)) * (1.0 + float(_current_wave - 1) * 0.22)
	var v := VirusScript.new()
	v.setup(v_type, p, hp_scale, _tower_layer, seg_idx, custom_pos)
	v.died.connect(_on_virus_died)
	v.reached_core.connect(_on_virus_reached_core)
	v.spawn_minion.connect(func(m_type: String, m_path: Array, m_seg: int, m_pos: Vector2):
		var m := VirusScript.new()
		m.setup(m_type, m_path, hp_scale, _tower_layer, m_seg, m_pos)
		m.died.connect(_on_virus_died)
		m.reached_core.connect(_on_virus_reached_core)
		_virus_layer.add_child(m)
	)
	_virus_layer.add_child(v)

func _on_virus_died(v: Node2D, killed_by_player: bool) -> void:
	if killed_by_player:
		_run_kills += 1
		var bytes_gain := roundi(float(v.byte_reward) * float(_stats["kill_bytes_mult"]))
		_sector_bytes += maxi(1, bytes_gain)
		var rem_gain := roundi(float(v.remnant_reward) * float(_sector_def["remnant_mult"]) * float(_stats["remnant_mult"]))
		rem_gain = maxi(1, rem_gain)
		_run_remnants += rem_gain
		SaveManager.add_remnants(rem_gain, false)
		AudioManager.play_sfx("kill")
		_refresh_hud()
		if _slot_popup.visible and _selected_slot != -1 and not _hdd_map.slot_towers.has(_selected_slot):
			_refresh_slot_popup()

func _on_virus_reached_core(v: Node2D) -> void:
	if _run_ended:
		return
	_hdd_map.core_hp = maxf(0.0, _hdd_map.core_hp - v.core_damage)
	AudioManager.play_sfx("core_hit")
	_refresh_hud()
	if _hdd_map.core_hp <= 0.0:
		_end_run(false)

func _on_slot_selected(slot_idx: int) -> void:
	if slot_idx != -1:
		AudioManager.play_sfx("ui_click")
	_selected_slot = slot_idx
	_refresh_slot_popup()

func _get_tower_build_cost(t_type: String) -> int:
	var base := float(TowerScript.TOWER_DEFS[t_type]["cost"])
	return maxi(10, roundi(base * float(_stats["build_cost_mult"])))

func _build_tower_in_slot(t_type: String) -> void:
	if _selected_slot == -1 or _hdd_map.slot_towers.has(_selected_slot):
		return
	var cost := _get_tower_build_cost(t_type)
	if _sector_bytes < cost:
		return
	_sector_bytes -= cost

	var t := TowerScript.new()
	t.position = _hdd_map.slots[_selected_slot]
	t.setup(t_type, _selected_slot, cost, _stats, _projectile_layer, _virus_layer)
	_tower_layer.add_child(t)
	_hdd_map.slot_towers[_selected_slot] = t
	AudioManager.play_sfx("ui_click")
	_recalculate_power_and_cooling()
	_selected_slot = -1
	_hdd_map.selected_slot = -1
	_refresh_hud()
	_refresh_slot_popup()

func _sell_selected_tower() -> void:
	if _selected_slot == -1 or not _hdd_map.slot_towers.has(_selected_slot):
		return
	var t: Node2D = _hdd_map.slot_towers[_selected_slot]
	var refund := roundi(float(t.build_cost_paid) * 0.70)
	_sector_bytes += refund
	_hdd_map.slot_towers.erase(_selected_slot)
	if is_instance_valid(t):
		t.queue_free()
	AudioManager.play_sfx("ui_click")
	_recalculate_power_and_cooling()
	_selected_slot = -1
	_hdd_map.selected_slot = -1
	_refresh_hud()
	_refresh_slot_popup()

func _recalculate_power_and_cooling() -> void:
	_used_watts = 0
	var towers: Array[Node2D] = []
	for slot_k in _hdd_map.slot_towers.keys():
		var t: Node2D = _hdd_map.slot_towers[slot_k]
		if not is_instance_valid(t) or t.is_queued_for_deletion():
			continue
		towers.append(t)
		_used_watts += t.watt_cost

	var is_brownout := _used_watts > _max_watts
	_hdd_map.brownout = is_brownout
	var penalty := maxf(0.05, 0.35 - float(_stats["brownout_mitigation"]))
	var brownout_mult := (1.0 - penalty) if is_brownout else 1.0

	for t in towers:
		t.brownout_mult = brownout_mult
		t.external_cooling_bonus = 0.0

func _end_run(victory: bool) -> void:
	_run_ended = true
	Engine.time_scale = 1.0
	get_tree().paused = true
	if not _stats_recorded_for_run:
		SaveManager.data["total_runs"] = int(SaveManager.data.get("total_runs", 0)) + 1
		_stats_recorded_for_run = true
	var new_kills := _run_kills - _kills_recorded_offset
	if new_kills > 0:
		SaveManager.data["total_kills"] = int(SaveManager.data.get("total_kills", 0)) + new_kills
		_kills_recorded_offset = _run_kills
	SaveManager.record_best_wave(_sector_def["id"], _current_wave)
	SaveManager.save_game()

	if victory:
		SaveManager.mark_sector_cleared(_sector_def["id"])
		var nxt: String = str(_sector_def.get("next_sector", ""))
		if nxt != "":
			SaveManager.unlock_sector(nxt)
		match _sector_def["id"]:
			"boot":
				SaveManager.unlock_tower("laser")
			"bios":
				SaveManager.unlock_tower("mortar")
			"swap":
				SaveManager.unlock_tower("emp")

	_summary_title.text = LocalizationManager.tr_key("run_victory" if victory else "run_crash")
	_summary_title.add_theme_color_override("font_color", Color(0.28, 0.92, 0.56) if victory else Color(0.96, 0.28, 0.36))
	_summary_waves.text = LocalizationManager.tr_key("run_waves_survived", [_current_wave])
	_summary_kills.text = LocalizationManager.tr_key("run_kills", [_run_kills])
	_summary_remnants.text = LocalizationManager.tr_key("run_remnants_earned", [_run_remnants])
	_summary_endless_btn.visible = victory
	_summary_next_btn.visible = victory and str(_sector_def.get("next_sector", "")) != ""
	_summary_overlay.visible = true

func _toggle_pause() -> void:
	var p := not get_tree().paused
	get_tree().paused = p
	_pause_overlay.visible = p

func _build_hud() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)

	# Left-side vertical info panel (where user indicated)
	var left_panel := PanelContainer.new()
	left_panel.anchor_left = 0.0
	left_panel.anchor_top = 0.0
	left_panel.offset_left = 18
	left_panel.offset_top = 18
	left_panel.offset_right = 250
	UIThemeScript.style_panel(left_panel, Color(0.18, 0.82, 0.96, 0.35), Color(0.04, 0.07, 0.12, 0.86), 14)
	_ui_layer.add_child(left_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	left_panel.add_child(vbox)

	_lbl_sector = _make_hud_lbl(Color(0.18, 0.88, 0.96))
	_lbl_wave = _make_hud_lbl(Color.WHITE)
	_lbl_core = _make_hud_lbl(Color(0.28, 0.92, 0.56))
	_lbl_psu = _make_hud_lbl(Color(0.95, 0.78, 0.25))
	_lbl_brownout = _make_hud_lbl(Color(0.98, 0.30, 0.30))
	_lbl_bytes = _make_hud_lbl(Color(0.45, 0.85, 1.0))
	_lbl_remnants = _make_hud_lbl(Color(0.98, 0.76, 0.25))

	for l in [_lbl_sector, _lbl_wave, _lbl_core, _lbl_psu, _lbl_brownout, _lbl_bytes, _lbl_remnants]:
		vbox.add_child(l)

	# Top-right action buttons
	var top_actions := HBoxContainer.new()
	top_actions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_actions.offset_left = -620
	top_actions.offset_right = -18
	top_actions.offset_top = 18
	top_actions.offset_bottom = 62
	top_actions.alignment = BoxContainer.ALIGNMENT_END
	top_actions.add_theme_constant_override("separation", 10)
	_ui_layer.add_child(top_actions)

	_btn_skills = Button.new()
	_btn_skills.focus_mode = Control.FOCUS_NONE
	UIThemeScript.style_button(_btn_skills, UIThemeScript.ACCENT_AMBER)
	UIThemeScript.apply_icon(_btn_skills, "res://1x1/delapouite/cpu.png")
	_btn_skills.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_open_skill_tree_overlay(false)
	)
	top_actions.add_child(_btn_skills)

	_btn_next_wave = Button.new()
	_btn_next_wave.focus_mode = Control.FOCUS_NONE
	UIThemeScript.style_button(_btn_next_wave, Color(0.28, 0.92, 0.56, 1.0), true)
	_btn_next_wave.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_start_next_wave()
	)
	top_actions.add_child(_btn_next_wave)

	_btn_speed = Button.new()
	_btn_speed.focus_mode = Control.FOCUS_NONE
	UIThemeScript.style_button(_btn_speed)
	UIThemeScript.apply_icon(_btn_speed, "res://1x1/delapouite/fast-forward-button.png")
	_btn_speed.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_speed_mult = 2.0 if _speed_mult < 1.5 else 1.0
		Engine.time_scale = _speed_mult
		_refresh_hud()
	)
	top_actions.add_child(_btn_speed)

	_btn_pause = Button.new()
	_btn_pause.focus_mode = Control.FOCUS_NONE
	UIThemeScript.style_button(_btn_pause, Color(0.98, 0.75, 0.14, 1.0))
	UIThemeScript.apply_icon(_btn_pause, "res://1x1/guard13007/pause-button.png")
	_btn_pause.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		_toggle_pause()
	)
	top_actions.add_child(_btn_pause)

	# Floating Slot Context Menu (opens next to clicked slot)
	_slot_popup = PanelContainer.new()
	_slot_popup.visible = false
	_slot_popup.custom_minimum_size = Vector2(220, 0)
	UIThemeScript.style_panel(_slot_popup, Color(0.18, 0.88, 0.96, 0.65), Color(0.05, 0.08, 0.14, 0.96), 10)
	_ui_layer.add_child(_slot_popup)

	_slot_popup_box = VBoxContainer.new()
	_slot_popup_box.add_theme_constant_override("separation", 6)
	_slot_popup.add_child(_slot_popup_box)

	# Bottom-Left Segmented Core Integrity Bar
	_core_seg_bar = Control.new()
	_core_seg_bar.anchor_left = 0.0
	_core_seg_bar.anchor_top = 1.0
	_core_seg_bar.anchor_bottom = 1.0
	_core_seg_bar.offset_left = 18
	_core_seg_bar.offset_top = -54
	_core_seg_bar.offset_right = 270
	_core_seg_bar.offset_bottom = -18
	_core_seg_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_core_seg_bar.draw.connect(_draw_core_seg_bar)
	_ui_layer.add_child(_core_seg_bar)

	# Bottom-Right Equalizer Accent Bars
	_eq_bars = Control.new()
	_eq_bars.anchor_left = 1.0
	_eq_bars.anchor_top = 1.0
	_eq_bars.anchor_right = 1.0
	_eq_bars.anchor_bottom = 1.0
	_eq_bars.offset_left = -130
	_eq_bars.offset_top = -46
	_eq_bars.offset_right = -18
	_eq_bars.offset_bottom = -16
	_eq_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eq_bars.draw.connect(_draw_eq_bars)
	_ui_layer.add_child(_eq_bars)

func _make_hud_lbl(col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", col)
	return l

func _refresh_hud() -> void:
	_lbl_sector.text = LocalizationManager.tr_key(_sector_def["name_key"])
	if _endless_mode:
		_lbl_wave.text = LocalizationManager.tr_key("hud_wave", [str(_current_wave) + " (" + LocalizationManager.tr_key("hud_endless") + ")"])
	else:
		_lbl_wave.text = LocalizationManager.tr_key("hud_wave", [str(_current_wave) + "/" + str(_target_waves)])

	_lbl_core.text = LocalizationManager.tr_key("hud_core") + ": " + str(ceili(_hdd_map.core_hp)) + "/" + str(roundi(_hdd_map.core_max_hp))
	_lbl_psu.text = LocalizationManager.tr_key("hud_psu") + ": " + str(_used_watts) + "W/" + str(_max_watts) + "W"
	_lbl_brownout.visible = _hdd_map.brownout
	_lbl_brownout.text = LocalizationManager.tr_key("hud_brownout")
	_lbl_bytes.text = LocalizationManager.tr_key("bytes") + ": " + str(_sector_bytes)
	_lbl_remnants.text = LocalizationManager.tr_key("remnants") + ": +" + str(_run_remnants)

	_btn_next_wave.text = LocalizationManager.tr_key("hud_next_wave")
	_btn_next_wave.disabled = _wave_active
	_btn_skills.text = LocalizationManager.tr_key("open_skill_tree")
	_btn_skills.disabled = _wave_active
	_btn_speed.text = LocalizationManager.tr_key("hud_speed", [int(_speed_mult)])
	_btn_pause.text = LocalizationManager.tr_key("hud_pause")
	if _core_seg_bar != null:
		_core_seg_bar.queue_redraw()

func _draw_core_seg_bar() -> void:
	if _hdd_map == null:
		return
	var ratio := clampf(_hdd_map.core_hp / maxf(1.0, _hdd_map.core_max_hp), 0.0, 1.0)
	var total_segs := 16
	var filled := ceili(ratio * float(total_segs))
	var col := UIThemeScript.ACCENT_CYAN if ratio > 0.5 else (UIThemeScript.ACCENT_AMBER if ratio > 0.25 else UIThemeScript.ACCENT_CORAL)
	var font := ThemeDB.fallback_font
	_core_seg_bar.draw_string(font, Vector2(0, 12), str(ceili(_hdd_map.core_hp)) + " / " + str(roundi(_hdd_map.core_max_hp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
	for i in range(total_segs):
		var rx := float(i) * 14.5
		var seg_col := col if i < filled else Color(0.14, 0.22, 0.34, 0.55)
		_core_seg_bar.draw_rect(Rect2(rx, 18, 11, 10), seg_col)

func _draw_eq_bars() -> void:
	var t := float(Time.get_ticks_msec()) * 0.004
	for i in range(14):
		var h := 4.0 + 18.0 * (0.5 + 0.5 * sin(t + float(i) * 0.65))
		var bx := float(i) * 8.0
		_eq_bars.draw_rect(Rect2(bx, 26.0 - h, 4.0, h), Color(0.18, 0.65, 0.95, 0.65))

func _format_tower_info(t: Node2D) -> String:
	var status := ""
	if t.is_overheated:
		status = "\n[" + LocalizationManager.tr_key("tower_overheated") + "]"
	elif t.is_throttled:
		status = "\n[" + LocalizationManager.tr_key("tower_throttled") + "]"
	return str(t.watt_cost) + "W  |  " + LocalizationManager.tr_key("tower_heat", [roundi(t.heat)]) + status

func _refresh_slot_popup() -> void:
	_slot_info_lbl = null
	for c in _slot_popup_box.get_children():
		_slot_popup_box.remove_child(c)
		c.queue_free()

	if _selected_slot == -1:
		_slot_popup.visible = false
		return

	if _hdd_map.slot_towers.has(_selected_slot):
		var t: Node2D = _hdd_map.slot_towers[_selected_slot]
		if not is_instance_valid(t):
			_slot_popup.visible = false
			return
		var d: Dictionary = TowerScript.TOWER_DEFS[t.tower_type]
		var title := Label.new()
		title.text = LocalizationManager.tr_key(d["name_key"])
		title.add_theme_font_size_override("font_size", 15)
		title.add_theme_color_override("font_color", d["color"])
		_slot_popup_box.add_child(title)

		_slot_info_lbl = Label.new()
		_slot_info_lbl.text = _format_tower_info(t)
		_slot_info_lbl.add_theme_font_size_override("font_size", 13)
		_slot_info_lbl.add_theme_color_override("font_color", Color(0.80, 0.88, 0.96))
		_slot_info_lbl.set_meta("hs_lvl", t.heatsink_level)
		_slot_popup_box.add_child(_slot_info_lbl)

		var hs_cost := 35
		var hs_btn := Button.new()
		hs_btn.focus_mode = Control.FOCUS_NONE
		hs_btn.custom_minimum_size = Vector2(210, 36)
		UIThemeScript.style_button(hs_btn, UIThemeScript.ACCENT_CYAN)
		UIThemeScript.apply_icon(hs_btn, "res://1x1/lorc/snowflake-1.png")
		if t.heatsink_level >= 2:
			hs_btn.text = LocalizationManager.tr_key("tower_heatsink_lvl", [t.heatsink_level])
			hs_btn.disabled = true
		else:
			hs_btn.text = LocalizationManager.tr_key("tower_add_heatsink", [hs_cost])
			hs_btn.disabled = (_sector_bytes < hs_cost)
			hs_btn.pressed.connect(func():
				if _sector_bytes >= hs_cost and is_instance_valid(t) and t.heatsink_level < 2:
					_sector_bytes -= hs_cost
					t.attach_heatsink(hs_cost)
					AudioManager.play_sfx("skill_unlock")
					_recalculate_power_and_cooling()
					_refresh_hud()
					_refresh_slot_popup()
			)
		_slot_popup_box.add_child(hs_btn)

		var refund := roundi(float(t.build_cost_paid) * 0.70)
		var sell_btn := Button.new()
		sell_btn.focus_mode = Control.FOCUS_NONE
		sell_btn.text = LocalizationManager.tr_key("tower_sell", [refund])
		sell_btn.custom_minimum_size = Vector2(210, 36)
		UIThemeScript.style_button(sell_btn, Color(0.98, 0.76, 0.25, 1.0))
		sell_btn.pressed.connect(_sell_selected_tower)
		_slot_popup_box.add_child(sell_btn)
	else:
		var unlock_req := {"firewall": 0, "laser": 1, "mortar": 2, "emp": 3}
		for t_type in ["firewall", "laser", "mortar", "emp"]:
			var d: Dictionary = TowerScript.TOWER_DEFS[t_type]
			var unlocked := SaveManager.is_tower_unlocked(t_type)
			var btn := Button.new()
			btn.focus_mode = Control.FOCUS_NONE
			btn.custom_minimum_size = Vector2(220, 44)
			UIThemeScript.style_button(btn, d["color"] if unlocked else Color(0.35, 0.40, 0.50, 1.0))
			UIThemeScript.apply_icon(btn, d["icon"])
			if not unlocked:
				btn.text = LocalizationManager.tr_key(d["name_key"]) + "\n" + LocalizationManager.tr_key("tower_locked_hint", [unlock_req[t_type]])
				btn.disabled = true
			else:
				var cost := _get_tower_build_cost(t_type)
				var w := roundi(float(d["watt"]) * float(_stats.get("watt_cost_mult", 1.0)))
				btn.text = LocalizationManager.tr_key(d["name_key"]) + " (" + str(cost) + " B | " + str(w) + "W)"
				btn.tooltip_text = LocalizationManager.tr_key(d["desc_key"])
				btn.disabled = (_sector_bytes < cost)
				btn.pressed.connect(func(): _build_tower_in_slot(t_type))
			_slot_popup_box.add_child(btn)

	_slot_popup.visible = true
	_slot_popup.size = _slot_popup.get_combined_minimum_size()
	_slot_popup.reset_size()
	var slot_screen := _hdd_map.to_global(_hdd_map.slots[_selected_slot])
	var vp := get_viewport_rect().size
	var pop_size := _slot_popup.size
	var target_pos := slot_screen + Vector2(24, -pop_size.y * 0.5)
	target_pos.x = clampf(target_pos.x, 16.0, maxf(16.0, vp.x - pop_size.x - 16.0))
	target_pos.y = clampf(target_pos.y, 16.0, maxf(16.0, vp.y - pop_size.y - 16.0))
	_slot_popup.position = target_pos

func _build_pause_overlay() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.color = Color(0.02, 0.03, 0.06, 0.78)
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_ui_layer.add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 420)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.15, 0.98)
	sb.border_color = Color(0.18, 0.82, 0.96, 0.7)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_pause_title = Label.new()
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 24)
	_pause_title.add_theme_color_override("font_color", Color(0.18, 0.88, 0.96))
	vbox.add_child(_pause_title)

	# Language switch inside Pause Menu
	var lang_row := HBoxContainer.new()
	lang_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lang_row.add_theme_constant_override("separation", 8)
	vbox.add_child(lang_row)

	_pause_tr_btn = Button.new()
	_pause_tr_btn.text = "TR"
	_pause_tr_btn.custom_minimum_size = Vector2(60, 32)
	_pause_tr_btn.pressed.connect(func(): LocalizationManager.set_locale("tr"))
	lang_row.add_child(_pause_tr_btn)

	_pause_en_btn = Button.new()
	_pause_en_btn.text = "EN"
	_pause_en_btn.custom_minimum_size = Vector2(60, 32)
	_pause_en_btn.pressed.connect(func(): LocalizationManager.set_locale("en"))
	lang_row.add_child(_pause_en_btn)

	# Audio sliders
	var vols: Dictionary = SaveManager.data.get("volumes", {})
	for bus in ["Master", "Music", "SFX"]:
		var row := HBoxContainer.new()
		vbox.add_child(row)
		var l := Label.new()
		l.custom_minimum_size = Vector2(150, 0)
		row.add_child(l)
		_pause_vol_labels[bus] = l

		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = float(vols.get(bus.to_lower(), 0.8))
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.value_changed.connect(func(v: float): AudioManager.set_bus_volume(bus, v))
		row.add_child(sl)

	_pause_mute_chk = CheckBox.new()
	_pause_mute_chk.button_pressed = bool(vols.get("muted", false))
	_pause_mute_chk.toggled.connect(func(p: bool): AudioManager.set_muted(p))
	vbox.add_child(_pause_mute_chk)

	_pause_resume_btn = Button.new()
	_pause_resume_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_pause_resume_btn, Color(0.28, 0.92, 0.56, 1.0), true)
	_pause_resume_btn.pressed.connect(_toggle_pause)
	vbox.add_child(_pause_resume_btn)

	_pause_skills_btn = Button.new()
	_pause_skills_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_pause_skills_btn, UIThemeScript.ACCENT_AMBER)
	_pause_skills_btn.pressed.connect(func():
		_pause_overlay.visible = false
		_open_skill_tree_overlay(true)
	)
	vbox.add_child(_pause_skills_btn)

	_pause_restart_btn = Button.new()
	_pause_restart_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_pause_restart_btn)
	_pause_restart_btn.pressed.connect(func():
		Engine.time_scale = 1.0
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	vbox.add_child(_pause_restart_btn)

	_pause_menu_btn = Button.new()
	_pause_menu_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_pause_menu_btn, Color(0.95, 0.35, 0.42, 1.0))
	_pause_menu_btn.pressed.connect(func():
		Engine.time_scale = 1.0
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	vbox.add_child(_pause_menu_btn)

func _build_summary_overlay() -> void:
	_summary_overlay = ColorRect.new()
	_summary_overlay.color = Color(0.02, 0.03, 0.06, 0.84)
	_summary_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_summary_overlay.visible = false
	_summary_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_ui_layer.add_child(_summary_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_summary_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 360)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.15, 0.98)
	sb.border_color = Color(0.98, 0.76, 0.25, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_summary_title = Label.new()
	_summary_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_title.add_theme_font_size_override("font_size", 26)
	vbox.add_child(_summary_title)

	_summary_waves = Label.new()
	_summary_waves.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_summary_waves)

	_summary_kills = Label.new()
	_summary_kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_summary_kills)

	_summary_remnants = Label.new()
	_summary_remnants.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_remnants.add_theme_color_override("font_color", Color(0.98, 0.76, 0.25))
	vbox.add_child(_summary_remnants)

	_summary_next_btn = Button.new()
	_summary_next_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_summary_next_btn, UIThemeScript.ACCENT_CYAN, true)
	_summary_next_btn.pressed.connect(func():
		var nxt: String = str(_sector_def.get("next_sector", ""))
		if nxt != "":
			SectorData.active_sector_id = nxt
		Engine.time_scale = 1.0
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	vbox.add_child(_summary_next_btn)

	_summary_endless_btn = Button.new()
	_summary_endless_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_summary_endless_btn, Color(0.28, 0.92, 0.56, 1.0), true)
	_summary_endless_btn.pressed.connect(func():
		_endless_mode = true
		_run_ended = false
		_summary_overlay.visible = false
		Engine.time_scale = _speed_mult
		get_tree().paused = false
		_refresh_hud()
	)
	vbox.add_child(_summary_endless_btn)

	_summary_skills_btn = Button.new()
	_summary_skills_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_summary_skills_btn, Color(0.98, 0.76, 0.25, 1.0), true)
	_summary_skills_btn.pressed.connect(func():
		Engine.time_scale = 1.0
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/SkillTree.tscn")
	)
	vbox.add_child(_summary_skills_btn)

	_summary_retry_btn = Button.new()
	_summary_retry_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_summary_retry_btn)
	_summary_retry_btn.pressed.connect(func():
		Engine.time_scale = 1.0
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	vbox.add_child(_summary_retry_btn)

	_summary_menu_btn = Button.new()
	_summary_menu_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(_summary_menu_btn, Color(0.95, 0.35, 0.42, 1.0))
	_summary_menu_btn.pressed.connect(func():
		Engine.time_scale = 1.0
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	vbox.add_child(_summary_menu_btn)

func _open_skill_tree_overlay(from_pause: bool) -> void:
	if _skill_overlay != null and is_instance_valid(_skill_overlay):
		return
	SaveManager.save_game()
	get_tree().paused = true
	var scene: PackedScene = load("res://scenes/SkillTree.tscn")
	var inst := scene.instantiate()
	inst.embedded_mode = true
	inst.process_mode = Node.PROCESS_MODE_ALWAYS
	inst.closed.connect(func():
		if is_instance_valid(inst):
			inst.queue_free()
		_skill_overlay = null
		_apply_live_skill_updates()
		if from_pause and not _run_ended:
			_pause_overlay.visible = true
		else:
			get_tree().paused = false
	)
	_skill_overlay = inst
	_ui_layer.add_child(inst)

func _apply_live_skill_updates() -> void:
	_stats = SkillTreeManager.get_aggregated_stats()
	_max_watts = maxi(100, int((300.0 + float(_stats["max_watt_bonus"])) * float(_stats["max_watt_mult"])))
	var old_max: float = float(_hdd_map.core_max_hp)
	var new_max := 100.0 * float(_stats["core_hp_mult"])
	var ratio := clampf(_hdd_map.core_hp / maxf(1.0, old_max), 0.0, 1.0)
	_hdd_map.core_max_hp = new_max
	_hdd_map.core_hp = maxf(1.0, ratio * new_max)
	for slot_k in _hdd_map.slot_towers.keys():
		var t: Node2D = _hdd_map.slot_towers[slot_k]
		if is_instance_valid(t) and t.has_method("refresh_stats"):
			t.refresh_stats(_stats)
	_recalculate_power_and_cooling()
	_refresh_hud()
	if _slot_popup.visible:
		_refresh_slot_popup()

func _on_locale_changed(_loc: String) -> void:
	_refresh_hud()
	_refresh_slot_popup()
	_refresh_pause_texts()

func _refresh_pause_texts() -> void:
	_pause_title.text = LocalizationManager.tr_key("pause_title")
	_pause_resume_btn.text = LocalizationManager.tr_key("resume")
	_pause_skills_btn.text = LocalizationManager.tr_key("open_skill_tree")
	_pause_restart_btn.text = LocalizationManager.tr_key("restart_run")
	_pause_menu_btn.text = LocalizationManager.tr_key("main_menu")
	_pause_vol_labels["Master"].text = LocalizationManager.tr_key("vol_master")
	_pause_vol_labels["Music"].text = LocalizationManager.tr_key("vol_music")
	_pause_vol_labels["SFX"].text = LocalizationManager.tr_key("vol_sfx")
	_pause_mute_chk.text = LocalizationManager.tr_key("mute_all")
	var loc := LocalizationManager.get_locale()
	_pause_tr_btn.disabled = (loc == "tr")
	_pause_en_btn.disabled = (loc == "en")

	_summary_next_btn.text = LocalizationManager.tr_key("next_sector")
	_summary_endless_btn.text = LocalizationManager.tr_key("continue_endless")
	_summary_skills_btn.text = LocalizationManager.tr_key("open_skill_tree")
	_summary_retry_btn.text = LocalizationManager.tr_key("retry_sector")
	_summary_menu_btn.text = LocalizationManager.tr_key("main_menu")
