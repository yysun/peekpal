shader_type spatial;
// Soft balls of smoke. They shrink right at the camera, so they never fill the picture, and grow far away, so the line can still be seen.
uniform float far = 0.0;
void vertex() {
	float near = smoothstep(2.0, 6.0, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD));
	VERTEX *= near * (1.0 + 4.0 * far);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c; EMISSION = c * 0.35; ROUGHNESS = 1.0; SPECULAR = 0.0;
}
