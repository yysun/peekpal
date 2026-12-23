shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled;
#include "common.gdshaderinc"
// Every particle leaves a letter of the old sentence and lands on a letter of the new one. New words come out of the hole, forgotten ones fall into it.
// The times are Living Type's.
uniform sampler2D old_tex : filter_nearest, repeat_disable; // World position, then reading order. Below zero is nowhere.
uniform sampler2D new_tex : filter_nearest, repeat_disable;
uniform float t_write = 1.0e6;
uniform float dur = 1.5;
uniform vec3 ink = vec3(1.0);
uniform vec3 tint = vec3(1.0);
uniform float lift = 1.5;
uniform float grain = 0.016;
varying vec3 col;
void vertex(){
	int id = VERTEX_ID; ivec2 tc = ivec2(id % 256, id / 256);
	vec4 o = texelFetch(old_tex, tc, 0), n = texelFetch(new_tex, tc, 0);
	float r1 = hh(id, 0), r2 = hh(id, 1), r3 = hh(id, 2);
	float b = n.a >= 0.0 ? n.a : max(o.a, 0.0);
	float t = clock - t_write - b * dur - r3 * 0.30;
	float w = clamp(t / 1.55, 0.0, 1.0);
	float a0 = r1 * TAU + clock * 0.8;
	vec3 rim = hole + vec3(cos(a0), sin(a0) * 0.30 - cos(a0) * 0.2, sin(a0)) * mix(5.5, 14.0, r2);
	vec3 from = o.a >= 0.0 ? o.xyz : rim, to = n.a >= 0.0 ? n.xyz : hole;
	float e = w * w * w * (w * (w * 6.0 - 15.0) + 10.0), air = sin(e * PI);
	vec3 p = mix(from, to, e);
	float turn = r1 * TAU + e * 7.0 + b * 5.0, wide = lift * (0.15 + 1.1 * r2 * r2);
	p += vec3(cos(turn) * wide + lift * 0.35, sin(turn) * wide * 0.7 + lift * 0.3, sin(turn * 0.7) * wide * 1.6) * air;
	p += flow(p / lift + r1 * 5.0, clock * 0.9) * air * lift * 0.30;
	// A few come right past the viewer.
	float close = step(0.985, hh(id, 5));
	p = mix(p, (INV_VIEW_MATRIX * vec4((r1 - 0.5) * 9.0, (r2 - 0.35) * 5.0, -3.5, 1.0)).xyz, close * air * air * 0.95);
	float landed = t - 1.55;
	float alpha = step(0.0001, w) * (o.a >= 0.0 ? 1.0 : smoothstep(0.0, 0.35, w));
	alpha *= n.a >= 0.0 ? 1.0 - smoothstep(0.1, 0.8, landed) : 1.0 - w;
	if (o.a < 0.0 && n.a < 0.0) alpha = 0.0;
	vec3 k = mix(ink, tint * 1.6, smoothstep(0.0, 0.35, air));
	k = mix(k, vec3(1.0, 0.80, 0.5) * 2.4, exp(-pow((w - 0.93) * 11.0, 2.0)) * 0.7);
	alpha *= past_hole(p, CAMERA_POSITION_WORLD);
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	float px = grain * mix(1.0, 1.7, air * r1) * PROJECTION_MATRIX[1][1] * 0.5 * VIEWPORT_SIZE.y / max(-v.z, 0.5);
	POINT_SIZE = clamp(abs(px), 1.2, 22.0);
	POSITION = alpha > 0.0 ? PROJECTION_MATRIX * v : vec4(0.0, 0.0, -9.0, 1.0);
	col = k * alpha * mix(0.42, 0.50, air) * (close > 0.5 ? 0.6 : 1.0);
}
void fragment(){ vec2 q = POINT_COORD - 0.5; ALBEDO = col * smoothstep(0.25, 0.08, dot(q, q)); }
