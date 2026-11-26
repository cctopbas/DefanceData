extends SceneTree

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var save := root.get_node("SaveManager")
	var loc := root.get_node("LocalizationManager")
	var skills := root.get_node("SkillTreeManager")
	var sector := root.get_node("SectorData")
	var backup_data: Dictionary = save.data.duplicate(true)

	save.reset_progress()
	assert(save.is_sector_unlocked("boot"), "Boot sector must start unlocked")
	assert(not save.is_sector_unlocked("bios"), "Bios sector must start locked")
	assert(save.is_tower_unlocked("firewall"), "Firewall must start unlocked")

	sector.active_sector_id = "boot"
	var game_scene: PackedScene = load("res://scenes/Game.tscn")
	var game := game_scene.instantiate()
	root.add_child(game)
	await process_frame

	# 1. Verify HUD buttons don't steal Space focus and left spawns don't overlap left HUD
	assert(game._btn_speed.focus_mode == Control.FOCUS_NONE, "HUD speed button must have FOCUS_NONE")
	assert(game._btn_next_wave.focus_mode == Control.FOCUS_NONE, "HUD wave button must have FOCUS_NONE")
	var first_spawn_screen: Vector2 = game._hdd_map.to_global(game._hdd_map.paths[0][0])
	assert(first_spawn_screen.x >= 255.0, "Left spawn must not overlap left_panel (x <= 250), got: " + str(first_spawn_screen.x))

	# 2. Build tower, select occupied slot, verify Sell button persists across frames & works!
	game._on_slot_selected(0)
	game._build_tower_in_slot("firewall")
	assert(game._used_watts == 60, "Firewall must consume 60W")
	game._on_slot_selected(0)
	assert(game._slot_popup.visible, "Occupied slot popup must open")
	var sell_btn_ref: Button = null
	for c in game._slot_popup_box.get_children():
		if c is Button:
			sell_btn_ref = c
	assert(sell_btn_ref != null, "Sell button must exist")
	for i in range(10):
		await process_frame
	assert(is_instance_valid(sell_btn_ref) and not sell_btn_ref.is_queued_for_deletion(), "Sell button must NOT be destroyed every frame!")
	sell_btn_ref.pressed.emit()
	assert(game._used_watts == 0, "Selling tower must free wattage")

	# 3. Rebuild tower, start wave 1, test mid-run SkillTree overlay preserves run!
	game._on_slot_selected(0)
	game._build_tower_in_slot("firewall")
	game._start_next_wave()
	for i in range(30):
		await physics_frame
	assert(game._virus_layer.get_child_count() > 0 or game._run_kills > 0, "Viruses must spawn")

	save.add_remnants(50)
	var saved_wave: int = game._current_wave
	var saved_bytes: int = game._sector_bytes
	game._open_skill_tree_overlay(false)
	assert(paused, "Game must pause when SkillTree overlay is open")
	assert(game._skill_overlay != null, "SkillTree overlay must be active")
	assert(skills.upgrade_node("cpu_base"), "Must upgrade cpu_base in overlay")
	game._skill_overlay.closed.emit()
	await process_frame
	assert(not paused, "Game must unpause when overlay closes")
	assert(game._current_wave == saved_wave, "Wave must be preserved after SkillTree")
	assert(game._sector_bytes == saved_bytes, "Bytes must be preserved after SkillTree")
	assert(game._hdd_map.slot_towers.has(0), "Placed tower must be preserved after SkillTree")

	# 4. Verify Boss burst damage triggers both minion stages
	var VirusScript: GDScript = load("res://scripts/game/virus.gd")
	var boss: Node2D = VirusScript.new()
	boss.setup("kernel_panic", game._hdd_map.paths[0], 1.0, game._tower_layer)
	var minions_spawned := [0]
	boss.spawn_minion.connect(func(_t, _p, _s, _pos): minions_spawned[0] += 1)
	boss.take_damage(boss.max_hp * 0.80, 10.0)
	assert(minions_spawned[0] == 4, "Burst hit must spawn all 4 boss minions, got: " + str(minions_spawned[0]))
	boss.queue_free()

	# 5. Verify Endless mode doesn't double-count total_runs & restores speed
	game._speed_mult = 2.0
	game._end_run(true)
	var runs_after_win: int = int(save.data["total_runs"])
	game._summary_endless_btn.pressed.emit()
	assert(Engine.time_scale == 2.0, "Endless mode must restore 2x speed")
	game._end_run(false)
	assert(int(save.data["total_runs"]) == runs_after_win, "Endless crash must not double-count total_runs")

	# 6. Verify Live Localization
	loc.set_locale("en")
	assert(loc.tr_key("play") == "SELECT SECTOR & PLAY")
	loc.set_locale("tr")
	assert(loc.tr_key("play") == "SEKTÖR SEÇ & OYNA")

	Engine.time_scale = 1.0
	paused = false
	save.data = backup_data
	save.save_game()
	game.queue_free()
	print("ALL 6 ADVERSARIAL PLAYER FLOW TESTS PASSED!")
	quit(0)
