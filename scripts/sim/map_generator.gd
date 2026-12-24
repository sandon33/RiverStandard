class_name TwinFordsGenerator
extends RefCounted

## Seeded symmetric map generator for Twin Fords (docs/maps.md).
## 96x96 grid, river columns 45..50 except ford rows 24..29 and 66..71.

const GRID_SIZE: int = 96
const RIVER_X_MIN: int = 45
const RIVER_X_MAX: int = 50
const FORD_NORTH_Y_MIN: int = 24
const FORD_NORTH_Y_MAX: int = 29
const FORD_SOUTH_Y_MIN: int = 66
const FORD_SOUTH_Y_MAX: int = 71

const HALL_WEST_CENTER := Vector2i(16, 48)
const HALL_EAST_CENTER := Vector2i(80, 48)
const HALL_WEST_ORIGIN := Vector2i(14, 46) # 4x4 footprint
const HALL_EAST_ORIGIN := Vector2i(78, 46) # 4x4 footprint
const FORD_NORTH_MID := Vector2i(47, 26)
const FORD_SOUTH_MID := Vector2i(47, 68)
const STANDARD_WEST := Vector2i(43, 27)
const STANDARD_EAST := Vector2i(52, 68)
const MAX_RETRIES: int = 16

const BERRY_COUNT_PER_SIDE: int = 6
const TREE_COUNT_PER_SIDE: int = 12
const CONTESTED_GROVE_PER_SIDE: int = 10


static func generate(map_seed: int) -> Dictionary:
	for attempt in range(MAX_RETRIES):
		var candidate := _try_generate(map_seed + attempt * 7919, false)
		if bool(candidate["valid"]):
			candidate["seed"] = map_seed
			candidate["retries"] = attempt
			candidate["used_fallback"] = false
			return candidate
	var fallback := _try_generate(0, true)
	fallback["seed"] = map_seed
	fallback["retries"] = MAX_RETRIES
	fallback["used_fallback"] = true
	return fallback


static func _try_generate(rng_seed: int, deterministic_fallback: bool) -> Dictionary:
	var grid := NavGrid.new(GRID_SIZE, GRID_SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed

	# Carve river columns 45..50 except ford rows 24..29 and 66..71
	for x in range(RIVER_X_MIN, RIVER_X_MAX + 1):
		for y in range(GRID_SIZE):
			var is_ford := (y >= FORD_NORTH_Y_MIN and y <= FORD_NORTH_Y_MAX) or (y >= FORD_SOUTH_Y_MIN and y <= FORD_SOUTH_Y_MAX)
			grid.set_cell_type(Vector2i(x, y), NavGrid.CellType.FORD if is_ford else NavGrid.CellType.WATER)

	# Reserve both 4x4 hall footprints (IDs 1 and 2 reserved for initial halls)
	grid.reserve_footprint(HALL_WEST_ORIGIN, Vector2i(4, 4), 1, true)
	grid.reserve_footprint(HALL_EAST_ORIGIN, Vector2i(4, 4), 2, true)

	var west_resources: Array[Dictionary] = []
	var used_cells: Dictionary = {}

	# Helper to reserve and avoid protected areas
	var place_west := func(kind: StringName, amount: int, candidates: Array[Vector2i], count: int) -> int:
		var placed := 0
		if not deterministic_fallback:
			_shuffle_cells(candidates, rng)
		for cell in candidates:
			if placed >= count:
				break
			if _is_protected(cell) or used_cells.has(cell):
				continue
			if cell.x < 2 or cell.x >= RIVER_X_MIN - 1 or cell.y < 2 or cell.y >= GRID_SIZE - 2:
				continue
			if grid.get_cell_type(cell) != NavGrid.CellType.DRY or grid.is_reserved(cell):
				continue
			var mirror := Vector2i(GRID_SIZE - 1 - cell.x, GRID_SIZE - 1 - cell.y)
			if _is_protected(mirror) or used_cells.has(mirror):
				continue
			if grid.get_cell_type(mirror) != NavGrid.CellType.DRY or grid.is_reserved(mirror):
				continue
			used_cells[cell] = true
			used_cells[mirror] = true
			west_resources.append({"kind": kind, "amount": amount, "cell": cell})
			placed += 1
		return placed

	# 1. Six berry bushes (100 food) and 12 trees (100 wood) at 7..11 cells from home
	var home_ring := _cells_in_distance_ring(HALL_WEST_CENTER, 7, 11)
	place_west.call(&"food", 100, home_ring, BERRY_COUNT_PER_SIDE)
	place_west.call(&"wood", 100, home_ring, TREE_COUNT_PER_SIDE)

	# 2. Stone (600) and gold (600) seams at 13..17 cells from home
	var seam_ring := _cells_in_distance_ring(HALL_WEST_CENTER, 13, 17)
	place_west.call(&"stone", 600, seam_ring, 1)
	place_west.call(&"gold", 600, seam_ring, 1)

	# 3. Contested 20-tree grove near upper ford (10 west + 10 mirrored east)
	var grove_area := _cells_in_rect(35, 44, 14, 23)
	place_west.call(&"wood", 100, grove_area, CONTESTED_GROVE_PER_SIDE)

	# 4. Mirror west resources 180° using (95 - x, 95 - z)
	var all_resources: Array[Dictionary] = []
	for r in west_resources:
		all_resources.append(r)
		var wc: Vector2i = r["cell"]
		var mc := Vector2i(GRID_SIZE - 1 - wc.x, GRID_SIZE - 1 - wc.y)
		all_resources.append({"kind": r["kind"], "amount": r["amount"], "cell": mc})

	# Validate reachability from both hall exits
	var west_exit := Vector2i(HALL_WEST_ORIGIN.x + 4, HALL_WEST_CENTER.y) # (18, 48)
	var east_exit := Vector2i(HALL_EAST_ORIGIN.x - 1, HALL_EAST_CENTER.y) # (77, 48)
	var valid := _validate_layout(grid, west_exit, east_exit, all_resources)

	return {
		"valid": valid,
		"grid": grid,
		"hall_west": HALL_WEST_CENTER,
		"hall_east": HALL_EAST_CENTER,
		"hall_west_origin": HALL_WEST_ORIGIN,
		"hall_east_origin": HALL_EAST_ORIGIN,
		"west_exit": west_exit,
		"east_exit": east_exit,
		"ford_north": FORD_NORTH_MID,
		"ford_south": FORD_SOUTH_MID,
		"standards": [STANDARD_WEST, STANDARD_EAST],
		"resources": all_resources,
	}


static func _validate_layout(
	grid: NavGrid,
	west_exit: Vector2i,
	east_exit: Vector2i,
	resources: Array[Dictionary]
) -> bool:
	var reach_w := grid.flood_reachable(west_exit)
	var reach_e := grid.flood_reachable(east_exit)

	var targets: Array[Vector2i] = [FORD_NORTH_MID, FORD_SOUTH_MID, STANDARD_WEST, STANDARD_EAST]
	for target in targets:
		var ti: int = target.y * GRID_SIZE + target.x
		if reach_w[ti] == 0 or reach_e[ti] == 0:
			return false

	for r in resources:
		var c: Vector2i = r["cell"]
		var ci := c.y * GRID_SIZE + c.x
		if reach_w[ci] == 0 or reach_e[ci] == 0:
			return false

	# Check route length symmetry within 2 cells
	var wn := grid.find_path(west_exit, FORD_NORTH_MID).size()
	var es := grid.find_path(east_exit, FORD_SOUTH_MID).size()
	var ws := grid.find_path(west_exit, FORD_SOUTH_MID).size()
	var en := grid.find_path(east_exit, FORD_NORTH_MID).size()
	if wn == 0 or es == 0 or ws == 0 or en == 0:
		return false
	if abs(wn - es) > 2 or abs(ws - en) > 2:
		return false

	# Verify a legal 3x3 yard site exists near west hall
	var found_yard := false
	for y in range(HALL_WEST_CENTER.y - 12, HALL_WEST_CENTER.y + 10):
		for x in range(HALL_WEST_CENTER.x - 10, HALL_WEST_CENTER.x + 12):
			if grid.can_reserve_footprint(Vector2i(x, y), Vector2i(3, 3), true):
				found_yard = true
				break
		if found_yard:
			break
	return found_yard


static func _is_protected(cell: Vector2i) -> bool:
	# Keep 6-cell clear ring around both hall centers and standard sites
	if abs(cell.x - HALL_WEST_CENTER.x) <= 6 and abs(cell.y - HALL_WEST_CENTER.y) <= 6:
		return true
	if abs(cell.x - HALL_EAST_CENTER.x) <= 6 and abs(cell.y - HALL_EAST_CENTER.y) <= 6:
		return true
	if cell.distance_to(Vector2(STANDARD_WEST)) <= 2.0 or cell.distance_to(Vector2(STANDARD_EAST)) <= 2.0:
		return true
	# Keep two 4-cell corridors to crossings clear (approximate bands)
	if _dist_to_segment(Vector2(cell), Vector2(HALL_WEST_CENTER), Vector2(FORD_NORTH_MID)) < 2.2:
		return true
	if _dist_to_segment(Vector2(cell), Vector2(HALL_WEST_CENTER), Vector2(FORD_SOUTH_MID)) < 2.2:
		return true
	return false


static func _cells_in_distance_ring(center: Vector2i, min_r: int, max_r: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(center.y - max_r, center.y + max_r + 1):
		for x in range(center.x - max_r, center.x + max_r + 1):
			var d := Vector2(x - center.x, y - center.y).length()
			if d >= float(min_r) and d <= float(max_r):
				out.append(Vector2i(x, y))
	return out


static func _cells_in_rect(x0: int, x1: int, y0: int, y1: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			out.append(Vector2i(x, y))
	return out


static func _shuffle_cells(arr: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var denom := ab.length_squared()
	if denom <= 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / denom, 0.0, 1.0)
	return p.distance_to(a + ab * t)
