shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
#include "common.gdshaderinc"
// Black water. It shows the scene again from a camera mirrored below it, broken up by waves and by rings from whatever fell in.
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform vec4 rings[10]; // x, z, born, strength
uniform vec3 ring_tint[10];
uniform float busy = 0.0;
uniform float fail = 0.0;
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float swell(vec2 p){ return vn(p * 0.35 + vec2(clock * 0.22, clock * 0.31)) + 0.5 * vn(p * 0.9 - vec2(clock * 0.45, clock * 0.2)) + 0.22 * vn(p * 2.3 + vec2(clock * 0.6, -clock * 0.8)); }
void fragment(){
	vec3 to = w - CAMERA_POSITION_WORLD; float far = length(to); to /= far;
	float e = 0.05 + far * 0.004, h = swell(w.xz);
	vec2 slope = vec2(swell(w.xz + vec2(e, 0.0)) - h, swell(w.xz + vec2(0.0, e)) - h) / e * (1.0 + busy * 0.5) / (1.0 + far * 0.012);
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 10; i++) {
		float age = clock - rings[i].z; if (age < 0.0 || age > 7.0 || rings[i].w <= 0.0) continue;
		vec2 d = w.xz - rings[i].xy; float r = length(d), front = age * (5.0 + 5.0 * rings[i].w), x = r - front, wide = 0.5 + 0.35 * age * rings[i].w;
		float env = exp(-x * x / (wide * wide)) * exp(-age * 0.75) * min(rings[i].w, 2.0);
		slope += d / (r + 0.1) * cos(x * 4.0 / wide) * env * 1.6;
		glow += ring_tint[i] * (env * 0.55 + exp(-r * 0.9) * exp(-age * 3.0) * 1.6 * rings[i].w);
	}
	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	vec3 seen = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float k = (float(i) + h2(FRAGCOORD.xy + float(i))) / 6.0 - 0.5;
		seen += texture(mirror, clamp(uv + slope * vec2(0.022, 0.075) * (1.0 + k) + vec2(0.0, k * 0.035), vec2(0.001), vec2(0.999))).rgb;
	}
	seen /= 6.0;
	float fres = 0.10 + 0.90 * pow(1.0 - abs(to.y), 5.0);
	vec3 deep = mix(vec3(0.0015, 0.004, 0.010), vec3(0.03, 0.002, 0.003), fail);
	ALBEDO = deep + seen * fres * 0.8 * smoothstep(9.0, 45.0, far) + glow * (0.25 + slope.y * slope.y * 0.6) * 0.8;
}
