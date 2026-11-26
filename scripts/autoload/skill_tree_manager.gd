extends Node

signal tree_updated

const BRANCHES := ["cpu", "psu", "gpu", "ram"]

const NODES: Array[Dictionary] = [
	# CPU (Top-Left Quadrant)
	{
		"id": "cpu_base", "branch": "cpu",
		"pos": Vector2(-115, -80),
		"icon": "res://1x1/delapouite/cpu.png",
		"name_key": "sk_cpu_base_name", "pos_key": "sk_cpu_base_pos", "neg_key": "sk_cpu_base_neg",
		"max_rank": 5, "base_cost": 10, "cost_step": 8, "prereq": "",
		"effects": {"fire_rate_mult": 0.10}
	},
	{
		"id": "cpu_oc", "branch": "cpu",
		"pos": Vector2(-235, -60),
		"icon": "res://1x1/lorc/cpu-shot.png",
		"name_key": "sk_cpu_oc_name", "pos_key": "sk_cpu_oc_pos", "neg_key": "sk_cpu_oc_neg",
		"max_rank": 3, "base_cost": 25, "cost_step": 20, "prereq": "cpu_base",
		"effects": {"split_shot_chance": 0.15, "damage_mult": -0.10}
	},
	{
		"id": "cpu_ht", "branch": "cpu",
		"pos": Vector2(-160, -195),
		"icon": "res://1x1/lorc/circuitry.png",
		"name_key": "sk_cpu_ht_name", "pos_key": "sk_cpu_ht_pos", "neg_key": "sk_cpu_ht_neg",
		"max_rank": 3, "base_cost": 30, "cost_step": 25, "prereq": "cpu_base",
		"effects": {"armor_pierce": 2.0, "heat_gen_mult": 0.10}
	},
	{
		"id": "cpu_turbo", "branch": "cpu",
		"pos": Vector2(-300, -175),
		"icon": "res://1x1/delapouite/fire-extinguisher.png",
		"name_key": "sk_cpu_turbo_name", "pos_key": "sk_cpu_turbo_pos", "neg_key": "sk_cpu_turbo_neg",
		"max_rank": 3, "base_cost": 45, "cost_step": 30, "prereq": "cpu_ht",
		"effects": {"overheat_duration_mult": -0.18, "range_mult": -0.05}
	},

	# PSU (Top-Right Quadrant)
	{
		"id": "psu_rail", "branch": "psu",
		"pos": Vector2(115, -80),
		"icon": "res://1x1/lorc/focused-lightning.png",
		"name_key": "sk_psu_rail_name", "pos_key": "sk_psu_rail_pos", "neg_key": "sk_psu_rail_neg",
		"max_rank": 5, "base_cost": 10, "cost_step": 8, "prereq": "",
		"effects": {"max_watt_bonus": 45.0}
	},
	{
		"id": "psu_ov", "branch": "psu",
		"pos": Vector2(235, -60),
		"icon": "res://1x1/delapouite/lightning-flame.png",
		"name_key": "sk_psu_ov_name", "pos_key": "sk_psu_ov_pos", "neg_key": "sk_psu_ov_neg",
		"max_rank": 3, "base_cost": 25, "cost_step": 20, "prereq": "psu_rail",
		"effects": {"damage_mult": 0.18, "watt_cost_mult": 0.10, "heat_gen_mult": 0.08}
	},
	{
		"id": "psu_eco", "branch": "psu",
		"pos": Vector2(160, -195),
		"icon": "res://1x1/delapouite/car-battery.png",
		"name_key": "sk_psu_eco_name", "pos_key": "sk_psu_eco_pos", "neg_key": "sk_psu_eco_neg",
		"max_rank": 3, "base_cost": 25, "cost_step": 20, "prereq": "psu_rail",
		"effects": {"start_bytes_bonus": 25.0, "core_hp_mult": -0.08}
	},
	{
		"id": "psu_surge", "branch": "psu",
		"pos": Vector2(300, -175),
		"icon": "res://1x1/delapouite/lightning-dome.png",
		"name_key": "sk_psu_surge_name", "pos_key": "sk_psu_surge_pos", "neg_key": "sk_psu_surge_neg",
		"max_rank": 3, "base_cost": 40, "cost_step": 30, "prereq": "psu_ov",
		"effects": {"brownout_mitigation": 0.10, "kill_bytes_mult": -0.08}
	},

	# GPU (Bottom-Left Quadrant)
	{
		"id": "gpu_scan", "branch": "gpu",
		"pos": Vector2(-115, 80),
		"icon": "res://1x1/delapouite/crosshair.png",
		"name_key": "sk_gpu_scan_name", "pos_key": "sk_gpu_scan_pos", "neg_key": "sk_gpu_scan_neg",
		"max_rank": 5, "base_cost": 10, "cost_step": 8, "prereq": "",
		"effects": {"range_mult": 0.10}
	},
	{
		"id": "gpu_rt", "branch": "gpu",
		"pos": Vector2(-235, 60),
		"icon": "res://1x1/lorc/crosshair-arrow.png",
		"name_key": "sk_gpu_rt_name", "pos_key": "sk_gpu_rt_pos", "neg_key": "sk_gpu_rt_neg",
		"max_rank": 3, "base_cost": 28, "cost_step": 22, "prereq": "gpu_scan",
		"effects": {"crit_chance": 0.10, "fire_rate_mult": -0.06}
	},
	{
		"id": "gpu_shader", "branch": "gpu",
		"pos": Vector2(-160, 195),
		"icon": "res://1x1/lorc/laser-blast.png",
		"name_key": "sk_gpu_shader_name", "pos_key": "sk_gpu_shader_pos", "neg_key": "sk_gpu_shader_neg",
		"max_rank": 3, "base_cost": 35, "cost_step": 25, "prereq": "gpu_scan",
		"effects": {"splash_mult": 0.20, "damage_mult": -0.08}
	},
	{
		"id": "gpu_fgen", "branch": "gpu",
		"pos": Vector2(-300, 175),
		"icon": "res://1x1/lorc/laser-precision.png",
		"name_key": "sk_gpu_fgen_name", "pos_key": "sk_gpu_fgen_pos", "neg_key": "sk_gpu_fgen_neg",
		"max_rank": 3, "base_cost": 45, "cost_step": 30, "prereq": "gpu_rt",
		"effects": {"crit_mult": 0.35, "range_mult": -0.05}
	},

	# RAM (Bottom-Right Quadrant)
	{
		"id": "ram_buf", "branch": "ram",
		"pos": Vector2(115, 80),
		"icon": "res://1x1/lorc/microchip.png",
		"name_key": "sk_ram_buf_name", "pos_key": "sk_ram_buf_pos", "neg_key": "sk_ram_buf_neg",
		"max_rank": 5, "base_cost": 10, "cost_step": 8, "prereq": "",
		"effects": {"core_hp_mult": 0.15}
	},
	{
		"id": "ram_gc", "branch": "ram",
		"pos": Vector2(235, 60),
		"icon": "res://1x1/lorc/crystal-ball.png",
		"name_key": "sk_ram_gc_name", "pos_key": "sk_ram_gc_pos", "neg_key": "sk_ram_gc_neg",
		"max_rank": 3, "base_cost": 30, "cost_step": 25, "prereq": "ram_buf",
		"effects": {"remnant_mult": 0.18, "core_hp_mult": -0.10}
	},
	{
		"id": "ram_dual", "branch": "ram",
		"pos": Vector2(160, 195),
		"icon": "res://1x1/delapouite/computer-fan.png",
		"name_key": "sk_ram_dual_name", "pos_key": "sk_ram_dual_pos", "neg_key": "sk_ram_dual_neg",
		"max_rank": 3, "base_cost": 28, "cost_step": 22, "prereq": "ram_buf",
		"effects": {"cooling_mult": 0.18, "build_cost_mult": 0.08}
	},
	{
		"id": "ram_swap", "branch": "ram",
		"pos": Vector2(300, 175),
		"icon": "res://1x1/delapouite/heart-battery.png",
		"name_key": "sk_ram_swap_name", "pos_key": "sk_ram_swap_pos", "neg_key": "sk_ram_swap_neg",
		"max_rank": 3, "base_cost": 40, "cost_step": 30, "prereq": "ram_gc",
		"effects": {"kill_bytes_mult": 0.25, "max_watt_mult": -0.08}
	}
]

func get_nodes_by_branch(branch: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for n in NODES:
		if n["branch"] == branch:
			result.append(n)
	return result

func get_node_def(id: String) -> Dictionary:
	for n in NODES:
		if n["id"] == id:
			return n
	return {}

func get_node_rank(id: String) -> int:
	var ranks: Dictionary = SaveManager.data.get("node_ranks", {})
	return int(ranks.get(id, 0))

func get_upgrade_cost(id: String) -> int:
	var node_def := get_node_def(id)
	if node_def.is_empty():
		return 0
	var rank := get_node_rank(id)
	if rank >= int(node_def["max_rank"]):
		return 0
	return int(node_def["base_cost"]) + rank * int(node_def["cost_step"])

func is_prereq_met(id: String) -> bool:
	var node_def := get_node_def(id)
	if node_def.is_empty():
		return false
	var prereq: String = str(node_def.get("prereq", ""))
	if prereq == "":
		return true
	return get_node_rank(prereq) > 0

func can_upgrade(id: String) -> bool:
	var node_def := get_node_def(id)
	if node_def.is_empty():
		return false
	var rank := get_node_rank(id)
	if rank >= int(node_def["max_rank"]):
		return false
	if not is_prereq_met(id):
		return false
	return SaveManager.get_remnants() >= get_upgrade_cost(id)

func upgrade_node(id: String) -> bool:
	if not can_upgrade(id):
		return false
	var cost := get_upgrade_cost(id)
	if not SaveManager.spend_remnants(cost):
		return false
	var ranks: Dictionary = SaveManager.data.get("node_ranks", {})
	ranks[id] = get_node_rank(id) + 1
	SaveManager.data["node_ranks"] = ranks
	SaveManager.save_game()
	tree_updated.emit()
	return true

func respec_all() -> int:
	var ranks: Dictionary = SaveManager.data.get("node_ranks", {})
	var refund := 0
	for n in NODES:
		var id: String = n["id"]
		var r := int(ranks.get(id, 0))
		for i in range(r):
			refund += int(n["base_cost"]) + i * int(n["cost_step"])
	SaveManager.data["node_ranks"] = {}
	if refund > 0:
		SaveManager.add_remnants(refund)
	else:
		SaveManager.save_game()
	tree_updated.emit()
	return refund

func get_aggregated_stats() -> Dictionary:
	var stats := {
		"fire_rate_mult": 1.0,
		"damage_mult": 1.0,
		"range_mult": 1.0,
		"heat_gen_mult": 1.0,
		"cooling_mult": 1.0,
		"watt_cost_mult": 1.0,
		"max_watt_bonus": 0.0,
		"max_watt_mult": 1.0,
		"crit_chance": 0.05,
		"crit_mult": 1.75,
		"splash_mult": 1.0,
		"overheat_duration_mult": 1.0,
		"brownout_mitigation": 0.0,
		"remnant_mult": 1.0,
		"core_hp_mult": 1.0,
		"start_bytes_bonus": 0.0,
		"kill_bytes_mult": 1.0,
		"build_cost_mult": 1.0,
		"split_shot_chance": 0.0,
		"armor_pierce": 0.0
	}

	for n in NODES:
		var rank := get_node_rank(n["id"])
		if rank <= 0:
			continue
		var effects: Dictionary = n["effects"]
		for k in effects.keys():
			stats[k] = float(stats.get(k, 0.0)) + float(effects[k]) * float(rank)

	stats["fire_rate_mult"] = maxf(0.35, float(stats["fire_rate_mult"]))
	stats["damage_mult"] = maxf(0.35, float(stats["damage_mult"]))
	stats["range_mult"] = maxf(0.5, float(stats["range_mult"]))
	stats["heat_gen_mult"] = maxf(0.25, float(stats["heat_gen_mult"]))
	stats["cooling_mult"] = maxf(0.4, float(stats["cooling_mult"]))
	stats["watt_cost_mult"] = maxf(0.5, float(stats["watt_cost_mult"]))
	stats["max_watt_mult"] = maxf(0.4, float(stats["max_watt_mult"]))
	stats["overheat_duration_mult"] = maxf(0.3, float(stats["overheat_duration_mult"]))
	stats["crit_chance"] = clampf(float(stats["crit_chance"]), 0.0, 0.85)
	stats["core_hp_mult"] = maxf(0.3, float(stats["core_hp_mult"]))
	stats["brownout_mitigation"] = clampf(float(stats["brownout_mitigation"]), 0.0, 0.30)
	stats["split_shot_chance"] = clampf(float(stats["split_shot_chance"]), 0.0, 0.75)
	stats["kill_bytes_mult"] = maxf(0.4, float(stats["kill_bytes_mult"]))
	return stats
