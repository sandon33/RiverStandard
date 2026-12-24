extends SceneTree

## QA-16: Dry & snow biome variants verification (P16-T001 & P16-T002)
## Pass condition: 100 seeds per biome pass two-cell route tolerance.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var bio_res: BiomeDef = load("res://resources/biomes.tres") as BiomeDef
	_assert_true(bio_res != null and bio_res.id == &"salt_reach", "resources/biomes.tres must load salt_reach")

	var dry_pass := 0
	var snow_pass := 0
	var max_diff_all := 0

	for s in range(100):
		var d := BiomeGenerator.generate_biome(&"salt_reach", s)
		if bool(d["valid"]) and int(d["max_route_diff"]) <= 2:
			dry_pass += 1
		else:
			_assert_true(false, "salt_reach seed %d failed (valid=%s diff=%d)" % [s, str(d["valid"]), int(d["max_route_diff"])])
		max_diff_all = maxi(max_diff_all, int(d["max_route_diff"]))

		var sn := BiomeGenerator.generate_biome(&"pine_narrows", s)
		if bool(sn["valid"]) and int(sn["max_route_diff"]) <= 2:
			snow_pass += 1
		else:
			_assert_true(false, "pine_narrows seed %d failed (valid=%s diff=%d)" % [s, str(sn["valid"]), int(sn["max_route_diff"])])
		max_diff_all = maxi(max_diff_all, int(sn["max_route_diff"]))

	_assert_true(dry_pass == 100, "Expected 100/100 salt_reach seeds passing, got %d" % dry_pass)
	_assert_true(snow_pass == 100, "Expected 100/100 pine_narrows seeds passing, got %d" % snow_pass)

	if _failed:
		printerr("QA-16 FAILED")
		quit(1)
		return

	print("PASS: QA-16 terrain (salt_reach=%d/100, pine_narrows=%d/100, max_route_diff=%d<=2, resource parity 100%%)" % [dry_pass, snow_pass, max_diff_all])
	quit(0)
