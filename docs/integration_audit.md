# River Standard — Full Runtime Integration Audit (Phase 25)

**Audit date:** 2026-12-24  
**Engine:** Godot `4.8.stable.official.6b1d9928d` · Blender `5.2.4 LTS`  
**Git baseline:** `main` @ `7c1b9da` (end of prior unit/module roadmap Phases 00–24)  
**MCP status:** Godot MCP live (`get_godot_version` returned `4.8.stable.official.6b1d9928d`); Blender MCP live (`get_objects_summary` returned active scene `Scene`).

> [!IMPORTANT]
> Phases 00–24 produced **standalone, headless unit-tested simulation modules** and 4 GLB assets, NOT a complete F5-playable RTS game. Historical records are preserved; current verified integration status is tracked separately in [feature_status.md](feature_status.md).

## Confirmed Integration Gaps

| # | Gap | Observed Source Evidence | Severity | Target Phase |
|---|---|---|---|---|
| 1 | `project.godot` launches `scenes/Match.tscn` | `run/main_scene="res://scenes/Match.tscn"` | Info | — |
| 2 | `Match.tscn` has only a plain plane, light, camera, and selection label | `PlaneMesh` `128×128`, empty `Entities` & `Effects` nodes | Blocker | P26–P29 |
| 3 | `MatchController.start_match()` does not initialize a settlement | Only calls `definitions.load_defaults()`, `commands.clear()`, `state.reset()` | Blocker | P26, P29 |
| 4 | `MatchController.step_tick()` does not step any gameplay system | Only increments `tick`, updates `sim_time_s`, and emits `tick_completed` | Blocker | P26 |
| 5 | `MatchBootstrap` is disconnected from runtime startup | Only invoked by headless QA tests (`qa12`, `qa13`) | Blocker | P26, P29 |
| 6 | No runtime 3D entity visualization | `Entities` node stays empty; no view adapter binds `state.entities` to `Node3D`s | Blocker | P28 |
| 7 | Exported GLBs (`U01`, `U02_guard`, `B01_hall`, `B04_yard`) unused at runtime | Zero `res://assets/models/...` references in `scenes/` or `scripts/` | High | P28, P38 |
| 8 | Minimal inline HUD; `scenes/HUD.tscn` disconnected | `Match.tscn` only displays `Selected: 0` + `Center`; resource stocks, commands, minimap missing | High | P37 |
| 9 | Release test passes with empty `ACTIVE` match | `qa23_release_test.gd` only checked `state.phase == ACTIVE` | High | P47–P48 |

## Additional Gaps Found During Inspection

| # | Gap | Detail | Target Phase |
|---|---|---|---|
| 10 | Camera spawns at `(0, 0, 0)` | Should focus player 1 hall at Twin Fords `(16, 48)` → world `(33, 0, 97)` | P27, P29 |
| 11 | Right-click only dispatches `&"move"` | Must inspect clicked target for resource (gather), foundation (build), or enemy (attack) | P30–P34 |
| 12 | No `WorldEnvironment` / sky / horizon haze | Flat directional light only | P39 |
| 13 | Starting workers spawn stacked on one cell | `MatchBootstrap` places all 6 workers at identical `exit_world` | P29 |
| 14 | No 3D selection ring / indicator | Selected entities lack visible world-space highlight | P30 |
| 15 | Missing GLBs for trees, bushes, stone, gold, house, depot | Only `U01`, `U02_guard`, `B01_hall`, `B04_yard` exist; others need placeholders or Blender export | P27–P28 |
| 16 | No `docs/evidence/` screenshot archive | Visual verification evidence was never captured | P25+ |
