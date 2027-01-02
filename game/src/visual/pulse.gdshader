shader_type spatial;
render_mode unshaded;
// A vein that lights up with every heartbeat. PulseLight uses the same curve.

uniform vec3 color : source_color = vec3(0.7, 0.05, 0.04);
uniform float beats = 0.8;

void fragment() {
	float phase = fract(TIME * beats);
	float beat = exp(-phase * 7.0) + 0.6 * exp(-abs(phase - 0.28) * 14.0);
	ALBEDO = color * (0.35 + beat * 1.6);
}
