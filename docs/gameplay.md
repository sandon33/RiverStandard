# Player rules, economy and combat

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Orders and gathering

Left click selects. Right click chooses gather, repair, attack or move based on target and actor capability. Mixed groups dispatch only eligible actors to specialist work. Shift appends up to 16 orders. A replacement clears queued intent, preserves cargo and releases reservations. Stop cancels the current order. Hold forbids pursuit. Attack-move resumes the route after combat. Patrol alternates two points. Guard follows within 4 m and intercepts nearby threats.

A worker reserves one free interaction slot on a source, walks there, gathers to capacity, deposits at the nearest reachable hall or depot by route length and resumes. Switching resource type requires depositing first. Depleted nodes release all claimants, who search within 12 m for the same type. If none is reachable show idle. Death discards cargo. Track losses separately.

## Settlement

Snap the ghost to cells and rotate in quarter turns. Require explored and currently visible dry land, a reachable perimeter, free footprint and affordable cost. Display the first invalid reason. Recheck on command execution. A successfully placed foundation reserves cells and cost together. One worker supplies full speed. Each of two helpers adds half speed. Show stakes, frame and finished stages at 0, 33 and 100 percent.

Cancel a foundation for the floored fraction of cost still unbuilt. Enemy destruction refunds nothing. A repair consumes one wood per 10 restored HP, capped at maximum. A completed house expands capacity. Losing housing never deletes units. Suspend new starts until capacity returns.

A producer has five paid slots. Reserve population on enqueue. Cancel an unstarted item for full refund and active training for its unfinished fraction. Destruction releases reservations and loses queued cost. Spawn at the nearest legal exit, then walk to the rally point. If surrounded, wait and show a blocked icon.

## Warfare and result

Prefer explicitly targeted enemies, then immediate attackers, then the nearest visible hostile. Break ties by entity ID. Melee checks reach at impact. Arrows travel to the last aim point at 18 m/s and hit the nearest enemy within 0.6 m on arrival. No friendly damage. A unit can dodge by moving. Draw a projectile only once per shot. Cooldowns continue after switching targets.

Line maximizes frontage, column fits a ford and square shelters archers. Compress to column on narrow paths and restore assigned slots on exit. Keep the slowest member’s speed until contact. Do not assign passive stat bonuses for changing formation.

Destroy the last enemy hall to win. Simultaneous final losses draw. Resignation ends solo play. Review shows deposited resources, losses, idle worker time and hall damage. Add objective victories only in explicitly configured scenarios.

## Later rules

A standard costs 60 wood and takes one worker 20 s to raise. Within 12 m a friendly loaded worker gains 20 percent speed, never stacking. An uncontested hostile worker channels for 15 s to capture it. Any defending soldier pauses capture. Empty sites decay by one second per second. Reveal ownership and location only. Test both raiding and defensive strategies.

For teams, lock alliances at setup. Offer mutual vision by consent. Transfer tribute atomically after validating funds. Later scenario treaties can expire with 30 s warning. Trade pays on arrival based on route length measured when the route opens. Reject duplicate endpoint loops.
