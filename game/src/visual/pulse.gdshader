shader_type spatial;
render_mode unshaded;
// A vein that lights up with every heartbeat.

uniform vec3 color : source_color = vec3(0.7, 0.05, 0.04);
// Set by PulseLight every frame, so veins and light share one clock.
uniform float strength = 0.0;

void fragment() {
	ALBEDO = color * (0.35 + strength * 1.6);
}
