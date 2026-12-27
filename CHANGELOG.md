# Change history

## Villager animations

Added CarryWood, CarryStone, Build, Farm, Fishing and Death to all ten villagers. Idle workers approach new foundations. Completed plots supply 250 food each. Resource depletion now accumulates fractional gathering across ticks.


## Live villagers | 27 December 2026

New matches and restarts use ten villagers per side with embedded movement and resource-specific work clips.

## Villager pack | 27 December 2026

Added ten rigged villager variants, six clips each, animated tools, Blender sources and Godot preview checks.

## Oyster Reach HUD | 27 December 2026

Added centered stock counters, click-to-pan diamond minimap, speed switch, expandable construction tray and Menu with pause, settings and confirmed quit. Card artwork is rendered from local KayKit models by tests/render_hud_cards.gd. The windmill and second house represent the plot and stable.

## 0.5.7 · 2026-12-27 · Removed Blue Base Circles & Upgraded Smooth Entity Selection

- **Removed blue discs & flag ring (`scripts/view/entity_view_manager.gd`, `scripts/sim/match.gd`)**: Hid `team_disc` under all units/entities and removed the glowing blue `TorusMesh` ring beneath `RallyFlag_1`. The crisp golden `SelectionRing` still appears whenever an entity is selected.
- **Smooth terrain-aware selection (`scripts/input.gd`)**:
  - Updated `select_nearest_at()` and `select_in_screen_rect()` to project `pos.y = WorldMacroAdapter.get_terrain_height(pos.x, pos.z)` instead of `y = 0.0` (fixes missed clicks on undulating hills!).
  - Sampled multiple vertical body points (`feet`, `chest/mid`, `head/roof`) with generous pick radii (`48 px` units, `64 px` buildings, `78 px` Town Hall) and unit-over-building priority.
- **Verified**: Live D3D12 `tests/hud_reach.tscn` (**`HUD PASS true`**); visually inspected `docs/evidence/hud_reach/default.png` — clean, disc-free villagers and rally flag standing directly on the ground.

## 0.5.6 · 2026-12-27 · Upgraded All 6 Carry Props to Detailed Downloaded CC0 GLBs (+ CarryIron)

- **Downloaded 6 detailed CC0 1.0 Quaternius prop GLBs** into `assets/models/props/carry_items/` (with `source_info.json`): `Gold_Ingots.glb`, `Chest_Ingots.glb`, `Mineral.glb`, `Crate.glb`, `Rock_1.glb`, and `Logs.glb`.
- **Replaced simple box props in `tools/village_pack.py` (rebuilt all 10 villagers in Blender `5.2.4 LTS`, now **16 clips** each)**:
  - `CarryWood` → `Logs.glb`
  - `CarryStone` → `Mineral.glb` (limestone tint)
  - `CarryGold` → `Gold_Ingots.glb` (metallic gold)
  - `CarryCopper` → `Gold_Ingots.glb` (metallic copper)
  - `CarryIron` (**new clip**) → `Gold_Ingots.glb` (metallic forged iron)
  - `CarryFoodBox` → `Crate.glb`
- **Runtime wiring (`scripts/view/entity_view_manager.gd`)**: Added `CarryIron` dispatch + `LOOP_LINEAR`.
- **Verified**: Re-imported in Godot `4.8`; verified **`10/10 OK | total_clips=16 | missing=0`** and visually inspected live D3D12 6-pose showcase `docs/evidence/villagers/carry_all_6_detailed.png`.

## 0.5.5 · 2026-12-27 · Added CarryGold, CarryCopper & CarryFoodBox to All 10 Villagers

- **3 new animations + 3D held props (`tools/village_pack.py`, rebuilt via Blender `5.2.4 LTS`)** across all 10 villager GLBs (`F01_Martha`..`F05_Ada`, `M01_Edwin`..`M05_Alden`, now **15 clips** each):
  - **`CarryGold`** (`40` frames / `1.37 s`) — shimmering gold bar & nuggets.
  - **`CarryCopper`** (`40` frames / `1.37 s`) — warm copper ore chunks with patina accent (spelling normalized from `CarryCppper`).
  - **`CarryFoodBox`** (`36` frames / `1.23 s`) — wooden food crate filled with apples & bread/wheat (spacing normalized from `Carry FoodBox`).
- **Runtime wiring (`scripts/view/entity_view_manager.gd`)**: Dispatched `CarryGold`, `CarryCopper`, and `CarryFoodBox` based on worker cargo type and enabled `LOOP_LINEAR` on all 3.
- **Verified**: Re-imported all 10 GLBs in Godot `4.8`; verified **`10/10 OK | total_clips=15 | missing=0`** and visually inspected live D3D12 preview `docs/evidence/villagers/carry_gold_copper_foodbox.png`.

## 0.5.4 · 2026-12-27 · Fixed Missing 3D Models for Plot, Tower, Stable & Workshop

- **Replaced white placeholder boxes (`scripts/view/entity_view_manager.gd`)**: Added the 4 missing KayKit Medieval team-colored GLTFs matching the Build Cards to both `_buildings_blue` and `_buildings_red`:
  - `plot` → `building_windmill_*.gltf`
  - `tower` → `building_tower_A_*.gltf`
  - `stable` → `building_home_B_*.gltf`
  - `workshop` → `building_blacksmith_*.gltf`
  - Tuned footprint scales (`hall 7.2`, `yard/stable/workshop 6.0`, `tower 4.0`, `house 4.2`, `depot/plot 4.6`).
- **Added missing build unlocks (`resources/league.tres`)**: Added `&"stable"` and `&"workshop"` to `allowed_buildings`.
- **Verified**: Live D3D12 `tools/verify_all_buildings.gd` (**`placed=7/7 placeholders=0`**); visually inspected `docs/evidence/hud_reach/all_7_buildings.png`. Note: `Tower` requires `60 Wood + 80 Stone` while match start gives `180 Wood + 50 Stone` (gather 30 more Stone to build a Tower).

## 0.5.3 · 2026-12-27 · Switched HUD Icons to Crisp White WoldUI Lucide Icons

- **Used `WoldIcons.texture(...)` (`addons/woldui/core/wold_icons.gd`, 1,848 bundled white Lucide icons, ISC license)** in `scripts/view/runtime_hud.gd` (`_glyph()` / `WOLD_ICONS`):
  - Top-right `Menu`: `menu`.
  - Bottom-center dock: `map`, `users`, `hammer`, `flag`, `book-open`.
  - Build category tabs: `grid-2x2`, `house`, `wheat`, `shield`, `wrench`, `x`.
- **Verified**: Live D3D12 `tests/hud_reach.tscn` (**`HUD PASS true`**); visually inspected `docs/evidence/hud_reach/default.png` and `docs/evidence/hud_reach/build.png`.

## 0.5.2 · 2026-12-27 · Upgraded HUD Toolbar, Menu & Build-Tab Icons

- **Downloaded & styled 5 free Game-icons.net SVGs (CC BY 3.0)** into `assets/ui/icons/ui/` with `source_info_gameicons.json`: `map_icon.svg`, `build_icon.svg` (crossed axes), `menu_icon.svg`, `close_icon.svg`, and `all_icon.svg` (castle), styled warm gold (`#f0c86e`) with dark espresso outline (`#2a1d10`) to match the HUD's painted medieval aesthetic.
- **Replaced flat white procedural SVG outlines in `scripts/view/runtime_hud.gd` (`_glyph()` / `ICON_FILES`)**:
  - Top-right `Menu` → painted gold `gear.png`.
  - Bottom-center dock: `Map` → `map_icon.svg`, `Commands` → `population.png`, `Build` → `build_icon.svg`, `Rally` → `rally.png`, `Advancement` → `scroll.png`.
  - Build category tabs: `All` → `all_icon.svg`, `Housing` → `house.png`, `Economy` → `food_wheat.png`, `Military` → `armor.png`, `Industry` → `yard.png`, `Close` → `close_icon.svg`.
- **Verified**: Live D3D12 `tests/hud_reach.tscn` (**`HUD PASS true`**); visually inspected `docs/evidence/hud_reach/default.png` and `docs/evidence/hud_reach/build.png`.

## Oyster Reach | 27 December 2026

Replaced the default battlefield with a 768 m coastal valley, inland ridges, a walkable summit, a winding river with two fords and two working fisheries. Reduced grid spacing to 0.5 m, tightened building footprints, scaled unit models, aligned picking and fog with elevation, and routed gatherers around blocked terrain. Corrected the per-cell movement speed bonus.

[Project index](gameplan.md) · Revision 0.1 · Design proposal

## 0.5.1 · 2026-12-26 · Real ViviWorldGen Pipeline & Realistic Leafy Trees Only

- **Genuine `ViviWorldGen` generation (`scripts/sim/world_macro_adapter.gd`)**: Replaced stub metadata with real `vWorldGenerator.generate(match_seed)` (`1600` Voronoi cells, `1024×1024` world, continents, rivers, precipitation, biomes) rasterized into fast `64×64` O(1) height & moisture lookup tables driving the 4× (`384 × 384 m`) terrain relief and forest moss PBR blend.
- **Removed all low-poly cone/sphere trees (`scripts/view/terrain_renderer.gd`)**: Replaced every Quaternius low-poly tree (`Resource_PineTree`, `Resource_PineTree_Group`, `Resource_Tree1`, `Resource_Tree2`) across both gatherable forests (124 trees) and scenic vista forests (170+ trees) with tall realistic leafy multi-branch trees (`tree-01..03` variants).
- **Verified**: Live D3D12 `tests/e2e_playable_test.gd` (**PASS: E2E TEST 01–TEST 12**, `1920×1009`) and all 5 refreshed D3D12 showcase captures inspected under `docs/evidence/map_update_v1/` (zero low-poly cone/sphere trees, real ViviWorldGen relief/moisture blending, 5 mines, winding river, ships).

## 0.5.0 · 2026-12-26 · MapUpdateV1: 4× Coastal Valley, Multi-Layer PBR Terrain, 5 Mine Sites & Tall Forests

- **Plugins enabled (`project.godot`)**: Enabled `lowland_forge`, `simplegrasstextured`, `terrain_texture_browser`, and `viviWorldGen`.
- **16 fresh CC0 1.0 assets downloaded (`assets/models/resources/quaternius_map_v1/`)**: Tall pines (`Resource_PineTree`, `Resource_PineTree_Group`), broadleaf trees (`Resource_Tree1`, `Resource_Tree2`), mines & ore rocks (`Mine`, `Resource_Gold_1/2`, `Resource_Rock_1/2`, `Rock_Group`), mountain peaks (`MountainLarge_Single`, `Mountain_Group_1/2`), coastal wooden dock (`Dock_FirstAge`), and medieval ships (`Sail_ship`, `Viking_boat`) with `source_info.json`.
- **4× map expansion (`192 × 192` cells = `384 × 384 m` playable / `~604 × 604 m` scenic vista)**:
  - Expanded `NavGrid`, `VisionSystem`, `FogOverlay`, `CameraRig` (`MAX_HEIGHT_M = 84 m`, clamped bounds), and `TwinFordsGenerator`.
  - Added `scripts/sim/world_macro_adapter.gd` as the single source of truth for terrain height, organic winding S-curve river, dirt roads, western ocean coastline, and northern mountain rim.
  - Updated `EntityViewManager`, `MatchController` (campfires & rally flag), and `TerrainRenderer` to ground every entity flush on `WorldMacroAdapter.get_terrain_height(x, z)`.
- **5 distinct mine sites (`scripts/sim/map_generator.gd`, `scripts/economy.gd`, `scripts/view/terrain_renderer.gd`)**: Added mirrored **Copper, Iron, Stone, Gold, and Sulfur** deposits with `Mine.glb`/rock silhouettes, mineral-tinted boulders, rocky scree ground pads, and gather rates in `EconomySystem`.
- **Multi-layer PBR terrain & water shaders**:
  - `shaders/coastal_terrain.gdshader` blends **all 8 bundled PBR sets** from `addons/terrain_texture_browser/samples/` (`Grass1`, `Grass3`, `Ground1`, `Ground5`, `Dirt2`, `Sand1`, `Rocks3`, `Rocks6`) + 3 normal maps via height, triplanar slope, dirt-road spline, shore/sand mask, mine-pad mask, and forest moss mask.
  - `shaders/coastal_water.gdshader` renders smooth multi-directional wave ripples, Fresnel sky sheen, shallow-to-deep turquoise/slate gradient, and sunlit crest highlights.
- **Dense tall forests, grass & live winding minimap**: Scattered 170+ tall scenic pines (`8.5–13.5×`), 42+ coastal/valley rock groups, 600 MultiMesh meadow grass tufts, 124 gatherable trees, mountain peaks, wooden pier, Sail ship, and Viking boat. Updated `scripts/view/minimap_view.gd` to render the actual winding river, coastal sea, and shifted ford crossings.
- **Verified**: `tests/hud_buttons_test.gd` (**PASS**), live D3D12 `tests/e2e_playable_test.gd` (**PASS: E2E TEST 01–TEST 12**, `1920×1009`), and 5 live D3D12 showcase captures inspected under `docs/evidence/map_update_v1/` (`01_settlement_plaza.png`, `02_valley_river_fords.png`, `03_coast_pier_ships.png`, `04_mountain_backdrop.png`, `05_mine_sites.png`).

## 0.4.6 · 2026-12-26 · Continuous Village Settler Migration Up to Max Pop Cap

- **Continuous settler migration (`scripts/sim/match.gd`)**: Once a House is placed, `_settler_migration_active` triggers `_step_settler_migration()` every `4.0 s` to queue settlers one by one from the Town Hall (each taking `1.5 s` and walking straight to the gather-point flag) until population reaches the full housing cap (e.g. `15/15`, or higher as more houses are built). Resets cleanly on restart so matches still start calmly at `6/10`.
- **Live HUD migration banner (`scripts/view/runtime_hud.gd`)**: Connected `_match.hud_message` to `_show_status` so players see `"Settler moving to the village... (X/15)"` as each settler arrives.
- **Verified**: `tests/hud_buttons_test.gd` (**PASS**) and live D3D12 `tests/e2e_playable_test.gd` (**PASS: E2E TEST 01–TEST 12**, `1920×1009`); visually inspected `docs/evidence/phase_33/03_house_and_new_worker.png` (`"Settler moving to the village... (15/15)"`, `11/15` climbing toward `15/15`, settlers gathering at the flag).

## 0.4.5 · 2026-12-26 · AoE-Style Gather Point (Rally Flag) & House Settler Auto-Spawn

- **Gather point system & 3D waving flag (`scripts/sim/match.gd`)**:
  - Added `rally_points` defaulting to each Town Hall's campfire plaza on **start and restart**.
  - Added `_spawn_rally_flags()` creating an AoE-style 3D gold-poled blue waving pennant (`RallyFlag_1`) with a glowing ground marker ring.
  - Added `set_rally_point(owner_id, world_pos)` to update all owned producers and reposition the 3D flag immediately.
  - Newly spawned units automatically walk to the gather point (joining the round inward-facing circle when near the campfire, or spreading around the flag elsewhere).
- **Auto-spawn settler on House placement (`scripts/sim/match.gd`)**: Placing a House (`&"house"`) automatically queues a free settler from the Town Hall (`_enqueue_house_settler()`, `1.5 s` spawn time) that emerges and walks directly to the gather point.
- **HUD Flag button & targeting mode (`scenes/Match.tscn`, `scripts/view/runtime_hud.gd`, `scripts/input.gd`)**:
  - Added `RallyBtn` using `assets/ui/icons/ui/rally.png` (`62×62`, zero hotkey badge) to `CommandCard/.../Grid` (5 columns).
  - Left-clicking ground in gather-point mode (or right-clicking ground when only the Town Hall is selected) sets the gather point; right-click / Esc cancels.
- **Verified**: `tests/hud_buttons_test.gd` (**PASS**, including new `RallyBtn`, `RallyFlag_1`, campfire default, and house-spawns-settler checks) and live D3D12 `tests/e2e_playable_test.gd` (**PASS: E2E TEST 01–TEST 12**, `1920×1009`); visually inspected `docs/evidence/phase_33/03_house_and_new_worker.png` (`8/15` pop, crisp flag icon in HUD, waving 3D flag at campfire, settlers gathered around it).

## 0.4.4 · 2026-12-26 · Enlarged Vision / Illuminated Radius

- **Larger building vision radii (`scripts/sim/match_bootstrap.gd`, `scripts/sim/match.gd`)**: Increased Town Hall sight from `16 m` → `30 m`, Watch Tower `16 m` → `26 m`, Yard/Stable/Workshop/Depot `12 m` → `22 m`, and House/Plot `10 m` → `18 m`.
- **Larger unit vision radii (`scripts/sim/definitions.gd`)**: Increased Worker `8 m` → `14 m`, Guard `10 m` → `16 m`, Bow/Rider `14 m` → `20 m`, Ram `8 m` → `12 m`.
- **Verified**: Live D3D12 `tests/e2e_playable_test.gd` (**PASS: E2E TEST 01–TEST 12**, `1920×1009`); visually inspected `docs/evidence/phase_33/03_house_and_new_worker.png` — wide, bright illuminated area across the settlement and placed House.

## 0.4.3 · 2026-12-26 · Reveal Fog of War Around Newly Placed Buildings

- **Vision registration on build (`scripts/sim/match.gd`)**: `issue_build()` now calls `vision.register_observer(bid, owner_id, center_cell, _building_sight_m(building_id))` (`16 m` hall/tower, `12 m` yard/stable/workshop/depot, `10 m` house/plot) so newly placed buildings immediately clear the dark fog-of-war around them. Destroyed buildings already clear their observer in `_remove_entity()`.
- **Instant fog overlay refresh (`scripts/view/fog_overlay.gd`)**: Connected `entity_spawned` and `entity_removed` to `_refresh_now()` so the fog texture updates immediately upon placement or removal without waiting for the 4-tick interval.
- **Verified**: Live D3D12 `tests/e2e_playable_test.gd` (**PASS: E2E TEST 01–TEST 12**, `1920×1009`); visually inspected `docs/evidence/phase_33/03_house_and_new_worker.png` — placed House and surrounding terrain/trees are fully lit with no darkness around them.

## 0.4.2 · 2026-12-26 · Campfire Black Smoke Removed & Repositioned Away from City Hall

- **Black smoke disabled (`scripts/sim/match.gd`)**: Set `smoke = 0` and `smoke_opacity = 0.0` on the spawned Pyrolux `fire_campfire.tscn` instance so flames emit clean warm glow without dark smoke plumes (leaving `addons/pyrolux_fx/` plugin files untouched).
- **Moved campfire farther from City Hall (`scripts/sim/match_bootstrap.gd`)**: Updated `fire_offset` from `Vector3(0.0, 0.0, 7.6)` to `Vector3(0.0, 0.0, 10.2)` (`-10.2` for P2) as marked in screenshot; all 6 starting villagers continue to gather in a round circle (`r = 2.7 m`) facing inward toward the fire.
- **Verified**: Live D3D12 `tests/e2e_playable_test.gd` (**PASS: E2E TEST 01–TEST 12**, `1920×1009`); visually inspected `docs/evidence/phase_33/03_house_and_new_worker.png` (zero black smoke, clean warm flame glow, proper spacing from City Hall gate).

## 0.4.1 · 2026-12-26 · Smaller Campfire & Round Inward-Facing Circle Formation

- **Smaller cozy campfire (`scripts/sim/match.gd`)**: Scaled `bonfire.glb` to `0.62×`, Pyrolux `fire_campfire.tscn` to `0.55×` (`y = 0.14`), and warm `OmniLight3D` to `energy = 1.7` / `omni_range = 7.5 m`.
- **Round formation facing the fire**:
  - `scripts/sim/match.gd` (`_gather_workers_at_campfire()`): assigns each starting worker an evenly spaced circle slot (`radius = 2.7 m`) around the campfire on start and restart.
  - `scripts/view/entity_view_manager.gd`: when idling within `4.6 m` of the team campfire, smoothly rotates units inward (`lerp_angle`) to face the flames.
- **Verified**: Live D3D12 `tests/e2e_playable_test.gd` (**PASS TEST 01–TEST 12**, `1920×1009` screenshot visually verified) and `tests/move_speed_regression_test.gd` (**PASS**, exact `2.20 m/s`).

## 0.4.0 · 2026-12-26 · Pyrolux Lite Campfire VFX & Spawn-to-Campfire Gathering

- **Campfire prop downloaded (CC0 1.0)**: Added `assets/models/props/quaternius_cc0/bonfire.glb` (29.9 KB, Quaternius Medieval Village Pack via `trebeljahr/quaternius-showcase`) with `source_info.json` and `LICENSES.txt` updated.
- **PYROLUX Lite VFX wired near City Hall**: Updated `scripts/sim/match.gd` (`_spawn_campfires()`) to place `bonfire.glb` + `addons/pyrolux_fx/presets/3d/fire_campfire.tscn` + warm flickering `OmniLight3D` (`#ff9e3d`, range `11 m`) outside each City Hall on both start and restart (clearing previous nodes so zero duplicates occur).
- **Gameplay updated (start & restart)**:
  - `scripts/sim/match_bootstrap.gd`: spawns all 6 starting workers directly outside the City Hall gate (`hall_world ± 4.2 m`).
  - `scripts/sim/match.gd` (`_gather_workers_at_campfire()`): automatically sends Player 1's starting workers from the City Hall gate to gather around the campfire (`Formation.SQUARE`) on both start and restart.
- **Verified**:
  - Live D3D12 `tests/e2e_playable_test.gd` — **PASS TEST 01–TEST 12** (`1920×1009` screenshots visually verified showing Pyrolux flames, smoke, warm light glow, and villagers gathered around the fire!).
  - Updated `tests/move_speed_regression_test.gd` to count groups containing the selected worker (`worker_groups=1`, exact `2.20 m/s`).

## 0.3.9 · 2026-12-26 · Fixed Repeated Right-Click Speed Stacking Bug

- **Root cause fixed**: `MovementSystem.issue_group_move()` added reassigned units to a new group in `_groups` without removing them from previous groups, so `step()` moved the same unit `N` times per tick after `N` right-clicks (e.g., `5` clicks → `5×` speed) and leaked stale groups forever.
- **Fix (`scripts/movement.gd`)**:
  - Removes reassigned units from all previous groups and prunes emptied groups in `issue_group_move()`.
  - Added `if int(st.get("group_id", -1)) != int(gid): continue` double-safety guard inside `step()`.
- **Verified**:
  - Added `tests/move_speed_regression_test.gd` — **PASS**: after 10 consecutive right-click move orders, `step_dist = 0.1100 m` (exact `2.20 m/s`) and `active_groups = 1` (0 stale groups).
  - `tests/qa04_movement_test.gd` — **PASS** (`blocked_entries=0`).
  - Live D3D12 `tests/e2e_playable_test.gd` — **PASS TEST 01–TEST 12** (`1920×1009`).

## 0.3.8 · 2026-12-26 · Constant Walk Speed (Eliminated Gradual Speed Ramp-Up)

- **Root cause fixed**: `EntityViewManager._process()` previously computed `inst_speed = move_vec.length() / delta`, which spiked to `6.8 m/s` on 20 Hz tick frames, causing `_smooth_speed` EMA to gradually climb past `3.8` and switch mid-walk from `Walk` → `Jog_Fwd` (Run) while ramping `speed_scale` up to `1.35×`.
- **Fix**: Replaced frame-delta speed estimation in `scripts/view/entity_view_manager.gd` with the unit's true constant `Definitions.get_unit(def_id).speed_mps` (`2.2 m/s` worker, `3.0 m/s` guard). Workers now play steady `Walk` at constant `speed_scale = 1.0` from start to arrival (Run/Jog only for units with `speed_mps >= 3.6`). Kept smooth `lerp` position and `lerp_angle` yaw turning.
- **Verified**: Live D3D12 `tests/e2e_playable_test.gd` (**PASS TEST 01–TEST 12**, `1920×1009`, 0 errors).

## 0.3.7 · 2026-12-26 · Calm Standing Idle Pose (Narrow Stance & Arms at Sides)

- **Root cause fixed**: Measured `AnimationLibrary_Godot_Standard.glb`'s raw Idle clips (`Idle`, `Idle_Talking`, `Idle_Torch`, `Sword_Idle`) — all had a wide `0.532 m` foot spread (vs `0.178 m` neutral `A_TPose`) and lifted arms (`0.668 m` hand spread).
- **Fix**: Updated `tools/retarget_ual.gd` specifically for the `Idle` clip (leaving `Walk`, `Jog_Fwd`, `Sprint`, `Jump`, `Interact`, `Sword_Attack`, `Hit_Chest`, and `Death01` untouched):
  - Calmed legs (`DEF-thigh/shin/foot`) to natural shoulder-width stance (`slerp 0.14`).
  - Dropped horizontal upper arms straight down toward `-Y` (`Quaternion(from_dir, want_down)` with subtle breathing) and kept forearms/hands straight at rest relative to upper arm (zero lifted hands, zero bent elbows).
- **Visually verified close-up in D3D12**: All 5 villager rigs stand straight, calm, feet shoulder-width together, arms relaxed right beside thighs.
- **Verified**: `tests/anim_verify_test.gd` (**46/46 PASS**) and live D3D12 `tests/e2e_playable_test.gd` (**PASS TEST 01–TEST 12**, `1920×1009`).

## 0.3.6 · 2026-12-26 · Smooth 20 Hz→60+ FPS Worker Interpolation & Calibrated Walk Speed

- **Root cause fixed**: On 60+ FPS frames where a 20 Hz simulation tick fired, instantaneous speed spiked (`0.15 m / 0.016 s = 9.4 m/s`), falsely triggering `Jog_Fwd` (Run) instead of `Walk`, while `view.position = next_pos` snapped directly with zero interpolation.
- **Fixes (`godot-4-rts` skill applied)**:
  - `scripts/view/entity_view_manager.gd`: added smooth position `lerp` (`delta * 10.0`), smooth `lerp_angle` yaw turning, EMA-smoothed speed tracker (`_smooth_speed`), `Walk` for normal movement (Run/Jog only above `3.8 m/s`), and velocity-matched `ap.speed_scale` (`0.85` Idle, `1.0` Walk/Interact, scaled Run).
  - `scripts/sim/definitions.gd`: tuned `worker` movement speed from `3.0` → `2.2 m/s` for a calmer, more believable town-villager pace.
- **Verified**: `tests/anim_verify_test.gd` (**46/46 PASS**), live D3D12 `tests/e2e_playable_test.gd` (**PASS TEST 01–TEST 12**, `1920×1009`), and `tests/qa13_mvp_test.gd` (**PASS**).

## 0.3.5 · 2026-12-26 · World-Exact FK Retargeting Fix (Zero Twist / Zombie Arms)

- **Root cause fixed**: Quaternius `farmer_male` / `villager_*` / `worker_*` `Skeleton3D` nodes are rotated `-90°` on X (Blender Z-up legacy transform) while `AnimationLibrary_Godot_Standard.glb`'s `Skeleton3D` is `0°` (Y-up). The previous retargeter applied local rest-space deltas without transforming through each `Skeleton3D` node's world basis, causing backward-leaning torsos and floating zombie arms.
- **Exact FK fix**: Rewrote `tools/retarget_ual.gd` to sample true world-space animated forward kinematics at 30 fps (`G_dst_target = (G_src_now * G_src_rest^-1) * G_dst_rest`, propagated parent-to-child with `ual_world_q` and `ref_world_q`) and regenerated both `rts_villager_male_anims.tres` and `rts_villager_female_anims.tres` (14 clips each).
- **Visually verified close-up in D3D12**: Inspected `Idle`, `Walk`, `Jog_Fwd` (Run), and `Jump` across all 5 villager/worker rigs — upright posture, natural relaxed arms, clean bent-knee strides, and mid-air jump balance with zero twist.
- **Regression**: `tests/anim_verify_test.gd` (**46/46 PASS**) and live D3D12 `tests/e2e_playable_test.gd` (**PASS TEST 01–TEST 12**).

## 0.3.4 · 2026-12-26 · Fixed Idle/Walk/Run/Jump Animations Across All 6 Characters

- **Root causes fixed**:
  1. Female villager rigs (`villager_female_medieval.glb`, `worker_female.glb`) had a `94°` rest-pose delta twist when sharing the male library — updated `tools/retarget_ual.gd` to generate separate rest-matched libraries: `rts_villager_male_anims.tres` and `rts_villager_female_anims.tres`.
  2. Added missing **`Jump`, `Jump_Start`, `Jump_Land`, `Sprint`** clips (`14` total clips per library).
  3. Between 20 Hz simulation ticks, frame-delta position was `0` on intermediate frames, causing `EntityViewManager._process()` to constantly reset `Walk` back to `Idle`. Fixed with `0.28 s` movement hysteresis (`_move_hold`) plus `MovementSystem.get_unit_state(eid).arrived` tracking and one-shot playback hold (`play_unit_anim()`).
- **Verified**: Added `tests/anim_verify_test.gd` — **46/46 bone-motion assertions PASS** across all 6 playable characters (`farmer_male`, `villager_male_adventurer`, `worker_male`, `villager_female_medieval`, `worker_female`, `knight_guard`). Live D3D12 `tests/e2e_playable_test.gd` **PASS TEST 01–TEST 12** (`1920×1009`).

## 0.3.3 · 2026-12-26 · Universal Animation Library Retargeted & Live In-Game

- **Found & organized**: Moved installed `Godot/AnimationLibrary_Godot_Standard.glb` (6.67 MB, CC0 1.0, 46 clips / 53 `DEF-*` bones) and `License.txt` into `assets/animations/universal/`. Added `.gdignore` and `.gitignore` entries for unused root `Unity/`, `Unreal Engine/`, `Godot/`, and setup PNGs.
- **Retargeted 10 needed RTS clips**: Added `tools/retarget_ual.gd` and generated `assets/animations/universal/rts_villager_anims.tres` (`19` exact humanoid bone tracks per clip): `Idle`, `Walk`, `Jog_Fwd`, `Interact`, `Fixing_Kneeling`, `PickUp_Table`, `Sword_Idle`, `Sword_Attack`, `Hit_Chest`, `Death01`.
- **Wired live**: Updated `scripts/view/entity_view_manager.gd` to attach `rts_villager_anims.tres` via `UALPlayer` onto all 5 Quaternius villager/worker variants with staggered Idle start offsets (`ap.seek(...)`), smooth Walk/Jog/Interact switching, and `Sword_Idle`/`Idle` handling for guards.
- **MCP & Skills verified**: Godot MCP (`4.8.stable.official.6b1d9928d`) live, Blender MCP live, all Blender skills (`blender-core`, `blender-animation`, `blender-character-rigging`, etc.) and `asset-library-finder` verified installed (Marketplace returned 0 additional Godot/Blender skills).
- **Verification**: Live D3D12 `tests/e2e_playable_test.gd` **PASS TEST 01–TEST 12** (`1920×1009` screenshots visually verified, 0 script errors).

## 0.3.2 · 2026-12-26 · Medieval Villagers (Male & Female) Added In-Game

- **Downloaded & imported (CC0 1.0 Public Domain, zero attribution required)**:
  - `assets/models/units/quaternius_cc0/villager_female_medieval.glb` (793 KB — medieval dress/apron)
  - `assets/models/units/quaternius_cc0/villager_male_adventurer.glb` (1.24 MB — medieval tunic/boots)
- **Wired into town spawn**: Updated `scripts/view/entity_view_manager.gd` so the 6 starting villagers cycle across `farmer_male`, `villager_female_medieval`, `villager_male_adventurer`, `worker_female`, and `worker_male`, all using our relaxed-arm `Skeleton3D` Idle / Walk / Chop animation driver.
- **Note on Universal Animation Library**: `AnimationLibrary_Godot_Standard.glb` is still not present locally (`assets/animations/universal/`, `_inbox/`, or `Downloads`); it remains behind itch.io's click-through download page (`https://quaternius.itch.io/universal-animation-library`). Once placed in `assets/animations/universal/`, clips can be retargeted onto all humanoid characters.
- **Verification**: Live D3D12 `tests/e2e_playable_test.gd` **PASS TEST 01–TEST 12** (`1920×1009` screenshots visually verified).

## 0.3.1 · 2026-12-26 · Relaxed Worker Idle/Walk/Chop Pose Driver & UAL Drop-In

- **Added**: Procedural `Skeleton3D` animation driver (`_capture_skeleton_rig`, `_drive_procedural_pose`) in `scripts/view/entity_view_manager.gd` for `farmer_male.glb`, `worker_male.glb`, and `worker_female.glb` — relaxes T-pose arms naturally down along the torso (`relax_z = -1.18`), adds subtle Idle breathing, crisp Walk arm/leg swing, and Gathering chop swing.
- **Prepared Universal Animation Library folder**: Added `assets/animations/universal/README.md` with exact setup instructions for `AnimationLibrary_Godot_Standard.glb` (CC0 1.0, hosted on Quaternius itch.io — not indexed on the Godot Asset Library API).
- **Verified**: Live D3D12 `tests/e2e_playable_test.gd` **PASS TEST 01–TEST 12** (`1920×1009` screenshots visually verified).

## 0.3.0 · 2026-12-26 · Quaternius CC0 Default Town Workers & Animated Knight Guard

- **Downloaded & installed (Mode D, CC0 1.0 Public Domain, zero attribution required)**:
  - `assets/models/units/quaternius_cc0/farmer_male.glb` (683 KB)
  - `assets/models/units/quaternius_cc0/worker_male.glb` (658 KB)
  - `assets/models/units/quaternius_cc0/worker_female.glb` (754 KB)
  - `assets/models/units/quaternius_cc0/knight_guard.glb` (384 KB, 12 embedded animations: `Idle`, `Walking`, `Run`, `Run_swordAttack`, `Death`, etc.)
- **Wired into town spawn**: Updated `scripts/view/entity_view_manager.gd` so the **6 default starting workers** around the Town Hall render as real textured Quaternius CC0 farmers & workers at exact human scale (`Vector3.ONE`, grounded at `y = 0`), while Guards render as `knight_guard.glb`. Fixed `_pick_anim()` substring matching for `HumanArmature|*` animation clip names.
- **Verification**: Live D3D12 `tests/e2e_playable_test.gd` **PASS TEST 01–TEST 12** (`1920×1009` screenshots visually inspected). Updated `LICENSES.txt`, `source_info.json`, and rebuilt `docs/assets/asset_registry.json`.

## 0.2.9 · 2026-12-26 · KayKit Team Buildings & Rigged Animated Characters Live In-Game

- **Rigged & animated characters exported**: Exported `assets/mix/charactor/knight.blend` → `assets/models/units/U02_guard_rigged.glb` (actions: `Attack`, `Damaged`, `Die`, `Idle`, `Walk`) and `assets/mix/charactor/31/archer_version_3.blend` → `assets/models/units/U01_worker_rigged.glb` (actions: `Action`, `Attack`, `Die`, `Hit`, `Idle`, `Pose`, `Walk`) with normalized scales, armatures, skin weights, and NLA animation strips.
- **KayKit CC0 team-colored buildings wired live**: Updated `scripts/view/entity_view_manager.gd` to render team-colored KayKit Medieval buildings (`blue/` for Player 1, `red/` for Player 2) with automatic AABB footprint scaling & grounding:
  - `hall` → `building_castle_{blue,red}.gltf` (`7.2 m`)
  - `house` → `building_home_A_{blue,red}.gltf` (`4.2 m`)
  - `yard` → `building_barracks_{blue,red}.gltf` (`6.0 m`)
  - `depot` → `building_lumbermill_{blue,red}.gltf` (`4.6 m`)
- **Live unit animation & facing**: Units smoothly face their movement direction and play `Idle` / `Walk` / `Chop` / `Attack` clips automatically, with royal-blue/crimson silhouettes for instant team readability.
- **Verification**: Live D3D12 `tests/e2e_playable_test.gd` **PASS TEST 01–TEST 12** (`1920×1009` screenshots visually verified) and `tests/hud_buttons_test.gd` **PASS 11/11**.

## 0.2.8 · 2026-12-26 · Fresh CC0 Medieval RTS Asset Packs (KayKit)

- **Installed skill**: Added `asset-library-finder` under `.agents/skills/asset-library-finder/` with root set to `e:\WORK\GAME\Vasu\vasu` and all 7 reusable agent actions/prompts.
- **Downloaded & sorted (Mode D, CC0 1.0 Public Domain, zero attribution required)**:
  - `assets/models/buildings/kaykit_medieval/` — **93** glTF medieval buildings (blue, red, green, yellow, neutral: Castle/Hall, Houses, Barracks/Yard, Archery Range, Blacksmith, Lumbermill, Market, Mine, Tavern, Church, Watermill, Windmill, Well, Towers, Walls, Scaffolding/Stages).
  - `assets/models/resources/kaykit_medieval_env/` — **128** glTF environment/resource/tile props (trees, hills, rocks, bridges, roads, fences, clouds).
  - `assets/models/units/kaykit_adventurers/` — **32** glTF medieval weapons, shields, and props (`source_info.json` + `LICENSE.txt` preserved in each bundle).
- **Local ingestion hygiene**: Original archives archived safely to `_review/archive_originals/`; `_inbox/`, `_staging/`, `_review/` added to `.gitignore` with `.gdignore` files.
- **License & import**: Updated `LICENSES.txt`, verified Godot 4.8 headless `--import` (274 steps, exit code `0`, 0 errors), and rebuilt `docs/assets/asset_registry.json`.

## 0.2.7 · 2026-12-25 · Town Hall Asset Upgrade, Crisp Icons, No Hotkeys & Placement Ghost

- **New Town Hall 3D asset**: Extracted `barracks/barracks.blend` (CC-BY-SA 3.0, authors credited in `LICENSES.txt`) from `assets/mix/AOE Aseet/Isometric Building Pack.zip`, normalized to `8.4 m` footprint, exported to `assets/models/buildings/B01_hall_new.glb`, and wired PBR materials (terracotta roof, walnut beams, cream plaster, stone courtyard, wooden gates) in `scripts/view/entity_view_manager.gd`.
- **Sharper HUD icons**: Added `tools/asset_pipeline/polish_hud_icons.gd` to trim border artifacts, center on matching dark walnut background, upscale to crisp `128×128` (Lanczos + subtle sharpen), and re-imported all `19` HUD icons.
- **No HUD hotkey bindings**: Removed `Q/W/E/R` badge labels from `scenes/Match.tscn` and removed `Q/W/E/R` HUD hotkey handlers from `scripts/view/runtime_hud.gd`.
- **Interactive building placement**: Updated `scripts/input.gd` with live snapped 3D `PlacementGhost` preview (green valid / red blocked or unaffordable) for **House** and **Yard** — left-click places, right-click or Esc cancels.
- **Verified every UI button**: Added `tests/hud_buttons_test.gd` — **ALL 11 HUD button checks PASS** with zero script errors. Live D3D12 `tests/e2e_playable_test.gd` **PASS TEST 01–TEST 12** (`1920×1009` screenshots inspected).

## 0.2.6 · 2026-12-25 · Medieval Walnut-and-Gold RTS HUD Redesign

- **Icons extracted**: Updated `tools/asset_pipeline/extract_hud_icons.gd` and extracted/verified `15` clean borderless icons (`population`, `worker`, `guard`, `hall`, `house`, `yard`, `save`, `load`, `pause`, `restart`, `gear`, `armor`, `rally`, `banner_blue`, `scroll`) from `assets/mix/AoEicons/Medieval RTS Icon Atlas.png` into `assets/ui/icons/`.
- **HUD redesigned**: Rebuilt `scenes/Match.tscn` and `scripts/view/runtime_hud.gd` with espresso walnut + antique gold panels:
  - Top-left horizontal resource bar with icons (Food, Wood, Stone, Gold, Pop, Worker count, `I · Settlement`, match timer).
  - Compact objective pill underneath (`◇ Select an idle worker near your hall.`).
  - Top-right utility bar (faction banner, scroll, pause, gear) with collapsible `Advancement` (`I–IV`) panel.
  - Bottom-left unified Command + Selection card (`4×2` icon buttons with `Q/W/E/R` hotkey badges + dynamic portrait, green HP `ProgressBar`, armor badge, and `Center` button).
- **Circular minimap**: Rebuilt `scripts/view/minimap_view.gd` as a circular double-gold-rimmed Twin Fords minimap with forest canopy, meandering river, two sandy fords, fog-filtered player/enemy blips, camera viewport box, and `+`/`−` zoom buttons.
- **Registry updated**: `454` total files, `7` exact SHA-256 duplicate groups, `0` corrupt/empty, `0` warnings, `valid=True (0 errors)`.
- **Verification**: Real D3D12 `tests/e2e_playable_test.gd` **PASS TEST 01–TEST 12** (`1920×1009` rendered screenshots inspected in `docs/evidence/phase_29/`, `phase_30/`, `phase_33/`, `phase_41/`). Regression `tests/qa13_mvp_test.gd` **PASS** at `1280×720`.

## 0.2.5 · 2026-12-25 · Full Asset Inspection, 7-Zip & Icon Extraction

- **Installed**: `7-Zip 26.06` (`winget install --id 7zip.7zip`) so all `14` `.7z` archives are safely inspected read-only (`0` archive warnings).
- **Inspected (read-only `--disable-autoexec`)**: Added `tools/asset_pipeline/inspect_blends.py` and generated `docs/assets/blend_inspection.json` covering priority `.blend` models (`boar.blend` 1,144 tris / 3 anims, `doe.blend` 4,786 / 11 anims, `deer1.blend` 4,926 / 10 anims, `archer_version_3.blend` 621 / 7 anims, `knight.blend` 646 / 5 anims, `MONK.blend` 3,942 / 3 anims, `tree_stump.blend` 200, `rts_props.blend` 1,560, `windmill1.blend` 7,078, etc.).
- **Extracted**: Added `tools/asset_pipeline/extract_icons.gd` and extracted `8` Godot-imported resource PNG icons from `Medieval RTS Icon Atlas.png` into `assets/ui/icons/resources/` with `docs/assets/icon_manifest.json`.
- **Registry updated**: `439` total files, `7` exact SHA-256 duplicate groups, `0` corrupt/empty, `0` archive warnings, `valid=True (0 errors)`.

## 0.2.4 · 2026-12-25 · Asset Registry & Read-Only Pipeline

- **Added**: `tools/asset_pipeline/config.json` and `tools/asset_pipeline/main.py` (Python stdlib CLI supporting `scan`, `validate`, `catalog`, `search`, `all`).
- **Generated**: `docs/assets/asset_registry.json`, `asset_catalog.md`, `asset_licenses.md`, `asset_quality_report.md`, and `asset_processing_log.md`.
- **Safety**: Added `/assets/mix/` to `.gitignore` (raw 1.99 GB library excluded from git) and `assets/mix/.gdignore` (skipped by Godot importer). Zero source files moved, modified, deleted, or executed.
- **License**: Recorded user attestation (`CC`) for `assets/mix/` while keeping verified `CC0 1.0` for Shapespark and `Project Original` for Blender GLBs.
- **Verified**: `307` files inventoried, `5` exact SHA-256 duplicate groups, `0` corrupt/empty, `14` `.7z` header-only notes, `0` validation errors, idempotent repeat run, and working `search` CLI.

## 0.2.3 · 2026-12-25 · CC0 Shapespark Plants Integration

- **Added**: Downloaded and installed free CC0 1.0 Public Domain **Shapespark Low-Poly Exterior Plants** (`addons/shapespark-low-poly-exterior-plants/`, Godot port by Malcolm Nixon) — trees, bushes, grass, and clover tufts.
- **Updated**: Wired `tree-01-1`/`tree-02-1`/`tree-03-1`, `bush-02`, and decorative `grass-01`/`clover-01` tufts into `scripts/view/terrain_renderer.gd` (with fallback to `R01_tree.glb`).
- **License**: Recorded full CC0 provenance, source URL, and path in `LICENSES.txt`.
- **Verification**: Real D3D12 `tests/e2e_playable_test.gd` **PASS TEST 01–TEST 12** and refreshed screenshots visually inspected in `docs/evidence/phase_29/` and `phase_33/`.

## 0.2.2 · 2026-12-24 · Pause Menu, Settings & Recovery Roadmap Complete (P41–P48)

- **Build**: Godot `4.8.stable.official.6b1d9928d` (D3D12 Forward+, RTX 3060 Ti).
- **Changes**:
  - Added `PauseOverlay` in `scenes/Match.tscn` and `scripts/view/runtime_hud.gd` with `Resume`, `Mute Music` toggle (connected to `AudioManager`), `Restart`, and `Esc` hotkey. Guarded pause from opening on top of `RESULT` overlay.
  - Widened `AgePanel` (`200 → 260 px`) so `"Settlement · 00:00 [PAUSED]"` has clean padding.
  - Captured and visually inspected `docs/evidence/phase_41/04_pause_menu_overlay.png`.
- **Verification**:
  - Real D3D12 `tests/e2e_playable_test.gd`: **PASS TEST 01–TEST 12** (0 errors).
  - Core regressions: `QA-01`, `QA-02`, `QA-23`, and `QA-24` all passed.
  - Updated `docs/integration_progress.md`, `docs/feature_status.md`, and `docs/development_tasks.md` (Phases 25–48 checked with honest verification notes).

## 0.2.1 · 2026-12-24 · Live Fog of War, Blender GLBs & Audio Integration (P36, P38–P40)

- **Build**: Godot `4.8.stable.official.6b1d9928d` (D3D12 Forward+, RTX 3060 Ti), Blender `5.2.4 LTS`.
- **Changes**:
  - Exported 3 new Blender GLBs grounded at `Y=0`: `assets/models/buildings/B02_house.glb` (`3.35 m`), `assets/models/buildings/B03_depot.glb` (`2.525 m`), and `assets/models/resources/R01_tree.glb` (`4.4 m`), wired directly into `EntityViewManager` and `TerrainRenderer`.
  - Added `scripts/view/fog_overlay.gd` (`FogOverlay`) driving `shaders/fog.gdshader` from a live `96×96` `VisionSystem` mask texture over the Twin Fords world.
  - Instanced `scenes/Audio.tscn` (`AudioManager`) inside `scenes/Match.tscn`.
- **Verification**:
  - `tests/e2e_playable_test.gd` re-run with real D3D12 rendering: **PASS TEST 01–TEST 12** (0 errors).
  - Visually inspected refreshed screenshots in `docs/evidence/phase_29/` and `phase_33/` confirming live organic fog-of-war clearing, `B02_house.glb`, and layered `R01_tree.glb` trees.

## 0.2.0 · 2026-12-24 · First Playable Integration Milestone (P25–P35, P37)

- **Build**: Godot `4.8.stable.official.6b1d9928d` (D3D12 Forward+, RTX 3060 Ti).
- **Recovery audit**: Created `docs/integration_audit.md`, `docs/runtime_integration.md`, `docs/playable_game_roadmap.md`, `docs/visual_acceptance_tests.md`, `docs/asset_integration.md`, `docs/gameplay_acceptance_tests.md`, `docs/feature_status.md`, and `docs/integration_progress.md`; extended `docs/development_tasks.md` with Phases 25–48.
- **Runtime integration**:
  - Wired `MatchBootstrap`, `NavGrid`, `MovementSystem`, `EconomySystem`, `ConstructionSystem`, `ProductionSystem`, `CombatSystem`, `VisionSystem`, `ResearchSystem`, `TerritorySystem`, and `GovernorAI` into `scripts/sim/match.gd` (`start_match()` and `step_tick()`).
  - Added `scripts/view/terrain_renderer.gd` (Twin Fords `192×192 m` grass, river, fords, standard sites, 60 resource nodes).
  - Added `scripts/view/entity_view_manager.gd` binding live `Node3D`s to `B01_hall.glb`, `B04_yard.glb`, `U01.glb` (`Chop` anim), and `U02_guard.glb` + team discs & glowing brass selection rings.
  - Added `scripts/view/runtime_hud.gd`, `scripts/view/minimap_view.gd`, `WorldEnvironment`, and full unclipped `1280×720` HUD in `scenes/Match.tscn`.
  - Upgraded `scripts/input.gd` with context-sensitive right-click (enemy → attack, resource → gather, ground → move).
  - Visually inspected real D3D12 screenshots under `docs/evidence/phase_29/`, `phase_30/`, `phase_33/`; caught and fixed top-bar HUD overlap, bright roof exposure, and worker arc clearance.
- **Verification**:
  - `tests/e2e_playable_test.gd`: **PASS TEST 01–TEST 12** with real D3D12 rendering (0 errors).
  - Updated `tests/qa01_foundation_test.gd` for populated 14-entity starting settlement; `QA-01`, `QA-02`, and `QA-23` all passed.

## 0.1.25 · 2026-12-24 · Phase 24 Support Rehearsal — Roadmap Complete (P24-T001, P24-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`, Blender `5.2.4 LTS`.
- **Tasks**: Completed `P24-T001`, `P24-T002`, and QA-24 exit check. **All 25 phases (P00–P24) and 50/50 implementation tasks verified.**
- **Changes**:
  - Triaged `docs/known_issues.md` (zero release blockers; `R09` retains exact reproduction & CLI workaround).
  - Added headless test `tests/qa24_rollback_test.gd` confirming patch saves (`v2`) leave preserved `v1` saves untouched and previous-release readers reopen preserved saves cleanly after rollback.

## 0.1.24 · 2026-12-24 · Phase 23 Release (P23-T001, P23-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P23-T001`, `P23-T002`, and QA-23 exit check. **Launch milestone complete.**
- **Changes**:
  - Added `export_presets.cfg` (Windows Desktop preset excluding `tests/*`, `docs/*`, `art_source/*`, and `*.md`) and `LICENSES.txt` provenance & license ledger.
  - Added headless test `tests/qa23_release_test.gd` (export exclusions, license ledger, offline `Match.tscn` launch, and v1 save migration/load check — passed).
- **Known issues**: Closed `R07` with `LICENSES.txt`.

## 0.1.23 · 2026-12-24 · Phase 22 QA — Beta Complete (P22-T001, P22-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P22-T001`, `P22-T002`, and QA-22 exit check. **Beta milestone (P21–P22) complete.**
- **Results**: Ran full automated regression suite `QA-01` through `QA-21` in a single pass — **21 passed, 0 failed out of 21** (17 s). Zero open critical defects.

## 0.1.22 · 2026-12-24 · Phase 21 Performance (P21-T001, P21-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P21-T001`, `P21-T002`, and QA-21 exit check (headless simulation budget).
- **Changes**:
  - Added `tests/stress.tscn` and `tests/qa21_stress_test.gd` measuring 3 runs each at `100`, `250`, `500`, and `1000` actors.
  - Measured p95 tick times: `100`: `[0.215, 0.424, 0.246] ms`, `250`: `[1.615, 0.580, 0.476] ms` (≤ `6.0 ms` budget, 3/3 pass), `500`: `[0.974, 2.286, 1.723] ms`, `1000`: `[2.264, 2.123, 2.343] ms`.

## 0.1.21 · 2026-12-24 · Phase 20 Network Pilot (P20-T001, P20-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P20-T001`, `P20-T002`, and QA-20 exit check.
- **Changes**:
  - Added `scripts/server.gd` (`ServerHost`): host-authoritative 2-client validation, content-version check, foreign-actor rejection, idempotent sequence ack (repeated orders charge once), filtered vision snapshot delivery, and 60 s reconnect window.
  - Added headless test `tests/qa20_network_test.gd` (2 clients, version mismatch rejected, repeated order charged once, rejoin at 30 s restored filtered view, expired at 65 s). Re-ran `QA-19` regression (passed).

## 0.1.20 · 2026-12-24 · Phase 19 Persistence (P19-T001, P19-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P19-T001`, `P19-T002`, and QA-19 exit check. **Persistence milestone complete.**
- **Changes**:
  - Added `scripts/save.gd` (`SaveSystem`): atomic temp-file writes with validation and `.bak` rotation, ordered `v1→v2` copy migration, future-schema rejection, non-destructive corrupt-load guard, JSON-normalized SHA-256 checksums (fixed int/float round-trip bug caught by QA-19), and 600-tick replay checkpoint verification.
  - Added headless test `tests/qa19_persistence_test.gd` (migration, future-schema rejection, corrupt slot leaves active match intact, `.bak` recovery, 600-tick replay checksum match). Re-ran `QA-18` regression (passed).

## 0.1.19 · 2026-12-24 · Phase 18 Scenarios — Alpha Complete (P18-T001, P18-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P18-T001`, `P18-T002`, and QA-18 exit check. **Alpha milestone (P14–P18) complete.**
- **Changes**:
  - Added `scripts/sim/mission_def.gd` (`MissionDef`), `resources/missions.tres` (`surveyor_tutorial`, Mira), and `scripts/sim/scenario_runner.gd` (`ScenarioRunner`).
  - Implemented Daran `courier_defence` mission with courier-loss fallback marker at `(47,26)`, 60 s survival timer, and single-fire win advancement.
  - Added headless test `tests/qa18_scenarios_test.gd` (tutorial unlock, fallback marker on courier loss, single-fire win). Re-ran `QA-17` regression (passed).

## 0.1.18 · 2026-12-24 · Phase 17 Territory & River Standard (P17-T001, P17-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P17-T001`, `P17-T002`, and QA-17 exit check.
- **Changes**:
  - Added `scripts/territory.gd` (`TerritorySystem`): Charter unlock requirements, Ridge Compact rider discount (`-10 G`), River Standard raising (`60 W`), non-stacking `1.2×` loaded worker speed within `12 m`, contested capture (`15 s` uncontested flip, defender pause, `1 s/s` empty decay), and atomic tribute transfer.
  - Added headless test `tests/qa17_territory_test.gd` (15s clear flip, defender pause, decay, `3.6 m/s` cap in overlapping standards, atomic tribute). Re-ran `QA-16` regression (passed).

## 0.1.17 · 2026-12-24 · Phase 16 Terrain Biomes (P16-T001, P16-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P16-T001`, `P16-T002`, and QA-16 exit check.
- **Changes**:
  - Added `scripts/sim/biome_def.gd` (`BiomeDef`), `resources/biomes.tres` (`salt_reach` dry variant), and `scripts/sim/biome_generator.gd` (`BiomeGenerator`) supporting `salt_reach` (2 passes) and `pine_narrows` (snow, 3 cliff passes).
  - Added headless test `tests/qa16_terrain_test.gd`: **100/100 `salt_reach`** and **100/100 `pine_narrows`** seeds pass with `max_route_diff = 2 <= 2` cells and 100% resource parity. Re-ran `QA-15` regression (passed).

## 0.1.16 · 2026-12-24 · Phase 15 Feedback & Audio (P15-T001, P15-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P15-T001`, `P15-T002`, and QA-15 exit check.
- **Changes**:
  - Added `scenes/Audio.tscn` and `scripts/view/audio_manager.gd` (`AudioManager`): 6 buses routed to `Master`, 32-voice world pool with priority/distance stealing, 40 m cull, visibility gating, `WARN` cooldown, adaptive music layer transitions, and 1500-particle cap.
  - Added headless test `tests/qa15_audio_test.gd` (world voices `28 <= 32`, muting `Music` leaves `WARN` audible, adaptive escalation/cooldown and particle cap verified). Re-ran `QA-14` regression (passed).

## 0.1.15 · 2026-12-24 · Phase 14 Art (P14-T001, P14-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`, Blender `5.2.4 LTS`.
- **Tasks**: Completed `P14-T001`, `P14-T002`, and QA-14 exit check.
- **Changes**:
  - Upgraded `assets/models/units/U01.glb` with a 2-bone armature (`Root` + `UpperBody`) and 30 fps `Chop` animation clip (contact frame 21 of 30); editable source saved at `e:\WORK\GAME\Vasu\art_source\units\U01_worker_rigged.blend`.
  - Exported modular Alpha assets: `assets/models/buildings/B01_hall.glb` (`7.9 m`), `assets/models/buildings/B04_yard.glb` (`2.8 m`), and `assets/models/units/U02_guard.glb` (`1.85 m`), all grounded at `Y=0` with matte palette materials.
  - Added `scripts/view/worker_anim_events.gd` (`WorkerAnimEvents`) single-contact-per-loop latch.
  - Added headless test `tests/qa14_art_test.gd` (30 contact events over 30 loops, `Chop` clip verified, zero floating feet on all 4 GLBs). Re-ran `QA-13` regression (passed).

## 0.1.14 · 2026-12-24 · Phase 13 MVP Interface — MVP Complete (P13-T001, P13-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P13-T001`, `P13-T002`, and QA-13 exit check. **MVP milestone (P11–P13) complete.**
- **Changes**:
  - Added `scenes/HUD.tscn` (walnut/ivory/brass layout: Stocks, Age, Objectives, Minimap, Selection, Commands) verified with zero clipped panels at `1280×720` (caught and fixed double-offset anchor bug on root node).
  - Added `scripts/sim/snapshot_store.gd` (`SnapshotStore`) JSON save/load slots preserving tick, seed, stock, pop, and research state.
  - Added `scripts/view/tutorial_tracker.gd` (`TutorialTracker`) with event-driven step progression, out-of-order handling, dismiss, and replay.
  - Added headless test `tests/qa13_mvp_test.gd` (720p bounds check, tutorial flow, and 3 complete matches with mid-match save/reload). Re-ran `QA-12` regression (passed).

## 0.1.13 · 2026-12-24 · Phase 12 Culture (P12-T001, P12-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P12-T001`, `P12-T002`, and QA-12 exit check.
- **Changes**:
  - Added `scripts/sim/culture_def.gd` (`CultureDef`), `resources/league.tres` (`silt_league` MVP roster), and `scripts/sim/match_bootstrap.gd` (`MatchBootstrap`) wiring mirrored Twin Fords matches across all simulation systems.
  - Added headless test `tests/qa12_culture_test.gd` (repeated bootstrap duplicate-free; both sides start at tick 0 with 6 workers, 1 hall, 0 troops, and identical `200F / 180W / 50S / 0G`). Re-ran `QA-11` regression (passed).

## 0.1.12 · 2026-12-24 · Phase 11 Research (P11-T001, P11-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P11-T001`, `P11-T002`, and QA-11 exit check.
- **Changes**:
  - Added `scripts/sim/doctrine_def.gd` (`DoctrineDef`), `resources/doctrine.tres` (`drill_ground`), and `scripts/sim/research.gd` (`ResearchSystem`): mutually exclusive Settlement-age doctrines (`deep_baskets` vs `drill_ground`), cancellation refunds clearing pending choice, mid-research serialization, and idempotent once-only modifier application.
  - Added headless test `tests/qa11_research_test.gd` (doctrine exclusion, cancel, mid-research reload, and 3× repeated load granting `+10` guard HP exactly once). Re-ran `QA-10` regression (passed).

## 0.1.11 · 2026-12-24 · Phase 10 Vision — Vertical Slice Complete (P10-T001, P10-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P10-T001`, `P10-T002`, and QA-10 exit check. **Vertical Slice milestone (P05–P10) complete.**
- **Changes**:
  - Added `scripts/vision.gd` (`VisionSystem`): per-team explored/current masks, ridge blocking, immediate dead-observer removal, dated structure silhouettes, and single-source `get_permitted_view()` filtering hover, audio, minimap, target list, and AI.
  - Added `shaders/fog.gdshader` spatial fog-of-war overlay (unknown dark, explored muted, visible clear).
  - Added headless test `tests/qa10_vision_test.gd` (hidden squad excluded from hover/audio/minimap/targets; dead observer cleared moving unit immediately and retained structure silhouette; ridge blocked LOS; `fog.gdshader` loaded). Re-ran `QA-09` regression (passed).

## 0.1.10 · 2026-12-24 · Phase 09 Opponent AI (P09-T001, P09-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P09-T001`, `P09-T002`, and QA-09 exit check.
- **Changes**:
  - Added `scripts/governor.gd` (`GovernorAI`): ranked planner (Easy 4s / Standard 2s / Hard 1s) managing defense, housing reserves, worker production, yard placement, 2:1 guard/bow training, crossing scouting, reachable raiding, and rejected-action logging.
  - Added headless test `tests/qa09_governor_test.gd` (seed 41: built yard, trained 5 guards & 3 bows, scouted both fords, issued reachable raid at **222.3 s**, keeping 2 defenders home). Re-ran `QA-08` regression (passed).

## 0.1.9 · 2026-12-24 · Phase 08 Combat (P08-T001, P08-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P08-T001`, `P08-T002`, and QA-08 exit check.
- **Changes**:
  - Added `scripts/combat.gd` (`CombatSystem`): `max(1, base + bonus - armor)` damage, persistent cooldowns across target switches, 18 m/s aimed projectiles (0.6 m radius, dodgeable, no friendly fire), simultaneous hit resolution before deaths, and hall defeat/draw evaluation.
  - Added headless test `tests/qa08_combat_test.gd` (**12 stationary bow shots killed guard, last arrow left at 22.0 s**; dodge verified; simultaneous hall losses drew). Re-ran `QA-07` regression (passed).

## 0.1.8 · 2026-12-24 · Phase 07 Production (P07-T001, P07-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P07-T001`, `P07-T002`, and QA-07 exit check.
- **Changes**:
  - Added `scripts/production.gd` (`ProductionSystem`): 5-slot producer queues, atomic population & resource escrow, unstarted/active cancel refunds, zero-refund producer destruction cleanup, nearest-to-rally perimeter exit spawning, and `blocked_exit` hold.
  - Added headless test `tests/qa07_production_test.gd` (blocked exit retained paid order and released exactly 1 paid unit when cleared; no duplicate spawns; cancel refund and destroy cleanup verified). Re-ran `QA-06` regression (passed).

## 0.1.7 · 2026-12-24 · Phase 06 Construction (P06-T001, P06-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P06-T001`, `P06-T002`, and QA-06 exit check.
- **Changes**:
  - Added `scripts/sim/construction.gd` (`ConstructionSystem`): quarter-turn rotation, placement validation (`not_visible`, `out_of_bounds`, `not_dry_land`, `footprint_blocked`, insufficient cost), atomic placement/reservation, 1–3 worker build speed scaling, 0/33/100% stage progression, floored unbuilt cancel refund, and zero-refund destruction cleanup.
  - Added `scenes/Foundation.tscn` and `scripts/view/foundation_view.gd` toggling `Stakes`, `Frame`, and `Finished` stages.
  - Added headless test `tests/qa06_construction_test.gd` (quarter-built yard returned **75 wood** and freed all 9 cells; destroy returned 0 and freed all 9 cells; 0/33/100 stage toggles verified). Re-ran `QA-05` regression (passed).

## 0.1.6 · 2026-12-24 · Phase 05 Gathering & U01 Worker (P05-T001, P05-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`, Blender `5.2.4 LTS`.
- **Tasks**: Completed `P05-T001`, `P05-T002`, and QA-05 exit check.
- **Changes**:
  - Built and exported first Blender worker asset `assets/models/units/U01.glb` (1.75 m, 2 matte palette materials: clay `#B56B47`, reed `#C5AB70`, grounded at `Y=0`; editable source saved at `e:\WORK\GAME\Vasu\art_source\units\U01_worker.blend`).
  - Added `scripts/economy.gd` (`EconomySystem`): source interaction slots, fractional cargo accumulation, single-transaction receipt-guarded deposits, depletion retargeting within 12 m, and depot-removal redirection with cargo intact.
  - Added headless test `tests/qa05_economy_test.gd`: verified **160 wood deposited in 120 s**, slot limit enforcement, duplicate deposit rejection, depot-removal redirect with intact cargo, and imported `U01.glb` dimensions. Re-ran `QA-04` regression (passed).

## 0.1.5 · 2026-12-24 · Phase 04 Movement — Prototype Complete (P04-T001, P04-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P04-T001`, `P04-T002`, and QA-04 exit check. **Prototype milestone (P00–P04) complete.**
- **Changes**:
  - Added `scripts/movement.gd` (`MovementSystem`): deterministic `LINE`/`COLUMN`/`SQUARE` formation slot allocation, slowest-member squad speed, stall replanning (20 ticks, max 3 attempts), automatic compression to `COLUMN` inside fords, restoration to `LINE` on exit, and strict blocked-cell avoidance.
  - Added headless test `tests/qa04_movement_test.gd` (passed both north and south fords in **18.7 s** with **0 blocked-cell entries**, deterministic 12/12 unique slots). Full Prototype regression suite (`QA-03`, `QA-02`, `QA-01`) passed with 0 errors.
- **Known issues**: Closed `R03` (choke congestion) after passing QA-04 on both crossings.

## 0.1.4 · 2026-12-24 · Phase 03 Grid & Twin Fords (P03-T001, P03-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P03-T001`, `P03-T002`, and QA-03 exit check.
- **Changes**:
  - Added `scripts/grid.gd` (`NavGrid`): 2 m cell grid with `DRY`/`WATER`/`FORD`, atomic whole-footprint reservation/release, `passability_revision`, flood-fill, and 8-neighbour A* (binary min-heap, forbids cutting blocked corners).
  - Added `scripts/sim/map_generator.gd` (`TwinFordsGenerator`): 96×96 symmetric Twin Fords layout per `docs/maps.md` (river cols 45–50, fords rows 24–29 & 66–71, hall origins `(14,46)`/`(78,46)`, standard sites `(43,27)`/`(52,68)`, 60 mirrored resources, route length parity ≤ 2 cells, retry up to 16× with fallback).
  - Added headless test `tests/qa03_grid_test.gd`: verified atomic reservations, wall routing without corner cutting, determinism on seed 41, and **100/100 seeds (0–99) reachable with 0 fallbacks**. Re-ran `QA-02` and `QA-01` regressions (both passed).

## 0.1.3 · 2026-12-24 · Phase 02 Controls (P02-T001, P02-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P02-T001`, `P02-T002`, and QA-02 exit check.
- **Changes**:
  - Added `scripts/sim/commands.gd` (`CommandQueue`) wired into `MatchController`; validates duplicate sequence numbers and foreign actor ownership.
  - Added `scripts/view/camera_rig.gd` (`CameraRig`) with WASD pan, Q/E rotate, and wheel zoom clamped to 14–52 m.
  - Added `scripts/input.gd` (`MatchInput`) with drag-box selection, control groups (`Ctrl+1..9` / `1..9`), `Space` centering, order dispatch (`H`/`X`/right-click/`A`), and UI click-through blocking.
  - Added `scripts/view/selection_hud.gd` and updated `scenes/Match.tscn` with ground plane, north-west sunlight, `Camera3D`, `MatchInput`, and minimal dark-walnut `SelectionPanel` + `SelectionBox`.
  - Added headless test `tests/qa02_controls_test.gd` (passed with 0 errors); re-ran `tests/qa01_foundation_test.gd` regression (passed with 0 errors).

## 0.1.2 · 2026-12-24 · Phase 01 Foundation (P01-T001, P01-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d`.
- **Tasks**: Completed `P01-T001`, `P01-T002`, and QA-01 exit check.
- **Changes**:
  - Added `scenes/Match.tscn` (`Match` root with `Terrain`, `Entities`, `CameraRig`, `Effects`, and `HUD` `CanvasLayer`) and set it as `application/run/main_scene` in `project.godot`.
  - Added immutable definition resources `scripts/sim/unit_def.gd`, `scripts/sim/building_def.gd`, and locked registry `scripts/sim/definitions.gd` (5 units, 8 buildings matching `docs/balancing.md`).
  - Added `scripts/sim/match_state.gd` and `scripts/sim/match.gd` (`MatchController`) with fixed 50 ms simulation clock, pause guard, and deterministic `restart()` clearing entity IDs.
  - Added headless test `tests/qa01_foundation_test.gd` (passed with 0 errors: 600 ticks = 30.0 s, restart clears IDs, repeated `load_defaults()` has no duplicate registrations).
  - Updated `AGENTS.md` to require pushing to `origin main` after each completed phase.
- **Known issues**: Closed `R08` after initializing Git and pushing Phase 00 (`943901f`).

## 0.1.1 · 2026-12-24 · Phase 00 Audit (P00-T001, P00-T002)

- **Build**: Godot `4.8.stable.official.6b1d9928d` (`E:\WORK\installed\Godot_v4.8-stable_win64\`), Blender `5.2.4 LTS`.
- **Tasks**: Completed `P00-T001`, `P00-T002`, and QA-00 exit check.
- **Observed**: Inspected `project.godot` (`Vasu`, Forward Plus, D3D12, Jolt Physics, no main scene, no autoloads/plugins). Verified live Godot MCP and Blender MCP connectivity with repeated read checks showing no duplicates. Exported a disposable 2 m `QA00_TestCube` GLB (Y-up) from Blender, imported it in Godot headless, confirmed `size=(2.0, 2.0, 2.0)`, `min_y=0.0`, `max_y=2.0`, verified scratch scene `scenes/qa00_cube_check.tscn` (`Node3D` root + `Marker3D` `TestMarker`), and removed the temporary test files.
- **Skills**: Confirmed local `blender-*` (5.2+/5.3) skills are installed; no dedicated Godot skills were returned by the Agent Marketplace search.
- **Known issues**: Logged `R08` (not a git repo) and `R09` (Godot MCP `update_project_uids` path prefix bug).
- **Evidence**: `C:\Users\SANDIP\.gemini\antigravity\brain\57696b5b-4f47-4310-bf45-702419718905\scratch\qa00_godot.log`.

## 0.1 · 2026-12-24 · Planning

- Established the River Standard design proposal and Twin Fords skirmish.
- Added domain references, 25 phases, 50 implementation tasks and matching phase tests.
- Recorded the distinction between workspace version checks and local project verification.

No game implementation, skill installation or production art is included. For future entries record build, affected task IDs, player-visible changes, migration notes and evidence.

## 2026-12-24 - Opening scene pass

Added meadow and courtyard shading, hall details, varied trees, softened fog, hidden enemy views, clearer stock and selection labels and stricter worker tutorial checks. Added opening and restore tests. Reopened incomplete save and release checks.

## 2026-12-27 - MapUpdateV1 first playable pass

Twin Fords now spans 768 m per side with 1 m cells, matching fog, building footprints and camera limits. Added a standalone Terrain3D test, indexed ground mesh, iron portal, worker positions, ore markers, iron HUD and mineral stock serialization. Expanded quick saves use their own slot. Full world restoration, Terrain3D adoption and visual polish remain open.
