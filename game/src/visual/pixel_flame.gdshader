shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Pixel art flame on an upright quad that always faces the camera.

uniform vec2 texels = vec2(22.0, 32.0);
uniform float steps_per_second = 12.0;
uniform float seed = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear;

void vertex() {
	// Turn around the vertical axis only, so the flame stays upright.
	vec3 to_camera = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	to_camera.y = 0.0;
	vec3 forward = normalize(to_camera);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), forward));
	mat4 facing = mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(forward, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}

void fragment() {
	vec2 pixel = (floor(UV * texels) + 0.5) / texels;
	float time = floor(TIME * steps_per_second) / steps_per_second;
	float height = 1.0 - pixel.y;
	float lick = texture(noise, vec2(pixel.x * 0.55 + seed, pixel.y * 0.45 + time * 0.75)).r;
	float fine = texture(noise, vec2(pixel.x * 1.3 - seed, pixel.y * 0.9 + time * 1.3)).r;
	float sway = (lick - 0.5) * height * 0.55;
	float width = mix(0.43, 0.02, pow(height, 0.85));
	float inside = 1.0 - abs(pixel.x - 0.5 + sway) / width;
	float heat = inside * 0.75 + (fine - 0.5) * 1.5 * (0.35 + height) - height * 0.25 + 0.2;
	if (heat < 0.1) {
		discard;
	}
	vec3 color = vec3(0.55, 0.06, 0.01);
	if (heat > 0.66) {
		color = vec3(1.0, 0.82, 0.38);
	} else if (heat > 0.42) {
		color = vec3(1.0, 0.46, 0.08);
	} else if (heat > 0.22) {
		color = vec3(0.92, 0.2, 0.02);
	}
	ALBEDO = color * 2.2;
}
