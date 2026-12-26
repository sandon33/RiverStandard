class_name TwinFordsGenerator
extends RefCounted

## Seeded symmetric map generator for MapUpdateV1 (192x192 cells = 384x384 m, 4x area).
## Carves an organic winding river with two shallow ford crossings, mirrors
## dense forests and all 5 mine types (Copper, Iron, Stone, Gold, Sulfur),
## and configures WorldMacroAdapter for exact heightfield & road queries.

const GRID_SIZE: int = 192
const FORD_NORTH_Y_MIN: int = 47
const FORD_NORTH_Y_MAX: int = 55
const FORD_SOUTH_Y_MIN: int = 137
const FORD_SOUTH_Y_MAX: int = 145

const HALL_WEST_CENTER := Vector2i(36, 96)
const HALL_EAST_CENTER := Vector2i(156, 96)
const HALL_WEST_ORIGIN := Vector2i(34, 94) # 4x4 footprint
const HALL_EAST_ORIGIN := Vector2i(154, 94) # 4x4 footprint
const MAX_RETRIES: int = 8

const BERRY_COUNT_PER_SIDE: int = 8
const TREE_COUNT_PER_SIDE: int = 38
const CONTESTED_GROVE_PER_SIDE: int = 24


static func generate(map_seed: int) -> Dictionary:
	for attempt in range(MAX_RETRIES):
		var candidate := _try_generate(map_seed + attempt * 7919, map_seed, false)
		if bool(candidate["valid"]):
			candidate["seed"] = map_seed
			candidate["retries"] = attempt
			candidate["used_fallback"] = false
			return candidate
	var fallback := _try_generate(0, map_seed, true)
	fallback["seed"] = map_seed
	fallback["retries"] = MAX_RETRIES
	fallback["used_fallback"] = true
	return fallback


static func _try_generate(rng_seed: int, world_seed: int, deterministic_fallback: bool) -> Dictionary:
	var grid := NavGrid.new(GRID_SIZE, GRID_SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed

	# Configure macro geography first so river_center_x matches the 3D terrain mesh
	var h_west_w := grid.cell_to_world(HALL_WEST_CENTER)
	var h_east_w := grid.cell_to_world(HALL_EAST_CENTER)
	var ford_n_z := float(FORD_NORTH_Y_MIN + FORD_NORTH_Y_MAX) * 0.5 * NavGrid.CELL_SIZE_M
	var ford_s_z := float(FORD_SOUTH_Y_MIN + FORD_SOUTH_Y_MAX) * 0.5 * NavGrid.CELL_SIZE_M
	WorldMacroAdapter.configure(
		world_seed,
		h_west_w,
		h_east_w,
		Vector3(WorldMacroAdapter.PLAYABLE_SIZE_M * 0.5, 0.0, ford_n_z),
		Vector3(WorldMacroAdapter.PLAYABLE_SIZE_M * 0.5, 0.0, ford_s_z)
	)
	var fn_x := int(round(WorldMacroAdapter.river_center_x(ford_n_z) / NavGrid.CELL_SIZE_M))
	var fs_x := int(round(WorldMacroAdapter.river_center_x(ford_s_z) / NavGrid.CELL_SIZE_M))
	var ford_north_mid := Vector2i(fn_x, int((FORD_NORTH_Y_MIN + FORD_NORTH_Y_MAX) / 2))
	var ford_south_mid := Vector2i(fs_x, int((FORD_SOUTH_Y_MIN + FORD_SOUTH_Y_MAX) / 2))
	var standard_west := Vector2i(fn_x - 8, ford_north_mid.y)
	var standard_east := Vector2i(fs_x + 8, ford_south_mid.y)

	# Re-configure with exact ford center X so roads hit the exact middle of each ford
	WorldMacroAdapter.configure(
		world_seed,
		h_west_w,
		h_east_w,
		grid.cell_to_world(ford_north_mid),
		grid.cell_to_world(ford_south_mid)
	)

	# Carve winding river across the 192x192 playable grid with shallow navigable fords
	for y in range(GRID_SIZE):
		var wz := (float(y) + 0.5) * NavGrid.CELL_SIZE_M
		var rcx := WorldMacroAdapter.river_center_x(wz)
		var is_ford_row := (y >= FORD_NORTH_Y_MIN and y <= FORD_NORTH_Y_MAX) or (y >= FORD_SOUTH_Y_MIN and y <= FORD_SOUTH_Y_MAX)
		for x in range(GRID_SIZE):
			var wx := (float(x) + 0.5) * NavGrid.CELL_SIZE_M
			if absf(wx - rcx) <= WorldMacroAdapter.RIVER_HALF_WIDTH_M - 0.5:
				grid.set_cell_type(Vector2i(x, y), NavGrid.CellType.FORD if is_ford_row else NavGrid.CellType.WATER)
			elif wx < WorldMacroAdapter.SEA_WEST_EDGE_M - 2.0:
				grid.set_cell_type(Vector2i(x, y), NavGrid.CellType.WATER)

	# Reserve both 4x4 hall footprints (IDs 1 and 2)
	grid.reserve_footprint(HALL_WEST_ORIGIN, Vector2i(4, 4), 1, true)
	grid.reserve_footprint(HALL_EAST_ORIGIN, Vector2i(4, 4), 2, true)

	var west_resources: Array[Dictionary] = []
	var used_cells: Dictionary = {}

	var place_west := func(kind: StringName, amount: int, candidates: Array[Vector2i], count: int) -> int:
		var placed := 0
		if not deterministic_fallback:
			_shuffle_cells(candidates, rng)
		for cell in candidates:
			if placed >= count:
				break
			if _is_protected(cell, standard_west, standard_east, ford_north_mid, ford_south_mid) or used_cells.has(cell):
				continue
			var wx := (float(cell.x) + 0.5) * NavGrid.CELL_SIZE_M
			var wz := (float(cell.y) + 0.5) * NavGrid.CELL_SIZE_M
			if cell.x < 12 or cell.y < 10 or cell.y >= GRID_SIZE - 10:
				continue
			if wx >= WorldMacroAdapter.river_center_x(wz) - 13.0:
				continue
			if grid.get_cell_type(cell) != NavGrid.CellType.DRY or grid.is_reserved(cell):
				continue
			var mirror := Vector2i(GRID_SIZE - 1 - cell.x, GRID_SIZE - 1 - cell.y)
			if _is_protected(mirror, standard_west, standard_east, ford_north_mid, ford_south_mid) or used_cells.has(mirror):
				continue
			if grid.get_cell_type(mirror) != NavGrid.CellType.DRY or grid.is_reserved(mirror):
				continue
			used_cells[cell] = true
			used_cells[mirror] = true
			west_resources.append({"kind": kind, "amount": amount, "cell": cell})
			placed += 1
		return placed

	# 1. Berry bushes & tall timber ring around each Town Hall
	var home_ring := _cells_in_distance_ring(HALL_WEST_CENTER, 7, 13)
	place_west.call(&"food", 150, home_ring, BERRY_COUNT_PER_SIDE)
	place_west.call(&"wood", 150, _cells_in_distance_ring(HALL_WEST_CENTER, 9, 17), TREE_COUNT_PER_SIDE)

	# 2. All 5 distinct Mine Sites mirrored fairly for both players:
	#    Stone Quarry, Copper Mine, Iron Mine, Gold Mine, Sulfur Deposit
	var mine_ring_near := _cells_in_distance_ring(HALL_WEST_CENTER, 16, 26)
	var mine_ring_mid := _cells_in_distance_ring(HALL_WEST_CENTER, 24, 38)
	place_west.call(&"stone", 800, mine_ring_near, 2)
	place_west.call(&"copper", 700, mine_ring_near, 1)
	place_west.call(&"iron", 750, mine_ring_mid, 1)
	place_west.call(&"gold", 700, mine_ring_mid, 1)
	place_west.call(&"sulfur", 600, _cells_in_rect(18, 72, 14, 48), 1)

	# 3. Contested dense river-valley timber groves (north & south)
	var grove_north := _cells_in_rect(54, 82, 24, 58)
	place_west.call(&"wood", 150, grove_north, CONTESTED_GROVE_PER_SIDE)

	# 4. Mirror west resources 180° using (GRID_SIZE - 1 - x, GRID_SIZE - 1 - z)
	var all_resources: Array[Dictionary] = []
	for r in west_resources:
		all_resources.append(r)
		var wc: Vector2i = r["cell"]
		var mc := Vector2i(GRID_SIZE - 1 - wc.x, GRID_SIZE - 1 - wc.y)
		all_resources.append({"kind": r["kind"], "amount": r["amount"], "cell": mc})

	var west_exit := Vector2i(HALL_WEST_ORIGIN.x + 4, HALL_WEST_CENTER.y)
	var east_exit := Vector2i(HALL_EAST_ORIGIN.x - 1, HALL_EAST_CENTER.y)
	var valid := _validate_layout(grid, west_exit, east_exit, ford_north_mid, ford_south_mid, standard_west, standard_east)

	return {
		"valid": valid,
		"grid": grid,
		"hall_west": HALL_WEST_CENTER,
		"hall_east": HALL_EAST_CENTER,
		"hall_west_origin": HALL_WEST_ORIGIN,
		"hall_east_origin": HALL_EAST_ORIGIN,
		"west_exit": west_exit,
		"east_exit": east_exit,
		"ford_north": ford_north_mid,
		"ford_south": ford_south_mid,
		"standards": [standard_west, standard_east],
		"resources": all_resources,
		"macro": WorldMacroAdapter.get_vivi_summary(),
	}


static func _validate_layout(
	grid: NavGrid,
	west_exit: Vector2i,
	east_exit: Vector2i,
	ford_north_mid: Vector2i,
	ford_south_mid: Vector2i,
	standard_west: Vector2i,
	standard_east: Vector2i
) -> bool:
	var reach_w := grid.flood_reachable(west_exit)
	var reach_e := grid.flood_reachable(east_exit)
	for target in [ford_north_mid, ford_south_mid, standard_west, standard_east]:
		var ti: int = target.y * GRID_SIZE + target.x
		if reach_w[ti] == 0 or reach_e[ti] == 0:
			return false
	return true


static func _is_protected(
	cell: Vector2i,
	standard_west: Vector2i,
	standard_east: Vector2i,
	ford_north_mid: Vector2i,
	ford_south_mid: Vector2i
) -> bool:
	# Protect clear plaza around Town Hall + campfire + gather point
	if abs(cell.x - HALL_WEST_CENTER.x) <= 6 and abs(cell.y - HALL_WEST_CENTER.y) <= 8:
		return true
	if abs(cell.x - HALL_EAST_CENTER.x) <= 6 and abs(cell.y - HALL_EAST_CENTER.y) <= 8:
		return true
	if cell.distance_to(Vector2(standard_west)) <= 3.0 or cell.distance_to(Vector2(standard_east)) <= 3.0:
		return true
	# Keep main dirt roads clear of trees/mines
	var wx := (float(cell.x) + 0.5) * NavGrid.CELL_SIZE_M
	var wz := (float(cell.y) + 0.5) * NavGrid.CELL_SIZE_M
	if WorldMacroAdapter.road_dist(wx, wz) < 5.5:
		return true
	if cell.distance_to(Vector2(ford_north_mid)) <= 5.0 or cell.distance_to(Vector2(ford_south_mid)) <= 5.0:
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
