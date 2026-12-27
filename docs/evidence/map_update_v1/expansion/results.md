# 27 December 2026 | Twin Fords expansion checks

Windows, Godot 4.8.stable.official.6b1d9928d, D3D12 Forward+, RTX 3060 Ti. Seed 41 except where indicated. Run from the project root using the Godot console. User data was isolated in a temporary APPDATA directory.

| Command arguments | Observed result |
|---|---|
| --headless --script tests/qa03_grid_test.gd | 100/100 seeds 0-99 reached both fords from both exits. Zero fallbacks. 152 sources on seed 41. |
| --headless --script tests/qa04_movement_test.gd | 12 actors crossed each ford in 18.1 simulated seconds, restored line formation and recorded zero blocked entries. |
| --script tests/terrain3d_trial.gd | [Trial](trial.png) saved and reopened 128 m terrain region, zero measured height error at sampled vertices, 900/900 full-mode ray checks within 0.1 m. Rock control layer 2. |
| --script tests/e2e_playable_test.gd | Scripted TEST 01-12 passed. [Start](01_starting_settlement.png), [selection](02_selected_worker_ring.png), [house](03_house_and_new_worker.png), [pause](04_pause_menu_overlay.png). |
| res://tests/expansion_mines.tscn | Three separate workers delivered 10 iron, 10 gold and 10 stone. JSON stock round trip passed. [Iron entrance](iron.png). |

Adjacent checks passed for QA05, QA06, QA09, QA10, QA13, QA16, QA19, HUD buttons and repeated movement speed. These automated checks do not establish complete world restoration, manual playability, rendered performance or export readiness. The mining fixture submits orders through MatchInput and advances ticks programmatically.
