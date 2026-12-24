# Visual Acceptance Tests

Every presentation and gameplay milestone requires launching the **actual configured main scene** (`scenes/Match.tscn`) with graphical rendering enabled, capturing a real screenshot to `docs/evidence/phase_XX/`, and inspecting it directly.

| Test ID | What Must Be Visually Confirmed | Evidence Path | Status |
|---|---|---|---|
| V-01 | Populated Twin Fords terrain (grass, river channel, north/south fords) | `docs/evidence/phase_29/01_starting_settlement.png` | **PASS** |
| V-02 | Player 1 Hall (`B01_hall.glb`) and 6 grounded workers (`U01.glb`) visible near home | `docs/evidence/phase_29/01_starting_settlement.png` | **PASS** |
| V-03 | Resource nodes (trees, berry bushes, stone, gold) clearly readable at default zoom | `docs/evidence/phase_29/01_starting_settlement.png` | **PASS** |
| V-04 | Camera centered on player 1 home settlement at playable RTS angle/height | `docs/evidence/phase_29/01_starting_settlement.png` | **PASS** |
| V-05 | Warm NW sunlight, matte palette, readable shadows & ground contrast | `docs/evidence/phase_29/01_starting_settlement.png` | **PASS** |
| V-06 | Selection ring visible beneath selected worker(s) | `docs/evidence/phase_30/02_selected_worker_ring.png` | **PASS** |
| V-07 | HUD visible and unclipped at `1280×720` (stocks, pop, selection, commands) | `docs/evidence/phase_29/01_starting_settlement.png` | **PASS** |
| V-08 | Runtime console shows zero script/resource errors | `tests/e2e_playable_test.gd` | **PASS** |
