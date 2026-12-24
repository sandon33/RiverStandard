# Mandatory Gameplay Acceptance Tests (TEST 01 – TEST 12)

Tests must run against the **actual player-facing `scenes/Match.tscn` runtime** using real player commands/actions — never by mutating simulation state directly.

| ID | Description | Status | Evidence |
|---|---|---|---|
| **TEST 01** | Press F5; populated playable world appears | **PASS** | `docs/evidence/phase_29/01_starting_settlement.png` |
| **TEST 02** | Verify 1 starting town hall and 6 villagers for local player | **PASS** | `docs/evidence/phase_29/01_starting_settlement.png` |
| **TEST 03** | Select a villager; visible selection indicator appears | **PASS** | `docs/evidence/phase_30/02_selected_worker_ring.png` |
| **TEST 04** | Right-click ground; villager moves to destination | **PASS** | `tests/e2e_playable_test.gd` |
| **TEST 05** | Right-click tree; villager gathers wood, returns to hall, wood counter increases | **PASS** | `tests/e2e_playable_test.gd` |
| **TEST 06** | Construct building; cost deducted, visual progress, becomes functional | **PASS** | `docs/evidence/phase_33/03_house_and_new_worker.png` |
| **TEST 07** | Train villager; training completes and new unit appears | **PASS** | `docs/evidence/phase_33/03_house_and_new_worker.png` |
| **TEST 08** | Enemy AI independently gathers, builds, and produces units | **PASS** | `tests/e2e_playable_test.gd` |
| **TEST 09** | Combat, damage, death, and entity removal | **PASS** | `tests/e2e_playable_test.gd` |
| **TEST 10** | Save and reload reconstructs matching world & entities | **PASS** | `tests/e2e_playable_test.gd` |
| **TEST 11** | Restart restores starting settlement with zero duplicate entities | **PASS** | `tests/e2e_playable_test.gd` |
| **TEST 12** | Complete match through victory or defeat | **PASS** | `tests/e2e_playable_test.gd` |
