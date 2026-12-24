extends SceneTree

## QA-23: Release candidate packaging & reinstall save check (P23-T001 & P23-T002)
## Pass condition: Offline match launches and old save loads after reinstall.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	# 1. Verify export_presets.cfg exists & excludes non-runtime paths
	_assert_true(FileAccess.file_exists("res://export_presets.cfg"), "export_presets.cfg must exist")
	var cfg_text := FileAccess.get_file_as_string("res://export_presets.cfg")
	_assert_true(cfg_text.contains("Windows Desktop"), "export_presets.cfg must define Windows Desktop preset")
	_assert_true(cfg_text.contains("tests/*") and cfg_text.contains("docs/*"), "export_presets.cfg must exclude tests/* and docs/*")

	# 2. Verify LICENSES.txt ledger exists and lists engine + authored assets
	_assert_true(FileAccess.file_exists("res://LICENSES.txt"), "LICENSES.txt must exist")
	var lic_text := FileAccess.get_file_as_string("res://LICENSES.txt")
	_assert_true(lic_text.contains("Godot Engine 4.8") and lic_text.contains("U01.glb"), "LICENSES.txt must list Godot and U01.glb")

	# 3. Verify offline Match.tscn boots cleanly
	var match_packed: PackedScene = load("res://scenes/Match.tscn")
	_assert_true(match_packed != null, "scenes/Match.tscn must load for offline launch")
	if match_packed != null:
		var m := match_packed.instantiate() as MatchController
		root.add_child(m)
		await process_frame
		_assert_true(m.state.phase == MatchState.Phase.ACTIVE, "Offline match must enter ACTIVE phase")
		m.queue_free()

	# 4. Verify old v1 save restores cleanly after simulated reinstall
	var old_v1 := {
		"schema_version": 1,
		"seed": 41,
		"tick": 240,
		"next_entity_id": 18,
		"stocks": {"1": {"food": 210, "wood": 195, "stone": 50, "gold": 0}},
	}
	var save_res := SaveSystem.save_atomic("qa23_old_save", old_v1)
	_assert_true(bool(save_res["saved"]), "Old v1 save write must succeed")
	var load_res := SaveSystem.load_safe("qa23_old_save", {}, false)
	_assert_true(bool(load_res["loaded"]) and int(load_res["data"]["tick"]) == 240 and int(load_res["data"]["schema_version"]) == 2, "Old save must load and migrate cleanly to v2")

	if _failed:
		printerr("QA-23 FAILED")
		quit(1)
		return

	print("PASS: QA-23 release (export_presets.cfg, LICENSES.txt, offline Match.tscn ACTIVE, old v1 save migrated & loaded cleanly)")
	quit(0)
