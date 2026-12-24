# Screens, controls and accessibility

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Screen flow

Boot checks settings and loads the menu. Play opens Skirmish with map preview, culture, difficulty, seed, victory rule and start button. Disable start on invalid setup and focus the offending field. Loading reports terrain, assets and simulation stages separately. A failure returns to setup with the seed intact. The result screen offers statistics, review, rematch and menu.

Tutorial prompts teach one action at a time. Highlight an idle worker, select a tree, wait for deposit and place a house. Advance from simulation events even if the player acts early. Offer replay and dismiss. Campaign cards show prerequisites, difficulty and completion. A later lobby shows slots, teams, readiness and build mismatch. Disable launch until every participant is compatible.

## HUD layout at 1920 × 1080


| Region | Anchor and dimensions | Interaction |
|---|---|---|
| Stocks | top left, 640 × 52 | show food, wood, stone, gold and used plus reserved capacity |
| Age | top centre, 240 × 52 | open research dependencies |
| Objectives | top right, 320 × 140 | focus map target, collapse |
| Alerts | left above map, last three | click to centre, deduplicate raids |
| Minimap | bottom left, 240 square | click pan, right click order, outline camera |
| Selection | bottom centre, 560 × 180 | portraits, HP, cargo, queue and cancel |
| Commands | bottom right, 4 × 3 grid | cost, hotkey, cooldown and unavailable reason |

Use CanvasLayer → Control → MarginContainer with anchored HBoxContainer and GridContainer groups. Consume UI input before world selection. A pressed button keeps focus until release. Tooltips open after 350 ms or keyboard focus. Hide empty selection controls and keep common commands for mixed groups.

Use dark walnut panels, ivory labels, muted brass dividers and a solid outline on focus. Start at 18 px body type. At 1280 × 720 collapse labels before shrinking icons below 36 px. Test 100–150 percent scale, high contrast, reduced motion, subtitles, shape-coded teams and long localized strings.

## Bindings

WASD pans. Wheel zooms from 14 to 52 m height. Q/E rotate. Space centres selection. Drag left selects, double click selects visible same-type units, Ctrl+number saves a group, number recalls it. A then ground attack-moves, H holds, S normally pans so use X for stop. B opens build. Esc cancels mode before opening pause. Edge scroll is optional. Rebinding must flag conflicts.

Pause offers resume, save, load, settings and quit. Show save time, version and map before overwrite. Restore focus after cancelling. Audio and graphics previews revert on cancel. Credits list contributors and licensed materials.
