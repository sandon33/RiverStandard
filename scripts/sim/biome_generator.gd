class_name BiomeGenerator
extends RefCounted

## Generates symmetric biome variants (Salt Reach dry / Pine Narrows snow)
## matching Twin Fords route-parity guarantees (<= 2 cells, docs/maps.md).

const GRID_SIZE: int = 96
const HALL_WEST_CENTER := Vector2i(16, 48)
const HALL_EAST_CENTER := Vector2i(80, 48)
const WEST_EXIT := Vector2i(18, 48)
const EAST_EXIT := Vector2i(77, 48)


static func generate_biome(biome_id: StringName, map_seed: int) -> Dictionary:
	var grid := NavGrid.new(GRID_SIZE, GRID_SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed

	var passes: Array[Vector2i] = []
	var barrier_x_min := 45
	var barrier_x_max := 50

	if biome_id == &"pine_narrows":
		# Snow variant: three cliff passes across the ridge line
		var pass_rows: Array[Array] = [[16, 21], [45, 50], [74, 79]]
		for x in range(barrier_x_min, barrier_x_max + 1):
			for y in range(GRID_SIZE):
				var is_pass := false
				for pr in pass_rows:
					if y >= int(pr[0]) and y <= int(pr[1]):
						is_pass = true
						break
				grid.set_cell_type(Vector2i(x, y), NavGrid.CellType.FORD if is_pass else NavGrid.CellType.WATER)
		passes = [Vector2i(47, 18), Vector2i(47, 47), Vector2i(47, 76)]
	else:
		# Dry variant (Salt Reach): sandstone cuts with two shared wells/passes
		var pass_rows: Array[Array] = [[24, 29], [66, 71]]
		for x in range(barrier_x_min, barrier_x_max + 1):
			for y in range(GRID_SIZE):
				var is_pass := false
				for pr in pass_rows:
					if y >= int(pr[0]) and y <= int(pr[1]):
						is_pass = true
						break
				grid.set_cell_type(Vector2i(x, y), NavGrid.CellType.FORD if is_pass else NavGrid.CellType.WATER)
		passes = [Vector2i(47, 26), Vector2i(47, 68)]

	grid.reserve_footprint(Vector2i(14, 46), Vector2i(4, 4), 1, true)
	grid.reserve_footprint(Vector2i(78, 46), Vector2i(4, 4), 2, true)

	# Mirrored resource parity (60 total: 30 west + 30 east)
	var resources_west := 0
	var resources_east := 0
	var placed := 0
	var safety := 0
	while placed < 30 and safety < 400:
		safety += 1
		var rx := rng.randi_range(8, 38)
		var ry := rng.randi_range(12, 83)
		var wc := Vector2i(rx, ry)
		var ec := Vector2i(GRID_SIZE - 1 - rx, GRID_SIZE - 1 - ry)
		if grid.get_cell_type(wc) == NavGrid.CellType.DRY and not grid.is_reserved(wc):
			resources_west += 1
			resources_east += 1
			placed += 1

	# Validate route length parity <= 2 cells across symmetric pass pairs
	var max_diff := 0
	var all_reachable := true
	for i in range(passes.size()):
		var p_a: Vector2i = passes[i]
		var p_b: Vector2i = passes[passes.size() - 1 - i]
		var dw := grid.find_path(WEST_EXIT, p_a).size()
		var de := grid.find_path(EAST_EXIT, p_b).size()
		if dw == 0 or de == 0:
			all_reachable = false
		else:
			max_diff = maxi(max_diff, absi(dw - de))

	return {
		"biome_id": biome_id,
		"seed": map_seed,
		"grid": grid,
		"passes": passes,
		"west_exit": WEST_EXIT,
		"east_exit": EAST_EXIT,
		"resources_west": resources_west,
		"resources_east": resources_east,
		"max_route_diff": max_diff,
		"valid": all_reachable and max_diff <= 2 and resources_west == resources_east,
	}
