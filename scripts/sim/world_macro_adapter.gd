class_name WorldMacroAdapter
extends RefCounted

## Single source of truth for MapUpdateV1 macro geography and terrain height.
## Runs ViviWorldGen (vWorldGenerator -> vWorldGrid) from scratch for each seed,
## rasterizes real Voronoi height / precipitation / biome / river data into fast O(1)
## lookup maps, and blends cleanly with playable valley plazas, winding river fords,
## dirt roads, western ocean bay, and northern mountain rim.

const PLAYABLE_SIZE_M: float = 768.0
const RIVER_HALF_WIDTH_M: float = 6.5
const SEA_WEST_EDGE_M: float = 62.0
const NORTH_MOUNTAIN_Z_M: float = 40.0   # foothills rise smoothly near the north rim
const VIVI_LUT_SIZE: int = 128

static var _active_seed: int = 41
static var _river_phase: float = 0.0
static var _river_amp: float = 20.0
static var _hall_w_pos: Vector2 = Vector2(144.0, 384.0)
static var _hall_e_pos: Vector2 = Vector2(624.0, 384.0)
static var _ford_n_pos: Vector2 = Vector2(384.0, 204.0)
static var _ford_s_pos: Vector2 = Vector2(384.0, 564.0)
static var _noise: FastNoiseLite = null
static var _vivi_world: vWorldGrid = null
static var _vivi_height_lut: PackedFloat32Array = PackedFloat32Array()
static var _vivi_moist_lut: PackedFloat32Array = PackedFloat32Array()
static var _vivi_summary: Dictionary = {}
static var _vivi_built_for_seed: int = -999999


static func configure(
	match_seed: int,
	hall_west_world: Vector3,
	hall_east_world: Vector3,
	ford_north_world: Vector3,
	ford_south_world: Vector3
) -> Dictionary:
	_active_seed = match_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = match_seed * 2654435761
	_river_phase = rng.randf_range(-0.35, 0.35)
	_river_amp = rng.randf_range(16.0, 24.0)
	_hall_w_pos = Vector2(hall_west_world.x, hall_west_world.z)
	_hall_e_pos = Vector2(hall_east_world.x, hall_east_world.z)
	_ford_n_pos = Vector2(ford_north_world.x, ford_north_world.z)
	_ford_s_pos = Vector2(ford_south_world.x, ford_south_world.z)

	_noise = FastNoiseLite.new()
	_noise.seed = match_seed + 1337
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.012
	_noise.fractal_octaves = 4
	_noise.fractal_gain = 0.48

	# Build a genuine ViviWorldGen Voronoi world once per seed (fast O(1) LUTs thereafter)
	if _vivi_built_for_seed != match_seed:
		_build_vivi_world(match_seed)

	return _vivi_summary.duplicate()


static func _build_vivi_world(match_seed: int) -> void:
	_vivi_built_for_seed = match_seed
	var gen := vWorldGenerator.new()
	var s := vWorldGenSettings.new()
	s.map_size = Vector2i(1024, 1024)
	s.desired_cell_count = 1600 # fast (<0.5 s), rich Voronoi continents/biomes/rivers
	s.relaxation_iterations = 1
	s.continent_count = 1
	s.land_amount = 0.74
	s.coastline_roughness = 0.30
	s.river_flux_threshold = 8.0
	gen.settings = s

	var wg := gen.generate(match_seed)
	_vivi_world = wg
	_vivi_height_lut = PackedFloat32Array()
	_vivi_height_lut.resize(VIVI_LUT_SIZE * VIVI_LUT_SIZE)
	_vivi_moist_lut = PackedFloat32Array()
	_vivi_moist_lut.resize(VIVI_LUT_SIZE * VIVI_LUT_SIZE)

	if wg != null and wg.cell_count > 0:
		for gy in range(VIVI_LUT_SIZE):
			var vy := (float(gy) + 0.5) / float(VIVI_LUT_SIZE) * wg.map_size.y
			for gx in range(VIVI_LUT_SIZE):
				var vx := (float(gx) + 0.5) / float(VIVI_LUT_SIZE) * wg.map_size.x
				var cid := wg.cell_at(Vector2(vx, vy))
				var idx := gy * VIVI_LUT_SIZE + gx
				if cid >= 0 and cid < wg.cell_count:
					# Normalize ViviWorldGen height (SEA_LEVEL=20 .. 100) into gentle meter relief
					var h_raw := wg.height[cid]
					_vivi_height_lut[idx] = clampf((h_raw - vWorldGrid.SEA_LEVEL) / 65.0, -0.3, 1.2)
					_vivi_moist_lut[idx] = clampf(wg.precipitation[cid] / 100.0, 0.0, 1.0)
				else:
					_vivi_height_lut[idx] = 0.1
					_vivi_moist_lut[idx] = 0.5
		_vivi_summary = {
			"seed": match_seed,
			"source": "ViviWorldGen_v" + vWorldGenerator.VERSION,
			"cell_count": wg.cell_count,
			"river_count": wg.rivers.size(),
			"feature_count": wg.features.size(),
			"river_amp_m": _river_amp,
			"river_phase": _river_phase,
		}
	else:
		_vivi_height_lut.fill(0.15)
		_vivi_moist_lut.fill(0.5)
		_vivi_summary = {
			"seed": match_seed,
			"source": "fallback",
			"cell_count": 0,
			"river_count": 0,
		}


static func get_vivi_world() -> vWorldGrid:
	return _vivi_world


static func get_vivi_summary() -> Dictionary:
	return _vivi_summary.duplicate()


## Samples ViviWorldGen precipitation/moisture [0..1] for lush vs dry PBR biome blending.
static func get_vivi_moisture(x: float, z: float) -> float:
	if _vivi_moist_lut.is_empty():
		return 0.5
	var u := clampf(x / PLAYABLE_SIZE_M, 0.0, 0.999)
	var v := clampf(z / PLAYABLE_SIZE_M, 0.0, 0.999)
	var gx := int(u * float(VIVI_LUT_SIZE - 1))
	var gy := int(v * float(VIVI_LUT_SIZE - 1))
	return _vivi_moist_lut[gy * VIVI_LUT_SIZE + gx]


static func _sample_vivi_height(x: float, z: float) -> float:
	if _vivi_height_lut.is_empty():
		return 0.0
	var u := clampf(x / PLAYABLE_SIZE_M, 0.0, 0.999)
	var v := clampf(z / PLAYABLE_SIZE_M, 0.0, 0.999)
	var fx := u * float(VIVI_LUT_SIZE - 1)
	var fy := v * float(VIVI_LUT_SIZE - 1)
	var ix := int(fx)
	var iy := int(fy)
	var tx := fx - float(ix)
	var ty := fy - float(iy)
	var ix1 := mini(ix + 1, VIVI_LUT_SIZE - 1)
	var iy1 := mini(iy + 1, VIVI_LUT_SIZE - 1)
	var h00 := _vivi_height_lut[iy * VIVI_LUT_SIZE + ix]
	var h10 := _vivi_height_lut[iy * VIVI_LUT_SIZE + ix1]
	var h01 := _vivi_height_lut[iy1 * VIVI_LUT_SIZE + ix]
	var h11 := _vivi_height_lut[iy1 * VIVI_LUT_SIZE + ix1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), ty)


static func _ensure_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = _active_seed + 1337
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.012
	_noise.fractal_octaves = 4
	_noise.fractal_gain = 0.48


# Oyster Reach. Elevation, material masks, walkable shallows and map UI
# use the same world-space banks. The upper valley turns west into a salt marsh.
static func coast_x(z: float) -> float:
	return 54.0 + 41.0*exp(-pow((z-392.0)/87.0,2.0)) + 11.0*sin(z*.036) + 3.0*sin(z*.119) + 1.6*cos(z*.26)


static func river_center_x(z: float) -> float:
	var reach := 1.0 - smoothstep(48.0,228.0,absf(z-384.0))
	return 379.0 - 195.0*reach + 12.0*sin((z-382.0)*.059 + _river_phase) + 4.2*sin(z*.127) + 20.0*sin(z*.022)*(1.0-reach)


static func river_dist(x: float,z: float) -> float:
	return absf(x-river_center_x(z))


# (centre x, centre z, radius, rise). Broken ridges leave navigable saddles.
const PEAKS := [
	Vector4(157,347,17,19), Vector4(169,348,12,14), Vector4(131,325,18,17),
	Vector4(114,332,13,15), Vector4(258,409,45,32), Vector4(280,389,28,22),
	Vector4(522,291,52,43), Vector4(555,313,32,31), Vector4(612,448,34,27),
	Vector4(229,584,48,39), Vector4(190,592,29,27), Vector4(486,654,46,29),
	Vector4(180,152,58,45), Vector4(228,144,41,28), Vector4(636,130,62,49)
]


static func road_dist(x: float,z: float) -> float:
	var p := Vector2(x,z)
	var d := minf(_seg_dist(p,_hall_w_pos,_ford_n_pos),_seg_dist(p,_hall_e_pos,_ford_n_pos))
	d = minf(d,_seg_dist(p,_hall_e_pos,_ford_s_pos))
	d = minf(d,_seg_dist(p,_hall_w_pos,Vector2(coast_x(375)+1,375)))
	d = minf(d,_seg_dist(p,_hall_w_pos,Vector2(120,396)))
	return maxf(0.0,d + sin(x*.26+z*.1)*.55 + .26*sin(z*.58))


static func is_in_ford(x: float,z: float) -> bool:
	return river_dist(x,z) < 10.0 and minf(absf(z-_ford_n_pos.y),absf(z-_ford_s_pos.y)) <= 9.0


static func get_terrain_height(x: float,z: float) -> float:
	_ensure_noise()
	var p := Vector2(x,z)
	var grain := _noise.get_noise_2d(x*5.5,z*5.5)
	var h := 1.38 + 2.6*_sample_vivi_height(x,z) + 1.1*_noise.get_noise_2d(x,z) + grain*.27
	var crest := 0.0
	for ridge: Vector4 in PEAKS:
		var radius := ridge.z
		if absf(x-ridge.x)>radius*1.25 or absf(z-ridge.y)>radius*1.25:
			continue
		var r := Vector2(x-ridge.x,z-ridge.y).length()/radius
		var detail := _noise.get_noise_2d(x*14,z*14)
		var weight := 1.0-smoothstep(.02,1.05,r + grain*.15 + detail*.055)
		crest = maxf(crest,ridge.w*weight*(1.0+detail*.09))
	# Match the open summit and its graded southern footpath in the navigation grid.
	var shelf := 1.0-smoothstep(3.5,6.5,absf(x-157.0))
	shelf *= smoothstep(340.0,343.0,z)*(1.0-smoothstep(362.0,367.0,z))
	crest = lerpf(crest,13.0*(1.0-smoothstep(351.0,367.0,z)),shelf)
	h += crest
	h += 2.35*smoothstep(0.0,1.0,.5+.5*sin(x*.033+sin(z*.043))*cos(z*.026))
	var home := minf(p.distance_to(_hall_w_pos),p.distance_to(_hall_e_pos))
	h = lerpf(1.45,h,smoothstep(11.0,27.0,home))
	var shore := x-coast_x(z)
	h = lerpf(-3.2,-.68,smoothstep(-16.0,-3.0,shore)) + smoothstep(-1.0,17.0,shore)*(h+.68)
	var river := river_dist(x,z)
	var crossing := minf(absf(z-_ford_n_pos.y),absf(z-_ford_s_pos.y))
	var channel := lerpf(-.72,-3.1,smoothstep(9.0,12.0,crossing))
	return lerpf(channel,h,smoothstep(4.6,13.0,river+grain*.65))


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var denom := ab.length_squared()
	if denom <= 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / denom, 0.0, 1.0)
	return p.distance_to(a + ab * t)
