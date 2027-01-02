shader_type canvas_item;
// Tiny pixel flame that marks the selected menu item. Always drawn on a texels-sized grid.

uniform vec2 texels = vec2(9.0, 14.0);
uniform float steps_per_second = 10.0;

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, at - cell);
	float top = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x);
	float bottom = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x);
	return mix(top, bottom, part.y);
}

void fragment() {
	vec2 pixel = floor(UV * texels);
	float time = mod(floor(TIME * steps_per_second) / steps_per_second, 600.0);
	float height = 1.0 - (pixel.y + 0.5) / texels.y;
	float sway = (noise(vec2(3.0, pixel.y * 0.35 + time * 5.0)) - 0.5) * height * 0.7;
	float width = mix(0.56, 0.1, height);
	float inside = 1.0 - abs((pixel.x + 0.5) / texels.x - 0.5 + sway) / width;
	float lick = noise(vec2(pixel.x * 0.6, pixel.y * 0.5 + time * 7.0)) - 0.5;
	float heat = inside + lick * (0.3 + height) - height * 0.3;
	vec4 color = vec4(0.0);
	if (heat > 0.6) {
		color = vec4(1.0, 0.86, 0.48, 1.0);
	} else if (heat > 0.32) {
		color = vec4(1.0, 0.53, 0.14, 1.0);
	} else if (heat > 0.08) {
		color = vec4(0.78, 0.2, 0.05, 1.0);
	}
	// modulate of the parents arrives in COLOR, so the flame fades with the menu.
	COLOR *= color;
}
