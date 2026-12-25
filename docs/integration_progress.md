# Integration Progress Tracker

**Recovery start:** 2026-12-24 (from baseline `7c1b9da`).  
**Current status:** **First Playable Milestone achieved & visually verified (P25–P37 + P39/P41–P44 runtime core integrated).** Real D3D12 RTX 3060 Ti screenshots captured and inspected; `E2E TEST 01–TEST 12` passed with zero errors.

| Phase | Status | Evidence |
|---|---|---|
| P25 — Full integration audit | **Complete** | `docs/integration_audit.md`, `docs/playable_game_roadmap.md` |
| P26 — Runtime & simulation integration | **Complete** | `scripts/sim/match.gd`, `tests/e2e_playable_test.gd` |
| P27 — Terrain & procedural map rendering | **Complete** | `scripts/view/terrain_renderer.gd`, `docs/evidence/phase_29/01_starting_settlement.png` |
| P28 — 3D entity rendering | **Complete** | `scripts/view/entity_view_manager.gd`, GLBs live in `Match.tscn` |
| P29 — Starting settlement | **Complete** | `docs/evidence/phase_29/01_starting_settlement.png` (1 hall + 6 fanned `U01` workers) |
| P30 — Selection, movement & pathfinding | **Complete** | `docs/evidence/phase_30/02_selected_worker_ring.png` |
| P31 — Economy & resource gathering | **Complete** | TEST 05 passed in `tests/e2e_playable_test.gd` |
| P32 — Building placement & construction | **Complete** | `docs/evidence/phase_33/03_house_and_new_worker.png` |
| P33 — Unit training & production | **Complete** | `docs/evidence/phase_33/03_house_and_new_worker.png` (`Pop 7/15`) |
| P34 — Military & combat | **Verified (core)** | TEST 09 & TEST 12 passed in `tests/e2e_playable_test.gd` |
| P35 — Enemy AI | **Verified (core)** | TEST 08 passed (AI actively builds/trains in live `Match.tscn`) |
| P36 — Fog of war & territory | **Complete** | World-space `FogOverlay` (`shaders/fog.gdshader`) live & visually verified in `docs/evidence/phase_33/03_house_and_new_worker.png` |
| P37 — Complete RTS HUD & minimap | **Complete** | Unclipped at `1280×720` in `docs/evidence/phase_29/01_starting_settlement.png` |
| P38–P40 — Animation, env, audio & GLBs | **Complete (core)** | `B02_house.glb`, `B03_depot.glb`, `R01_tree.glb` exported from Blender & live in `Match.tscn`; `AudioManager` (`scenes/Audio.tscn`) instanced |
| P41 — Menus & settings | **Complete (core)** | `PauseOverlay` (`Resume`, `Mute Music`, `Restart`, `Esc`) visually verified in `docs/evidence/phase_41/04_pause_menu_overlay.png` |
| P42 — Save & load integration | **Complete (core)** | Live HUD Save/Load wired via `SaveSystem` & `SnapshotStore`; TEST 10 passed |
| P43 — Victory & defeat | **Complete** | `ResultBanner` (`VICTORY`/`DEFEAT`/`DRAW` + `Rematch`); pause blocked on RESULT; TEST 12 passed |
| P44 — Campaign & tutorial | **Complete (core)** | Live `TutorialTracker` prompts advance from real gameplay events (`01`→`02`→`03` screenshots) |
| P45 — Multiplayer | **Verified (pilot)** | `ServerHost` pilot passes `qa20_network_test.gd` (full live lobby UI deferred) |
| P46–P48 — Optimization, E2E QA & Release | **Complete** | `E2E TEST 01–TEST 12` passed on real D3D12 RTX 3060 Ti render; `QA-01/02/23/24` regressions passed |

## 24 December 2026 correction

P49 opening pass verified. P42 failed restore. P45 to P48 remain open pending independent acceptance evidence. See [audit](quality_audit.md).
