# Production specification

[Project index](gameplan.md) · Revision 0.1 · Design proposal

## Contents

[Environment](#environment) · [Match contract](#match-contract) · [Presentation](#presentation) · [System ownership](#system-ownership)

## Environment

The documentation workspace exposed Godot 4.8.stable.official.6b1d9928d and Blender 4.3.2. Blender started in background mode and reported its version through bpy. No project.godot, local project scenes or dedicated Godot or Blender skills were visible. The developer reports both MCP servers live locally. Neither connection was exposed to this session. No skill installation, project edits, game runs or asset imports occurred. Follow [local verification](docs/mcp_setup.md) before implementation.

## Match contract

Use an original skirmish called Twin Fords. Both sides start with one hall and six workers. No starting troops. Spawn a visible home clearing, hide the opposing bank and explain how to scout. A match proceeds through setup, loading, active play, optional solo pause, result and review. Freeze commands on result and retain the final map for inspection. Restart reconstructs initial state from the same seed.

The prototype uses a fixed simulation step of 50 ms. One terrain cell spans two metres. Measure speed in metres per second and range from the nearest footprint edge. Apply costs when orders enter production. Use integer quantities in saves. All numbers are initial proposals pending playtests.

## Presentation

Use earthen plaster, rough timber, baked tile and faded dyed fabric. Distinguish homes by low pitched roofs, depots by open sheds and military yards by striped awnings. Keep the command flag above roof height. North-west sunlight should leave the far side of units readable. Limit haze to the horizon. Preserve matte surfaces and avoid neon or glass interface panels.

## System ownership


| Question | Authority | Change together |
|---|---|---|
| How much does it cost? | [Balance](docs/balancing.md) | Tooltips and test fixtures |
| Who can use it? | [Culture](docs/civilizations.md) | Production filters and AI |
| What happens on click? | [Controls](docs/ui_ux.md) | [Rules](docs/gameplay.md) and command validation |
| What persists? | [State](docs/networking.md) | [Simulation](docs/architecture.md) and migration tests |
| What is ready? | [Progress](docs/progress.md) | Test evidence and changelog |

## Example event chain

A worker swings an axe. The simulation credits cargo on a work tick. The view aligns chips and a single impact with contact. At capacity the worker returns to a depot. Only the deposit updates spendable wood. If the depot falls, reroute the worker with cargo intact. Reproduce this sequence before authoring further professions.
