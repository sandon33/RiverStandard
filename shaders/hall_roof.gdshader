shader_type spatial;
varying vec3 pos;
void vertex() {
	pos = VERTEX;
}
void fragment() {
	vec2 p = pos.xz;
	float u = abs(p.x)>abs(p.y) ? p.y : p.x;
	float row = pos.y*5.;
	float tile = u*2.3 + floor(row)*.5;
	float variation = fract(sin(dot(floor(vec2(tile,row)),vec2(31.2,17.8)))*173.4);
	vec3 clay = mix(vec3(.22,.056,.026),vec3(.46,.146,.056),variation);
	float seam = smoothstep(.0,.085,fract(tile))*smoothstep(.0,.22,fract(row));
	float ridge = 1.-smoothstep(.12,.19,abs(abs(p.x)-abs(p.y)));
	ALBEDO = mix(clay*(.56+.44*seam),vec3(.53,.24,.095),ridge);
	ROUGHNESS = .88;
}
