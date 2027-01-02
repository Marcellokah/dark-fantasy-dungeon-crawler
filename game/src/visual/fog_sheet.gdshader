shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// A tall sheet of drifting mist between two layers of distant scenery.

uniform vec3 tint : source_color = vec3(0.3, 0.38, 0.52);
uniform float density = 0.6;
uniform float speed = 0.01;
uniform vec2 stretch = vec2(5.0, 1.4);
uniform sampler2D noise : repeat_enable, filter_linear;

void fragment() {
	float drift = TIME * speed;
	float low = texture(noise, UV * stretch * 0.25 + vec2(drift, 0.0)).r;
	float high = texture(noise, UV * stretch * 0.8 + vec2(-drift * 1.7, drift * 0.3)).r;
	float body = smoothstep(0.25, 0.8, low * 0.65 + high * 0.35);
	// Dense at the bottom, torn at the top, gone at the sides.
	float rise = smoothstep(0.0, 0.75, UV.y) * smoothstep(1.0, 0.85, UV.y);
	float sides = smoothstep(0.0, 0.15, UV.x) * smoothstep(1.0, 0.85, UV.x);
	ALBEDO = tint;
	ALPHA = clamp(body + rise * 0.35, 0.0, 1.0) * rise * sides * density;
}
