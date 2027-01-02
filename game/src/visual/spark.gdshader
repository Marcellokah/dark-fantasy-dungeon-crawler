shader_type spatial;
render_mode unshaded, shadows_disabled;
// Tiny glowing cubes. They shrink to nothing right before the eye, where they would cover the picture.

uniform vec3 color : source_color = vec3(1.0);
uniform float glow = 1.0;

void vertex() {
	float near = smoothstep(1.0, 2.6, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD));
	VERTEX *= near;
}

void fragment() {
	ALBEDO = color * COLOR.rgb * glow;
}
