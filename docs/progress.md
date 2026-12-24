# Milestones and current handoff

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Current handoff

Phase 13 (`P13-T001`, `P13-T002`, QA-13 exit check) verified on 2026-12-24 — **MVP milestone (P11–P13) complete.** **28 of 50 implementation tasks verified.** Next unblocked task: `P14-T001` (Art — rigged Blender worker & modular building/army LODs) in [the backlog](development_tasks.md). Git remote `origin` (`https://github.com/sandon33/RiverStandard.git`) initialized; push after every completed phase.


| Milestone | Phases | First-pass days | State |
|---|---|---|---|
| Prototype | P00–P04 | 17 | Complete (2026-12-24) |
| Slice | P05–P10 | 26 | Complete (2026-12-24) |
| MVP | P11–P13 | 12 | Complete (2026-12-24) |
| Alpha | P14–P18 | 44 | Open |
| Persistence | P19–P19 | 5 | Open |
| Optional network | P20–P20 | 12 | Open |
| Beta | P21–P22 | 14 | Open |
| Launch | P23–P23 | 3 | Open |
| Support rehearsal | P24–P24 | 2 | Open |

## Evidence log

Append a row after each run. Mark a task passed only with observed results. Count completed checkboxes at handoff.

| Task | Build | Seed | Actual result | Evidence | Next action |
|---|---|---|---|---|---|
| P00-T001 | Godot 4.8.stable.official.6b1d9928d / Blender 5.2.4 LTS | — | `project.godot` inspected (`Vasu`, Forward Plus, D3D12, Jolt Physics, no main scene, 0 scenes/scripts, 1 asset `icon.svg`). Not a git repo. Repeated `get_project_info` and `get_objects_summary` returned identical counts with no duplicates. | `project.godot`, `docs/mcp_setup.md` | Start P01-T001 |
| P00-T002 | Godot 4.8.stable.official.6b1d9928d / Blender 5.2.4 LTS | — | Both MCP servers live. Exported 2 m cube (`QA00_TestCube`) as GLB Y-up, imported in Godot headless, verified `size=(2.0, 2.0, 2.0)`, `min_y=0.0`, `max_y=2.0`. Scratch scene `scenes/qa00_cube_check.tscn` created with `Node3D` root and `Marker3D` child `TestMarker`, verified on disk, then removed test files. | `scratch/qa00_godot.log` | Start P01-T001 |
| P01-T001 | Godot 4.8.stable.official.6b1d9928d | 41 | Created `scenes/Match.tscn` (`Match` root with `Terrain`, `Entities`, `CameraRig`, `Effects`, `HUD` CanvasLayer) and set as `run/main_scene`. Created immutable `UnitDef`, `BuildingDef`, and locked `Definitions` (5 units, 8 buildings matching `balancing.md`). Fixed repeated `load_defaults()` reassigning read-only dicts instead of `.clear()`. | `tests/qa01_foundation_test.gd` | P01-T002 |
| P01-T002 | Godot 4.8.stable.official.6b1d9928d | 41 | `MatchController` 50 ms fixed clock ran 600 ticks in 30.0 simulated seconds; pause halted ticks; `restart()` preserved seed 41 and reset tick, sim time, entities, and `next_entity_id` to 1. Zero errors/warnings. | `tests/qa01_foundation_test.gd` | Start P02-T001 |
| P02-T001 | Godot 4.8.stable.official.6b1d9928d | 41 | Implemented `CameraRig` (WASD pan, Q/E rotate, wheel zoom clamped 14–52 m, focus) and `MatchInput` (drag-box selection, Ctrl+1..9 control groups, Space center, UI click-through blocking). Drag selected 12 friendly actors, excluded enemy, recalled after panning away. | `tests/qa02_controls_test.gd` | P02-T002 |
| P02-T002 | Godot 4.8.stable.official.6b1d9928d | 41 | Added `CommandQueue` (sorted by tick/issuer/seq, rejects duplicate sequence & foreign actors) and minimal dark-walnut `SelectionPanel` HUD showing `Selected: 12` with `Center` button. Restart clears selection, groups, and queue. QA-01 regression passed. | `tests/qa02_controls_test.gd`, `tests/qa01_foundation_test.gd` | Start P03-T001 |
| P03-T001 | Godot 4.8.stable.official.6b1d9928d | 41 | Implemented `NavGrid` (`scripts/grid.gd`): 96×96 (2 m/cell), `DRY`/`WATER`/`FORD`, atomic whole-footprint reservation/release, `passability_revision`, flood-fill, and 8-neighbour A* forbidding diagonal corner cutting. Verified wall routing and repeated seed 41 determinism. | `tests/qa03_grid_test.gd` | P03-T002 |
| P03-T002 | Godot 4.8.stable.official.6b1d9928d | 0–99 | Implemented `TwinFordsGenerator` (`scripts/sim/map_generator.gd`) with 180° mirroring, river cols 45–50, ford rows 24–29 & 66–71, standard sites `(43,27)`/`(52,68)`, 60 mirrored resources, and route parity check. 100/100 seeds reachable with 0 fallbacks. QA-02 & QA-01 regressions passed. | `tests/qa03_grid_test.gd` | Start P04-T001 |
| P04-T001 | Godot 4.8.stable.official.6b1d9928d | 41 | Implemented `MovementSystem.allocate_formation_slots` (`LINE`, `COLUMN`, `SQUARE`) mapping 12 units to unique walkable cells. Repeated calls deterministic with 12/12 unique cells. | `tests/qa04_movement_test.gd` | P04-T002 |
| P04-T002 | Godot 4.8.stable.official.6b1d9928d | 41 | Squads compress to `COLUMN` inside fords and restore `LINE` on exit (Z-spread > X-spread). Both north & south ford crossings completed in **18.7 s** (limit 90 s) with **0 blocked-cell entries**. Full Prototype regressions (`QA-03`, `QA-02`, `QA-01`) passed. | `tests/qa04_movement_test.gd` | Start P05-T001 |
| P05-T001 | Godot 4.8.stable.official.6b1d9928d / Blender 5.2.4 LTS | — | Implemented `EconomySystem` (`scripts/economy.gd`) with source interaction slots (3rd worker rejected when 2 slots full), fractional cargo preservation, and type-switch deposit rule. Exported matte low-poly `U01` worker (`1.75 m`, 2 material slots, grounded at Y=0) from `art_source/units/U01_worker.blend` to `assets/models/units/U01.glb`. | `tests/qa05_economy_test.gd` | P05-T002 |
| P05-T002 | Godot 4.8.stable.official.6b1d9928d | — | Controlled 120 s fixture (6 m each way, 2 slots) deposited **160 wood** in 16 single-transaction deposit events; duplicate receipt ignored; depot removal redirected returning worker with 10 wood cargo intact to backup depot. QA-04 regression passed. | `tests/qa05_economy_test.gd` | Start P06-T001 |
| P06-T001 | Godot 4.8.stable.official.6b1d9928d | — | Implemented `ConstructionSystem` (`scripts/sim/construction.gd`) with quarter-turn footprint rotation and preview validation (`out_of_bounds`, `not_dry_land`, `not_visible`, `footprint_blocked`, insufficient cost). Added `scenes/Foundation.tscn` + `FoundationView` (`Stakes`/`Frame`/`Finished`). | `tests/qa06_construction_test.gd` | P06-T002 |
| P06-T002 | Godot 4.8.stable.official.6b1d9928d | — | Atomic cost/cell placement, 1–3 builder speed scaling, 0/33/100 stage transitions, **quarter-built yard cancel refunded 75 wood and freed all 9 cells**, enemy destruction refunded 0 and freed all 9 cells. QA-05 regression passed. | `tests/qa06_construction_test.gd` | Start P07-T001 |
| P07-T001 | Godot 4.8.stable.official.6b1d9928d | 41 | Implemented `ProductionSystem` (`scripts/production.gd`): 5-slot queue, atomic pop/cost escrow, full refund on unstarted cancel, floored unbuilt refund on active cancel, zero-refund pop release on producer destruction. | `tests/qa07_production_test.gd` | P07-T002 |
| P07-T002 | Godot 4.8.stable.official.6b1d9928d | 41 | Surrounded yard held paid guard with `blocked_exit=true` and spawned 0 units; clearing 1 exit released **exactly 1 paid unit** at nearest cell to rally with no duplicate spawn. QA-06 regression passed. | `tests/qa07_production_test.gd` | Start P08-T001 |
| P08-T001 | Godot 4.8.stable.official.6b1d9928d | 41 | Implemented `CombatSystem` (`scripts/combat.gd`): `max(1, base+bonus-armor)` damage formula, persistent cooldowns across target switches, simultaneous damage resolution before deaths. Bow vs Guard = 8 dmg; Guard vs Rider = 15 dmg. | `tests/qa08_combat_test.gd` | P08-T002 |
| P08-T002 | Godot 4.8.stable.official.6b1d9928d | 41 | Added 18 m/s aimed projectiles (0.6 m hit radius, dodgeable, single shot ID). **12 stationary bow shots killed guard, last shot at 22.0 s**; sidestepping rider took 0 dmg; **simultaneous hall losses drew**. QA-07 regression passed. | `tests/qa08_combat_test.gd` | Start P09-T001 |
| P09-T001 | Godot 4.8.stable.official.6b1d9928d | 41 | Implemented `GovernorAI` (`scripts/governor.gd`): Easy 4s / Standard 2s / Hard 1s ranked planner (defense, housing reserve, worker cap, yard build, 2:1 guard/bow ratio, rejection reason logging). | `tests/qa09_governor_test.gd` | P09-T002 |
| P09-T002 | Godot 4.8.stable.official.6b1d9928d | 41 | Standard AI on seed 41 built yard, trained **5 guards & 3 bows**, scouted both crossings, and issued a **reachable raid at 222.3 s** (limit 720 s), keeping 2 defenders home. QA-08 regression passed. | `tests/qa09_governor_test.gd` | Start P10-T001 |
| P10-T001 | Godot 4.8.stable.official.6b1d9928d | — | Implemented `VisionSystem` (`scripts/vision.gd`) with explored/current masks, ridge line-of-sight blocking, immediate dead-observer removal, dated structure silhouettes, and `shaders/fog.gdshader`. | `tests/qa10_vision_test.gd` | P10-T002 |
| P10-T002 | Godot 4.8.stable.official.6b1d9928d | — | Single-source `get_permitted_view()` confirmed **hidden enemy squad absent from hover, audio, minimap, and target list** before crossing boundary and visible after; dead observer removed moving unit immediately while retaining structure silhouette (`last_seen_tick=10`). QA-09 regression passed. | `tests/qa10_vision_test.gd` | Start P11-T001 |
| P11-T001 | Godot 4.8.stable.official.6b1d9928d | — | Added `DoctrineDef`, `resources/doctrine.tres`, and `ResearchSystem` (`scripts/sim/research.gd`) with mutual exclusion between `deep_baskets` and `drill_ground`, pending lock, and cancel refund clearing pending choice. | `tests/qa11_research_test.gd` | P11-T002 |
| P11-T002 | Godot 4.8.stable.official.6b1d9928d | — | Serialized pending and completed doctrines; idempotent `applied_mods` guard ensured **repeated load (3×) granted +10 guard HP bonus exactly once** (`90 -> 100`). QA-10 regression passed. | `tests/qa11_research_test.gd` | Start P12-T001 |
| P12-T001 | Godot 4.8.stable.official.6b1d9928d | 41 | Added `CultureDef` (`scripts/sim/culture_def.gd`), `resources/league.tres` (`silt_league`), and `MatchBootstrap` (`scripts/sim/match_bootstrap.gd`) setting up mirrored Twin Fords skirmish for player 1 and AI player 2. | `tests/qa12_culture_test.gd` | P12-T002 |
| P12-T002 | Godot 4.8.stable.official.6b1d9928d | 41 | Verified repeated bootstrap creates zero duplicates: both sides start at tick 0 with **6 workers, 1 hall, 0 troops, 6/10 pop, and identical 200F/180W/50S/0G stock**. QA-11 regression passed. | `tests/qa12_culture_test.gd` | Start P13-T001 |
| P13-T001 | Godot 4.8.stable.official.6b1d9928d | 41–43 | Built `scenes/HUD.tscn` (Stocks, Age, Objectives, Minimap, Selection, Commands) and `SnapshotStore` (`scripts/sim/snapshot_store.gd`). Fixed root offset anchor bug caught by QA-13; verified **0 clipped panels at 1280×720**. | `tests/qa13_mvp_test.gd` | P13-T002 |
| P13-T002 | Godot 4.8.stable.official.6b1d9928d | 41–43 | Added `TutorialTracker` (out-of-order advance, dismiss, replay). Executed **3 complete matches** with mid-match save/reload restoring tick, stock, and pending doctrine cleanly. QA-12 regression passed. | `tests/qa13_mvp_test.gd` | Start P14-T001 |
