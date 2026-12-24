extends SceneTree

## QA-08: Combat, projectiles, and hall defeat/draw verification (P08-T001 & P08-T002)
## Pass condition: 12 stationary bow hits kill guard and simultaneous hall losses draw.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var defs := Definitions.new()
	defs.load_defaults()
	var bow_def: UnitDef = defs.get_unit(&"bow")
	var guard_def: UnitDef = defs.get_unit(&"guard")
	var rider_def: UnitDef = defs.get_unit(&"rider")
	var ram_def: UnitDef = defs.get_unit(&"ram")
	var hall_def: BuildingDef = defs.get_building(&"hall")

	# 1. Worked damage checks (docs/balancing.md)
	_assert_true(CombatSystem.compute_damage(7, 3, 2) == 8, "Bow vs Guard must deal 8 dmg")
	_assert_true(CombatSystem.compute_damage(9, 8, 2) == 15, "Guard vs Rider must deal 15 dmg")
	_assert_true(CombatSystem.compute_damage(1, 0, 5) == 1, "Minimum damage must be 1")

	# 2. Stationary bow kills guard in exactly 12 shots; last arrow leaves at 22.0 s
	var combat := CombatSystem.new()
	combat.register_unit(1, 1, bow_def, Vector3(0.0, 0.0, 0.0), true)
	combat.register_unit(2, 2, guard_def, Vector3(10.0, 0.0, 0.0), false) # within 12 m bow range
	combat.set_target(1, 2)

	var dt := 0.05
	var total_shots := 0
	var last_shot_time := -1.0
	var guard_killed := false

	for tick in range(520): # up to 26.0 s
		var sim_t := float(tick) * dt
		var res := combat.step(dt)
		var fired: Array = res["shots_fired"]
		if not fired.is_empty():
			total_shots += fired.size()
			last_shot_time = sim_t
		if (res["dead"] as Array).has(2):
			guard_killed = true
			break

	_assert_true(guard_killed, "Stationary guard must die to bow")
	_assert_true(total_shots == 12, "Expected exactly 12 bow shots to kill guard, got %d" % total_shots)
	_assert_true(abs(last_shot_time - 22.0) < 0.06, "12th arrow must leave at ~22.0 s, got %.2f s" % last_shot_time)

	# 3. Verify dodgeable arrow (unit moving out of 0.6 m radius escapes hit)
	var c_dodge := CombatSystem.new()
	c_dodge.register_unit(1, 1, bow_def, Vector3(0.0, 0.0, 0.0), true)
	c_dodge.register_unit(2, 2, rider_def, Vector3(12.0, 0.0, 0.0), false)
	c_dodge.set_target(1, 2)
	c_dodge.step(dt) # fires arrow aimed at (12,0,0)
	c_dodge.combatants[2]["position"] = Vector3(12.0, 0.0, 3.0) # sidestep 3 m
	for _t in range(25): # > 12/18 s flight time
		c_dodge.step(dt)
	_assert_true(int(c_dodge.combatants[2]["hp"]) == rider_def.hp, "Dodging unit must take 0 damage")

	# 4. Simultaneous hall losses must result in DRAW
	var c_draw := CombatSystem.new()
	c_draw.register_structure(101, 1, hall_def, Vector3(0.0, 0.0, 0.0), true)
	c_draw.register_structure(102, 2, hall_def, Vector3(20.0, 0.0, 0.0), true)
	c_draw.combatants[101]["hp"] = 20
	c_draw.combatants[102]["hp"] = 20
	c_draw.register_unit(201, 1, ram_def, Vector3(19.0, 0.0, 0.0), false)
	c_draw.register_unit(202, 2, ram_def, Vector3(1.0, 0.0, 0.0), false)
	c_draw.set_target(201, 102)
	c_draw.set_target(202, 101)
	var draw_res := c_draw.step(dt)
	_assert_true(draw_res["result"] == &"draw", "Simultaneous hall losses must draw, got '%s'" % String(draw_res["result"]))

	if _failed:
		printerr("QA-08 FAILED")
		quit(1)
		return

	print("PASS: QA-08 combat (12 bow shots killed guard, last shot at %.1fs, arrow dodge verified, simultaneous hall losses drew)" % last_shot_time)
	quit(0)
