extends Node

const SAVE_PATH := "user://save.json"

var data: Dictionary = {}

func _ready() -> void:
	load_save()

func get_default_data() -> Dictionary:
	return {
		"remnants": 0,
		"node_ranks": {},
		"unlocked_sectors": ["boot"],
		"cleared_sectors": [],
		"unlocked_towers": ["firewall"],
		"best_waves": {},
		"total_runs": 0,
		"total_kills": 0,
		"locale": "tr",
		"volumes": {
			"master": 0.85,
			"music": 0.45,
			"sfx": 0.85,
			"muted": false
		}
	}

func load_save() -> void:
	var defaults := get_default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		data = defaults
		save_game()
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		data = defaults
		return

	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		data = defaults
		return

	data = defaults
	for k in parsed.keys():
		if k == "volumes" and typeof(parsed[k]) == TYPE_DICTIONARY:
			for vk in parsed[k].keys():
				data["volumes"][vk] = parsed[k][vk]
		elif data.has(k):
			data[k] = parsed[k]

	if not (data["unlocked_sectors"] is Array) or data["unlocked_sectors"].is_empty():
		data["unlocked_sectors"] = ["boot"]
	if not (data["unlocked_towers"] is Array) or data["unlocked_towers"].is_empty():
		data["unlocked_towers"] = ["firewall"]
	if not (data["cleared_sectors"] is Array):
		data["cleared_sectors"] = []
	if not (data["node_ranks"] is Dictionary):
		data["node_ranks"] = {}
	if not (data["best_waves"] is Dictionary):
		data["best_waves"] = {}

func save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: Could not open save file for writing.")
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func reset_progress() -> void:
	var keep_locale: String = str(data.get("locale", "tr"))
	var keep_volumes: Dictionary = data.get("volumes", get_default_data()["volumes"]).duplicate(true)
	data = get_default_data()
	data["locale"] = keep_locale
	data["volumes"] = keep_volumes
	save_game()

func get_remnants() -> int:
	return int(data.get("remnants", 0))

func add_remnants(amount: int, save: bool = true) -> void:
	data["remnants"] = maxi(0, get_remnants() + amount)
	if save:
		save_game()

func spend_remnants(amount: int) -> bool:
	var cur := get_remnants()
	if cur < amount:
		return false
	data["remnants"] = cur - amount
	save_game()
	return true

func is_sector_unlocked(sector_id: String) -> bool:
	return sector_id in data.get("unlocked_sectors", ["boot"])

func unlock_sector(sector_id: String) -> void:
	var arr: Array = data.get("unlocked_sectors", ["boot"])
	if not (sector_id in arr):
		arr.append(sector_id)
		data["unlocked_sectors"] = arr
		save_game()

func is_sector_cleared(sector_id: String) -> bool:
	return sector_id in data.get("cleared_sectors", [])

func mark_sector_cleared(sector_id: String) -> void:
	var arr: Array = data.get("cleared_sectors", [])
	if not (sector_id in arr):
		arr.append(sector_id)
		data["cleared_sectors"] = arr
		save_game()

func record_best_wave(sector_id: String, wave: int) -> void:
	var best: Dictionary = data.get("best_waves", {})
	if wave > int(best.get(sector_id, 0)):
		best[sector_id] = wave
		data["best_waves"] = best
		save_game()

func get_best_wave(sector_id: String) -> int:
	var best: Dictionary = data.get("best_waves", {})
	return int(best.get(sector_id, 0))

func is_tower_unlocked(tower_type: String) -> bool:
	return tower_type in data.get("unlocked_towers", ["firewall"])

func unlock_tower(tower_type: String) -> void:
	var arr: Array = data.get("unlocked_towers", ["firewall"])
	if not (tower_type in arr):
		arr.append(tower_type)
		data["unlocked_towers"] = arr
		save_game()
