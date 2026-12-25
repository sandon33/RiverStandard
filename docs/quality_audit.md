# River Standard | Playability audit, 24 December 2026

Baseline 238cc12. Godot 4.8.stable.official.6b1d9928d, Windows, seed 41. Reviewed the match scene, presentation, snapshot and test paths. This is a targeted audit of the skirmish. Campaign, network sessions, sound quality and the exported executable remain unverified.

## Decisions in priority order

| Priority | Finding | Work and acceptance check |
|---|---|---|
| Blocker | P42 returns success with the wrong world. A restored ID counter can collide with retained units. | Restore the map, IDs, entities, health, terrain occupancy, resource depletion, workers, build and training queues, vision, AI and commands together. Validate before replacing live state. Rebuild views and clear stale selection. Compare a resumed game with an uninterrupted one after 100 ticks. Reject incompatible saves visibly. |
| Blocker | P47 moves combatants and the enemy hall into range in code. TEST 10 checks tick without applying a full save. | Keep these as component checks. Add mouse and keyboard tests that cross a ford, fight, win, lose, reload and restart without editing world state. |
| High | House and Yard buttons choose a site via GovernorAI. | Give the player a footprint preview, valid and invalid feedback, click to commit, Esc to cancel and progress display. Verify no cost for rejected placement. |
| High | Training emits hud_message but RuntimeHUD does not display it. Controls mix save, restart and unit orders. | Surface costs, missing producer, population, queue, cancellation and status messages. Move session controls to pause, confirm restart and show relevant commands per selection. |
| High | The opening HUD has no health, cargo or current task. Minimap camera rectangle is fixed. | Show selected unit stats, idle worker shortcut, alerts and command feedback. Project actual camera bounds. Test at 1280x720 and 1920x1080 with larger fonts and hotkeys. |
| High | Visibility was drawn as an elevated translucent plane over live enemy models. | P49 hides models per cell. Follow up by scouting, retreating and checking enemy selection, sounds, last-known buildings and map blips. |
| High | No evidence of a complete opponent challenge. AI test accepts either a yard or one new worker. | Measure gather, expand, defend and raid events across seeds and difficulties. Check path stalls at both crossings and prevent overlapping formations. |
| Medium | Six similar workers stand in a line. Gathering drives a single chop animation. | Add distinct team clothing, tool silhouettes, facing, idle, walk, carry, mine, build, attack and death states. Match effects to contact and stop them on pause. |
| Medium | Thin forest, sphere fruit and block-shaped deposits. River and fords are rectangular meshes. | Use clustered tree variants, berry branches, faceted ore, depleted states, bank transitions, shallow water and reed clusters. Keep crossing boundaries and resource hit areas readable. |
| Medium | P49 hall details use extra primitives. Other buildings need matching art direction. | Bake trims into authored meshes after approval, add population and construction cues, then compare silhouettes at maximum zoom. Profile draw calls before and after. |
| Medium | Menu and campaign claims refer to pause and tutorial prompts. | Add skirmish setup, preview, seed, difficulty, settings, tutorial replay, mission select, post-match statistics and review. Verify return to menu and persistence. |
| Medium | Audio verification is limited. | Check order acknowledgements, muted buses, spatial attenuation, hidden enemy cues, concurrent sounds and saved volume preferences. |
| Release | P45 is a pilot. Simulation timings alone cannot validate rendering or a packaged build. | Test two real clients, reconnect and filtered vision. Record rendered p95 frame times, draw calls and memory in a busy match. Export to a clean directory and run offline with save migration and rollback. |

## Evidence

- Before [opening](evidence/phase_29/01_starting_settlement.png) and [P49 opening](evidence/phase_49/opening.png).
- Run Godot with --resolution 1280x720 --script tests/opening_view.gd. D3D12 RTX 3060 Ti rendered 14 entity views, 7 visible. Reviewed the frame. The first pass improves terrain, hall, visibility and stock labels. It does not replace the worker or resource art.
- Headless qa10_vision_test, qa16_terrain_test and e2e_playable_test passed. The last suite uses scripted state changes.
- Run --headless --script tests/world_restore_test.gd. Failed as expected on this build. Saved 14 entities, applied true, restored 16 entities and 16 views. This test uses an in-memory snapshot and leaves the player's files untouched.
