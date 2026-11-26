extends Node

var active_sector_id: String = "boot"

const SECTORS: Array[Dictionary] = [
	# TRACK 0 (Inner Ring - Beginner)
	{
		"id": "boot", "track": 0, "wedge": 0,
		"name_key": "sector_boot_name", "desc_key": "sector_boot_desc",
		"target_waves": 6, "next_sector": "bios",
		"remnant_mult": 1.0, "hp_scale": 1.0,
		"accent_color": Color(0.18, 0.88, 0.96, 1.0),
		"paths": [
			[Vector2(-480, -70), Vector2(-220, -100), Vector2(-95, -45), Vector2(0, 0)],
			[Vector2(480, 70), Vector2(220, 100), Vector2(95, 45), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-320, -155), Vector2(-320, 25), Vector2(-150, -170), Vector2(-135, 30),
			Vector2(320, 155), Vector2(320, -25), Vector2(150, 170), Vector2(135, -30)
		]
	},
	{
		"id": "bios", "track": 0, "wedge": 1,
		"name_key": "sector_bios_name", "desc_key": "sector_bios_desc",
		"target_waves": 7, "next_sector": "swap",
		"remnant_mult": 1.15, "hp_scale": 1.15,
		"accent_color": Color(0.22, 0.92, 0.78, 1.0),
		"paths": [
			[Vector2(0, -320), Vector2(-70, -160), Vector2(0, 0)],
			[Vector2(0, 320), Vector2(70, 160), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-135, -230), Vector2(105, -230), Vector2(-155, -100), Vector2(105, -100),
			Vector2(135, 230), Vector2(-105, 230), Vector2(155, 100), Vector2(-105, 100)
		]
	},
	{
		"id": "swap", "track": 0, "wedge": 2,
		"name_key": "sector_swap_name", "desc_key": "sector_swap_desc",
		"target_waves": 8, "next_sector": "os",
		"remnant_mult": 1.25, "hp_scale": 1.3,
		"accent_color": Color(0.28, 0.92, 0.56, 1.0),
		"paths": [
			[Vector2(-480, -190), Vector2(-220, -120), Vector2(0, 0)],
			[Vector2(-480, 190), Vector2(-220, 120), Vector2(0, 0)],
			[Vector2(480, 0), Vector2(220, 0), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-330, -90), Vector2(-330, 90), Vector2(-180, -200), Vector2(-155, 0), Vector2(-180, 200),
			Vector2(165, -95), Vector2(165, 95), Vector2(325, -95), Vector2(325, 95)
		]
	},
	{
		"id": "os", "track": 0, "wedge": 3,
		"name_key": "sector_os_name", "desc_key": "sector_os_desc",
		"target_waves": 9, "next_sector": "drivers",
		"remnant_mult": 1.4, "hp_scale": 1.45,
		"accent_color": Color(0.45, 0.95, 0.38, 1.0),
		"paths": [
			[Vector2(0, -320), Vector2(0, -160), Vector2(0, 0)],
			[Vector2(-440, 210), Vector2(-200, 110), Vector2(0, 0)],
			[Vector2(440, 210), Vector2(200, 110), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-95, -230), Vector2(95, -230), Vector2(-95, -110), Vector2(95, -110),
			Vector2(-290, 65), Vector2(290, 65), Vector2(-220, 205), Vector2(220, 205),
			Vector2(-105, 145), Vector2(105, 145)
		]
	},

	# TRACK 1 (Middle Ring - Medium)
	{
		"id": "drivers", "track": 1, "wedge": 0,
		"name_key": "sector_drivers_name", "desc_key": "sector_drivers_desc",
		"target_waves": 10, "next_sector": "registry",
		"remnant_mult": 1.6, "hp_scale": 1.65,
		"accent_color": Color(0.85, 0.92, 0.25, 1.0),
		"paths": [
			[Vector2(-480, -210), Vector2(-220, -120), Vector2(0, 0)],
			[Vector2(480, -210), Vector2(220, -120), Vector2(0, 0)],
			[Vector2(0, 320), Vector2(0, 150), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-295, -225), Vector2(295, -225), Vector2(-295, -55), Vector2(295, -55),
			Vector2(-145, -185), Vector2(145, -185), Vector2(-115, 65), Vector2(115, 65),
			Vector2(-105, 215), Vector2(105, 215)
		]
	},
	{
		"id": "registry", "track": 1, "wedge": 1,
		"name_key": "sector_registry_name", "desc_key": "sector_registry_desc",
		"target_waves": 11, "next_sector": "appdata",
		"remnant_mult": 1.8, "hp_scale": 1.85,
		"accent_color": Color(0.98, 0.78, 0.22, 1.0),
		"paths": [
			[Vector2(-480, 0), Vector2(-220, 0), Vector2(0, 0)],
			[Vector2(480, 0), Vector2(220, 0), Vector2(0, 0)],
			[Vector2(0, -320), Vector2(0, -150), Vector2(0, 0)],
			[Vector2(0, 320), Vector2(0, 150), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-320, -95), Vector2(-320, 95), Vector2(320, -95), Vector2(320, 95),
			Vector2(-155, -95), Vector2(-155, 95), Vector2(155, -95), Vector2(155, 95),
			Vector2(-95, -225), Vector2(95, -225), Vector2(-95, 225), Vector2(95, 225)
		]
	},
	{
		"id": "appdata", "track": 1, "wedge": 2,
		"name_key": "sector_appdata_name", "desc_key": "sector_appdata_desc",
		"target_waves": 12, "next_sector": "user_files",
		"remnant_mult": 2.0, "hp_scale": 2.1,
		"accent_color": Color(0.98, 0.62, 0.20, 1.0),
		"paths": [
			[Vector2(-460, -220), Vector2(-210, -110), Vector2(0, 0)],
			[Vector2(460, -220), Vector2(210, -110), Vector2(0, 0)],
			[Vector2(-460, 220), Vector2(-210, 110), Vector2(0, 0)],
			[Vector2(460, 220), Vector2(210, 110), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-315, -225), Vector2(315, -225), Vector2(-315, 225), Vector2(315, 225),
			Vector2(-175, -185), Vector2(175, -185), Vector2(-175, 185), Vector2(175, 185),
			Vector2(-285, 0), Vector2(285, 0), Vector2(-125, 0), Vector2(125, 0)
		]
	},
	{
		"id": "user_files", "track": 1, "wedge": 3,
		"name_key": "sector_user_name", "desc_key": "sector_user_desc",
		"target_waves": 13, "next_sector": "backups",
		"remnant_mult": 2.25, "hp_scale": 2.35,
		"accent_color": Color(0.98, 0.48, 0.25, 1.0),
		"paths": [
			[Vector2(-480, -110), Vector2(-220, -95), Vector2(0, 0)],
			[Vector2(480, 110), Vector2(220, 95), Vector2(0, 0)],
			[Vector2(-220, -320), Vector2(-110, -150), Vector2(0, 0)],
			[Vector2(220, 320), Vector2(110, 150), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-330, -195), Vector2(-330, -15), Vector2(-195, -220), Vector2(-55, -230), Vector2(-145, -15),
			Vector2(330, 195), Vector2(330, 15), Vector2(195, 220), Vector2(55, 230), Vector2(145, 15),
			Vector2(-190, 115), Vector2(190, -115)
		]
	},

	# TRACK 2 (Outer Ring - Hard / Endgame)
	{
		"id": "backups", "track": 2, "wedge": 0,
		"name_key": "sector_backups_name", "desc_key": "sector_backups_desc",
		"target_waves": 14, "next_sector": "network",
		"remnant_mult": 2.55, "hp_scale": 2.65,
		"accent_color": Color(0.96, 0.36, 0.36, 1.0),
		"paths": [
			[Vector2(-480, -220), Vector2(-240, -110), Vector2(0, 0)],
			[Vector2(480, -220), Vector2(240, -110), Vector2(0, 0)],
			[Vector2(-480, 220), Vector2(-240, 110), Vector2(0, 0)],
			[Vector2(480, 220), Vector2(240, 110), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-350, -90), Vector2(-350, 90), Vector2(350, -90), Vector2(350, 90),
			Vector2(-210, -210), Vector2(210, -210), Vector2(-210, 210), Vector2(210, 210),
			Vector2(-155, 0), Vector2(155, 0), Vector2(0, -155), Vector2(0, 155),
			Vector2(-105, -115), Vector2(105, 115)
		]
	},
	{
		"id": "network", "track": 2, "wedge": 1,
		"name_key": "sector_network_name", "desc_key": "sector_network_desc",
		"target_waves": 15, "next_sector": "bootloader",
		"remnant_mult": 2.9, "hp_scale": 3.0,
		"accent_color": Color(0.95, 0.26, 0.55, 1.0),
		"paths": [
			[Vector2(-480, 0), Vector2(-220, 0), Vector2(0, 0)],
			[Vector2(480, 0), Vector2(220, 0), Vector2(0, 0)],
			[Vector2(0, -320), Vector2(0, -150), Vector2(0, 0)],
			[Vector2(0, 320), Vector2(0, 150), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-340, -85), Vector2(-340, 85), Vector2(340, -85), Vector2(340, 85),
			Vector2(-180, -85), Vector2(-180, 85), Vector2(180, -85), Vector2(180, 85),
			Vector2(-85, -220), Vector2(85, -220), Vector2(-85, 220), Vector2(85, 220),
			Vector2(-260, -185), Vector2(260, 185)
		]
	},
	{
		"id": "bootloader", "track": 2, "wedge": 2,
		"name_key": "sector_bootloader_name", "desc_key": "sector_bootloader_desc",
		"target_waves": 16, "next_sector": "vault",
		"remnant_mult": 3.3, "hp_scale": 3.4,
		"accent_color": Color(0.84, 0.25, 0.92, 1.0),
		"paths": [
			[Vector2(-480, -190), Vector2(-220, -140), Vector2(0, 0)],
			[Vector2(480, -190), Vector2(220, -140), Vector2(0, 0)],
			[Vector2(-480, 190), Vector2(-220, 140), Vector2(0, 0)],
			[Vector2(480, 190), Vector2(220, 140), Vector2(0, 0)],
			[Vector2(0, -320), Vector2(0, -160), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-105, -235), Vector2(105, -235), Vector2(-290, -195), Vector2(290, -195),
			Vector2(-335, 0), Vector2(-185, 0), Vector2(185, 0), Vector2(335, 0),
			Vector2(-290, 195), Vector2(290, 195), Vector2(-105, 215), Vector2(105, 215),
			Vector2(-105, -110), Vector2(105, 110)
		]
	},
	{
		"id": "vault", "track": 2, "wedge": 3,
		"name_key": "sector_vault_name", "desc_key": "sector_vault_desc",
		"target_waves": 18, "next_sector": "",
		"remnant_mult": 4.0, "hp_scale": 4.0,
		"accent_color": Color(1.0, 0.20, 0.42, 1.0),
		"paths": [
			[Vector2(-480, -130), Vector2(-220, -130), Vector2(0, 0)],
			[Vector2(480, -130), Vector2(220, -130), Vector2(0, 0)],
			[Vector2(-240, 320), Vector2(-120, 150), Vector2(0, 0)],
			[Vector2(240, 320), Vector2(120, 150), Vector2(0, 0)],
			[Vector2(0, -320), Vector2(0, -160), Vector2(0, 0)]
		],
		"slots": [
			Vector2(-95, -225), Vector2(95, -225), Vector2(-260, -215), Vector2(260, -215),
			Vector2(-335, -35), Vector2(335, -35), Vector2(-165, -35), Vector2(165, -35),
			Vector2(-280, 130), Vector2(280, 130), Vector2(-115, 215), Vector2(115, 215),
			Vector2(0, 145), Vector2(-85, 55), Vector2(85, 55)
		]
	}
]

func get_all_sectors() -> Array[Dictionary]:
	return SECTORS

func get_sector(id: String) -> Dictionary:
	for s in SECTORS:
		if s["id"] == id:
			return s
	return SECTORS[0]

func get_wave_spawns(sector_id: String, wave_num: int) -> Array[Dictionary]:
	var sector := get_sector(sector_id)
	var path_count: int = sector["paths"].size()
	var spawns: Array[Dictionary] = []

	var total_count := 6 + wave_num * 3
	if wave_num % 5 == 0:
		spawns.append({
			"type": "kernel_panic",
			"path_idx": wave_num % path_count,
			"delay": 1.2
		})

	for i in range(total_count):
		var v_type := "trojan"
		var r := (i * 37 + wave_num * 13) % 100
		if wave_num >= 4 and r < 18:
			v_type = "memory_leak"
		elif wave_num >= 3 and r < 38:
			v_type = "ransomware"
		elif wave_num >= 2 and r < 68:
			v_type = "worm"

		spawns.append({
			"type": v_type,
			"path_idx": i % path_count,
			"delay": maxf(0.26, 0.95 - float(wave_num) * 0.03)
		})

	return spawns
