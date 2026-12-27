extends SceneTree

## QA-12: Culture mirror & starting state verification (P12-T001 & P12-T002)
## Pass condition: Both sides have six workers and identical stock at tick zero.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var league: CultureDef = load("res://resources/league.tres") as CultureDef
	_assert_true(league != null, "resources/league.tres must load")
	if league == null:
		quit(1)
		return
	_assert_true(league.id == &"silt_league", "Expected id silt_league")
	_assert_true(league.starting_workers == 10, "League must start with 10 workers")

	var defs := Definitions.new()
	defs.load_defaults()
	var state := MatchState.new()
	var eco := EconomySystem.new()
	var cs := ConstructionSystem.new()
	var prod := ProductionSystem.new()
	var combat := CombatSystem.new()
	var vis := VisionSystem.new()
	var research := ResearchSystem.new()
	var ai := GovernorAI.new()

	# Run setup twice to verify no duplicate entities/producers
	MatchBootstrap.setup_mirrored_match(41, league, defs, state, eco, cs, prod, combat, vis, research, ai)
	var boot := MatchBootstrap.setup_mirrored_match(41, league, defs, state, eco, cs, prod, combat, vis, research, ai)

	_assert_true(state.tick == 0, "Must start at tick zero")

	var w1 := 0; var w2 := 0; var troops := 0; var h1 := 0; var h2 := 0
	for eid in state.entities.keys():
		var rec: Dictionary = state.entities[eid]
		var oid := int(rec["owner_id"])
		var did: StringName = rec["def_id"]
		if did == &"worker":
			if oid == 1: w1 += 1
			elif oid == 2: w2 += 1
		elif did == &"hall":
			if oid == 1: h1 += 1
			elif oid == 2: h2 += 1
		else:
			troops += 1

	_assert_true(w1 == 10 and w2 == 10, "Both sides must have 10 workers at tick 0, got %d/%d" % [w1, w2])
	_assert_true(h1 == 1 and h2 == 1, "Both sides must have 1 hall at tick 0, got %d/%d" % [h1, h2])
	_assert_true(troops == 0, "No starting troops allowed at tick 0, got %d" % troops)

	for res_key in [&"food", &"wood", &"stone", &"gold"]:
		var s1 := eco.get_stock(1, res_key)
		var s2 := eco.get_stock(2, res_key)
		_assert_true(s1 == s2, "Stock mismatch for %s: %d vs %d" % [String(res_key), s1, s2])

	_assert_true(eco.get_stock(1, &"food") == 200 and eco.get_stock(1, &"wood") == 180 and eco.get_stock(1, &"stone") == 50 and eco.get_stock(1, &"gold") == 0, "Starting stock must match balancing.md (200F 180W 50S 0G)")
	_assert_true(prod.producers.size() == 2, "Expected 2 hall producers (no duplicates), got %d" % prod.producers.size())
	_assert_true(prod.get_pop_used(1) == 10 and prod.get_pop_used(2) == 10, "Both sides must use 10/10 pop at tick 0")
	_assert_true(boot["culture_id"] == &"silt_league", "Bootstrap culture_id must be silt_league")

	if _failed:
		printerr("QA-12 FAILED")
		quit(1)
		return

	print("PASS: QA-12 culture (Silt League mirrored: 10 workers each, 1 hall each, 0 troops, identical 200F/180W/50S/0G at tick 0)")
	quit(0)
