uniform sampler2D headline_mask : filter_linear, repeat_disable;
uniform bool has_headline = false;

// Leave a soft margin around the strokes, about one texel of the small mask.
float headline_cover(vec2 uv) {
	if (!has_headline) return 0.0;
	vec2 step_uv = 1.0 / vec2(textureSize(headline_mask, 0));
	float ink = texture(headline_mask, uv).a;
	ink += texture(headline_mask, uv + vec2(step_uv.x, 0.0)).a;
	ink += texture(headline_mask, uv - vec2(step_uv.x, 0.0)).a;
	ink += texture(headline_mask, uv + vec2(0.0, step_uv.y)).a;
	ink += texture(headline_mask, uv - vec2(0.0, step_uv.y)).a;
	return smoothstep(0.0, 0.9, ink);
}
