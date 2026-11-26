# DefanceData

**DefanceData** is a minimalist incremental tower defense game built with **Godot 4**, themed around **PC hardware & HDD sector defense**. Protect the central **Data Core** across 12 disk sectors against waves of viruses, manage tower **Heat** and global **PSU Wattage**, and invest collected **Virus Remnants** into a freely respec-able **Hardware Skill Tree** built around strategic trade-offs.

---

## Core Gameplay & Mechanics

### 1. Disk Sectors (12 Levels Across 3 Tracks)
Sectors are arranged as concentric HDD tracks that scale in difficulty outward:
- **Track 0 (Inner Ring):** Boot Sector → Firmware → Swap Area → OS Sector
- **Track 1 (Middle Ring):** Drivers → Registry → Temp Cache → User Files
- **Track 2 (Outer Ring):** Backups → Network Buffer → Partition Table → Encrypted Vault

Clearing a sector unlocks the next sector (and new towers) and opens **Endless Mode** on that sector.

### 2. Electronic Hardware Towers & Cooling Module
Click any empty `+` slot on the map to build a tower using **Sector Bytes** (in-run currency):
- **Firewall (`50 B | 60W`):** Balanced microchip defense turret, reliable single-target DPS.
- **Clock-Beam Laser (`75 B | 85W`):** Rapid-fire optical diode turret; shreds single targets but heats up fast.
- **Quarantine Mortar (`100 B | 115W`):** Heavy electrolytic capacitor mortar dealing wide AoE splash damage.
- **EMP Shock Coil (`85 B | 90W`):** Toroidal inductor coil that shocks up to **3 targets** simultaneously and slows them by `45%` for `1.8s`.

**Heatsink Feature (Soğutucu):** Click any placed tower to attach up to **Lv.2 Heatsinks** (`35 B` each), boosting cooling speed and reducing heat per shot by `15%` per level (at `+10W` each).

### 3. Hardware Risks: Thermal Throttling & PSU Brownout
- **Heat (`0%–100%`):** Each tower has a circular heat gauge. At `≥80%`, **Thermal Throttling** reduces fire rate by `40%`. At `100%`, **Overheat Shutdown** disables the tower until it cools down to `40%`.
- **PSU Wattage Budget:** Base capacity is `300W` (expandable via PSU skills). Exceeding `Max Watts` triggers **Brownout**, reducing all towers' efficiency by `35%`.

### 4. Viruses
- **Trojan:** Balanced standard threat.
- **Worm:** High speed, low HP.
- **Ransomware:** High HP + armor, slow movement, high Remnant reward.
- **Memory Leak:** Pulses extra heat onto nearby towers while moving and on death.
- **Kernel Panic (Boss):** Appears every 5th wave; spawns Worm minions at `66%` and `33%` HP.

### 5. Hardware Skill Tree (2D Node Graph & Free Respec)
Spend **Virus Remnants** across 16 unique multi-rank nodes in 4 quadrants (**CPU**, **PSU**, **GPU**, **RAM**). Almost every upgrade carries a **trade-off (feragatlık)**, and **Free Respec (100% Refund)** lets you experiment with different builds at any time—even mid-run between waves.

---

## Controls & Features
- **Left Click:** Select build slot / tower, place or sell towers, pan Skill Tree graph.
- **`Space`:** Start the next wave manually.
- **`ESC`:** Open Pause Menu / close active modal.
- **Languages:** Live **TR / EN** switching from Main Menu & Pause Menu.
- **Persistence:** Auto-saves progress, skill ranks, and audio settings to `user://save.json`.

---

## Running the Project
1. Install **Godot 4.2+** (tested on Godot `4.5.1`).
2. Open `project.godot` in Godot or launch via CLI:
   ```powershell
   godot --path "d:\Projelerim\DefanceData"
   ```
3. Automated player-flow verification:
   ```powershell
   godot_console --headless --path "d:\Projelerim\DefanceData" -s res://scripts/test_player_flow.gd
   ```
