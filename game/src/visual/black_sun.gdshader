shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, fog_disabled;
// A black disc with a pale, restless corona, drawn in coarse pixels.

uniform vec3 corona : source_color = vec3(1.0, 0.86, 0.6);
uniform float glow = 1.5;
uniform float texels = 176.0;
// Radius of the disc as a share of the whole quad.
uniform float disc = 0.19;
uniform sampler2D noise : repeat_enable, filter_linear;

void fragment() {
	vec2 away = (floor(UV * texels) + 0.5) / texels - 0.5;
	float far = length(away);
	float turn = atan(away.y, away.x) / TAU;
	float time = floor(TIME * 8.0) / 8.0;
	float rays = texture(noise, vec2(turn * 3.0, far * 0.7 - time * 0.03)).r;
	float fine = texture(noise, vec2(turn * 9.0, far * 0.4 - time * 0.05)).r;
	float reach = clamp((0.5 - far) / (0.5 - disc), 0.0, 1.0);
	float ring = smoothstep(0.035, 0.0, abs(far - disc - 0.008));
	float flare = pow(reach, 2.6) * smoothstep(0.25, 0.8, rays * 0.65 + fine * 0.35) * 1.5 + pow(reach, 5.0) * 0.5;
	float inside = step(far, disc);
	float light = max(ring, flare) * (1.0 - inside);
	ALBEDO = corona * glow * mix(light, 0.0, inside);
	ALPHA = max(inside, clamp(light, 0.0, 1.0));
}
