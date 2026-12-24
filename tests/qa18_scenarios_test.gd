extends SceneTree

## QA-18: Scenarios verification (P18-T001 & P18-T002)
## Pass condition: Courier loss triggers fallback marker and win advances once.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var runner := ScenarioRunner.new()

	# 1. Start Mira's surveyor tutorial mission and complete once -> unlocks courier_defence
	_assert_true(runner.start_mission(&"surveyor_tutorial"), "surveyor_tutorial must start")
	var w1 := runner.complete_mission()
	var w2 := runner.complete_mission()
	_assert_true(bool(w1["won"]) and w1["next_mission_id"] == &"courier_defence", "Tutorial win must unlock courier_defence")
	_assert_true(not bool(w2["won"]) and runner.win_advance_count == 1, "Repeated win must NOT advance twice")
	_assert_true(runner.unlocked_missions.has(&"courier_defence"), "courier_defence must be unlocked")

	# 2. Start Daran's courier defence mission -> lose courier -> fallback marker activates
	_assert_true(runner.start_mission(&"courier_defence"), "courier_defence must start")
	_assert_true(not runner.fallback_marker_active, "Fallback marker starts inactive")
	runner.on_courier_lost()
	_assert_true(runner.fallback_marker_active, "Courier loss MUST activate fallback marker")
	_assert_true(runner.fallback_marker_cell == Vector2i(47, 26), "Fallback marker must point to exposed north ford (47,26)")

	# 3. Complete survival timer (60 s) -> wins exactly once even if stepped further
	var res_mid := runner.step(30.0)
	_assert_true(not bool(res_mid["won"]), "30/60 s must not win yet")
	var res_win := runner.step(30.0)
	var res_extra := runner.step(15.0)
	_assert_true(bool(res_win["won"]), "60 s survival must trigger win")
	_assert_true(not bool(res_extra["won"]) and runner.win_advance_count == 1, "Extra time must NOT fire win again")

	if _failed:
		printerr("QA-18 FAILED")
		quit(1)
		return

	print("PASS: QA-18 scenarios (Mira tutorial -> courier_defence, courier loss triggered fallback marker at (47,26), survival win advanced exactly once)")
	quit(0)
