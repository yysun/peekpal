shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
#include "noise.gdshaderinc"
// Soft nebula clouds close enough to fly through.
global uniform float think;
uniform float near = 1.0;
varying vec3 col; varying vec2 q; varying flat float seed;
void vertex(){
	int id = VERTEX_ID / 4, c = VERTEX_ID % 4; vec3 eye = CAMERA_POSITION_WORLD; float box = 620.0;
	vec3 mid = eye - INV_VIEW_MATRIX[2].xyz * 210.0;
	vec3 p = vec3(hh(id, 20), hh(id, 21), hh(id, 22)) * box; p = mod(p - mid + box * 0.5, box) + mid - box * 0.5;
	q = vec2(c == 0 || c == 3 ? -1.0 : 1.0, c < 2 ? 1.0 : -1.0); seed = hh(id, 23) * 90.0;
	float far = distance(p, eye); vec4 v = VIEW_MATRIX * vec4(p, 1.0); v.xy += q * mix(55.0, 120.0, hh(id, 24));
	col = mix(mix(vec3(0.10, 0.20, 0.60), vec3(0.40, 0.14, 0.75), hh(id, 25)), vec3(0.55, 0.20, 1.0), think) * smoothstep(40.0, 130.0, far) * smoothstep(330.0, 210.0, far) * (0.055 + think * 0.14) * near;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment(){
	float n = fbm(vec3(q * 1.7 + seed, seed), 5), m = fbm(vec3(q * 3.4 - seed, seed + n * 2.0), 5);
	ALBEDO = col * smoothstep(1.0, 0.1, length(q)) * smoothstep(0.36, 0.78, n) * (0.4 + 1.8 * m);
}
