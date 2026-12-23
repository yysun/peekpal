shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled;
#include "common.gdshaderinc"
// One tool at work: it circles the hole while it runs, then dives into the sea. Its path is a formula, so its tail is the same path a moment ago.
uniform mat3 disc;
uniform vec3 fall; // Where it meets the water.
uniform float born = 0.0;
uniform float done = 1.0e6;
uniform float seed = 0.0;
uniform vec3 tint = vec3(1.0);
uniform float failed = 0.0;
varying vec3 col;
const float DIVE = 0.75;
vec3 orbit(float t){
	float g = 1.0 - exp(-max(t - born, 0.0) * 2.6), r = g * (11.0 + 7.5 * hs(uint(seed) + 5u)), a = seed * 2.4 + (t - born) * (2.1 - 0.7 * hs(uint(seed) + 5u));
	float tip = (hs(uint(seed) + 9u) - 0.5) * 1.3;
	vec3 q = vec3(cos(a) * r, 0.0, sin(a) * r);
	return hole + disc * vec3(q.x * cos(tip), q.x * sin(tip) + 0.6, q.z);
}
vec3 path(float t){
	if (t < done) return orbit(t);
	float k = clamp((t - done) / DIVE, 0.0, 1.0); k = k * k * (2.0 - k);
	vec3 a = orbit(done), b = a + (orbit(done) - orbit(done - 0.05)) * 9.0 + vec3(0.0, 5.0, 0.0);
	return mix(mix(a, b, k), mix(b, fall, k), k);
}
void vertex(){
	int id = VERTEX_ID; float back = float(id) / 700.0, t = clock - back * back * 1.1;
	vec3 p = path(t);
	vec3 off = vec3(hh(id, 0), hh(id, 1), hh(id, 2)) - 0.5; p += off * back * (1.5 + failed * 5.0);
	float after = clock - done - DIVE;
	// What hits the water throws up a crown of sparks.
	if (after > 0.0 && id % 3 == 0) {
		float a = hh(id, 3) * TAU, sp = 1.0 + 4.0 * hh(id, 4);
		p = fall + vec3(cos(a) * sp * after * 1.3, max(sp * (1.6 + failed) * after - 5.5 * after * after, 0.0), sin(a) * sp * after * 1.3); back = 0.35;
	}
	vec4 v = VIEW_MATRIX * vec4(p, 1.0); POSITION = PROJECTION_MATRIX * v;
	float px = (id < 3 ? 0.65 : 0.15 * (1.0 - back * 0.6)) * (after > 0.0 ? 0.35 : 1.0) * PROJECTION_MATRIX[1][1] * 0.5 * VIEWPORT_SIZE.y / max(-v.z, 1.0);
	POINT_SIZE = clamp(abs(px), 1.2, 60.0);
	float hidden = past_hole(p, CAMERA_POSITION_WORLD);
	float fade = after > 0.0 ? (id % 3 == 0 ? 1.0 - smoothstep(0.1, 1.1, after) : 0.0) : step(born, t);
	col = mix(vec3(1.0, 0.95, 0.85) * 1.6, tint, smoothstep(0.0, 0.25, back)) * pow(1.0 - back, 1.6) * hidden * fade * (id < 3 ? 1.2 : 0.65);
}
void fragment(){ vec2 q = POINT_COORD - 0.5; float d = dot(q, q); ALBEDO = col * (smoothstep(0.25, 0.0, d) * 0.5 + exp(-d * 40.0)); }
