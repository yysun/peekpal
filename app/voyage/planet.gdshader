shader_type spatial;
render_mode unshaded;
#include "noise.gdshaderinc"
// A commit: it condenses out of green dust, takes its own colour and stays on the way.
global uniform float clock; uniform float born; uniform vec3 sun = vec3(0.6, 0.45, 0.5); uniform float seed = 0.0; uniform vec3 tint = vec3(0.18, 1.0, 0.62);
varying vec3 lp; varying vec3 wn;
void vertex(){ lp = VERTEX; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment(){
	vec3 d = normalize(lp); float t = clock - born; float a = clock * 0.05; d.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d.xz;
	float land = fbm(d * 2.6 + seed, 6), swirl = fbm(d * vec3(2.0, 6.0, 2.0) + land * 2.0 + seed, 5);
	vec3 c = mix(tint * 0.07 + vec3(0.0, 0.005, 0.04), tint * 0.42, smoothstep(0.46, 0.54, land)); c = mix(c, mix(tint, vec3(1.0), 0.25) * 0.85, smoothstep(0.55, 0.72, swirl) * 0.55);
	float day = smoothstep(-0.15, 0.7, dot(wn, normalize(sun))), rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float city = smoothstep(0.52, 0.56, land) * step(0.80, h3(floor(d * 60.0)));
	ALBEDO = c * (0.05 + 1.1 * day) + mix(tint, vec3(1.0), 0.25) * city * (1.0 - day) * 0.8 + tint * rim * (0.35 + day) + vec3(0.3, 1.0, 0.6) * exp(-t * 1.1) * 2.5;
}
