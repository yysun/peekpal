shader_type canvas_item;
render_mode unshaded;

// A soft core with a long tapered tail. Keep at least a pixel of falloff
// when a small window or a phone puts the line between pixels.
void fragment() {
	float distance_to_axis = abs(UV.y - 0.5);
	float width = max(fwidth(UV.y), 0.045 + 0.18 * UV.x);
	float shine = 1.0 - smoothstep(0.0, width, distance_to_axis);
	float halo = 1.0 - smoothstep(0.0, 0.5, distance_to_axis);
	COLOR.a *= (0.78 * shine + 0.22 * halo) * smoothstep(0.0, 0.8, UV.x)
		* (1.0 - smoothstep(0.75, 1.0, UV.x));
}
