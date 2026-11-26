# DefanceData Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build **DefanceData**, a complete A-to-Z Godot 4.x incremental tower defense game inspired by Outhold, featuring 4 HDD/SSD sectors, heat/thermal-throttling & PSU wattage tower mechanics, a 16-node multi-rank trade-off Hardware Skill Tree with free respec, live TR/EN localization, procedural audio, custom boot splash (no Godot logo), MIT license compliance, and `user://save.json` persistence.

**Architecture:** Modular Data-Driven Godot 4 Architecture using 5 Autoload singletons (`LocalizationManager`, `SaveManager`, `AudioManager`, `SkillTreeManager`, `SectorData`) and 4 primary scenes (`Splash.tscn`, `MainMenu.tscn`, `Game.tscn`, `SkillTree.tscn`). All visuals are procedural 2D vector graphics (`_draw()`) and all sound effects are synthesized `AudioStreamWAV` streams, eliminating external asset dependencies.

**Tech Stack:** Godot 4.x (GDScript, 2D), JSON persistence (`user://save.json`), Procedural `AudioStreamWAV`, Procedural `Node2D._draw()` rendering.

**Spec:** [2026-11-26-defancedata-design.md](file:///d:/Projelerim/DefanceData/docs/superpowers/specs/2026-11-26-defancedata-design.md)

## Global Constraints
- Godot 4.x (GDScript) with `application/boot_splash/show_image=false` and `application/boot_splash/bg_color=Color(0.027, 0.043, 0.071, 1)` (`#070B12`).
- Include `LICENSE.txt` at project root with Godot Engine MIT license text and display it in the Credits & License modal.
- Full `TR` and `EN` localization, switchable live from Main Menu and Pause Menu via `LocalizationManager.locale_changed`.
- Persistent `user://save.json` auto-saving settings, remnants, skill ranks, unlocked/cleared sectors, and best waves.
- Zero external image/audio files required to run.

## Review Focus
- Corrupted or missing `user://save.json` must gracefully fall back to default save state without crashing.
- Respecing all skill tree nodes must refund 100% of spent Virus Remnants (exact sum of rank costs) and reset all `node_ranks` to `0`.
- Exceeding PSU Wattage (`used_watts > max_watts`) must trigger Brownout (`-35%` efficiency, reduced by Surge Protector) and recover immediately when selling a tower brings `used_watts <= max_watts`.
- Tower Heat reaching `100%` must trigger Overheat Shutdown (stop firing until cooled to `40%`), and Memory Leak viruses must add heat to nearby towers without exceeding `[0.0, 100.0]` bounds.
- Switching language (`TR` <-> `EN`) mid-run in Pause Menu or in Main Menu must immediately update all visible labels, tooltips, and HUD text without restarting the scene.

---

### File Structure

- `project.godot` — Godot 4 project config, boot splash disabled, Autoloads, Input Map (`pause` = `ESC`), display settings (`1280x720`).
- `LICENSE.txt` — Game & Godot Engine MIT license notice.
- `scripts/autoload/localization_manager.gd` — `TR` / `EN` dictionary, `set_locale(code: String)`, `tr_key(key: String, args: Array = []) -> String`, `locale_changed(new_locale: String)` signal.
- `scripts/autoload/save_manager.gd` — `load_save()`, `save_game()`, `reset_progress()`, getters/setters for `remnants`, `node_ranks`, `unlocked_sectors`, `cleared_sectors`, `best_waves`, `locale`, `audio_volumes`.
- `scripts/autoload/audio_manager.gd` — Bus setup (`Master`, `Music`, `SFX`), procedural `AudioStreamWAV` synthesizer (`play_sfx(id: String)`), ambient hum generator, volume/mute controls.
- `scripts/autoload/skill_tree_manager.gd` — 16 multi-rank node definitions across `CPU`, `PSU`, `GPU`, `RAM`, `get_aggregated_stats() -> Dictionary`, `can_upgrade(id: String) -> bool`, `upgrade_node(id: String) -> bool`, `respec_all() -> int`.
- `scripts/autoload/sector_data.gd` — Definitions for 4 sectors (`boot`, `os`, `user_files`, `vault`) with path polylines, slot positions, wave compositions, and target waves.
- `scenes/Splash.tscn` & `scripts/ui/splash.gd` — Custom 1.2s geometric boot sequence (skippable), transitions to `MainMenu.tscn`.
- `scenes/MainMenu.tscn` & `scripts/ui/main_menu.gd` — Main Menu, Sector Select modal, Settings modal, Credits & MIT License modal, live `TR`/`EN` toggle.
- `scenes/SkillTree.tscn` & `scripts/ui/skill_tree_ui.gd` — 4-tab Hardware Skill Tree UI with trade-off descriptions, rank indicators, and 100% Free Respec button.
- `scenes/Game.tscn` & `scripts/game/game_controller.gd` — Main run loop, HDD platter renderer (`scripts/game/hdd_map.gd`), tower entity (`scripts/game/tower.gd`), virus entity (`scripts/game/virus.gd`), projectile/particle effects (`scripts/game/projectile.gd`), in-run HUD, Build/Sell radial/bottom bar, Pause overlay, and Run Summary overlay.

---

### Task 1: Project Scaffold, License & Core Autoloads (Localization, Save, Audio)

**Files:**
- Create: `project.godot`
- Create: `LICENSE.txt`
- Create: `scripts/autoload/localization_manager.gd`
- Create: `scripts/autoload/save_manager.gd`
- Create: `scripts/autoload/audio_manager.gd`

**Interfaces:**
- Produces:
  - `LocalizationManager.tr_key(key: String, args: Array = []) -> String`
  - `LocalizationManager.set_locale(code: String) -> void`
  - `LocalizationManager.get_locale() -> String`
  - `LocalizationManager.locale_changed` signal
  - `SaveManager.data: Dictionary`, `SaveManager.save_game() -> void`, `SaveManager.load_save() -> void`
  - `AudioManager.play_sfx(sfx_name: String) -> void`, `AudioManager.set_bus_volume(bus_name: String, linear: float) -> void`, `AudioManager.set_muted(muted: bool) -> void`

- [ ] **Step 1: Create `project.godot` and `LICENSE.txt`**
  Configure Godot 4.3+ forward/compatibility renderer, `1280x720` viewport with `canvas_items` stretch mode, `application/boot_splash/show_image=false`, `bg_color=Color(0.027, 0.043, 0.071, 1)`, `ESC` mapped to `pause`, and register all 5 Autoloads. Create `LICENSE.txt` with Godot Engine's MIT copyright & license text.
- [ ] **Step 2: Implement `LocalizationManager` (`scripts/autoload/localization_manager.gd`)**
  Store complete `TR` and `EN` dictionaries covering Main Menu, Sector Select, Settings, Credits/License, Skill Tree (all 16 nodes + trade-offs), Towers, Viruses, HUD, Pause Menu, and Run Summary. Emit `locale_changed` on switch and persist via `SaveManager`.
- [ ] **Step 3: Implement `SaveManager` (`scripts/autoload/save_manager.gd`)**
  Load/save `user://save.json` with schema validation and safe fallback defaults (`remnants: 0`, `unlocked_sectors: ["boot"]`, `cleared_sectors: []`, `best_waves: {}`, `node_ranks: {}`, `locale: "tr"`, `volumes: {master: 0.8, music: 0.5, sfx: 0.8, muted: false}`).
- [ ] **Step 4: Implement `AudioManager` (`scripts/autoload/audio_manager.gd`)**
  Create `Music` and `SFX` buses routed to `Master` if not present. Synthesize `AudioStreamWAV` buffers at startup for `shoot_firewall`, `shoot_laser`, `shoot_mortar`, `hit`, `kill`, `overheat`, `core_hit`, `ui_click`, `skill_unlock`, `respec`, and a subtle low cyber-ambient loop on `Music`.
- [ ] **Step 5: Verify syntax & autoload paths**
  Run PowerShell check to confirm all `res://` paths in `project.godot` exist on disk and all `.gd` files have balanced braces/parens.

---

### Task 2: Hardware Skill Tree Data & Multi-Sector Definitions

**Files:**
- Create: `scripts/autoload/skill_tree_manager.gd`
- Create: `scripts/autoload/sector_data.gd`

**Interfaces:**
- Consumes: `SaveManager`, `LocalizationManager`
- Produces:
  - `SkillTreeManager.get_nodes_by_branch(branch: String) -> Array[Dictionary]`
  - `SkillTreeManager.get_node_rank(id: String) -> int`
  - `SkillTreeManager.get_upgrade_cost(id: String) -> int`
  - `SkillTreeManager.can_upgrade(id: String) -> bool`
  - `SkillTreeManager.upgrade_node(id: String) -> bool`
  - `SkillTreeManager.respec_all() -> int`
  - `SkillTreeManager.get_aggregated_stats() -> Dictionary`
  - `SectorData.get_all_sectors() -> Array[Dictionary]`
  - `SectorData.get_sector(id: String) -> Dictionary`

- [ ] **Step 1: Implement `SkillTreeManager` (`scripts/autoload/skill_tree_manager.gd`)**
  Define all 16 multi-rank nodes (`CPU`: 4, `PSU`: 4, `GPU`: 4, `RAM`: 4) with `max_rank` (`3` or `5`), `base_cost`, `cost_step`, `prereq` (starter node has `""`), `bonuses`, and `tradeoffs`. Implement `get_aggregated_stats()` returning clamped multipliers (`fire_rate_mult`, `damage_mult`, `range_mult`, `heat_gen_mult`, `cooling_mult`, `watt_cost_mult`, `max_watt_bonus`, `crit_chance`, `crit_mult`, `splash_mult`, `overheat_duration_mult`, `brownout_mitigation`, `remnant_mult`, `core_hp_mult`, `start_bytes_bonus`, `kill_bytes_mult`, `build_cost_mult`, `split_shot_chance`). Implement `upgrade_node()` and `respec_all()` with `SaveManager.save_game()`.
- [ ] **Step 2: Implement `SectorData` (`scripts/autoload/sector_data.gd`)**
  Define the 4 sectors (`boot`, `os`, `user_files`, `vault`) with normalized/viewport-centered radial paths on the HDD platter, build slot coordinates, target wave (`8`, `10`, `12`, `15`), sector order/unlock next ID, and deterministic wave generator function (`get_wave_spawns(sector_id: String, wave_num: int) -> Array[Dictionary]`).
- [ ] **Step 3: Verify stat aggregation & wave generation logic**
  Verify all 16 node keys exist in `LocalizationManager` (`TR` and `EN`) and all sector IDs match across `SaveManager`, `SectorData`, and `LocalizationManager`.

---

### Task 3: Custom Splash, Main Menu, Settings, Credits & Hardware Skill Tree UI

**Files:**
- Create: `scenes/Splash.tscn` & `scripts/ui/splash.gd`
- Create: `scenes/MainMenu.tscn` & `scripts/ui/main_menu.gd`
- Create: `scenes/SkillTree.tscn` & `scripts/ui/skill_tree_ui.gd`

**Interfaces:**
- Consumes: `LocalizationManager`, `SaveManager`, `AudioManager`, `SkillTreeManager`, `SectorData`
- Produces: Complete menu navigation, Sector Select modal (`selected_sector_id` passed via `SaveManager` or `SectorData.active_sector_id`), Settings modal, Credits/MIT modal, and interactive 4-tab Skill Tree scene.

- [ ] **Step 1: Build `Splash.tscn` & `scripts/ui/splash.gd`**
  Dark `#070B12` screen with procedural geometric HDD ring animation + `"DEFANCE DATA // INITIALIZING..."` label, 1.2s auto-transition or skip on click/key to `MainMenu.tscn`.
- [ ] **Step 2: Build `MainMenu.tscn` & `scripts/ui/main_menu.gd`**
  Cyber-minimalist layout with:
  - Top bar: Virus Remnants counter + instant **`TR` / `EN`** language toggle buttons.
  - Center buttons: **Play (Select Sector)**, **Hardware Skill Tree**, **Settings**, **Credits & Licenses**, **Quit**.
  - **Sector Select Overlay:** Cards for all 4 sectors showing lock status, cleared badge, best wave, target wave, and Start button.
  - **Settings Overlay:** Master, Music, SFX sliders + Mute checkbox + Reset Save Data (with confirmation).
  - **Credits & Licenses Overlay:** Game credits + full Godot Engine MIT License text loaded from `LICENSE.txt` (with fallback string).
  - Connect `LocalizationManager.locale_changed` to refresh every label immediately.
- [ ] **Step 3: Build `SkillTree.tscn` & `scripts/ui/skill_tree_ui.gd`**
  4 hardware tabs (**CPU**, **PSU**, **GPU**, **RAM/Cache**), displaying current Virus Remnants, live aggregated stats summary panel, **Free Respec (100% Refund)** button, Back button, and 4 node cards per tab showing rank (`e.g. 2/5`), cost, green positive bonus, red/amber trade-off penalty, and Upgrade button.
- [ ] **Step 4: Verify scene & script references**
  Confirm all `.tscn` files reference valid script paths and node names.

---

### Task 4: HDD Platter Map, Towers, Viruses, Projectiles & Core Combat Loop

**Files:**
- Create: `scripts/game/hdd_map.gd`
- Create: `scripts/game/tower.gd`
- Create: `scripts/game/virus.gd`
- Create: `scripts/game/projectile.gd`

**Interfaces:**
- Consumes: `SkillTreeManager`, `SectorData`, `AudioManager`
- Produces:
  - `HDDMap`: renders platter rings, glowing data bus paths, build slots, Data Core health ring, and handles slot click/hover signals.
  - `Tower`: handles targeting, firing, `heat` (`0..100`), `is_throttled`, `is_overheated`, `cooling_boost`, `watt_cost`, and `_draw()` visual state (barrel rotation, heat bar, overheat pulse).
  - `Virus`: handles path following, HP/armor, `take_damage()`, Memory Leak heat pulse to nearby towers, Kernel Panic boss sub-spawns, and death/leak signals.
  - `Projectile`: fast cyber-packet/beam/mortar projectile with optional AoE splash and crit visual.

- [ ] **Step 1: Implement `HDDMap` (`scripts/game/hdd_map.gd`)**
  Draw rotating/pulsing concentric HDD platter tracks, glowing sector paths, central Data Core with HP arc, and interactive circular build slots (highlighting valid/occupied/hovered slots and range previews).
- [ ] **Step 2: Implement `Tower` (`scripts/game/tower.gd`)**
  Support 4 tower types (`firewall`, `laser`, `mortar`, `fan`). Apply `SkillTreeManager.get_aggregated_stats()` + global Brownout multiplier. Implement Heat accumulation per shot, passive cooling, Cryo Fan aura cooling, Thermal Throttling (`>= 80%`), and Overheat Shutdown (`100%` until `40%`).
- [ ] **Step 3: Implement `Virus` (`scripts/game/virus.gd`) & `Projectile` (`scripts/game/projectile.gd`)**
  Support 5 virus types (`trojan`, `worm`, `ransomware`, `memory_leak`, `kernel_panic`). Memory Leak adds heat to towers within radius on tick/death. Kernel Panic spawns Worms at 66% and 33% HP. Projectile handles single-target, split-shot, crit, and mortar AoE splash.
- [ ] **Step 4: Verify combat math & bounds**
  Ensure Heat is strictly clamped `[0.0, 100.0]`, Core HP clamped `[0, max_hp]`, and freed nodes are safely checked (`is_instance_valid`).

---

### Task 5: Game Controller, In-Run HUD, Pause Menu & End-of-Run Flow

**Files:**
- Create: `scenes/Game.tscn`
- Create: `scripts/game/game_controller.gd`

**Interfaces:**
- Consumes: `HDDMap`, `Tower`, `Virus`, `Projectile`, `LocalizationManager`, `SaveManager`, `AudioManager`, `SkillTreeManager`, `SectorData`
- Produces: Full playable run loop from Wave 1 to Sector Clear / Core Crash (plus Endless Mode option after clearing), Pause Menu, and Run Summary -> Skill Tree transition.

- [ ] **Step 1: Implement `Game.tscn` & `scripts/game/game_controller.gd`**
  Build the HUD:
  - Top bar: Sector Name, Wave (`e.g. 3/8` or Endless), Data Core HP bar, **PSU Wattage meter** (`e.g. 240W / 300W` with Brownout warning badge), **Sector Bytes**, **Virus Remnants** earned this run, Speed toggle (`1x` / `2x`), and Pause button.
  - Bottom/Context Build Bar: When an empty slot is clicked, show the 4 tower build buttons with Watt & Byte cost; when an occupied slot is clicked, show tower stats (Heat %, DPS, Watt) + **Sell (70% Byte refund)** button.
  - Wave Spawner: Spawn waves from `SectorData.get_wave_spawns()`, auto-start next wave countdown or manual "Next Wave" early-call button.
- [ ] **Step 2: Implement Pause Menu & Run Summary Overlays**
  - Pause Menu (`ESC`): Resume, Restart Run, Audio Settings (sliders + mute), live `TR`/`EN` Language Toggle, Return to Main Menu.
  - Run Summary Overlay: Displays Victory (Sector Cleared! + Endless Mode button) or System Crash, Waves Survived, Viruses Purged, Virus Remnants Earned (saved automatically to `SaveManager`), **Open Hardware Skill Tree** button, **Retry Sector** button, and **Main Menu** button.
- [ ] **Step 3: Final Verification Pass**
  Run a comprehensive verification script checking:
  1. All `.tscn` and `project.godot` `res://` paths resolve to existing files.
  2. All GDScript files pass structural/syntax checks (no missing classes, balanced delimiters).
  3. Every localization key referenced via `tr_key(...)` across all `.gd` files exists in both `TR` and `EN` dictionaries in `localization_manager.gd`.
  4. `project.godot` has `boot_splash/show_image=false` and `LICENSE.txt` is present.
