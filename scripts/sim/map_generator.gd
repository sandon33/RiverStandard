class_name TwinFordsGenerator
extends RefCounted

## Seeded symmetric map generator for MapUpdateV1 (1536x1536 cells at half a metre).
## Carves an organic winding river with two shallow ford crossings, mirrors
## dense forests and all 5 mine types (Copper, Iron, Stone, Gold, Sulfur),
## and configures WorldMacroAdapter for exact heightfield & road queries.

const CELL_M := 0.5
const GRID_SIZE := int(WorldMacroAdapter.PLAYABLE_SIZE_M / CELL_M)
const HALL_SIZE := Vector2i(12, 12)
const FORD_NORTH_Y_MIN: int = 758
const FORD_NORTH_Y_MAX: int = 793
const FORD_SOUTH_Y_MIN: int = 1126
const FORD_SOUTH_Y_MAX: int = 1161

const HALL_WEST_CENTER := Vector2i(288, 768)
const HALL_EAST_CENTER := Vector2i(1248, 768)
const HALL_WEST_ORIGIN := HALL_WEST_CENTER - HALL_SIZE / 2
const HALL_EAST_ORIGIN := HALL_EAST_CENTER - HALL_SIZE / 2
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
	var grid := NavGrid.new(GRID_SIZE, GRID_SIZE, CELL_M)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed

	# Configure macro geography first so river_center_x matches the 3D terrain mesh
	var h_west_w := grid.cell_to_world(HALL_WEST_CENTER)
	var h_east_w := grid.cell_to_world(HALL_EAST_CENTER)
	var ford_n_z := float(FORD_NORTH_Y_MIN + FORD_NORTH_Y_MAX) * 0.5 * CELL_M
	var ford_s_z := float(FORD_SOUTH_Y_MIN + FORD_SOUTH_Y_MAX) * 0.5 * CELL_M
	WorldMacroAdapter.configure(
		world_seed,
		h_west_w,
		h_east_w,
		Vector3(WorldMacroAdapter.PLAYABLE_SIZE_M * 0.5, 0.0, ford_n_z),
		Vector3(WorldMacroAdapter.PLAYABLE_SIZE_M * 0.5, 0.0, ford_s_z)
	)
	var fn_x := int(round(WorldMacroAdapter.river_center_x(ford_n_z) / CELL_M))
	var fs_x := int(round(WorldMacroAdapter.river_center_x(ford_s_z) / CELL_M))
	var ford_north_mid := Vector2i(fn_x, int((FORD_NORTH_Y_MIN + FORD_NORTH_Y_MAX) / 2))
	var ford_south_mid := Vector2i(fs_x, int((FORD_SOUTH_Y_MIN + FORD_SOUTH_Y_MAX) / 2))
	var standard_west := Vector2i(fn_x - 25, ford_north_mid.y)
	var standard_east := Vector2i(fs_x + 25, ford_south_mid.y)

	# Re-configure with exact ford center X so roads hit the exact middle of each ford
	WorldMacroAdapter.configure(
		world_seed,
		h_west_w,
		h_east_w,
		grid.cell_to_world(ford_north_mid),
		grid.cell_to_world(ford_south_mid)
	)

	# Paint the new estuary in horizontal spans, including a wadeable beach.
	for y in GRID_SIZE:
		var wz := (y+.5)*CELL_M
		var edge := roundi(WorldMacroAdapter.coast_x(wz)/CELL_M)
		var mid := roundi(WorldMacroAdapter.river_center_x(wz)/CELL_M)
		var crossing := (y>=FORD_NORTH_Y_MIN and y<=FORD_NORTH_Y_MAX) or (y>=FORD_SOUTH_Y_MIN and y<=FORD_SOUTH_Y_MAX)
		grid.paint_span(y,0,edge-6,NavGrid.CellType.WATER)
		grid.paint_span(y,edge-6,edge+2,NavGrid.CellType.FORD)
		grid.paint_span(y,mid-13,mid+13,NavGrid.CellType.FORD if crossing else NavGrid.CellType.WATER)
	for ridge: Vector4 in WorldMacroAdapter.PEAKS:
		var r := int(ridge.z*.79/CELL_M)
		for dz in range(-r,r+1):
			var half_span := roundi(sqrt(float(r*r-dz*dz)))
			var x := int(ridge.x/CELL_M)
			grid.paint_span(int(ridge.y/CELL_M)+dz,x-half_span,x+half_span+1,NavGrid.CellType.CLIFF)

	# The south approach leads to a walkable shelf on the western summit.
	for row in range(686,735):
		var half := 8 if row <= 702 else 5
		grid.paint_span(row,314-half,314+half,NavGrid.CellType.DRY)

	# Keep both settlement pads free.
	grid.reserve_footprint(HALL_WEST_ORIGIN, HALL_SIZE, 1, true)
	grid.reserve_footprint(HALL_EAST_ORIGIN, HALL_SIZE, 2, true)

	var west_resources: Array[Dictionary] = []
	var used_cells: Dictionary = {}

	var place_west := func(kind: StringName, amount: int, candidates: Array[Vector2i], count: int) -> int:
		var placed := 0
		if not deterministic_fallback:
			_shuffle_cells(candidates, rng)
		for cell in candidates:
			if placed >= count:
				break
			if cell == Vector2i(240,794) and kind != &"stone":
				continue
			if _is_protected(cell, standard_west, standard_east, ford_north_mid, ford_south_mid) or used_cells.has(cell):
				continue
			var wx := (float(cell.x) + 0.5) * CELL_M
			var wz := (float(cell.y) + 0.5) * CELL_M
			if cell.x < 24 or cell.y < 10 or cell.y >= GRID_SIZE - 10:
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
	# Keep one accessible stand near each gate even when the shuffled forest is distant.
	var starter: Array[Vector2i] = [HALL_WEST_CENTER + Vector2i(31, -8), HALL_WEST_CENTER + Vector2i(32, -10)]
	var starter_count: int = place_west.call(&"wood", 150, starter, 1)
	var home_ring := _cells_in_distance_ring(HALL_WEST_CENTER, 23, 49)
	place_west.call(&"food", 150, home_ring, BERRY_COUNT_PER_SIDE)
	place_west.call(&"wood", 150, _cells_in_distance_ring(HALL_WEST_CENTER, 28, 66), TREE_COUNT_PER_SIDE - starter_count)

	# 2. All 5 distinct Mine Sites mirrored fairly for both players:
	#    Stone Quarry, Copper Mine, Iron Mine, Gold Mine, Sulfur Deposit
	var mine_ring_near := _cells_in_distance_ring(HALL_WEST_CENTER, 48, 84)
	var mine_ring_mid := _cells_in_distance_ring(HALL_WEST_CENTER, 58, 114)
	var quarry: Array[Vector2i] = [Vector2i(240,794)]
	var fixed := int(place_west.call(&"stone",800,quarry,1))
	place_west.call(&"stone", 800, mine_ring_near, 2-fixed)
	place_west.call(&"copper", 700, mine_ring_near, 1)
	place_west.call(&"iron", 750, mine_ring_mid, 1)
	place_west.call(&"gold", 700, mine_ring_mid, 1)
	place_west.call(&"sulfur", 600, _cells_in_rect(240, 360, 450, 560), 1)

	# 3. Contested dense river-valley timber groves (north & south)
	var grove_north := _cells_in_rect(306, 392, 476, 590)
	place_west.call(&"wood", 150, grove_north, CONTESTED_GROVE_PER_SIDE)

	# 4. Mirror west resources 180° using (GRID_SIZE - 1 - x, GRID_SIZE - 1 - z)
	var all_resources: Array[Dictionary] = []
	for r in west_resources:
		all_resources.append(r)
		var wc: Vector2i = r["cell"]
		var mc := Vector2i(GRID_SIZE - 1 - wc.x, GRID_SIZE - 1 - wc.y)
		all_resources.append({"kind": r["kind"], "amount": r["amount"], "cell": mc})

	# Wading stations produce food through the normal gathering command.
	for z in [371.0,399.0]:
		var wade := grid.world_to_cell(Vector3(WorldMacroAdapter.coast_x(z)-1.0,0,z))
		all_resources.append({"kind": &"food", "cell": wade, "amount": 400, "fishery": true})
	var west_exit := Vector2i(HALL_WEST_ORIGIN.x + HALL_SIZE.x, HALL_WEST_CENTER.y)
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
	# All routes are undirected. A single flood also checks the second exit.
	var reach := grid.flood_reachable(west_exit)
	for target in [east_exit, ford_north_mid, ford_south_mid, standard_west, standard_east]:
		if reach[target.y * GRID_SIZE + target.x] == 0:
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
	if abs(cell.x - HALL_WEST_CENTER.x) <= 12 and abs(cell.y - HALL_WEST_CENTER.y) <= 16:
		return true
	if abs(cell.x - HALL_EAST_CENTER.x) <= 12 and abs(cell.y - HALL_EAST_CENTER.y) <= 16:
		return true
	if cell.distance_to(Vector2(standard_west)) <= 3.0 or cell.distance_to(Vector2(standard_east)) <= 6.0:
		return true
	# Keep main dirt roads clear of trees/mines
	var wx := (float(cell.x) + 0.5) * CELL_M
	var wz := (float(cell.y) + 0.5) * CELL_M
	if WorldMacroAdapter.road_dist(wx, wz) < 2.8 and cell != Vector2i(240,794):
		return true
	if cell.distance_to(Vector2(ford_north_mid)) <= 5.0 or cell.distance_to(Vector2(ford_south_mid)) <= 10.0:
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
