shader_type canvas_item;
// Coarse screen pixels and few color steps, like a late nineties 3D game.

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
// Screen pixels per visible pixel, set by PixelScreen.
uniform float block = 2.0;
uniform float steps = 22.0;

const float BAYER[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };

void fragment() {
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 cell = floor(SCREEN_UV * size / block);
	vec3 color = texture(screen, (cell + 0.5) * block / size).rgb;
	ivec2 spot = ivec2(mod(cell, 4.0));
	float threshold = (BAYER[spot.y * 4 + spot.x] + 0.5) / 16.0;
	COLOR = vec4(floor(color * steps + mix(0.5, threshold, 0.35)) / steps, 1.0);
}
