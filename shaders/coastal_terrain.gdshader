shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Multi-layer PBR Coastal Valley Terrain Shader (MapUpdateV1)
// Uses all 8 bundled PBR sets from res://addons/terrain_texture_browser/samples/
// Vertex COLOR splat channels:
//   R = dirt road weight (Dirt2)
//   G = sand / riverbank gravel weight (Sand1)
//   B = mine-site rocky pad weight (Rocks3 + Ground5)
//   A = forest mossy understory weight (Grass3)

uniform sampler2D tex_grass1 : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_grass3 : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_ground1 : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_ground5 : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_dirt2 : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_sand1 : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_rocks3 : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_rocks6 : source_color, repeat_enable, filter_linear_mipmap;

uniform sampler2D nrm_grass1 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm_dirt2 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm_rocks6 : hint_normal, repeat_enable, filter_linear_mipmap;

uniform float tile_scale = 0.23;
uniform float rock_tile_scale = 0.16;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_splat;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

vec3 triplanar_sample(sampler2D t, vec3 wp, vec3 wn, float sc) {
	vec3 w = abs(wn);
	w = pow(w, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 cx = texture(t, wp.zy * sc).rgb;
	vec3 cy = texture(t, wp.xz * sc).rgb;
	vec3 cz = texture(t, wp.xy * sc).rgb;
	return cx * w.x + cy * w.y + cz * w.z;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_splat = COLOR;
}

void fragment() {
	vec2 uv = v_world_pos.xz * tile_scale;
	vec2 uv_macro = v_world_pos.xz * (tile_scale * 0.19);
	float n_macro = vnoise(v_world_pos.xz * 0.032);
	float n_detail = vnoise(v_world_pos.xz * 0.14);

	// 1. Base meadow + golden dry grass breakup (Grass1 + Ground1)
	vec3 grass_a = texture(tex_grass1, uv).rgb;
	vec3 grass_b = texture(tex_grass3, uv * 0.87).rgb;
	vec3 dry_earth = texture(tex_ground1, uv * 1.12).rgb;
	vec3 scree_earth = texture(tex_ground5, uv * 0.94).rgb;

	vec3 base_col = mix(grass_a, dry_earth, smoothstep(0.46, 0.78, n_macro) * 0.58);
	// Blend mossy forest grass in shaded/forest mask (vertex alpha)
	float forest_w = clamp(v_splat.a * (0.75 + 0.35 * n_detail), 0.0, 1.0);
	base_col = mix(base_col, grass_b * vec3(0.86, 0.94, 0.82), forest_w * 0.72);

	// High foothills get warm dusty scree patches
	float hill_t = smoothstep(3.5, 13.0, v_world_pos.y);
	base_col = mix(base_col, scree_earth, hill_t * 0.48);

	// 2. Packed dirt roads (vertex R)
	vec3 dirt_col = texture(tex_dirt2, uv * 1.35).rgb;
	float road_w = smoothstep(.19,.93,v_splat.r + (n_detail-.5)*.32);
	base_col = mix(base_col, mix(dirt_col * vec3(1.21, 1.47, 1.36), dry_earth * 1.45, .55), road_w * 0.92);

	// 3. Coastal beach sand & shallow riverbank gravel (vertex G + actual shoreline below y=-0.2)
	vec3 sand_col = texture(tex_sand1, uv * 1.15).rgb * vec3(1.04,1.29,1.49);
	float shore_w = clamp(v_splat.g + (1.0 - smoothstep(-0.85, -0.05, v_world_pos.y)) * 0.90, 0.0, 1.0);
	base_col = mix(base_col, sand_col * vec3(1.02, 0.97, 0.86), shore_w * 0.82);

	// 4. Mine site rocky pad (vertex B)
	vec3 lime_col = triplanar_sample(tex_rocks3, v_world_pos, v_world_normal, rock_tile_scale * 1.4);
	float mine_w = clamp(v_splat.b, 0.0, 1.0);
	base_col = mix(base_col, mix(scree_earth, lime_col, 0.55), mine_w * 0.85);

	// 5. Triplanar limestone & dark mountain cliff rock by slope and high altitude
	float slope = 1.0 - clamp(v_world_normal.y, 0.0, 1.0);
	float rock_w = smoothstep(0.09, 0.32, slope);
	float peak_w = smoothstep(6.5, 16.0, v_world_pos.y);
	vec3 cliff_col = triplanar_sample(tex_rocks6, v_world_pos, v_world_normal, rock_tile_scale);
	vec3 rock_mix = mix(lime_col, cliff_col, smoothstep(0.28, 0.62, slope + peak_w * 0.5));
	// Add subtle sunlit scree breakup on mid slopes
	rock_mix = mix(rock_mix, scree_earth * 1.05, smoothstep(0.55, 0.85, n_macro) * (1.0 - peak_w) * 0.3);
	rock_mix = mix(rock_mix,vec3(dot(rock_mix,vec3(.3,.59,.11))),.52) * vec3(.66,.69,.76);
	base_col = mix(base_col, rock_mix, clamp(max(rock_w, peak_w * 0.85), 0.0, 1.0));

	// Slight macro sunlight variation so vast 768x768m plains never look tiled
	float macro_tint = 0.90 + 0.18 * texture(tex_ground1, uv_macro).r;
	float sun_grass = (1.-road_w)*(1.-shore_w)*(1.-rock_w)*(1.-mine_w);
	base_col *= mix(vec3(1.12,1.04,.95),vec3(2.03,1.88,.79),sun_grass);
	ALBEDO = base_col * macro_tint;

	// Normal map blend (grass -> dirt -> cliff)
	vec3 n_grass = texture(nrm_grass1, uv).rgb;
	vec3 n_dirt = texture(nrm_dirt2, uv * 1.35).rgb;
	vec3 n_rock = texture(nrm_rocks6, v_world_pos.xz * rock_tile_scale).rgb;
	vec3 n_mix = mix(n_grass, n_dirt, road_w);
	n_mix = mix(n_mix, n_rock, clamp(max(rock_w, mine_w * 0.6), 0.0, 1.0));
	NORMAL_MAP = n_mix;
	NORMAL_MAP_DEPTH = 0.85;

	// Matte earthy PBR roughness (slightly rougher on grass/sand, subtly crisper on damp river bed)
	float wet_t = 1.0 - smoothstep(-0.75, -0.15, v_world_pos.y);
	ROUGHNESS = mix(0.86, 0.58, wet_t);
	METALLIC = 0.0;
}
