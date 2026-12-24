# Milestones and current handoff

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Current handoff

Phase 00 (`P00-T001`, `P00-T002`, QA-00 exit check) verified on 2026-12-24. **2 of 50 implementation tasks verified.** Next unblocked task: `P01-T001` in [the backlog](development_tasks.md).


| Milestone | Phases | First-pass days | State |
|---|---|---|---|
| Prototype | P00–P04 | 17 | In progress (P00 done) |
| Slice | P05–P10 | 26 | Open |
| MVP | P11–P13 | 12 | Open |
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
