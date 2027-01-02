shader_type canvas_item;
// Worn stone on carved letters: blotches, cracks and broken spots on the pixel grid of the font.

// Screen pixels of one font pixel.
uniform float cell = 4.0;
// The baseline, where the pixel grid of the font starts.
uniform vec2 origin = vec2(0.0);
uniform sampler2D clouds : repeat_enable, filter_nearest;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 pixel = floor((place - origin) / cell);
	float blotch = texture(clouds, (pixel + 0.5) / 128.0).r;
	float fine = fract(sin(dot(pixel, vec2(12.9898, 78.233))) * 43758.5453);
	float tone = 1.0 - floor(smoothstep(0.35, 0.7, blotch) * 2.0 + fine * 0.9) * 0.12;
	// Thin lines where the clouds cross their middle value read as cracks.
	float crack = abs(texture(clouds, (pixel.yx * vec2(1.0, 0.6) + 40.5) / 128.0).r - 0.5);
	if (crack < 0.008) {
		tone = 0.42;
	} else if (fine > 0.975) {
		tone = 0.5;
	}
	COLOR.rgb *= tone;
}
