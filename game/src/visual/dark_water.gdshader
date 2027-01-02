shader_type spatial;
// Still, dirty water with blocky ripples that break the reflected light.

uniform vec3 color : source_color = vec3(0.01, 0.02, 0.015);
uniform float flow = 0.35;
uniform float falling = 0.0;

varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 place = mix(world.xz, vec2(world.x + world.z, world.y), falling);
	vec2 cell = floor(place * vec2(mix(8.0, 16.0, falling), mix(5.0, 4.0, falling)) + vec2(0.0, floor(TIME * 8.0) * mix(flow, 1.0, falling)));
	float ripple = hash(cell);
	float foam = step(mix(0.985, 0.82, falling), ripple);
	ALBEDO = mix(color * (0.7 + ripple * 0.6), color * mix(5.0, 2.2, falling) + 0.03, foam);
	// Each cell leans a little, so lights shatter into blocks.
	vec2 lean = (vec2(ripple, hash(cell + 31.0)) - 0.5) * 0.16;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(lean.x, 0.0, lean.y, 0.0)).xyz);
	ROUGHNESS = mix(0.08, 0.5, max(foam, falling));
	SPECULAR = 0.8;
}
