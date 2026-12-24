# Save files, replays and multiplayer

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Persistence first

At a completed simulation tick, freeze an immutable snapshot containing schema version, content revision, map seed, generated terrain changes, random stream states, next entity ID, tick, players, stocks, cargo, units, HP, orders, work fractions, projectiles, buildings, reservations, research, AI timers, visibility memory and objectives. Store settings and campaign unlocks separately.

Write to a temporary slot, reopen and validate unique IDs, references and nonnegative stocks. Rotate the previous valid save to backup before replacement. On load validate into a fresh match before discarding the active one. Reject future schemas with a human-readable version message. Run ordered migrations on a copy. Keep three rotating autosaves at five-minute intervals in solo play.

Record replay header, initial snapshot, accepted orders and periodic snapshots every 30 seconds. Seek from the preceding checkpoint. Compare gameplay state after 600 ticks against uninterrupted play. If divergence persists, play recorded snapshots with interpolation and label compatibility limits.

## Optional two-player prototype

Prefer a server-owned simulation. Pure lockstep saves bandwidth but needs reproducibility across machines. Replicating all state risks revealing hidden units. Send each player a filtered initial view and subsequent changed visible records. Keep the local simulation behind the same command interface.

Client sends sequence, intended tick, actor IDs, action and target. Server verifies owner, vision, prerequisites and cost. Acknowledge or reject with reason. Use reliable ordered commands and periodic replaceable position updates. Begin at 10 updates/s with a 100 ms interpolation buffer. Display immediate order markers while waiting.

Lobby requires matching content versions, team choice and readiness. On disconnect reserve the slot for 60 s. Rejoin with fresh filtered snapshot and last accepted sequence. Spectators see only an assigned side until match end. Test late packets, repeated commands, hidden targets and host loss. Defer public matchmaking until dedicated hosting and support costs are approved.
