extends SceneTree

## QA-17: Territory, Charter, Compact, River Standard & tribute (P17-T001 & P17-T002)
## Pass condition: 15 clear seconds flip ownership and loaded speed never exceeds 1.2x base.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var eco := EconomySystem.new()
	eco.init_player_stock(1, 400, 200, 50, 200)
	eco.init_player_stock(2, 200, 100, 50, 50)
	var ts := TerritorySystem.new()

	# 1. Charter requirements & Ridge Compact rider discount
	var c_fail := ts.can_advance_charter(1, false, 1, 2, eco)
	_assert_true(not bool(c_fail["valid"]) and c_fail["reason"] == "requires_doctrine", "Charter must require doctrine")
	var c_ok := ts.can_advance_charter(1, true, 1, 2, eco)
	_assert_true(bool(c_ok["valid"]), "Charter must validate when requirements met")
	_assert_true(ts.unlock_charter(1, eco), "Charter unlock must succeed")
	_assert_true(eco.get_stock(1, &"food") == 50 and eco.get_stock(1, &"gold") == 50, "Charter must spend 350F 150G")
	_assert_true(TerritorySystem.get_rider_gold_cost(&"ridge_compact", 30) == 20, "Ridge Compact riders cost 10 less gold")

	# 2. River Standards: raise two overlapping standards -> loaded speed NEVER exceeds 1.2x base (3.6 m/s)
	ts.register_site(1, Vector3(10.0, 0.0, 10.0), 0)
	ts.register_site(2, Vector3(14.0, 0.0, 10.0), 0)
	_assert_true(bool(ts.raise_standard(1, 1, eco)["raised"]), "Standard 1 must raise for 60W")
	_assert_true(bool(ts.raise_standard(2, 1, eco)["raised"]), "Standard 2 must raise for 60W")

	var base_spd := 3.0
	var unloaded := ts.get_effective_worker_speed(base_spd, 1, Vector3(12.0, 0.0, 10.0), false)
	var loaded_overlap := ts.get_effective_worker_speed(base_spd, 1, Vector3(12.0, 0.0, 10.0), true)
	var loaded_far := ts.get_effective_worker_speed(base_spd, 1, Vector3(50.0, 0.0, 50.0), true)
	_assert_true(abs(unloaded - 3.0) < 0.001, "Unloaded worker must stay at base 3.0 m/s")
	_assert_true(abs(loaded_overlap - 3.6) < 0.001, "Loaded worker in overlapping standards must cap at 1.2x (3.6 m/s), got %f" % loaded_overlap)
	_assert_true(loaded_overlap <= base_spd * 1.2 + 1e-6, "Loaded speed must NEVER exceed 1.2x base")
	_assert_true(abs(loaded_far - 3.0) < 0.001, "Loaded worker outside 12 m must stay at base 3.0 m/s")

	# 3. Contested capture: defender pauses; empty site decays 1s/s; 15 clear seconds flip ownership
	var p_pause := ts.step_capture(1, 5.0, 2, true, true)
	_assert_true(bool(p_pause["paused"]) and int(p_pause["owner_id"]) == 1, "Defender must pause capture")

	var p_mid := ts.step_capture(1, 6.0, 2, true, false)
	_assert_true(not bool(p_mid["flipped"]) and abs(float(p_mid["progress_s"]) - 6.0) < 0.01, "6 s uncontested progress expected")

	var p_decay := ts.step_capture(1, 2.0, 2, false, false)
	_assert_true(abs(float(p_decay["progress_s"]) - 4.0) < 0.01, "2 s empty decay must drop 6 -> 4 s")

	var p_flip := ts.step_capture(1, 11.0, 2, true, false) # 4 + 11 = 15 clear seconds
	_assert_true(bool(p_flip["flipped"]) and int(p_flip["owner_id"]) == 2, "15 clear seconds must flip ownership to player 2")

	# 4. Atomic tribute transfer
	var t_bad := TerritorySystem.transfer_tribute(1, 2, &"gold", 500, eco)
	_assert_true(not bool(t_bad["transferred"]) and eco.get_stock(1, &"gold") == 50, "Overdraft tribute must fail atomically")
	var t_ok := TerritorySystem.transfer_tribute(1, 2, &"gold", 25, eco)
	_assert_true(bool(t_ok["transferred"]) and eco.get_stock(1, &"gold") == 25 and eco.get_stock(2, &"gold") == 75, "Valid tribute must transfer atomically")

	if _failed:
		printerr("QA-17 FAILED")
		quit(1)
		return

	print("PASS: QA-17 territory (Charter & Compact, 15s clear flip, defender pause, decay, non-stacking 1.2x speed=3.6 m/s, atomic tribute)")
	quit(0)
