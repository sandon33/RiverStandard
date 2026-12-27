# Terrain, visibility and map generation

## Oyster Reach | 27 December 2026

World positions below are X and Z in metres. Start at (144,384). Follow the western trail to the dock near Z 375. Send workers to the two buoy clusters near (99,371) and (102,399) for food. The limestone quarry is at (120,397) and a broken outcrop lies near (144,404). Approach (157,347) from the south to reach the summit. Cliff cores block travel. The river turns past the right of the village with crossings near Z 388 and 572. Deep water stays closed to land units. Boats are scenery.

Grid spacing is 0.5 m across 768 m. Hall, house and yard footprints span 12, 6 and 9 cells respectively. Long paths beyond 150 cells use weighted A* with factor 1.12. Workers recalculate travel after reservation changes. Use the Oyster Reach quick slot for new games.

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Live Twin Fords expansion

The match uses 768 x 768 one-metre cells. Halls occupy eight cells per side around (144,384) and (624,384). The river follows WorldMacroAdapter. Ford rows are 195-212 and 555-572 inclusive. Read crossing centres from map_data. Mirror through (767-x,767-z). Use [MapUpdateV1](MapUpdateV1_Plan.md) for current implementation status.

## Historical Twin Fords proposal

A 96 × 96 grid spans 192 m. Origin is the north-west corner, x east and z south. Hall centres sit at (16,48) and (80,48). The river blocks columns 45–50 except rows 24–29 and 66–71. Place standard sites at (43,27) and (52,68). Both banks have equal travel distance to each crossing pair in aggregate.

1. Build the west half from a seeded stream. Reserve a six-cell clear ring around the hall and two four-cell routes to crossings.
2. Put six berry bushes of 100 F and 12 trees of 100 W at 7–11 cells from home. Place 600 S and 600 G seams 13–17 cells out. Add a contested 20-tree grove near the upper ford.
3. Rotate resource footprints and terrain through 180 degrees using (95−x,95−z). Revalidate both hall exits. Add nonblocking reeds and stones from a separate decorative stream.
4. Flood-fill from each exit. Require both fords, all starting resources and a legal yard site. Reject if equivalent route lengths differ by over two cells. Retry at most 16 times, then load a validated handmade layout.

## Visibility

Keep explored bits and current observer counts per team. Update moved observers every four ticks, remove dead observers immediately. Ridges block cells behind them. Forest decoration does not. Render explored land muted, unknown land dark, visible land in full color. Hide moving contacts immediately on loss of vision. Retain a dated silhouette of last-seen structures until rescanning. Filter minimap, audio, hover, selection and AI from the same visibility source.

## Later maps

Salt Reach is a dry 128² plateau with sandstone cuts, thorn scrub and two shared wells. Use dust gusts and sparse insects. Pine Narrows has snow patches, evergreen belts, deer and three cliff passes. Use wind, cold shadows and visible pass edges. Delta Isles requires boat pathing and dock placement tests before production. Keep seasons, rain and water motion cosmetic until both sight and fairness tests cover weather.
