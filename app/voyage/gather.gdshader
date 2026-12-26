shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
#include "noise.gdshaderinc"
// A turning swirl of star dust that falls into the shape of a headline. VERTEX is where each grain lands.
global uniform float clock; uniform float born; uniform float write; uniform float dur = 1.6;
uniform vec2 span; uniform vec3 tint; uniform float wide = 30.0;
varying vec3 col;
void vertex(){
	int id = VERTEX_ID; float r1 = hh(id, 0), r2 = hh(id, 1), r3 = hh(id, 2), x = (VERTEX.x - span.x) / max(span.y - span.x, 0.01);
	float w = clamp((clock - write + 1.35 - x * dur - r3 * 0.35) / 1.5, 0.0, 1.0), e = w * w * (3.0 - 2.0 * w), air = sin(e * PI);
	float r = wide * (0.05 + 0.95 * pow(r2, 0.8)), a = floor(r1 * 2.0) * PI + r / wide * 5.0 + (r3 - 0.5) * 1.1 + (clock - born) * 5.0 / (1.5 + r * 0.16);
	vec3 swirl = vec3(cos(a) * r, sin(a) * r * 0.36 + cos(a) * r * 0.18, sin(a) * r * 0.8) + (vec3(hh(id, 5), hh(id, 6), hh(id, 7)) - 0.5) * wide * 0.09;
	vec3 p = mix(swirl, VERTEX, e); float turn = r1 * TAU + e * 6.0; p += vec3(cos(turn), sin(turn), sin(turn * 0.7) * 1.5) * air * wide * 0.10 * r2;
	float past = clock - write - x * dur - 0.5 - r3 * 0.3;
	float alpha = smoothstep(0.0, 1.0, clock - born - r2) * (1.0 - smoothstep(0.0, 0.8, past));
	vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0); float px = 0.13 * (0.5 + r3) * PROJECTION_MATRIX[1][1] * 0.5 * VIEWPORT_SIZE.y / max(-v.z, 1.0);
	POINT_SIZE = clamp(px, 1.3, 14.0); POSITION = alpha > 0.0 && v.z < -0.5 ? PROJECTION_MATRIX * v : vec4(0.0, 0.0, -9.0, 1.0);
	col = mix(mix(tint, vec3(0.55, 0.68, 1.0), step(0.45, hh(id, 9))), vec3(1.0, 0.85, 0.6), e * 0.8) * alpha * mix(0.55, 0.9, e);
}
void fragment(){ vec2 q = POINT_COORD - 0.5; ALBEDO = col * smoothstep(0.25, 0.03, dot(q, q)); }
