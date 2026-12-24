shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

// Fog-of-war overlay shader (docs/maps.md):
// R channel encoding: 0.0 = unknown (dark), 0.5 = explored (muted), 1.0 = visible (clear).
uniform sampler2D fog_mask : source_color, filter_linear;
uniform vec4 unknown_color : source_color = vec4(0.05, 0.05, 0.06, 0.92);
uniform vec4 explored_color : source_color = vec4(0.08, 0.08, 0.09, 0.52);

void fragment() {
	float v = texture(fog_mask, UV).r;
	if (v > 0.75) {
		ALBEDO = vec3(0.0);
		ALPHA = 0.0;
	} else if (v > 0.25) {
		ALBEDO = explored_color.rgb;
		ALPHA = explored_color.a;
	} else {
		ALBEDO = unknown_color.rgb;
		ALPHA = unknown_color.a;
	}
}
