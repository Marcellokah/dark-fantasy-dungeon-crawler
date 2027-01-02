shader_type sky;
// Night sky with pixel stars and a large pixel moon.

uniform vec3 moon_direction = vec3(0.3, 0.3, -0.9);
uniform vec3 zenith : source_color = vec3(0.01, 0.015, 0.04);
uniform vec3 horizon : source_color = vec3(0.1, 0.14, 0.22);
uniform float moon_radius = 0.085;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void sky() {
	float height = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 color = mix(horizon, zenith, pow(height, 0.55));
	vec3 forward = normalize(moon_direction);
	vec3 right = normalize(cross(forward, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(right, forward);
	float facing = dot(EYEDIR, forward);
	if (facing > 0.1) {
		vec2 plane = vec2(dot(EYEDIR, right), dot(EYEDIR, up)) / facing;
		float texel = moon_radius / 16.0;
		vec2 pixel = floor(plane / texel) + 0.5;
		float away = length(pixel) / 16.0;
		color += vec3(0.16, 0.22, 0.36) * exp(-length(plane) * 5.0);
		if (away < 1.0) {
			float crater = hash(floor(pixel / 4.0) + 7.0) * 0.6 + hash(floor(pixel / 2.0) + 3.0) * 0.4;
			float shade = floor((1.0 - crater * 0.38 - away * away * 0.2) * 7.0) / 7.0;
			color = vec3(0.82, 0.9, 1.0) * shade * 1.5;
		} else {
			vec2 cell = floor(plane / 0.0032);
			float star = hash(cell);
			if (star > 0.9982) {
				color += vec3(0.6, 0.7, 0.9) * (star - 0.9982) / 0.0018 * smoothstep(0.02, 0.3, height);
			}
		}
	}
	COLOR = color;
}
