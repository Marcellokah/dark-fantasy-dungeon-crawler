shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// A ragged, blocky cloud that always faces the camera: smoke, steam and mist.

uniform vec3 color : source_color = vec3(0.3);
uniform float opacity = 0.3;
uniform float texels = 14.0;

varying flat float variant;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	variant = float(INSTANCE_ID % 61) * 7.3;
	float size = length(MODEL_MATRIX[0].xyz);
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing * mat4(vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 cell = floor(UV * texels);
	vec2 away = (cell + 0.5) / texels - 0.5;
	float lumps = hash(floor(cell / 3.0) + variant) * 0.6 + hash(cell + variant) * 0.4;
	float body = smoothstep(0.5, 0.12, length(away) + (lumps - 0.5) * 0.28);
	// No hard wall of smoke when the player walks through it.
	float near = smoothstep(0.6, 2.4, -VERTEX.z);
	ALBEDO = color * COLOR.rgb;
	ALPHA = floor(body * 5.0 + 0.5) / 5.0 * opacity * COLOR.a * near;
}
