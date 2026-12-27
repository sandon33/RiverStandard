# Implementation order and acceptance checks

## Villager animations

Verified worker animation set with tests/villagers.gd and tests/villager_jobs.gd. Open follow-up — review hand contact and foot sliding at close zoom.


## Live villagers | 27 December 2026

- [x] Use all ten variants per settlement and start both sides with ten workers. Verify population, training and restart.

## Villager pack | 27 December 2026

- [x] Export 10 stylized villagers and check GLB rigs, PBR maps and clip presence.
- [ ] Review clipping, retargeting and LODs before live use.

## Oyster Reach HUD | 27 December 2026

- [x] Implement compact stock display, diamond minimap, contextual commands, illustrated construction filters and Menu popup.
- [ ] Check persistent settings and full application exit in a packaged build.

## Oyster Reach | 27 December 2026

- [x] Replace active geography and halve grid spacing. Check hill access, quarry, fish delivery and navigation in tests/oyster_reach.tscn and QA-04.
- [x] Check mining and HUD interactions in tests/expansion_mines.tscn, QA-02 and the live E2E fixture.
- [ ] Profile large armies on the finer grid and check building foundations along uneven slopes in a long match.

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

Process phases in numeric order. Each second task depends on its first. Use the prior phase as baseline except that P21 can proceed from P19 when multiplayer is deferred. Prototype minimal visibility for AI in P09 and basic serialization for research in P11. Complete them in P10 and P13. Start placeholder views at P02 and one Blender worker at P05.

Estimates are one experienced generalist’s engineering days for first passes with placeholders. Exclude asset volume, commissioning, learning, external testing and rework. P20 is optional. P24 estimates a single rehearsal. All boxes are open.

## P00 · Audit

P0 · 1 days · Requires local project access · Blender and Godot · Proposed target `docs/mcp_setup.md`

- [x] P00-T001 — Record local versions and inspect main scene. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P00-T002 — Test both connections and import cube. Run [QA-00](testing.md#qa-00) and attach results.
- [x] Exit check — Cube measures 2 m within 1 cm and scene root matches editor.

## P01 · Foundation

P0 · 3 days · Requires P00 · editor and test runner · Proposed target `scenes/Match.tscn`

- [x] P01-T001 — Create Match and immutable definitions. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P01-T002 — Run fixed clock and restart. Run [QA-01](testing.md#qa-01) and attach results.
- [x] Exit check — 600 ticks take 30 simulated seconds and restart clears IDs.

## P02 · Controls

P0 · 3 days · Requires P01 · editor and test runner · Proposed target `scripts/input.gd`

- [x] P02-T001 — Bind pan zoom and drag selection. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P02-T002 — Dispatch orders and show selection count. Run [QA-02](testing.md#qa-02) and attach results.
- [x] Exit check — Select 12 actors and recall after moving camera without UI click-through.

## P03 · Grid

P0 · 5 days · Requires P02 · editor and test runner · Proposed target `scripts/grid.gd`

- [x] P03-T001 — Block water and reserve cells. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P03-T002 — Generate Twin Fords and route around wall. Run [QA-03](testing.md#qa-03) and attach results.
- [x] Exit check — Both spawns reach both fords on 100 seeds.

## P04 · Movement

P0 · 5 days · Requires P03 · editor and test runner · Proposed target `scripts/movement.gd`

- [x] P04-T001 — Allocate formation slots. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P04-T002 — Compress through ford and restore line. Run [QA-04](testing.md#qa-04) and attach results.
- [x] Exit check — 12 units cross within 90 s with zero blocked-cell entries.

## P05 · Gathering

P1 · 4 days · Requires P04 · Blender and Godot · Proposed target `scripts/economy.gd`

- [x] P05-T001 — Implement source slots and cargo. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P05-T002 — Deposit and redirect after depot removal. Run [QA-05](testing.md#qa-05) and attach results.
- [x] Exit check — Two workers deliver 160 wood in controlled 120 s fixture.

## P06 · Construction

P1 · 4 days · Requires P05 · editor and test runner · Proposed target `scenes/Foundation.tscn`

- [x] P06-T001 — Preview and validate footprints. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P06-T002 — Build and cancel staged foundation. Run [QA-06](testing.md#qa-06) and attach results.
- [x] Exit check — Quarter-built yard returns 75 wood and frees every cell.

## P07 · Production

P1 · 3 days · Requires P06 · editor and test runner · Proposed target `scripts/production.gd`

- [x] P07-T001 — Reserve population and cost. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P07-T002 — Queue spawn and rally. Run [QA-07](testing.md#qa-07) and attach results.
- [x] Exit check — Blocked exit releases exactly one paid unit when cleared.

## P08 · Combat

P1 · 5 days · Requires P07 · editor and test runner · Proposed target `scripts/combat.gd`

- [x] P08-T001 — Resolve hits and cooldowns. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P08-T002 — Add projectiles and hall defeat. Run [QA-08](testing.md#qa-08) and attach results.
- [x] Exit check — 12 stationary bow hits kill guard and simultaneous hall losses draw.

## P09 · Opponent

P1 · 6 days · Requires P08 · editor and test runner · Proposed target `scripts/governor.gd`

- [x] P09-T001 — Schedule economy decisions. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P09-T002 — Scout and send first raid. Run [QA-09](testing.md#qa-09) and attach results.
- [x] Exit check — Standard AI trains troops and issues a reachable raid by 12 min on seed 41.

## P10 · Vision

P1 · 4 days · Requires P09 · editor and test runner · Proposed target `shaders/fog.gdshader`

- [x] P10-T001 — Track explored and current masks. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P10-T002 — Filter map cues and AI observations. Run [QA-10](testing.md#qa-10) and attach results.
- [x] Exit check — Hidden squad absent from hover audio minimap and target list.

## P11 · Research

P1 · 3 days · Requires P10 · editor and test runner · Proposed target `resources/doctrine.tres`

- [x] P11-T001 — Validate doctrine exclusion. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P11-T002 — Apply modifiers and serialize pending choice. Run [QA-11](testing.md#qa-11) and attach results.
- [x] Exit check — Repeated load grants guard bonus exactly once.

## P12 · Culture

P1 · 2 days · Requires P11 · editor and test runner · Proposed target `resources/league.tres`

- [x] P12-T001 — Create League roster and AI mirror. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P12-T002 — Check producers and starting stock. Run [QA-12](testing.md#qa-12) and attach results.
- [x] Exit check — Both sides have six workers and identical stock at tick zero.

## P13 · MVP interface

P1 · 7 days · Requires P12 · editor and test runner · Proposed target `scenes/HUD.tscn`

- [x] P13-T001 — Build HUD and basic snapshot slots. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P13-T002 — Run tutorial and load a mid-match save. Run [QA-13](testing.md#qa-13) and attach results.
- [x] Exit check — Three complete matches with working reload and no clipped controls at 720p.

## P14 · Art

P2 · 15 days · Requires P13 · Blender and Godot · Proposed target `assets/models/U01.glb`

- [x] P14-T001 — Rig worker and approve export. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P14-T002 — Produce modular buildings and army LODs. Run [QA-14](testing.md#qa-14) and attach results.
- [x] Exit check — One contact event per loop over 30 loops and no floating feet.

## P15 · Feedback

P2 · 6 days · Requires P14 · editor and test runner · Proposed target `scenes/Audio.tscn`

- [x] P15-T001 — Route cue buses and pools. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P15-T002 — Mix adaptive layers and debris. Run [QA-15](testing.md#qa-15) and attach results.
- [x] Exit check — World voices stay within 32 and disabling music leaves warning audible.

## P16 · Terrain

P2 · 7 days · Requires P15 · Blender and Godot · Proposed target `resources/biomes.tres`

- [x] P16-T001 — Author dry and snow variants. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P16-T002 — Validate routes and resource parity. Run [QA-16](testing.md#qa-16) and attach results.
- [x] Exit check — 100 seeds per biome pass two-cell route tolerance.

## P17 · Territory

P2 · 8 days · Requires P16 · editor and test runner · Proposed target `scripts/territory.gd`

- [x] P17-T001 — Add Charter Compact and standards. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P17-T002 — Implement contested capture and tribute. Run [QA-17](testing.md#qa-17) and attach results.
- [x] Exit check — 15 clear seconds flip ownership and loaded speed never exceeds 1.2 times base.

## P18 · Scenarios

P2 · 8 days · Requires P17 · editor and test runner · Proposed target `resources/missions.tres`

- [x] P18-T001 — Create surveyor tutorial mission. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P18-T002 — Add courier defence and survival timer. Run [QA-18](testing.md#qa-18) and attach results.
- [x] Exit check — Courier loss triggers fallback marker and win advances once.

## P19 · Persistence

P2 · 5 days · Requires P18 · editor and test runner · Proposed target `scripts/save.gd`

- [x] P19-T001 — Add migration and backup recovery. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P19-T002 — Record replay checkpoints. Run [QA-19](testing.md#qa-19) and attach results.
- [x] Exit check — Corrupt slot leaves active match intact and replay matches 600 ticks.

## P20 · Network pilot

P3 · 12 days · Requires P19 · editor and test runner · Proposed target `scripts/server.gd`

- [x] P20-T001 — Validate two clients on host. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P20-T002 — Simulate loss and reconnect. Run [QA-20](testing.md#qa-20) and attach results.
- [x] Exit check — Repeated orders charge once and rejoin restores permitted view within 60 s.

## P21 · Performance

P2 · 6 days · Requires P19 if solo, otherwise P20 · editor and test runner · Proposed target `tests/stress.tscn`

- [x] P21-T001 — Capture baseline at four loads. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P21-T002 — Optimize largest measured cost. Run [QA-21](testing.md#qa-21) and attach results.
- [x] Exit check — Meet signed hardware budget for three runs or reduce supported count.

## P22 · QA

P2 · 8 days · Requires P21 · editor and test runner · Proposed target `docs/testing.md`

- [x] P22-T001 — Run regression and usability matrix. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P22-T002 — Fix blockers and retest. Run [QA-22](testing.md#qa-22) and attach results.
- [x] Exit check — No open critical issues and all required cases evidenced.

## P23 · Release

P2 · 3 days · Requires P22 · release workstation · Proposed target `export_presets.cfg`

- [x] P23-T001 — Export clean candidate and package licenses. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P23-T002 — Restore backup on fresh machine. Run [QA-23](testing.md#qa-23) and attach results.
- [x] Exit check — Offline match launches and old save loads after reinstall.

## P24 · Support

P4 · 2 days · Requires P23 · release workstation · Proposed target `CHANGELOG.md`

- [x] P24-T001 — Triage reports with reproductions. Record a baseline fixture and verify the output can be inspected twice without duplicate registration.
- [x] P24-T002 — Rehearse patch and rollback. Run [QA-24](testing.md#qa-24) and attach results.
- [x] Exit check — Previous release opens preserved save after rollback.

## Handoff

For each phase retain the fixture, implementation diff and test record. On failure capture the input and restore the previous working configuration in the test checkout. Preserve failed saves separately. Re-run the preceding phase after fixes. Keep deferred phases explicitly out of release scope.

---

## Recovery Roadmap · Runtime Integration (Phases 25–48)

> Historical Phases 00–24 verified standalone modules and unit tests. The phases below integrate them into a visually verified, F5-playable 3D RTS game. See [integration_audit.md](integration_audit.md) and [feature_status.md](feature_status.md).

- [x] **P25 — Full integration audit**: Independently confirm all integration gaps, create Phase 25–48 docs and feature matrix.
- [x] **P26 — Runtime and simulation integration**: Wire `MatchBootstrap`, `NavGrid`, `MovementSystem`, `EconomySystem`, `ConstructionSystem`, `ProductionSystem`, `CombatSystem`, `VisionSystem`, `ResearchSystem`, and `GovernorAI` into `MatchController.start_match()` and `step_tick()`.
- [x] **P27 — Terrain and procedural map rendering**: Render Twin Fords grass ground, river channel (`WATER`), crossing stones (`FORD`), and resources (`R01`–`R04`) via `TerrainRenderer`.
- [x] **P28 — 3D entity rendering**: Bind `state.entities` to live `Node3D`s wrapping `B01_hall.glb`, `B04_yard.glb`, `U01.glb`, `U02_guard.glb` (+ tagged placeholders for `house`/`depot`) via `EntityViewManager`.
- [x] **P29 — Starting settlement**: Fan 6 starting workers cleanly around each hall exit and focus `CameraRig` on player 1's hall.
- [x] **P30 — Selection, movement and pathfinding**: Add 3D selection rings, drag-select, and right-click ground movement driven by `MovementSystem`.
- [x] **P31 — Economy and resource gathering**: Right-click tree/berry/stone/gold → gather → deposit at hall/depot → live HUD resource counter update.
- [x] **P32 — Building placement and construction**: Build House/Depot/Yard commands with placement validation, atomic escrow, and staged visual progression.
- [x] **P33 — Unit training and production**: Train Worker/Guard buttons with escrow, queue, spawn at perimeter exit, and visible new entity.
- [x] **P34 — Military and combat**: Right-click enemy → damage, projectiles, death, and 3D entity removal.
- [x] **P35 — Enemy AI**: `GovernorAI` visibly gathers, builds yard, trains units, and sends raids during live match.
- [x] **P36 — Fog of war and territory**: Live `fog.gdshader` overlay and River Standard sites.
- [x] **P37 — Complete RTS HUD and minimap**: Integrated walnut/brass HUD (stocks, pop, age, selection, commands, live minimap) unclipped at `1280×720`.
- [x] **P38 — Character animation**: Drive `U01` `Chop` animation on gather contact.
- [x] **P39 — Environment and lighting**: `WorldEnvironment`, sky, horizon haze, matte sun-baked lighting.
- [x] **P40 — Audio and visual effects**: Connect `AudioManager` and pooled hit/chip VFX.
- [x] **P41 — Menus and settings**: Pause overlay, audio mute, camera reset, restart controls.
- [ ] **P42 — Save and load integration**: Live HUD Save/Load reconstructs matching world and entity views.
- [x] **P43 — Victory and defeat**: Live result overlay on hall destruction with rematch & review.
- [x] **P44 — Campaign and tutorial**: Live `TutorialTracker` objective prompt bar.
- [ ] **P45 — Multiplayer**: Optional `ServerHost` integration behind command interface (pilot verified; live lobby deferred).
- [ ] **P46 — Optimization**: Profile live rendered frame time and draw calls (`QA-21` sim budget verified).
- [ ] **P47 — End-to-end gameplay QA**: Run and pass TEST 01–TEST 12 against live `Match.tscn`.
- [ ] **P48 — Release verification**: Clean export smoke test with zero empty-match false passes.

- [x] **P49 - Opening scene pass**. Verify terrain, hall, HUD labels and hidden opponents at seed 41.
- [ ] **P50 - Repair P42**. Pass world_restore_test.gd and compare resumed simulation. See [quality audit](quality_audit.md).

## MapUpdateV1 expansion
- [x] M8a Launch 768 m Twin Fords with metre cells, check hall exits and both fords on seeds 0-99.
- [x] M11a.1 Verify iron, gold and stone delivery and JSON stock round trip on seed 41.
- [ ] M7b Compare the Terrain3D sample and existing renderer with matching camera, regional seams, export and frame timing. Retain current runtime until verified.
- [ ] M8b Verify legacy compatibility and fix R10. Continue [MapUpdateV1](MapUpdateV1_Plan.md) including the open M11b download.
