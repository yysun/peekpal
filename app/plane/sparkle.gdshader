shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

void vertex() {
	// Keep each star facing the camera through the roll.
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(vec4(size,0.,0.,0.), vec4(0.,size,0.,0.), vec4(0.,0.,size,0.), MODELVIEW_MATRIX[3]);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	p.x *= 1.22;
	float r = length(p);
	float ray = 1.0 - smoothstep(0.68, 1.0, r + 16.0 * p.x * p.y);
	float halo = exp(-5.0 * r * r);
	ALBEDO = mix(vec3(1.0, 0.48, 0.04), vec3(1.5, 1.34, 0.92), ray * (1.0 - smoothstep(0.0, 0.64, r)));
	ALPHA = max(ray, 0.38 * halo);
}
