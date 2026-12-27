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

uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
void fragment(){
	vec2 p = v_world_pos.xz;
	float t = TIME * wave_speed;
	p += vec2(sin(p.y*.72+t*.6)+.3*cos(p.x*1.4), .45*sin(p.x*1.31+t*.4)+.36*cos(p.y*.63+p.x*.34));
	vec4 floor_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,texture(depth_map,SCREEN_UV).r,1.);
	float depth = max(0., VERTEX.z-floor_view.z/floor_view.w);
	float shallow = 1.-smoothstep(.02,3.1,depth);
	float a = sin(dot(p,vec2(1.3,3.2))+t+sin(p.x*1.35-t));
	float b = cos(dot(p,vec2(-.87,5.7))-t*1.35+a);
	float c = sin(dot(p,vec2(2.6,8.3))+a+b+t*.8);
	float ripples = .52*a+.29*b+.19*c;
	float foam = 1.-smoothstep(.08,.48,abs(depth-.28-.14*a-.08*b));
	foam *= smoothstep(-.5,.82,b+c*.6);
	vec3 water = mix(vec3(.018,.14,.23),vec3(.12,.44,.42),shallow);
	water += vec3(.055,.08,.09)*ripples + .28*smoothstep(.75,1.,ripples);
	ALBEDO = mix(water,vec3(.88,.94,.92),foam*.47);
	ALPHA = clamp(.87-.44*shallow+foam*.31,.24,.98);
	ROUGHNESS = .39;
	NORMAL = normalize(mat3(VIEW_MATRIX)*normalize(vec3(.09*a+.04*c,1.,.12*b)));
}
