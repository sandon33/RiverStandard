shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

// Fog-of-war overlay shader (docs/maps.md):
// R channel encoding: 0.0 = unknown (dark), 0.5 = explored (muted), 1.0 = visible (clear).
uniform sampler2D fog_mask : filter_linear, repeat_disable;
uniform vec4 unknown_color : source_color = vec4(0.05, 0.05, 0.06, 0.92);
uniform vec4 explored_color : source_color = vec4(0.08, 0.08, 0.09, 0.52);

void fragment() {
	vec2 d = vec2(.72) / vec2(textureSize(fog_mask, 0));
	float v = texture(fog_mask, UV).r * .4;
	v += .15 * (texture(fog_mask, UV + d).r + texture(fog_mask, UV - d).r
		+ texture(fog_mask, UV + vec2(d.x,-d.y)).r + texture(fog_mask, UV - vec2(d.x,-d.y)).r);
	vec4 haze = mix(unknown_color, explored_color, smoothstep(.0,.5,v));
	ALBEDO = haze.rgb;
	ALPHA = haze.a * (1. - smoothstep(.5,1.,v));
}
