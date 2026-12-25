extends SceneTree

## Detects exact icon cell bounding rects in the top-left RESOURCES & ECONOMY
## box of Medieval RTS Icon Atlas.png (2172x724) and exports core River Standard
## icons into res://assets/ui/icons/ with a verified JSON manifest.

const ATLAS_PATH := "res://assets/mix/AoEicons/Medieval RTS Icon Atlas.png"
const OUT_DIR := "res://assets/ui/icons"
const MANIFEST_PATH := "res://docs/assets/icon_manifest.json"


func _init() -> void:
	var img := Image.new()
	var err := img.load(ProjectSettings.globalize_path(ATLAS_PATH))
	if err != OK:
		printerr("FAIL: Could not load atlas: ", err)
		quit(1)
		return
	print("ATLAS_SIZE=", img.get_width(), "x", img.get_height())

	# Scan entire vertical band y=44..102 inside RESOURCES & ECONOMY (x=14..552)
	# using max RGB value per column so dark interiors never split a slot.
	var col_active: Array[bool] = []
	for x in range(14, 556):
		var bright_count := 0
		for y in range(46, 102):
			var c := img.get_pixel(x, y)
			if maxf(c.r, maxf(c.g, c.b)) > 0.25:
				bright_count += 1
		col_active.append(bright_count >= 12)

	var x_ranges: Array[Vector2i] = []
	var in_box := false
	var start_x := 0
	for i in range(col_active.size()):
		var x := 14 + i
		if col_active[i] and not in_box:
			in_box = true
			start_x = x
		elif not col_active[i] and in_box:
			if x - start_x >= 32:
				x_ranges.append(Vector2i(start_x, x))
			in_box = false
	if in_box and (14 + col_active.size() - start_x) >= 32:
		x_ranges.append(Vector2i(start_x, 14 + col_active.size()))

	print("DETECTED_ROW1_SLOTS=", x_ranges.size(), " -> ", x_ranges)

	# Row 1 slots: 0=food_apple, 1=food_meat, 2=food_wheat, 3=wood_logs, 4=stone, 5=gold, 6=iron, 7=coins
	var names := ["food_apple", "food_meat", "food_wheat", "wood_logs", "stone", "gold", "iron", "coins"]
	var abs_out := ProjectSettings.globalize_path(OUT_DIR + "/resources")
	DirAccess.make_dir_recursive_absolute(abs_out)

	var manifest: Array[Dictionary] = []
	for i in range(mini(x_ranges.size(), names.size())):
		var rx: Vector2i = x_ranges[i]
		# Trim top gold panel border line (starts above y=52); keep clean square-ish icon bounds
		var rect := Rect2i(maxi(0, rx.x - 2), 51, (rx.y - rx.x) + 4, 52)
		var crop := img.get_region(rect)
		var rel_out := "assets/ui/icons/resources/%s.png" % names[i]
		crop.save_png(ProjectSettings.globalize_path("res://" + rel_out))
		manifest.append({
			"icon_id": names[i],
			"parent_atlas": "assets/mix/AoEicons/Medieval RTS Icon Atlas.png",
			"crop_rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
			"output_path": rel_out,
			"native_size": [crop.get_width(), crop.get_height()],
			"has_alpha": crop.detect_alpha() != Image.ALPHA_NONE,
			"category": "resources",
			"confidence": "high" if x_ranges.size() == 8 else "medium_review_recommended",
		})

	var mf := FileAccess.open(ProjectSettings.globalize_path(MANIFEST_PATH), FileAccess.WRITE)
	mf.store_string(JSON.stringify({
		"parent_atlas": "assets/mix/AoEicons/Medieval RTS Icon Atlas.png",
		"atlas_size": [img.get_width(), img.get_height()],
		"extracted_count": manifest.size(),
		"icons": manifest,
	}, "\t") + "\n")
	mf.close()
	print("EXTRACTED_ICONS=", manifest.size())
	quit(0)
