# Change history

[Project index](gameplan.md) · Revision 0.1 · Design proposal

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
