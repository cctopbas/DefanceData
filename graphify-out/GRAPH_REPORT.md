# Graph Report - DefanceData  (2026-11-26)

## Corpus Check
- 22 files · ~4,500 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 74 nodes · 97 edges · 7 communities (5 shown, 2 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 3 edges (avg confidence: 0.5)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Combat & HDD Map Loop
- Menus & Sector Selector
- Combat & HDD Map Loop
- Hardware Skill Tree
- Hardware Skill Tree
- Combat & HDD Map Loop
- Combat & HDD Map Loop

## God Nodes (most connected - your core abstractions)
1. `save_manager` - 23 edges
2. `skill_tree_manager` - 15 edges
3. `game_controller` - 11 edges
4. `audio_manager` - 10 edges
5. `localization_manager` - 10 edges
6. `virus` - 9 edges
7. `sector_data` - 8 edges
8. `tower` - 8 edges
9. `main_menu` - 7 edges
10. `sector_platter_selector` - 7 edges

## Surprising Connections (you probably didn't know these)
- `Game Design Spec` --specifies--> `sector_data`  [INFERRED]
  docs/superpowers/specs/2026-11-26-defancedata-design.md → scripts/autoload/sector_data.gd
- `audio_manager` --uses_autoload--> `save_manager`  [EXTRACTED]
  scripts/autoload/audio_manager.gd → scripts/autoload/save_manager.gd
- `game_controller` --uses_autoload--> `audio_manager`  [EXTRACTED]
  scripts/game/game_controller.gd → scripts/autoload/audio_manager.gd
- `main_menu` --uses_autoload--> `audio_manager`  [EXTRACTED]
  scripts/ui/main_menu.gd → scripts/autoload/audio_manager.gd
- `sector_platter_selector` --uses_autoload--> `audio_manager`  [EXTRACTED]
  scripts/ui/sector_platter_selector.gd → scripts/autoload/audio_manager.gd

## Import Cycles
- None detected.

## Communities (7 total, 2 thin omitted)

### Community 1 - "Menus & Sector Selector"
Cohesion: 0.18
Nodes (7): Game Design Spec, sector_data, test_player_flow, main_menu, sector_platter_selector, signal sector_activated, signal sector_selected

### Community 2 - "Combat & HDD Map Loop"
Cohesion: 0.20
Nodes (3): audio_manager, projectile, tower

### Community 4 - "Hardware Skill Tree"
Cohesion: 0.20
Nodes (5): localization_manager, signal locale_changed, skill_tree_ui, signal closed, splash

### Community 5 - "Combat & HDD Map Loop"
Cohesion: 0.33
Nodes (4): game_controller, hdd_map, signal slot_selected, ui_theme

### Community 6 - "Combat & HDD Map Loop"
Cohesion: 0.29
Nodes (4): virus, signal died, signal reached_core, signal spawn_minion

## Knowledge Gaps
- **10 isolated node(s):** `signal locale_changed`, `signal tree_updated`, `signal slot_selected`, `signal died`, `signal reached_core` (+5 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 57 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `save_manager` connect `Combat & HDD Map Loop` to `Menus & Sector Selector`, `Combat & HDD Map Loop`, `Hardware Skill Tree`, `Hardware Skill Tree`, `Combat & HDD Map Loop`?**
  _High betweenness centrality (0.437) - this node is a cross-community bridge._
- **What connects `signal locale_changed`, `signal tree_updated`, `signal slot_selected` to the rest of the system?**
  _10 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Combat & HDD Map Loop` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._
- **Why does `game_controller` connect `Combat & HDD Map Loop` to `Combat & HDD Map Loop`, `Menus & Sector Selector`, `Combat & HDD Map Loop`, `Hardware Skill Tree`, `Hardware Skill Tree`, `Combat & HDD Map Loop`?**
  _High betweenness centrality (0.303) - this node is a cross-community bridge._
- **Why does `skill_tree_manager` connect `Hardware Skill Tree` to `Combat & HDD Map Loop`, `Menus & Sector Selector`, `Hardware Skill Tree`, `Combat & HDD Map Loop`?**
  _High betweenness centrality (0.264) - this node is a cross-community bridge._