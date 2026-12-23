shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled;
#include "common.gdshaderinc"
uniform float busy = 0.0;
uniform float shock = 99.0;
uniform vec3 app = vec3(1.0, 0.62, 0.42);
varying vec3 col;
void vertex(){
	int id = VERTEX_ID; float z = hh(id, 2);
	vec3 p = vec3(hh(id, 0) * 130.0, hh(id, 1) * hh(id, 7) * 40.0 - 4.7, 45.0 - z * 130.0);
	p.x = mod(p.x + clock * (0.12 + 0.35 * hh(id, 3)), 130.0) - 65.0;
	p += flow(p * 0.4, clock * 0.25) * 0.28 * (1.0 + busy * 1.6);
	vec3 d = p - nib; float l = nib_on * exp(-dot(d, d) / (5.2 * nib_reach * nib_reach));
	p += normalize(d + 0.001) * l * 0.4 * nib_reach;
	vec3 h = p - hole; float front = (length(h) - shock * 24.0) / 5.0;
	p += normalize(h) * 2.2 * exp(-front * front) * exp(-shock * 0.5);
	p.y = max(p.y, -4.75);
	vec4 v = VIEW_MATRIX * vec4(p, 1.0); POSITION = PROJECTION_MATRIX * v;
	float px = (0.010 + 0.022 * hh(id, 4)) * PROJECTION_MATRIX[1][1] * 0.5 * VIEWPORT_SIZE.y / max(-v.z, 0.4);
	POINT_SIZE = clamp(abs(px), 1.3, 26.0);
	float near = smoothstep(2.6, 0.6, -v.z);
	float beat = 1.0 + busy * (0.6 + 0.9 * sin(clock * 1.7 + z * 40.0));
	col = mix(mix(vec3(0.20, 0.30, 0.50), app, busy * 0.45 * hh(id, 5)) * 0.26, vec3(1.0, 0.82, 0.55) * 1.6, l) * (0.35 + 0.65 * hh(id, 6)) * beat * (1.0 - near) * min(1.0, abs(px) / 1.3 + 0.25);
}
void fragment(){ vec2 q = POINT_COORD - 0.5; ALBEDO = col * smoothstep(0.25, 0.02, dot(q, q)); }
