shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
#include "noise.gdshaderinc"
// Mint dust circling the ship: work not committed yet. The more lines, the more dust.
global uniform float clock; global uniform float loose;
varying vec3 col;
void vertex(){
	int id = VERTEX_ID; float r = 1.9 + 2.3 * hh(id, 1), a = hh(id, 0) * TAU + clock * (1.8 / r) * (0.7 + 0.5 * hh(id, 4)), tilt = (hh(id, 2) - 0.5) * 1.1;
	vec3 p = vec3(cos(a) * r, sin(a) * r * sin(tilt) + (hh(id, 3) - 0.5) * 0.35, sin(a) * r * cos(tilt) + 0.2);
	vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0); POINT_SIZE = clamp(26.0 / max(-v.z, 1.0) * (0.5 + hh(id, 5)), 1.3, 9.0);
	POSITION = hh(id, 6) < loose ? PROJECTION_MATRIX * v : vec4(0.0, 0.0, -9.0, 1.0); col = mix(vec3(0.10, 1.0, 0.62), vec3(0.6, 1.0, 0.8), hh(id, 7)) * (0.3 + 0.7 * hh(id, 8)) * (0.75 + 0.25 * sin(clock * 3.0 + a * 4.0));
}
void fragment(){ vec2 q = POINT_COORD - 0.5; ALBEDO = col * smoothstep(0.25, 0.02, dot(q, q)); }
