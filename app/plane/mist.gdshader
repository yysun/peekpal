shader_type canvas_item;
render_mode unshaded;

uniform sampler2D billows : repeat_enable, filter_linear;
uniform float mist;
uniform float flow;
uniform float sunlight;
uniform vec2 sun;
uniform float headline;

// Crossfade expanding layers before their coordinates wrap. The denser wisps
// travel past the edges of the screen while the plane stays in sight.
float wisp(vec2 p, float time, vec2 drift) {
	float age = fract(time);
	vec2 uv = p * exp2(-2.0 * age) + drift * age;
	return texture(billows, uv).r * (1.0 - abs(2.0 * age - 1.0));
}

void fragment() {
	vec2 uv = UV - vec2(0.5, 0.56);
	vec2 p = uv * min(SCREEN_PIXEL_SIZE.x, SCREEN_PIXEL_SIZE.y) / SCREEN_PIXEL_SIZE;
	float edge = smoothstep(0.05, 0.54, length(uv));
	float haze = 0.0;
	if (mist > 0.0) {
		float t = flow * 0.75;
		float cloud = wisp(p * 1.3, t, vec2(0.13, -0.09))
			+ wisp(p * 1.3, t + 0.5, vec2(-0.11, 0.07));
		float fine = texture(billows, p * 1.8 + flow * vec2(0.25, 0.0625)).r;
		float density = smoothstep(0.26, 0.73, mix(cloud, fine, 0.27));
		haze = mist * (0.13 + 0.36 * edge + (0.14 + 0.21 * edge) * density);
	}
	// Light returns from the direction of the scene's sun, strongest off center.
	float glow = 0.0;
	if (sunlight > 0.0) {
		vec2 light = sun / max(length(sun), 0.01);
		float facing = smoothstep(-0.22, 0.60, dot(uv, light));
		float across = dot(p, vec2(-light.y, light.x));
		float shafts = texture(billows, vec2(across * 0.75, sunlight * 0.04)).r;
		float pulse = smoothstep(0.0, 0.70, sunlight) * (1.0 - smoothstep(0.78, 1.0, sunlight));
		glow = pulse * facing * (0.13 + 0.43 * smoothstep(0.24, 0.74, shafts));
	}
	float words = (1.0 - smoothstep(0.36, 0.55, UV.y)) * (1.0 - smoothstep(0.26, 0.49, abs(uv.x)));
	float alpha = haze + glow * (1.0 - haze);
	vec3 tint = mix(vec3(0.73, 0.88, 1.0), vec3(1.28, 0.91, 0.41), glow / max(alpha, 0.001));
	COLOR = vec4(tint, alpha * (1.0 - 0.85 * headline * words));
}
