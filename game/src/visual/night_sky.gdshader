shader_type sky;
// Dirty night sky: a large, blotchy pixel moon behind torn clouds, and a few pixel stars.

uniform vec3 moon_direction = vec3(0.3, 0.3, -0.9);
uniform vec3 zenith : source_color = vec3(0.03, 0.04, 0.03);
uniform vec3 horizon : source_color = vec3(0.12, 0.15, 0.12);
uniform vec3 moon_color : source_color = vec3(0.7, 0.7, 0.6);
// Light of the moon in the haze around it.
uniform vec3 halo_color : source_color = vec3(0.3, 0.33, 0.26);
uniform vec3 cloud_color : source_color = vec3(0.1, 0.12, 0.09);
uniform float moon_radius = 0.085;
uniform float cloud_cover = 0.55;
uniform float cloud_speed = 0.006;
uniform sampler2D clouds : repeat_enable, filter_linear;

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
		float halo = exp(-length(plane) * 5.0);
		color += halo_color * halo;
		if (away < 1.0) {
			float crater = hash(floor(pixel / 4.0) + 7.0) * 0.5 + hash(floor(pixel / 2.0) + 3.0) * 0.3 + hash(pixel) * 0.2;
			float shade = floor((1.0 - crater * 0.6 - away * away * 0.25) * 7.0) / 7.0;
			color = moon_color * shade;
		} else {
			vec2 cell = floor(plane / 0.0032);
			float star = hash(cell);
			if (star > 0.9988) {
				color += moon_color * (star - 0.9988) / 0.0012 * smoothstep(0.05, 0.35, height) * 0.5;
			}
		}
		// Long, torn shreds on the pixel grid of the moon.
		vec2 spot = (floor(plane / texel) + 0.5) * texel;
		float drift = TIME * cloud_speed;
		float large = texture(clouds, spot * vec2(0.35, 1.3) + vec2(drift, 0.0)).r;
		float small = texture(clouds, spot * vec2(1.1, 3.6) + vec2(drift * 1.8, 0.37)).r;
		float body = smoothstep(1.0 - cloud_cover - 0.14, 1.0 - cloud_cover + 0.2, large * 0.62 + small * 0.38);
		body = floor(body * 6.0 + 0.5) / 6.0;
		color = mix(color, cloud_color + halo_color * halo * 0.45, body * 0.86);
	}
	COLOR = color;
}
