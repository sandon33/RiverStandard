shader_type spatial;
uniform vec2 west;
uniform vec2 east;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash2(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float field(vec2 p) {
	vec2 i = floor(p);
	vec2 t = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),t.x),
			   mix(hash2(i+vec2(0,1)),hash2(i+vec2(1)),t.x),t.y);
}

void fragment() {
	float broad = field(world*.21);
	float patch = field(world*1.12);
	float grit = field(world*6.);
	float grain = field(world*18.);
	float cover = broad*.52 + patch*.28 + grit*.14 + grain*.06;
	vec3 grass = mix(vec3(.052,.107,.039),vec3(.29,.34,.103),smoothstep(.21,.83,cover));
	vec2 d = distance(world,west) < distance(world,east) ? world-west : world-east;
	float yard = length(d*vec2(1.,.94))-6.2;
	float lane = abs(d.x + sin(d.y*.65)*.48)-1.25 + max(0.,d.y-11.)*.55 + max(0.,-d.y);
	float wear = min(yard,lane)+(patch-.5)*1.9+(grit-.5)*.95;
	vec3 clay = mix(vec3(.22,.128,.058),vec3(.46,.31,.148),cover);
	ALBEDO = mix(grass,clay,1.-smoothstep(-.8,1.1,wear))*(.82+.24*grit+.12*grain);
	ROUGHNESS = .96;
}
