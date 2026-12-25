extends SceneTree

## Trims residual dark/gold frame margins off extracted HUD icons,
## upscales cleanly to crisp 128x128 (2x+) with Lanczos filtering and subtle sharpening
## so every icon in the HUD renders crystal clear with zero edge bleed.

func _sharpen(img: Image, amount: float = 0.45) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := img.duplicate() as Image
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := img.get_pixel(x, y)
			var blur := (
				img.get_pixel(x - 1, y) +
				img.get_pixel(x + 1, y) +
				img.get_pixel(x, y - 1) +
				img.get_pixel(x, y + 1)
			) * 0.25
			var r := clampf(c.r + (c.r - blur.r) * amount, 0.0, 1.0)
			var g := clampf(c.g + (c.g - blur.g) * amount, 0.0, 1.0)
			var b := clampf(c.b + (c.b - blur.b) * amount, 0.0, 1.0)
			out.set_pixel(x, y, Color(r, g, b, c.a))
	return out


func _polish_one(rel: String, trim_left: int, trim_top: int, trim_right: int, trim_bottom: int, out_size: int = 128) -> void:
	var abs_p := ProjectSettings.globalize_path("res://" + rel)
	var img := Image.new()
	if img.load(abs_p) != OK:
		printerr("SKIP missing: ", rel)
		return
	var cw := maxi(1, img.get_width() - trim_left - trim_right)
	var ch := maxi(1, img.get_height() - trim_top - trim_bottom)
	var cropped := img.get_region(Rect2i(trim_left, trim_top, cw, ch))
	# Fit centered inside square canvas keeping aspect ratio (transparent/dark fill matching UI slot)
	var side := maxi(cw, ch)
	var sq := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var fill := Color(0.08, 0.06, 0.04, 1.0)
	sq.fill(fill)
	sq.blit_rect(cropped, Rect2i(0, 0, cw, ch), Vector2i((side - cw) / 2, (side - ch) / 2))
	sq.resize(out_size, out_size, Image.INTERPOLATE_LANCZOS)
	sq = _sharpen(sq, 0.42)
	sq.save_png(abs_p)
	print("POLISHED: ", rel, " -> ", out_size, "x", out_size)


func _init() -> void:
	# Re-extract clean originals first? No, only trim thin outer 2-5px frame lines cleanly.
	var items := [
		["assets/ui/icons/ui/save.png", 5, 11, 5, 3],
		["assets/ui/icons/ui/load.png", 4, 10, 5, 3],
		["assets/ui/icons/ui/pause.png", 4, 5, 4, 5],
		["assets/ui/icons/ui/restart.png", 4, 5, 4, 5],
		["assets/ui/icons/ui/gear.png", 4, 5, 4, 5],
		["assets/ui/icons/ui/armor.png", 10, 10, 2, 2],
		["assets/ui/icons/ui/rally.png", 6, 8, 2, 2],
		["assets/ui/icons/ui/scroll.png", 0, 4, 2, 0],
		["assets/ui/icons/ui/banner_blue.png", 0, 2, 0, 0],
		["assets/ui/icons/buildings/hall.png", 3, 1, 2, 2],
		["assets/ui/icons/buildings/house.png", 6, 1, 2, 2],
		["assets/ui/icons/buildings/yard.png", 1, 1, 1, 2],
		["assets/ui/icons/units/worker.png", 1, 1, 1, 1],
		["assets/ui/icons/units/guard.png", 1, 1, 1, 1],
		["assets/ui/icons/resources/population.png", 1, 1, 1, 1],
		["assets/ui/icons/resources/food_apple.png", 1, 1, 1, 1],
		["assets/ui/icons/resources/wood_logs.png", 1, 1, 1, 1],
		["assets/ui/icons/resources/stone.png", 1, 1, 1, 1],
		["assets/ui/icons/resources/gold.png", 1, 1, 1, 1],
	]
	for it in items:
		_polish_one(it[0], it[1], it[2], it[3], it[4], 128)
	quit(0)
