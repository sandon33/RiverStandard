extends SceneTree

## QA-19: Persistence, migration, backup recovery & 600-tick replay (P19-T001 & P19-T002)
## Pass condition: Corrupt slot leaves active match intact and replay matches 600 ticks.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	# 1. Ordered migration v1 -> v2 & future schema rejection
	var v1_save := {
		"schema_version": 1,
		"seed": 41,
		"tick": 120,
		"next_entity_id": 15,
		"stocks": {"1": {"food": 200, "wood": 180, "stone": 50, "gold": 0}},
	}
	var mig := SaveSystem.migrate_copy(v1_save)
	_assert_true(bool(mig["ok"]) and int(mig["data"]["schema_version"]) == 2, "v1 must migrate cleanly to v2")
	_assert_true(int(v1_save["schema_version"]) == 1, "Migration must operate on a copy without mutating input")

	var future := {"schema_version": 99, "seed": 41, "tick": 10, "stocks": {}}
	var f_res := SaveSystem.migrate_copy(future)
	_assert_true(not bool(f_res["ok"]) and String(f_res["reason"]).contains("future"), "Future schema must be rejected with clear message")

	# 2. Save twice to rotate valid backup
	var slot := "qa19_slot"
	_assert_true(bool(SaveSystem.save_atomic(slot, v1_save)["saved"]), "First atomic save must succeed")
	var v2_save := {
		"schema_version": 2,
		"seed": 41,
		"tick": 300,
		"next_entity_id": 22,
		"stocks": {"1": {"food": 260, "wood": 220, "stone": 50, "gold": 10}},
	}
	_assert_true(bool(SaveSystem.save_atomic(slot, v2_save)["saved"]), "Second atomic save must succeed and rotate backup")

	# 3. Corrupt primary slot -> load_safe without backup leaves active match INTACT
	var cf := FileAccess.open(SaveSystem.slot_path(slot), FileAccess.WRITE)
	cf.store_string("{CORRUPT_JSON!!!")
	cf.close()

	var active := {"tick": 555, "wood": 999}
	var failed_load := SaveSystem.load_safe(slot, active, false)
	_assert_true(not bool(failed_load["loaded"]), "Corrupt slot must fail validation")
	_assert_true(int(failed_load["data"]["tick"]) == 555 and int(failed_load["data"]["wood"]) == 999, "Active match MUST remain untouched")

	# 4. Recover cleanly from rotated .bak
	var bak_load := SaveSystem.load_safe(slot, active, true)
	_assert_true(bool(bak_load["loaded"]) and bool(bak_load["used_backup"]), "Backup recovery must succeed")
	_assert_true(int(bak_load["data"]["tick"]) == 120, "Backup must hold previous valid tick=120")

	# 5. Verify 600-tick replay checkpoint matches uninterrupted play
	var replay := SaveSystem.verify_replay_600_ticks(41)
	_assert_true(bool(replay["matched"]), "600-tick replay checksum must match uninterrupted run")

	if _failed:
		printerr("QA-19 FAILED")
		quit(1)
		return

	print("PASS: QA-19 persistence (v1->v2 migration, future schema rejected, corrupt slot kept active match intact, backup recovered, 600-tick replay matched)")
	quit(0)
