# Playable Game Recovery Roadmap (Phases 25–48)

Detailed recovery roadmap to turn the existing tested simulation modules into a fully playable, visually verified 3D RTS game.

| Phase | Name | Primary Deliverable | Acceptance Gate |
|---|---|---|---|
| **P25** | Full integration audit | `docs/integration_audit.md`, Phase 25–48 docs | All 9+ gaps independently confirmed from source |
| **P26** | Runtime & simulation integration | `MatchController` calls `MatchBootstrap` and steps all systems | Pressing F5 initializes populated simulation & ticks |
| **P27** | Terrain & procedural map rendering | `scripts/view/terrain_renderer.gd` (grass, river, fords, resources) | Visible `192×192 m` Twin Fords world with crossings |
| **P28** | 3D entity rendering | `scripts/view/entity_view_manager.gd` using `U01`/`U02`/`B01`/`B04` GLBs | Halls, workers, guards, buildings visible & grounded |
| **P29** | Starting settlement | Mirrored halls + 6 fanned workers + camera focused on home hall | TEST 01 & TEST 02 pass in live render |
| **P30** | Selection, movement & pathfinding | Selection rings, drag-select, right-click move with `MovementSystem` | TEST 03 & TEST 04 pass visually |
| **P31** | Economy & resource gathering | Right-click tree/berry/stone/gold → gather → deposit → HUD stock | TEST 05 passes end-to-end |
| **P32** | Building placement & construction | Build button + footprint ghost + staged `Foundation.tscn` | TEST 06 passes end-to-end |
| **P33** | Unit training & production | Train worker/guard button → escrow → spawn at hall/yard exit | TEST 07 passes end-to-end |
| **P34** | Military & combat | Right-click enemy → damage, projectiles, death & node removal | TEST 09 passes end-to-end |
| **P35** | Enemy AI | `GovernorAI` visibly gathers, builds yard, trains troops & raids | TEST 08 passes end-to-end |
| **P36** | Fog of war & territory | Live `fog.gdshader` overlay + standard capture sites | Hidden enemy occluded; explored muted |
| **P37** | Complete RTS HUD & minimap | Integrated walnut/brass HUD with stocks, commands, live minimap | Zero clipped panels at `1280×720` & `1920×1080` |
| **P38** | Character animation | Live `Chop` / walk pose updates via `AnimationPlayer` | Worker animates on gather contact |
| **P39** | Environment & lighting | `WorldEnvironment`, sky, horizon haze, matte sun-baked palette | Warm NW sunlight, readable shadows |
| **P40** | Audio & visual effects | `AudioManager` wired to gameplay events + pooled hit/chip VFX | World voices ≤ 32; `WARN` audible muted music |
| **P41** | Menus & settings | Pause overlay, audio mute, camera/restart controls | Pause halts sim ticks cleanly |
| **P42** | Save & load integration | Live HUD Save/Load reconstructs world entities & view nodes | TEST 10 passes end-to-end |
| **P43** | Victory & defeat | Result screen overlay on hall destruction, rematch & review | TEST 12 passes end-to-end |
| **P44** | Campaign & tutorial | Live tutorial prompt bar driven by `TutorialTracker` events | Prompt advances on real gameplay actions |
| **P45** | Multiplayer | `ServerHost` integration behind command interface | Optional 2-client smoke test passes |
| **P46** | Optimization | Profile live rendered frame time & draw calls | 60 FPS target measured & logged |
| **P47** | End-to-end gameplay QA | All 12 mandatory acceptance tests run against live `Match.tscn` | TEST 01–TEST 12 pass with evidence |
| **P48** | Release verification | Clean export smoke check + `tests/` exclusion check | Zero empty-match false passes |
