shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
#include "noise.gdshaderinc"
varying vec3 col;
void vertex(){
	vec4 v = VIEW_MATRIX * vec4(VERTEX, 1.0); float far = -v.z; float px = 0.10 * PROJECTION_MATRIX[1][1] * 0.5 * VIEWPORT_SIZE.y / max(far, 1.0);
	POINT_SIZE = clamp(px, 1.4, 5.0) * (0.6 + COLOR.a); POSITION = PROJECTION_MATRIX * v; col = COLOR.rgb * COLOR.a * 0.8 * smoothstep(3.0, 20.0, far);
}
void fragment(){ vec2 q = POINT_COORD - 0.5; ALBEDO = col * smoothstep(0.25, 0.02, dot(q, q)); }
