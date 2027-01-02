shader_type fog;
// Torn mist that lies on the floor, drifts slowly and catches the light of lamps.

uniform vec3 color : source_color = vec3(0.5);
uniform float density = 0.2;
// Height in metres where the mist has thinned to a third.
uniform float height = 0.9;
// Height of the lowest floor. Without it a pit would fill up with the thickest mist.
uniform float ground = 0.0;
uniform float glow = 0.0;
uniform float speed = 0.025;
uniform sampler3D noise : repeat_enable, filter_linear;

void fog() {
	vec3 drift = vec3(TIME * speed, 0.0, TIME * speed * 0.6);
	float large = texture(noise, WORLD_POSITION * 0.07 + drift).r;
	float small = texture(noise, WORLD_POSITION * 0.19 - drift * 1.7).r;
	float torn = smoothstep(0.38, 0.66, large * 0.65 + small * 0.35);
	float amount = density * (0.12 + 1.3 * torn) * exp(-max(WORLD_POSITION.y - ground, 0.0) / height);
	DENSITY = amount;
	ALBEDO = color;
	EMISSION = color * glow * amount;
}
