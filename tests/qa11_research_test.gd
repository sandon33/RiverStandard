extends SceneTree

## QA-11: Research & doctrine serialization verification (P11-T001 & P11-T002)
## Pass condition: Repeated load grants guard bonus exactly once.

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
	var guard_def := defs.get_unit(&"guard")

	var eco := EconomySystem.new()
	eco.init_player_stock(1, 300, 200, 50, 0)
	var combat := CombatSystem.new()
	combat.register_unit(10, 1, guard_def, Vector3.ZERO, false) # base 90 HP

	var res := ResearchSystem.new()

	# 1. Start Deep baskets, cancel -> clears pending choice and refunds cost
	var s1 := res.start_research(1, &"deep_baskets", eco)
	_assert_true(bool(s1["started"]), "Deep baskets must start")
	_assert_true(eco.get_stock(1, &"food") == 220 and eco.get_stock(1, &"wood") == 160, "Start must deduct 80F 40W")

	# While pending, Drill ground must be rejected
	var blocked := res.start_research(1, &"drill_ground", eco)
	_assert_true(not bool(blocked["started"]) and blocked["reason"] == "research_already_pending", "Second doctrine rejected while pending")

	var cancelled := res.cancel_pending(1, eco)
	_assert_true(bool(cancelled["cancelled"]), "Cancel must clear pending doctrine")
	_assert_true(eco.get_stock(1, &"food") == 300 and eco.get_stock(1, &"wood") == 200, "Cancel must refund full cost")

	# 2. Start Drill ground, serialize mid-research, deserialize, finish
	var s2 := res.start_research(1, &"drill_ground", eco)
	_assert_true(bool(s2["started"]), "Drill ground must start after cancelling Deep baskets")
	res.step(20.0, combat) # 20/45 s elapsed
	var mid_save := res.serialize()

	var res_reloaded := ResearchSystem.new()
	res_reloaded.deserialize(mid_save, combat)
	_assert_true(res_reloaded.player_state[1]["pending"] == &"drill_ground", "Pending choice must survive save/load")
	_assert_true(int(combat.combatants[10]["hp"]) == 90, "Guard HP must still be 90 mid-research")

	# Finish remaining 25 s -> guard HP jumps 90 -> 100 exactly once
	var done_ev := res_reloaded.step(25.0, combat)
	_assert_true(done_ev.size() == 1 and bool(done_ev[0]["applied"]), "Drill ground completion must apply bonus once")
	_assert_true(int(combat.combatants[10]["max_hp"]) == 100 and int(combat.combatants[10]["hp"]) == 100, "Living guard must gain +10 HP (90->100)")

	# 3. Completing Drill ground permanently locks Deep baskets
	var excl := res_reloaded.start_research(1, &"deep_baskets", eco)
	_assert_true(not bool(excl["started"]) and excl["reason"] == "doctrine_excluded", "Deep baskets must be locked after Drill ground")

	# 4. Repeated save/load cycles MUST NOT grant guard HP bonus again
	var done_save := res_reloaded.serialize()
	for _i in range(3):
		res_reloaded.deserialize(done_save, combat)
	_assert_true(int(combat.combatants[10]["max_hp"]) == 100 and int(combat.combatants[10]["hp"]) == 100, "Repeated load must grant guard bonus EXACTLY ONCE (HP=100)")

	if _failed:
		printerr("QA-11 FAILED")
		quit(1)
		return

	print("PASS: QA-11 research (doctrine exclusion, cancel clears pending, mid-research serialize, repeated load grants +10 guard HP exactly once)")
	quit(0)
