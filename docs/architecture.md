# Simulation, scene ownership and data

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Ownership

~~~mermaid
flowchart TD
 Input[Player input] --> Queue[Command queue]
 AI[AI planner] --> Queue
 Queue --> Rules[Simulation]
 Rules --> State[Match state]
 State --> View[World and HUD]
 State --> Save[Snapshot writer]
~~~

Use one Match scene per game. Its Node3D children are Terrain, Entities, CameraRig and Effects. Add HUD under CanvasLayer. Keep settings and profile services across matches. Dispose of match signals, pools and timers when returning to the menu. Suggested directories are res://scenes, scripts/sim, scripts/view, resources, assets, shaders and tests.


| Module | Input → output | Invariant |
|---|---|---|
| commands.gd | tick, issuer, sequence, actor IDs, target → accepted order or reason | Reject duplicate sequence and foreign actors |
| grid.gd | footprint and passability revision → reserved cells | Commit whole footprint or none |
| movement.gd | goals and slots → positions | Never occupy blocked cells |
| economy.gd | work and receipts → cargo or stock | Deposit transaction occurs once |
| production.gd | escrow and free exit → spawned ID | Blocked exits retain paid order |
| combat.gd | target and cooldown → damage events | Resolve simultaneous hits before deaths |
| vision.gd | living observers → visible cell mask | Publish only permitted contacts |
| presenter.gd | prior and current snapshots → interpolated poses | No gameplay writes |

## Tick and data

Sort commands by tick, player and sequence. Validate, reserve, move, work, resolve combat, clear deaths, recompute vision, test result and publish. AI reads the previous published view. Defer expensive path jobs with a fixed request limit and process older requests first. Pause stops simulation ticks while settings remain usable.

Example proposed immutable definition for scripts/sim/unit_def.gd

~~~gdscript
class_name UnitDef
extends Resource

@export var id: StringName
@export var hp: int = 40
@export var speed_mps: float = 3.0
@export var cost: Dictionary = {"food": 50}
@export var view: PackedScene
~~~

Store mutable HP, cargo, cooldown, owner and current order per entity ID. Never mutate shared definitions during a match. Validate duplicate IDs, missing views, negative costs and prerequisite cycles before loading.

Use building definitions with footprint, allowed producers and queue slots. Technology records contain prerequisites, modifiers and scope. Culture records reference allowed IDs. Map records contain seed, grid and spawn arrays. AI profiles hold planning periods and reserve targets. Mission records hold triggers, objectives and next mission IDs. Cue records hold event, pool limit and asset path. Use symbolic IDs in saved state to survive resource moves.

## Navigation decision

Start with grid A* over eight neighbours. Forbid cutting blocked corners. Use inflated obstacles for wide units. Share a coarse route per squad, reserve individual destination slots and stagger repaths. Replan after 20 ticks without progress. After three failed attempts report unreachable and retain a stop order. Compare against navigation regions on the same choke test. Introduce flow fields only if many agents share goals and path time exceeds budget.
