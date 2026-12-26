class_name WorldMacroAdapter
extends RefCounted

## Single source of truth for MapUpdateV1 macro geography and terrain height.
## Runs ViviWorldGen (vWorldGenerator -> vWorldGrid) from scratch for each seed,
## rasterizes real Voronoi height / precipitation / biome / river data into fast O(1)
## lookup maps, and blends cleanly with playable valley plazas, winding river fords,
## dirt roads, western ocean bay, and northern mountain rim.

const PLAYABLE_SIZE_M: float = 384.0     # 192 x 192 cells * 2.0 m (4x area)
const RIVER_HALF_WIDTH_M: float = 9.0    # ~18 m winding valley river
const SEA_WEST_EDGE_M: float = 16.0      # scenic coastal bay begins on the far west rim
const NORTH_MOUNTAIN_Z_M: float = 40.0   # foothills rise smoothly near the north rim
const VIVI_LUT_SIZE: int = 64

static var _active_seed: int = 41
static var _river_phase: float = 0.0
static var _river_amp: float = 20.0
static var _hall_w_pos: Vector2 = Vector2(72.0, 192.0)
static var _hall_e_pos: Vector2 = Vector2(312.0, 192.0)
static var _ford_n_pos: Vector2 = Vector2(192.0, 102.0)
static var _ford_s_pos: Vector2 = Vector2(192.0, 282.0)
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


## Exact winding river center X (in world meters) for any Z coordinate.
static func river_center_x(z: float) -> float:
	var t := clampf(z / PLAYABLE_SIZE_M, 0.0, 1.0)
	var mid := PLAYABLE_SIZE_M * 0.5
	var s1 := sin((t * TAU) + _river_phase) * _river_amp
	var s2 := sin((t * TAU * 2.0) - _river_phase * 1.3) * (_river_amp * 0.28)
	return mid + s1 + s2


static func river_dist(x: float, z: float) -> float:
	return absf(x - river_center_x(z))


static func road_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := _seg_dist(p, _hall_w_pos, _ford_n_pos)
	d = minf(d, _seg_dist(p, _hall_w_pos, _ford_s_pos))
	d = minf(d, _seg_dist(p, _hall_e_pos, _ford_n_pos))
	d = minf(d, _seg_dist(p, _hall_e_pos, _ford_s_pos))
	d = minf(d, _seg_dist(p, _hall_w_pos, Vector2(18.0, 212.0)))
	_ensure_noise()
	var wobble := _noise.get_noise_2d(x * 2.8, z * 2.8) * 2.2
	return maxf(0.0, d + wobble)


static func is_in_ford(x: float, z: float) -> bool:
	var rcx := river_center_x(z)
	if absf(x - rcx) > RIVER_HALF_WIDTH_M + 4.0:
		return false
	return absf(z - _ford_n_pos.y) <= 8.5 or absf(z - _ford_s_pos.y) <= 8.5


## Exact terrain surface height (y in world meters) combining ViviWorldGen Voronoi relief
## with fine detail noise, playable building plazas, winding river, coast, and mountains.
static func get_terrain_height(x: float, z: float) -> float:
	_ensure_noise()
	var vivi_h := _sample_vivi_height(x, z) * 2.4
	var h_roll := _noise.get_noise_2d(x, z) * 0.95
	var h_fine := _noise.get_noise_2d(x * 3.1 + 71.0, z * 3.1 - 33.0) * 0.22
	var h := 1.05 + vivi_h + h_roll + h_fine

	# Flatten gentle sunlit building plazas around both Town Halls & campfires
	var dw := Vector2(x, z).distance_to(_hall_w_pos)
	var de := Vector2(x, z).distance_to(_hall_e_pos)
	var plaza_blend := 1.0 - smoothstep(14.0, 34.0, minf(dw, de))
	h = lerpf(h, 0.95, plaza_blend)

	# Slight raised hillside shoulders toward far north/east/south edges of the valley
	var north_t := clampf((NORTH_MOUNTAIN_Z_M - z) / 80.0, 0.0, 1.4)
	if z < 0.0:
		var ridge_noise := 0.55 + 0.45 * absf(_noise.get_noise_2d(x * 0.8 + 19.0, z * 0.8))
		h += pow(clampf(-z / 95.0, 0.0, 1.4), 1.45) * 44.0 * ridge_noise
	elif north_t > 0.0:
		h += north_t * north_t * 3.4

	if x > PLAYABLE_SIZE_M:
		var ex_t := clampf((x - PLAYABLE_SIZE_M) / 90.0, 0.0, 1.2)
		var er_n := 0.5 + 0.5 * absf(_noise.get_noise_2d(x * 0.7, z * 0.7 + 44.0))
		h += pow(ex_t, 1.3) * 28.0 * er_n

	if z > PLAYABLE_SIZE_M:
		var s_t := clampf((z - PLAYABLE_SIZE_M) / 95.0, 0.0, 1.2)
		h += pow(s_t, 1.35) * 18.0

	# Scenic western ocean coastline sloping smoothly beneath water level (y = -0.52)
	if x < SEA_WEST_EDGE_M:
		var coast_t := clampf((SEA_WEST_EDGE_M - x) / 34.0, 0.0, 1.0)
		h = lerpf(h, -3.4, smoothstep(0.0, 1.0, coast_t))

	# Carve winding river channel below water surface, keeping fords shallow & walkable
	var rdist := river_dist(x, z)
	if rdist < RIVER_HALF_WIDTH_M + 8.0:
		var bank_t := 1.0 - smoothstep(RIVER_HALF_WIDTH_M - 1.5, RIVER_HALF_WIDTH_M + 8.0, rdist)
		var bed_target := -1.85
		if absf(z - _ford_n_pos.y) <= 9.0 or absf(z - _ford_s_pos.y) <= 9.0:
			bed_target = -0.15
		h = lerpf(h, bed_target, bank_t)

	# Keep dirt roads smoothly graded for crisp marching armies
	var rd := road_dist(x, z)
	if rd < 5.5 and rdist > RIVER_HALF_WIDTH_M + 2.0 and x > SEA_WEST_EDGE_M + 4.0:
		var road_t := 1.0 - smoothstep(1.8, 5.5, rd)
		h = lerpf(h, maxf(0.28, h * 0.70), road_t * 0.65)

	return h


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var denom := ab.length_squared()
	if denom <= 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / denom, 0.0, 1.0)
	return p.distance_to(a + ab * t)
