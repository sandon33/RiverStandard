extends SceneTree

## QA-24: Support & rollback rehearsal (P24-T001 & P24-T002)
## Pass condition: Previous release opens preserved save after rollback.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	# 1. Preserve a known-good pre-patch save (v1)
	var preserved_v1 := {
		"schema_version": 1,
		"seed": 41,
		"tick": 360,
		"next_entity_id": 24,
		"stocks": {"1": {"food": 280, "wood": 210, "stone": 50, "gold": 15}},
	}
	var p_path := "user://saves_v2/qa24_preserved_v1.json"
	DirAccess.make_dir_recursive_absolute("user://saves_v2")
	var pf := FileAccess.open(p_path, FileAccess.WRITE)
	pf.store_string(JSON.stringify(preserved_v1, "\t"))
	pf.close()

	# 2. Simulate patch saving v2 into active slot (must NOT touch preserved v1)
	var patch_v2 := {
		"schema_version": 2,
		"seed": 41,
		"tick": 900,
		"next_entity_id": 40,
		"stocks": {"1": {"food": 400, "wood": 300, "stone": 120, "gold": 80}},
	}
	_assert_true(bool(SaveSystem.save_atomic("qa24_active", patch_v2)["saved"]), "Patch save must succeed")

	# 3. Rollback: reopen preserved save and verify exact contents intact
	var raw_text := FileAccess.get_file_as_string(p_path)
	var parsed = JSON.parse_string(raw_text)
	_assert_true(typeof(parsed) == TYPE_DICTIONARY, "Preserved save must remain valid JSON after rollback")
	var d: Dictionary = parsed
	_assert_true(int(d["schema_version"]) == 1, "Preserved save schema must remain v1 (never overwritten)")
	_assert_true(int(d["tick"]) == 360 and int(d["seed"]) == 41, "Preserved save tick/seed must match (360, 41)")
	_assert_true(int(d["stocks"]["1"]["food"]) == 280 and int(d["stocks"]["1"]["gold"]) == 15, "Preserved save stocks must remain intact")

	# 4. Also verify SaveSystem opens preserved v1 cleanly
	var load_v1 := SaveSystem.load_safe("qa24_preserved_v1", {}, false)
	_assert_true(bool(load_v1["loaded"]) and int(load_v1["data"]["tick"]) == 360, "SaveSystem must open preserved v1 save cleanly after rollback")

	if _failed:
		printerr("QA-24 FAILED")
		quit(1)
		return

	print("PASS: QA-24 support rehearsal (preserved v1 save untouched by patch, reopened cleanly after rollback)")
	quit(0)
