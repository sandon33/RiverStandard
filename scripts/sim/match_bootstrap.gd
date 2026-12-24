class_name MatchBootstrap
extends RefCounted

## Initializes a mirrored Twin Fords skirmish from a CultureDef and seed.
## Both sides start with 1 hall, 6 workers, 0 troops, and identical stock at tick zero.


static func setup_mirrored_match(
	map_seed: int,
	culture: CultureDef,
	defs: Definitions,
	state: MatchState,
	eco: EconomySystem,
	cs: ConstructionSystem,
	prod: ProductionSystem,
	combat: CombatSystem,
	vis: VisionSystem,
	research: ResearchSystem,
	ai: GovernorAI
) -> Dictionary:
	state.reset(map_seed)
	eco.clear()
	cs.clear()
	prod.clear()
	combat.clear()
	vis.clear()
	research.clear()

	var map_data := TwinFordsGenerator.generate(map_seed)
	var grid: NavGrid = map_data["grid"]
	var hall_def := defs.get_building(&"hall")
	var worker_def := defs.get_unit(&"worker")

	var stock := culture.starting_stock
	var f0 := int(stock.get("food", 200))
	var w0 := int(stock.get("wood", 180))
	var s0 := int(stock.get("stone", 50))
	var g0 := int(stock.get("gold", 0))

	var sides := [
		{"owner_id": 1, "hall_origin": map_data["hall_west_origin"], "exit_cell": map_data["west_exit"], "hall_center": map_data["hall_west"]},
		{"owner_id": 2, "hall_origin": map_data["hall_east_origin"], "exit_cell": map_data["east_exit"], "hall_center": map_data["hall_east"]},
	]

	var hall_ids: Dictionary = {}
	for side in sides:
		var oid := int(side["owner_id"])
		var h_origin: Vector2i = side["hall_origin"]
		var exit_cell: Vector2i = side["exit_cell"]
		var h_center: Vector2i = side["hall_center"]
		var exit_world := grid.cell_to_world(exit_cell)

		eco.init_player_stock(oid, f0, w0, s0, g0)
		prod.set_player_pop(oid, culture.starting_workers, hall_def.pop_provided)

		var hid := state.register_entity(&"hall", oid, {
			"position": grid.cell_to_world(h_center),
			"cell": h_center,
			"is_structure": true,
		})
		hall_ids[oid] = hid
		eco.register_depot(hid, oid, exit_world)
		prod.register_producer(hid, oid, h_origin, hall_def.footprint, [&"worker"], exit_cell)
		combat.register_structure(hid, oid, hall_def, grid.cell_to_world(h_center), true)
		vis.register_observer(hid, oid, h_center, 16.0)

		for i in range(culture.starting_workers):
			var angle := -1.0 + float(i) * (2.0 / maxf(1.0, float(culture.starting_workers - 1)))
			var dir_x := 1.0 if oid == 1 else -1.0
			var offset := Vector3(dir_x * (1.8 + cos(angle) * 2.2), 0.0, sin(angle) * 3.4)
			var spawn_world := exit_world + offset
			var spawn_cell := grid.world_to_cell(spawn_world)
			var wid := state.register_entity(&"worker", oid, {
				"position": spawn_world,
				"cell": spawn_cell,
				"speed_mps": worker_def.speed_mps,
				"is_structure": false,
			})
			eco.register_worker(wid, oid, spawn_world, worker_def.speed_mps)
			combat.register_unit(wid, oid, worker_def, spawn_world, false)
			vis.register_observer(wid, oid, spawn_cell, worker_def.sight_m)

	# Register map resources as gatherable sources
	var src_id := 1000
	for r in map_data["resources"]:
		var r_cell: Vector2i = r["cell"]
		eco.register_source(src_id, r["kind"], int(r["amount"]), grid.cell_to_world(r_cell), 2)
		src_id += 1

	if ai != null:
		ai.setup(2, int(hall_ids[2]), GovernorAI.Difficulty.STANDARD)

	return {
		"grid": grid,
		"map_data": map_data,
		"hall_ids": hall_ids,
		"culture_id": culture.id,
	}
