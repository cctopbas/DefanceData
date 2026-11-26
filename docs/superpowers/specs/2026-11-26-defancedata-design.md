# DefanceData — Game Design Document

**Date:** 2026-11-26  
**Engine:** Godot 4.x (GDScript, 2D)  
**Target Platform:** Desktop (Windows / Linux / macOS)  

---

## 1. Intent & Why

**DefanceData** is a minimalist incremental tower defense game inspired by **Outhold**, reimagined around a **cybersecurity & PC hardware** theme. Players defend a central **Data Core** across distinct Hard Disk / SSD sectors against incoming waves of viruses. When a run ends (either by clearing a sector or crashing), players spend collected **Virus Remnants** in a branching **PC Hardware Skill Tree** built around **trade-offs (feragatlık)** and **free respec**, enabling rapid experimentation with different hardware builds across runs.

---

## 2. Goals, Non-Goals, and Anti-Goals

### Goals
- **Complete A-to-Z Game Experience:** Custom boot splash (no Godot logo), Main Menu, Sector Select, in-run HUD, Pause Menu, Audio Settings, instant TR/EN Language Switcher, Credits/MIT License screen, and persistent Save/Load.
- **Outhold-Style Meta-Progression Loop:** Short, punchy runs feeding into a persistent, freely respec-able Hardware Skill Tree.
- **Multi-Sector Disk Progression:** Unlockable disk sectors (*Boot Sector*, *OS Sector*, *User Files*, *Encrypted Vault*) with distinct path layouts and wave compositions.
- **Hardware Risk Mechanics:** Towers generate **Heat** (Thermal Throttling & Overheat Shutdown) and consume **PSU Wattage** (global power budget), creating meaningful spatial and build puzzles.
- **Trade-off Skill Design:** Multi-rank upgrades under CPU, PSU, GPU, and RAM/Cache grant strong bonuses at the cost of explicit drawbacks.
- **Zero External Asset Dependency:** Crisp 2D procedural vector graphics (`_draw()`, shaders/particles) and synthesized procedural audio (`AudioStreamWAV`) so the project runs immediately in Godot 4 without missing assets.

### Non-Goals
- Online leaderboards, multiplayer, or cloud saves.
- Complex 3D rendering or realistic textures.
- In-run per-tower upgrade tiers (in-run economy is strictly **Build & Sell**; all stat progression lives in the Hardware Skill Tree).

### Anti-Goals
- A bare "gameplay-only" prototype without menus, settings, save persistence, or localization.
- Violating Godot's MIT license (hiding the splash screen is legal, but omitting the Godot copyright/MIT license notice from Credits/`LICENSE.txt` is an anti-goal).
- Skill trees where every node is a pure "+5% stat" with no trade-offs or build-defining choices.

---

## 3. Constraints

- **Godot 4.x (GDScript):** Clean, idiomatic Godot 4 architecture.
- **Boot Splash:** `application/boot_splash/show_image=false` so no Godot Engine logo appears on startup; replaced by a custom geometric boot sequence.
- **Legal Compliance:** Include `LICENSE.txt` in the project root and a **Credits & Licenses** modal in the Main Menu displaying Godot Engine's MIT license text.
- **Localization:** Full `TR` (Turkish) and `EN` (English) support, switchable live from the Main Menu and Pause Menu without restarting.
- **Persistence:** `user://save.json` auto-saving settings, Virus Remnants, unlocked skill node ranks, unlocked/cleared sectors, and run records.

---

## 4. Approaches Considered

1. **Modular Data-Driven Architecture (Selected)**
   - **Structure:** Global Autoload singletons (`SaveManager`, `AudioManager`, `LocalizationManager`, `SkillTreeManager`, `SectorData`) paired with data-driven definitions for sectors, towers, viruses, waves, and multi-rank skill tree nodes.
   - **Trade-off:** Requires upfront setup of manager singletons and stat-aggregation logic, but makes a multi-rank trade-off skill tree, free respec, multi-sector progression, live language switching, and clean save/load trivial to maintain and extend.
2. **Scene-First Hardcoded Architecture**
   - **Structure:** Every tower, virus, sector, and skill node built as an independent `.tscn` scene with hardcoded exported properties.
   - **Trade-off:** Faster for a tiny prototype, but managing cross-branch trade-offs, dynamic stat recalculation on respec, and live localization across dozens of scenes becomes error-prone.

**Decision:** Approach 1 (**Modular Data-Driven Architecture**) is selected.

---

## 5. Core Systems & Design

### 5.1. Application Flow
1. **Custom Splash / Boot (`project.godot`):** Dark background (`#070B12`), Godot splash disabled (`show_image=false`). Brief 1.2s custom geometric "DEFANCE DATA // INIT" fade-in (skippable on click/key).
2. **Main Menu:**
   - **Play / Select Sector** (opens Sector Select modal/view)
   - **Hardware Skill Tree** (accessible directly from Main Menu and after each run)
   - **Language Toggle (`TR` / `EN`)** directly visible in Main Menu (updates all UI immediately)
   - **Settings** (Master, Music/Ambient, SFX volume sliders + Mute toggle)
   - **Credits & License** (Game info + Godot Engine MIT License text)
   - **Quit**
3. **Sector Select:**
   - Displays the 4 disk sectors, their unlock status, target wave count, and best wave reached.
4. **In-Run Gameplay:**
   - Defend the central **Data Core** against waves of viruses.
   - Spend in-run **Sector Bytes** (earned from virus kills) to **Build** or **Sell** towers on HDD slots.
   - Monitor global **PSU Wattage** and individual tower **Heat**.
   - **Pause Menu (`ESC` / Pause button):** Resume, Settings, Language Toggle, Restart Run, Return to Main Menu.
5. **Run End (Core Crashed or Sector Cleared):**
   - Summary screen: Sector status, Waves survived, Viruses purged, **Virus Remnants** earned.
   - Unlocks the next sector upon clearing the target wave (plus an optional **Endless Mode** toggle or continue option on cleared sectors).
   - Direct button to **Hardware Skill Tree** (or Quick Retry).

### 5.2. Disk Sectors & HDD Platter Layout
Each sector uses a procedural circular HDD/SSD platter (`Node2D` `_draw()`) with a central **Data Core (Holdout)**, radial/curved data bus lanes, and strategic build slots:
1. **Sector 01 — Boot Sector (`MBR / EFI`):** 2 data bus lanes, 8 build slots, 8 waves (Introductory sector).
2. **Sector 02 — OS Sector (`System32`):** 3 data bus lanes, 10 build slots, 10 waves (Faster Worm/Memory Leak waves).
3. **Sector 03 — User Files (`Personal Data`):** 4 data bus lanes, 12 build slots, 12 waves (Dense mixed swarms + Ransomware).
4. **Sector 04 — Encrypted Vault (`Kernel Core`):** 4 asymmetric data bus lanes, 14 build slots, 15 waves (High-intensity endgame sector + Bosses every 5 waves).

### 5.3. Tower Types & Hardware Risk Mechanics

#### Hardware Risks
1. **Heat & Thermal Throttling (Per-Tower):**
   - Each shot adds Heat (`0%` to `100%`); towers passively cool down over time, and cool faster near a Cooling Fan.
   - **Normal (`0%–79%`):** 100% fire rate.
   - **Thermal Throttling (`80%–99%`):** Fire rate reduced by 40%, yellow/orange warning indicator.
   - **Overheat Shutdown (`100%`):** Tower stops firing completely until Heat cools down to `40%`, red pulsing alarm indicator.
2. **PSU Wattage Budget (Global Run Limit):**
   - Base capacity (`300W`, expandable via PSU Skill Tree).
   - Every active tower consumes Wattage.
   - If `Used Watts > Max Watts`: **Brownout** state triggers, reducing all towers' fire rate/damage by `35%` with a visual voltage-flicker warning.

#### Tower Roster (4 Modules — Build & Sell Only)
1. **Firewall Turret (Balanced):** Reliable single-target pulse, moderate heat, low Wattage (`60W`).
2. **Clock-Beam / Antivirus Laser (Rapid Fire):** Very high fire rate, low per-shot damage, heats up quickly (`85W`).
3. **Quarantine Mortar (AoE Splash):** Fires explosive packet bombs dealing area damage; slow fire rate, high Wattage (`120W`).
4. **Cryo Heatsink / Fan (Support):** Deals no damage; emits a cooling aura that increases heat dissipation of all towers within radius (`40W`).

### 5.4. Virus Types & Wave Progression
- **Trojan:** Standard balanced virus.
- **Worm:** Fast movement speed, low HP.
- **Ransomware:** Heavy armor/high HP, slow movement, high Remnant reward.
- **Memory Leak:** Emits a heat pulse on death or while passing towers, adding Heat to nearby towers.
- **Kernel Panic (Boss — every 5 waves & final wave):** Massive HP, spawns smaller Worms on damage thresholds.
- **Currencies:**
  - **Sector Bytes (In-Run):** Resets each run; used strictly to **Build** and **Sell** towers during the run.
  - **Virus Remnants (Meta-Currency):** Kept permanently across runs; used in the Hardware Skill Tree.

### 5.5. Hardware Skill Tree (Multi-Rank Trade-off Tree)
- **4 Hardware Tabs** containing **16 multi-rank nodes** (ranks `0/3` or `0/5`, linear scaling per rank, total ~60 upgrade ranks):
  1. **CPU (4 Nodes — Speed & Multi-Tasking):**
     - *Base Clock* (`0/5`): +8% Fire Rate per rank (no trade-off, starter node).
     - *Overclock* (`0/3`): +15% Fire Rate per rank | **Trade-off:** +12% Heat Generation per rank.
     - *Hyper-Threading* (`0/3`): +15% Attack Speed & chance for split-shot | **Trade-off:** -10% Single-Target Damage per rank.
     - *Turbo Boost* (`0/3`): +20% Fire Rate while Heat < 50% | **Trade-off:** +20% Overheat Shutdown duration per rank.
  2. **PSU (4 Nodes — Power & Voltage):**
     - *Rail Capacity* (`0/5`): +40W Max PSU Budget per rank (no trade-off, starter node).
     - *Overvoltage* (`0/3`): +18% Tower Damage per rank | **Trade-off:** +10% Tower Watt Cost & +8% Heat per rank.
     - *80+ Gold Efficiency* (`0/3`): -12% Heat Generation per rank | **Trade-off:** -6% Tower Damage per rank.
     - *Surge Protector* (`0/3`): Reduces Brownout penalty by 10% per rank | **Trade-off:** -8 Starting Sector Bytes per rank.
  3. **GPU (4 Nodes — Targeting, Range & Splash):**
     - *Precision Scan* (`0/5`): +8% Tower Range per rank (no trade-off, starter node).
     - *Ray-Traced Targeting* (`0/3`): +10% Range & +8% Crit Chance per rank | **Trade-off:** -6% Fire Rate per rank.
     - *Parallel Shaders* (`0/3`): +15% AoE Splash Radius & Damage | **Trade-off:** -8% Primary Target Damage per rank.
     - *Frame Gen* (`0/3`): +25% Crit Damage Multiplier per rank | **Trade-off:** -5% Tower Range per rank.
  4. **RAM / Cache (4 Nodes — Economy, Cooling & Risk):**
     - *Cache Buffer* (`0/5`): +15 Starting Sector Bytes per rank (no trade-off, starter node).
     - *Garbage Collector* (`0/3`): +15% Virus Remnant Gain per rank | **Trade-off:** -10% Data Core Max HP per rank.
     - *Dual-Channel Cooling* (`0/3`): +15% Passive & Fan Cooling per rank | **Trade-off:** +8% Tower Build Cost per rank.
     - *Swap File* (`0/3`): +25% Sector Bytes from Virus Kills per rank | **Trade-off:** -8% Max PSU Wattage per rank.
- **Free Respec:** One-click **"Respec All (100% Refund)"** button refunds all spent Virus Remnants immediately, resetting all node ranks to `0` for infinite build experimentation.

### 5.6. Technical Architecture (Autoloads & Scenes)
- **Autoloads:**
  - `LocalizationManager`: Holds `TR` and `EN` dictionaries, `set_locale(code)`, `tr_key(key)`, signal `locale_changed`.
  - `SaveManager`: Reads/writes `user://save.json` (remnants, `node_ranks` dict, `unlocked_sectors`, `cleared_sectors`, `best_waves`, locale, audio volumes).
  - `AudioManager`: Manages `Master`, `Music`, `SFX` buses; generates procedural synth SFX (`AudioStreamWAV`) for shots, hits, overheat alerts, UI clicks, and node unlocks.
  - `SkillTreeManager`: Defines the 16 multi-rank skill nodes, computes aggregated `PlayerStats` dictionary for runs, handles rank-up and 100% free respec.
  - `SectorData`: Defines the 4 disk sectors (ID, localized name/desc, path geometry, slot coordinates, wave table, target wave).
- **Scenes:**
  - `Splash.tscn` → `MainMenu.tscn` (includes Sector Select, Settings, Credits/MIT License modals) → `Game.tscn` (HDD platter map, wave spawner, build/sell UI, HUD, Pause overlay) → `SkillTree.tscn` (4-tab hardware tree UI, accessible from Main Menu and Run End).

---

## 6. Left to the Builder
- Exact numerical balancing of wave HP scaling, remnant drop curves, and tower DPS.
- Exact visual styling (cyber-neon color palette, glow effects, hit flashes, floating damage/remnant numbers).
- Exact layout coordinates of paths and build slots per sector.
