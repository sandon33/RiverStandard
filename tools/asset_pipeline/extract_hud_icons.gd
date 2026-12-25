extends SceneTree

## Extracts clean, borderless HUD icons from Medieval RTS Icon Atlas.png (2172x724)
## using measured gold-border slot coordinates.

const ATLAS_PATH := "res://assets/mix/AoEicons/Medieval RTS Icon Atlas.png"


func _is_gold(c: Color) -> bool:
	return c.r > 0.50 and c.g > 0.36 and c.b < 0.36 and (c.r - c.b) > 0.22


func _save(img: Image, rect: Rect2i, out_rel: String) -> void:
	var abs_out := ProjectSettings.globalize_path("res://" + out_rel)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var crop := img.get_region(rect)
	crop.save_png(abs_out)
	print("SAVED: ", out_rel, " ", rect)


func _init() -> void:
	var img := Image.new()
	var err := img.load(ProjectSettings.globalize_path(ATLAS_PATH))
	if err != OK:
		printerr("FAIL: load atlas ", err)
		quit(1)
		return

	# Clean exact slot rects (inside gold borders, zero border bleed)
	# Resource: population already extracted & verified at assets/ui/icons/resources/population.png
	# Units (CIV row 1 slot 0 = straw-hat farmer/worker; MIL row 1 slot 0 = helmeted guard)
	_save(img, Rect2i(672, 54, 57, 74), "assets/ui/icons/units/worker.png")
	_save(img, Rect2i(1051, 54, 65, 74), "assets/ui/icons/units/guard.png")

	# Buildings - Economy row 1 (cleanly cropped above BUILDINGS text)
	_save(img, Rect2i(1394, 34, 86, 62), "assets/ui/icons/buildings/hall.png")
	_save(img, Rect2i(1484, 34, 84, 62), "assets/ui/icons/buildings/house.png")
	_save(img, Rect2i(1780, 34, 84, 62), "assets/ui/icons/buildings/yard.png")

	# UI Controls & HUD (row 1: y=332..382, row 2: y=386..438)
	_save(img, Rect2i(1576, 333, 52, 49), "assets/ui/icons/ui/pause.png")
	_save(img, Rect2i(1831, 333, 51, 49), "assets/ui/icons/ui/restart.png")
	_save(img, Rect2i(1896, 333, 51, 49), "assets/ui/icons/ui/gear.png")
	_save(img, Rect2i(1513, 386, 51, 52), "assets/ui/icons/ui/save.png")
	_save(img, Rect2i(1576, 386, 52, 52), "assets/ui/icons/ui/load.png")

	# Action & Command row 2: armor shield, rally flag
	_save(img, Rect2i(604, 386, 52, 52), "assets/ui/icons/ui/armor.png")
	_save(img, Rect2i(408, 386, 52, 52), "assets/ui/icons/ui/rally.png")

	# Factions & Flags slot 0 (blue wheat banner)
	_save(img, Rect2i(512, 494, 52, 86), "assets/ui/icons/ui/banner_blue.png")

	# Misc decorative scroll (bottom row right)
	_save(img, Rect2i(1720, 650, 60, 56), "assets/ui/icons/ui/scroll.png")

	quit(0)