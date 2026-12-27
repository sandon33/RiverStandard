# Risks and unresolved decisions

## Villager animations

Select a villager and zoom in during fishing or hammering to review approximate hand grips. Construction keeps its timer even if no idle builder is available.


## Live villagers | 27 December 2026

The earlier live binding note is superseded. Ten workers fill the hall. Build a house to expand to 15. The worker speed fixture and balance table now match the existing 2.2 m/s runtime value.

## Villager pack | 27 December 2026

Play Walk or Run on a skirted villager to review hem intersections. Tool grips are approximate. These variants share four bases and are not bound to live units.

## Oyster Reach HUD | 27 December 2026

Settings apply to this session. Exit confirmation was opened and canceled in the interactive test. Packaged application exit remains unverified. A stale UI hover previously blocked selection in QA-02. The hit check now validates the actual pointer coordinates.

## Oyster Reach | 27 December 2026

Start the default match with Godot 4.8 to reproduce the legacy bush-02 surface format warning. The model renders. Check building corners on steep shoulders before treating hillside placement as fully validated. The smoke test covers stock restoration, not complete entity restoration. Boats are decorative. The renderer comparison and export checks remain open.

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

These are open risks and decisions. No game defects have been reproduced.


| ID | Risk | Owner and action | Close when |
|---|---|---|---|
| R01 | Existing project unavailable here | Developer, run P00 locally | Closed (2026-12-24): `project.godot` inspected; no main scene set yet (expected before P01) |
| R02 | MCP operations unknown | Tools lead, compare returned editor objects | Closed (2026-12-24): Godot MCP and Blender MCP live; QA-00 cube export/import passed |
| R03 | Choke congestion | Gameplay, test staggered paths | Closed (2026-12-24): QA-04 passed on both north & south fords (18.7 s each, 0 blocked-cell entries) |
| R04 | Hardware target provisional | QA, choose representative machine | Three timing traces attached |
| R05 | Scope exceeds solo capacity | Producer, defer P20 and optional content | MVP backlog estimated from actual prototype velocity |
| R06 | Save divergence | Simulation, compare tick snapshots | First mismatch fixed and QA-19 passes |
| R07 | Art and sound rights | Producer, maintain provenance ledger | Closed (2026-12-24): `LICENSES.txt` records Godot MIT license and original Blender-authored assets |
| R08 | Workspace is not a Git repository | Developer, initialize Git before P01 changes | Closed (2026-12-24): Git initialized on `main`, pushed to `https://github.com/sandon33/RiverStandard.git` (`943901f`) |
| R09 | Godot MCP `update_project_uids` path bug | Tools lead, use Godot CLI `--import` when needed | `resave_resources` stops prepending `res://` to absolute paths |

## Defect entry

- **Low · R09 · Godot MCP `update_project_uids` prepends `res://` to absolute Windows path** (2026-12-24, Godot 4.8.stable.official.6b1d9928d, Windows): Calling `update_project_uids` with `projectPath: "e:/WORK/GAME/Vasu/vasu"` searched `res://e:/WORK/GAME/Vasu/vasu/` and reported 0 scenes/scripts found. Workaround: run `Godot_v4.8-stable_win64_console.exe --headless --path . --import` directly when importing/resaving resources.
- **Note · No Godot-specific Agent Marketplace skills found** (2026-12-24): Marketplace search for `godot`/`blender` returned official `blender` plugin (MCP already live) and CAD/robotics plugins, with no dedicated Godot skill package. Existing local `blender-*` (5.2+/5.3) skills are already installed.

Record severity, build, operating system, map seed, reproduction steps, expected behavior, observed behavior, frequency, attachment, owner and retest build. Treat data loss, repeatable crashes and unwinnable required missions as release blockers.

## R10 - Release blocker, incomplete restore

Windows Godot 4.8.stable.official.6b1d9928d seed 41. Run --headless --script tests/world_restore_test.gd. Capture starting state, train a worker, advance 600 ticks, apply snapshot. Expected 14 entities and views. Observed success with 16 of each (1/1). Avoid relying on quick load. P50 retest pending. See docs/quality_audit.md.

## Map expansion checks on Godot 4.8, seed 41

- R10 remains open. The 768 m HUD uses quick_save_twin_fords_768 to isolate legacy saves. Stock restore alone cannot restore entities.
- M7 run tests/terrain3d_trial.gd using DYNAMIC_GAME and cast across the entire region. Only 497/900 rays matched because collision follows the camera. FULL_GAME matched 900/900 in the sample. Full-map cost remains unmeasured.
- M11b download from cdn.3dassets.dev failed with curl error 6. Local iron portal in use. Existing Shapespark bush mesh emits an old surface format warning at match startup.
- QA04 previously tested fixed points away from the generated river. It now crosses both real fords. The first enlarged seed 41 layout missed the 26 s wood delivery window. A starter tree by each exit restored the original acceptance check.
