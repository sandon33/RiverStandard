# Numerical reference and worked examples

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

All values are provisional. F food, W wood, S stone, G gold. Each side starts with 10 workers. Start at 200 F, 180 W, 50 S, 0 G. Hall capacity 10. Houses add 5 up to 100. Reserve one population per unit except ram which uses three.


| ID | Cost / seconds | HP / armor | Hit / interval s | Reach / speed / sight in m, m/s, m | Bonus |
|---|---|---|---|---|---|
| worker | 50F / 20 | 40 / 0 | 3 / 2 | 1 / 2.2 / 14 | none |
| guard | 60F 20W / 24 | 90 / 2 | 9 / 1.5 | 1.8 / 3 / 10 | +8 vs rider |
| bow | 40F 40W / 28 | 50 / 0 | 7 / 2 | 12 / 3.2 / 14 | +3 vs guard |
| rider | 90F 30G / 35 | 115 / 2 | 12 / 1.5 | 1.5 / 5 / 14 | +5 vs bow |
| ram | 140W 60G / 50 | 220 / 5 | 8 / 3 | 2 / 1.6 / 8 | +42 vs structure |

| Building | Cells | Cost / seconds | HP / armor | Unlock and output |
|---|---|---|---|---|
| hall | 4×4 | initial only | 1200 / 3 | worker, research, all deposits |
| house | 2×2 | 40W / 20 | 250 / 1 | hall, housing |
| depot | 2×2 | 60W / 25 | 350 / 1 | hall, all deposits |
| yard | 3×3 | 100W / 40 | 600 / 2 | hall, guard and bow |
| plot | 2×2 | 50W / 20 | 120 / 0 | depot, 250 food for one worker |
| tower | 2×2 | 60W 80S / 40 | 550 / 3 | yard, 8 damage per 2 s within 12 m |
| stable | 3×3 | 130W / 45 | 650 / 2 | charter, rider |
| workshop | 3×3 | 120W 40S / 45 | 700 / 2 | charter, ram |

## Worked checks

- Damage is max(1, base + type bonus − armor). A bow hits a guard for 8. Twelve hits kill. With no misses and the first shot at zero, the last arrow leaves at 22 s. A guard hits a rider for 15 and needs eight hits.
- A worker carries 10. Gathering rates per second are food 1, wood 1, stone 0.8 and gold 0.5. Preserve fractional work across ticks. With a 6 m path each way, wood takes 10 + 4 seconds per load. Two workers deposit 160 wood by 120 s with uninterrupted trips, no congestion and a first trip from the depot.
- Opening a yard, house and guard spends 160 W and 60 F. That leaves 20 W and 140 F before deposits. Cancelling a yard at 25 percent returns 75 W.
- Midgame benchmark at 8 minutes targets 12–20 workers and at least four troops. By minute 20 target a contested crossing. If both players consistently stockpile over 600 wood, inspect production access before reducing gathering rates.

Compare 20 paired seeds with swapped sides. Flag side win shares outside 40–60 percent for investigation. Record opening orders, first contact and idle time. Change one variable per run.
