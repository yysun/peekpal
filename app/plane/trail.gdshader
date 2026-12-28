shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

void fragment() {
	// Keep the status colour at the centre and feather both sides of the ribbon.
	float edge = abs(2.0 * UV.x - 1.0);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (1.0 - smoothstep(0.33, 1.0, edge));
}
