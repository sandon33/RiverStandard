shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Smooth sunlit coastal ocean & winding valley river shader (MapUpdateV1)

uniform vec4 shallow_color : source_color = vec4(0.20, 0.50, 0.56, 0.86);
uniform vec4 deep_color : source_color = vec4(0.09, 0.24, 0.39, 0.94);
uniform vec4 foam_color : source_color = vec4(0.90, 0.94, 0.96, 0.48);
uniform float wave_speed = 0.85;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(v_world_pos.x * 0.14 + TIME * 1.1) * 0.04 + cos(v_world_pos.z * 0.11 + TIME * 0.85) * 0.03;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	// Smooth multi-directional continuous waves (zero blocky noise grid artifacts)
	float w1 = sin(wp.x * 0.22 + wp.y * 0.13 + TIME * wave_speed);
	float w2 = sin(wp.x * -0.17 + wp.y * 0.28 + TIME * wave_speed * 0.72);
	float w3 = cos(wp.x * 0.41 - wp.y * 0.37 - TIME * wave_speed * 1.15);
	float wave = (w1 + w2 + w3 * 0.6) / 2.6;

	float fresnel = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 3.0);
	float coastal_t = smoothstep(26.0, -35.0, wp.x);
	vec3 col = mix(shallow_color.rgb, deep_color.rgb, clamp(coastal_t * 0.78 + (wave * 0.5 + 0.5) * 0.22, 0.0, 1.0));
	col = mix(col, vec3(0.74, 0.84, 0.90), fresnel * 0.42);

	// Soft rippling crest highlight (subtle sunlit sheen)
	float sheen = smoothstep(0.58, 0.92, wave) * (0.18 + coastal_t * 0.22);
	col = mix(col, foam_color.rgb, sheen);

	ALBEDO = col;
	ALPHA = mix(shallow_color.a, deep_color.a, clamp(coastal_t + fresnel * 0.35, 0.0, 1.0));
	ROUGHNESS = mix(0.20, 0.09, fresnel);
	METALLIC = 0.08;

	vec3 n_pert = normalize(vec3(w1 * 0.18 + w3 * 0.08, 1.0, w2 * 0.18 - w3 * 0.08));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(n_pert, 0.0)).xyz, 0.32));
}
