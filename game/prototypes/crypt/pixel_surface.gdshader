shader_type spatial;
// Paints hand-drawn looking pixels on blocks. UV counts texels, UV2 is the face
// size in texels, COLOR.rgb is the base color (sRGB) and COLOR.a a random seed.

uniform float roughness_base = 0.9;
uniform float metallic_base = 0.0;
uniform float glow = 0.0;
uniform float moss = 0.0;
uniform float grain = 1.0;
// 1 = dirty and painted: weak block rims, big blotches, tinted.
uniform float painted = 0.0;
uniform vec3 tint = vec3(1.0);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 texel = clamp(floor(UV), vec2(0.0), UV2 - 1.0);
	float seed = floor(COLOR.a * 255.0 + 0.5);
	vec2 place = texel + vec2(seed * 7.0, seed * 13.0);
	float fine = hash(place);
	float patches = hash(floor(place / vec2(4.0, 3.0)) + 91.0);
	float shade = 1.0 + ((fine - 0.5) * 0.24 + (patches - 0.5) * 0.26) * grain;
	// Characters get a soft drawn gradient instead of stone grain.
	shade += (0.5 - texel.y / max(UV2.y, 1.0)) * 0.3 * (1.0 - grain);
	if (fine < 0.05 * grain * grain) {
		shade *= 0.72;
	}
	// Light upper left rim, dark lower right rim, like a drawn block.
	if (min(UV2.x, UV2.y) > 4.5) {
		if (texel.x < 0.5 || texel.y < 0.5) {
			shade *= mix(1.2, 1.05, painted);
		} else if (texel.x > UV2.x - 1.5 || texel.y > UV2.y - 1.5) {
			shade *= mix(0.62, 0.82, painted);
		}
	}
	shade += (hash(floor(place / vec2(7.0, 5.0)) + 17.0) - 0.55) * 0.34 * painted;
	shade = floor(shade * mix(10.0, 7.0, painted) + 0.5) / mix(10.0, 7.0, painted);
	float growth = hash(floor(place / 5.0) + 37.0) * 0.7 + hash(place + 5.0) * 0.3;
	float mossy = step(1.0 - moss, growth);
	// Far away a texel is smaller than a screen pixel: fade the detail instead of flickering.
	float texels_per_pixel = max(length(dFdx(UV)), length(dFdy(UV)));
	float detail = 1.0 - smoothstep(0.6, 1.8, texels_per_pixel);
	vec3 color = COLOR.rgb * mix(0.97, shade, detail);
	color = mix(color, color * vec3(0.72, 1.02, 0.55), mossy * detail);
	color *= mix(vec3(1.0), tint, painted);
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = clamp(roughness_base + (fine - 0.5) * 0.2 * detail, 0.05, 1.0);
	METALLIC = metallic_base;
	EMISSION = ALBEDO * glow;
}
