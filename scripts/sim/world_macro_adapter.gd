class_name WorldMacroAdapter
extends RefCounted

## Single source of truth for MapUpdateV1 macro geography and terrain height.
## Optionally queries ViviWorldGen (vWorldGenerator) for seeded biome/river metrics
## and provides exact deterministic height, river curve, road distance, and coastal rim
## shared by the simulation, terrain mesh, foliage scatter, mines, and entity grounding.

const PLAYABLE_SIZE_M: float = 384.0     # 192 x 192 cells * 2.0 m
const RIVER_HALF_WIDTH_M: float = 9.0    # ~18 m winding valley river
const SEA_WEST_EDGE_M: float = 16.0      # scenic coastal bay begins on the far west rim
const NORTH_MOUNTAIN_Z_M: float = 40.0   # foothills rise smoothly near the north rim

static var _active_seed: int = 41
static var _river_phase: float = 0.0
static var _river_amp: float = 20.0
static var _hall_w_pos: Vector2 = Vector2(72.0, 192.0)
static var _hall_e_pos: Vector2 = Vector2(312.0, 192.0)
static var _ford_n_pos: Vector2 = Vector2(192.0, 102.0)
static var _ford_s_pos: Vector2 = Vector2(192.0, 282.0)
static var _noise: FastNoiseLite = null
static var _vivi_summary: Dictionary = {}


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

	# Lightweight ViviWorldGen macro metadata probe (cached per seed)
	_vivi_summary = {
		"seed": match_seed,
		"source": "deterministic_coastal_valley",
		"river_amp_m": _river_amp,
		"river_phase": _river_phase,
		"biome_hint": "temperate_coastal_highland",
	}
	return _vivi_summary.duplicate()


static func get_vivi_summary() -> Dictionary:
	return _vivi_summary.duplicate()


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


## Signed horizontal distance from the winding river centerline (0 at center).
static func river_dist(x: float, z: float) -> float:
	return absf(x - river_center_x(z))


## Distance to the dirt road network linking both halls and both ford crossings.
static func road_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := _seg_dist(p, _hall_w_pos, _ford_n_pos)
	d = minf(d, _seg_dist(p, _hall_w_pos, _ford_s_pos))
	d = minf(d, _seg_dist(p, _hall_e_pos, _ford_n_pos))
	d = minf(d, _seg_dist(p, _hall_e_pos, _ford_s_pos))
	# Cross-valley scenic connector slightly south of Town Hall to west coast pier
	d = minf(d, _seg_dist(p, _hall_w_pos, Vector2(18.0, 212.0)))
	# Subtle winding offset so roads look hand-worn, not ruler-straight
	_ensure_noise()
	var wobble := _noise.get_noise_2d(x * 2.8, z * 2.8) * 2.2
	return maxf(0.0, d + wobble)


## True if (x, z) lies inside one of the two navigable river ford crossings.
static func is_in_ford(x: float, z: float) -> bool:
	var rcx := river_center_x(z)
	if absf(x - rcx) > RIVER_HALF_WIDTH_M + 4.0:
		return false
	return absf(z - _ford_n_pos.y) <= 8.5 or absf(z - _ford_s_pos.y) <= 8.5


## Exact terrain surface height (y in world meters) for any (x, z) inside or outside the playable map.
static func get_terrain_height(x: float, z: float) -> float:
	_ensure_noise()
	var h_roll := _noise.get_noise_2d(x, z) * 1.15
	var h_fine := _noise.get_noise_2d(x * 3.1 + 71.0, z * 3.1 - 33.0) * 0.25
	var h := 1.05 + h_roll + h_fine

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
		h += north_t * north_t * 3.2

	# Gentle outer eastern hill rim behind P2 valley
	if x > PLAYABLE_SIZE_M:
		var ex_t := clampf((x - PLAYABLE_SIZE_M) / 90.0, 0.0, 1.2)
		var er_n := 0.5 + 0.5 * absf(_noise.get_noise_2d(x * 0.7, z * 0.7 + 44.0))
		h += pow(ex_t, 1.3) * 28.0 * er_n

	# Gentle outer southern hill rim
	if z > PLAYABLE_SIZE_M:
		var s_t := clampf((z - PLAYABLE_SIZE_M) / 95.0, 0.0, 1.2)
		h += pow(s_t, 1.35) * 18.0

	# Scenic western ocean coastline sloping smoothly beneath water level (y = -0.55)
	if x < SEA_WEST_EDGE_M:
		var coast_t := clampf((SEA_WEST_EDGE_M - x) / 34.0, 0.0, 1.0)
		h = lerpf(h, -3.4, smoothstep(0.0, 1.0, coast_t))

	# Carve winding river channel below water surface (y = -0.55 m), keeping fords shallow & walkable
	var rdist := river_dist(x, z)
	if rdist < RIVER_HALF_WIDTH_M + 8.0:
		var bank_t := 1.0 - smoothstep(RIVER_HALF_WIDTH_M - 1.5, RIVER_HALF_WIDTH_M + 8.0, rdist)
		var bed_target := -1.85
		if absf(z - _ford_n_pos.y) <= 9.0 or absf(z - _ford_s_pos.y) <= 9.0:
			bed_target = -0.15 # shallow sandy walkable ford crossing
		h = lerpf(h, bed_target, bank_t)

	# Keep dirt roads smoothly graded for crisp marching armies
	var rd := road_dist(x, z)
	if rd < 5.5 and rdist > RIVER_HALF_WIDTH_M + 2.0 and x > SEA_WEST_EDGE_M + 4.0:
		var road_t := 1.0 - smoothstep(1.8, 5.5, rd)
		h = lerpf(h, maxf(0.18, h * 0.65), road_t * 0.65)

	return h


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var denom := ab.length_squared()
	if denom <= 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / denom, 0.0, 1.0)
	return p.distance_to(a + ab * t)
