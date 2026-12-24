extends SceneTree

## QA-21: Performance benchmark at 100, 250, 500, and 1000 actors (P21-T001 & P21-T002)
## Budget (docs/testing.md): simulation <= 6.0 ms per tick at 250 actors across 3 runs.

const LOADS: Array[int] = [100, 250, 500, 1000]
const TICKS_PER_RUN: int = 20
const RUNS: int = 3
const SIM_BUDGET_MS_250: float = 6.0

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var stress_scene: PackedScene = load("res://tests/stress.tscn")
	_assert_true(stress_scene != null, "tests/stress.tscn must load")

	var defs := Definitions.new()
	defs.load_defaults()
	var guard_def := defs.get_unit(&"guard")

	var summary_lines: Array[String] = []
	var budget_pass_250 := 0

	for count in LOADS:
		var run_p95s: Array[float] = []
		for run_idx in range(RUNS):
			var combat := CombatSystem.new()
			var eco := EconomySystem.new()
			eco.init_player_stock(1, 500, 500, 100, 0)
			eco.register_depot(1, 1, Vector3.ZERO)
			eco.register_source(10, &"wood", 100000, Vector3(6.0, 0.0, 0.0), count)

			var half := int(count / 2)
			for i in range(half):
				var p1 := Vector3(float(i % 20) * 1.2, 0.0, float(int(i / 20)) * 1.2)
				combat.register_unit(i + 1, 1, guard_def, p1, false)
				combat.register_unit(half + i + 1, 2, guard_def, p1 + Vector3(1.5, 0.0, 0.0), false)
				combat.set_target(i + 1, half + i + 1)
				combat.set_target(half + i + 1, i + 1)
			for j in range(half):
				eco.register_worker(2000 + j, 1, Vector3(0.0, 0.0, 0.0), 3.0)
				eco.assign_gather(2000 + j, 10)

			var tick_times_ms: Array[float] = []
			for _t in range(TICKS_PER_RUN):
				var t0 := Time.get_ticks_usec()
				combat.step(0.05)
				eco.step(0.05)
				var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
				tick_times_ms.append(dt_ms)

			tick_times_ms.sort()
			var p95 := tick_times_ms[mini(tick_times_ms.size() - 1, int(floor(float(tick_times_ms.size()) * 0.95)))]
			run_p95s.append(p95)
			if count == 250 and p95 <= SIM_BUDGET_MS_250:
				budget_pass_250 += 1

		summary_lines.append("%d actors: p95=[%.3f, %.3f, %.3f] ms" % [count, run_p95s[0], run_p95s[1], run_p95s[2]])

	for line in summary_lines:
		print("BENCH: ", line)

	_assert_true(budget_pass_250 == RUNS, "Expected 3/3 runs <= %.1f ms at 250 actors, got %d" % [SIM_BUDGET_MS_250, budget_pass_250])

	if _failed:
		printerr("QA-21 FAILED")
		quit(1)
		return

	print("PASS: QA-21 performance (3/3 runs within 6.0 ms/tick sim budget at 250 actors; profiled 100/250/500/1000)")
	quit(0)
