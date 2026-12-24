# Reproducible tests and profiling

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Test protocol

Every case starts **unrun**. Use seed 41 and mirrored teams unless specified. For 100-seed runs use 0 through 99. Record case, revision, platform, seed, input sequence, expected, actual, evidence location and owner. Repeat failures with identical inputs before changing code.

Run arithmetic and command validation without rendering. Use a small instrumented scene for paths and orders. In the wood fixture start at the depot with two free slots, exactly 6 m travel in each direction and no waiting. For combat place the bow within range and disable guard pursuit. In vision tests compare the observer’s filtered state before and after crossing the boundary.

## Performance protocol

Target a provisional Windows PC with six CPU cores, 16 GB RAM, discrete 6 GB GPU and 1080p medium. Log exact hardware and renderer before claiming results. Warm up 30 s, record 180 s three times per load at 100, 250, 500 and 1000 actors. Half march through a choke and half fight. The last two counts are stress cases.

Aim for 60 FPS at 250 actors with 95th percentile frame time ≤16.7 ms, GPU ≤14 ms, simulation ≤6 ms per tick including AI ≤2 ms and navigation ≤2 ms. Flag over 1500 draw calls, 2 million visible triangles, 2 GB texture use or 4 GB process memory. Compare identical camera paths before and after changes. Test repeated restart for growing entity and voice counts.

## Phase cases

### QA-00

Record local versions and inspect main scene. Test both connections and import cube. **Pass condition** — Cube measures 2 m within 1 cm and scene root matches editor.

### QA-01

Create Match and immutable definitions. Run fixed clock and restart. **Pass condition** — 600 ticks take 30 simulated seconds and restart clears IDs.

### QA-02

Bind pan zoom and drag selection. Dispatch orders and show selection count. **Pass condition** — Select 12 actors and recall after moving camera without UI click-through.

### QA-03

Block water and reserve cells. Generate Twin Fords and route around wall. **Pass condition** — Both spawns reach both fords on 100 seeds.

### QA-04

Allocate formation slots. Compress through ford and restore line. **Pass condition** — 12 units cross within 90 s with zero blocked-cell entries.

### QA-05

Implement source slots and cargo. Deposit and redirect after depot removal. **Pass condition** — Two workers deliver 160 wood in controlled 120 s fixture.

### QA-06

Preview and validate footprints. Build and cancel staged foundation. **Pass condition** — Quarter-built yard returns 75 wood and frees every cell.

### QA-07

Reserve population and cost. Queue spawn and rally. **Pass condition** — Blocked exit releases exactly one paid unit when cleared.

### QA-08

Resolve hits and cooldowns. Add projectiles and hall defeat. **Pass condition** — 12 stationary bow hits kill guard and simultaneous hall losses draw.

### QA-09

Schedule economy decisions. Scout and send first raid. **Pass condition** — Standard AI trains troops and issues a reachable raid by 12 min on seed 41.

### QA-10

Track explored and current masks. Filter map cues and AI observations. **Pass condition** — Hidden squad absent from hover audio minimap and target list.

### QA-11

Validate doctrine exclusion. Apply modifiers and serialize pending choice. **Pass condition** — Repeated load grants guard bonus exactly once.

### QA-12

Create League roster and AI mirror. Check producers and starting stock. **Pass condition** — Both sides have six workers and identical stock at tick zero.

### QA-13

Build HUD and basic snapshot slots. Run tutorial and load a mid-match save. **Pass condition** — Three complete matches with working reload and no clipped controls at 720p.

### QA-14

Rig worker and approve export. Produce modular buildings and army LODs. **Pass condition** — One contact event per loop over 30 loops and no floating feet.

### QA-15

Route cue buses and pools. Mix adaptive layers and debris. **Pass condition** — World voices stay within 32 and disabling music leaves warning audible.

### QA-16

Author dry and snow variants. Validate routes and resource parity. **Pass condition** — 100 seeds per biome pass two-cell route tolerance.

### QA-17

Add Charter Compact and standards. Implement contested capture and tribute. **Pass condition** — 15 clear seconds flip ownership and loaded speed never exceeds 1.2 times base.

### QA-18

Create surveyor tutorial mission. Add courier defence and survival timer. **Pass condition** — Courier loss triggers fallback marker and win advances once.

### QA-19

Add migration and backup recovery. Record replay checkpoints. **Pass condition** — Corrupt slot leaves active match intact and replay matches 600 ticks.

### QA-20

Validate two clients on host. Simulate loss and reconnect. **Pass condition** — Repeated orders charge once and rejoin restores permitted view within 60 s.

### QA-21

Capture baseline at four loads. Optimize largest measured cost. **Pass condition** — Meet signed hardware budget for three runs or reduce supported count.

### QA-22

Run regression and usability matrix. Fix blockers and retest. **Pass condition** — No open critical issues and all required cases evidenced.

### QA-23

Export clean candidate and package licenses. Restore backup on fresh machine. **Pass condition** — Offline match launches and old save loads after reinstall.

### QA-24

Triage reports with reproductions. Rehearse patch and rollback. **Pass condition** — Previous release opens preserved save after rollback.

## Negative tests

- Submit two orders against the same remaining funds. Only the first reserves cost.
- Destroy the only depot and hall in a sandbox without victory logic. Workers keep cargo and stop retrying every frame.
- Rebind an occupied key, cancel, reload settings and verify the previous binding survives.
- Inject a future save version. Display an explanation without touching the active world.
- Run networking at 150 ms round trip and 2 percent loss for 10 minutes. Confirm zero duplicate spawns and no hidden enemy IDs in client observations.
