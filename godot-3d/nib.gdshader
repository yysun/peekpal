shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled;
#include "common.gdshaderinc"
// The point of light that is writing.
void vertex(){
	vec4 v = VIEW_MATRIX * vec4(nib, 1.0); v.xy += (UV - 0.5) * vec2(12.0, 6.0) * nib_reach; POSITION = PROJECTION_MATRIX * v;
}
void fragment(){
	vec2 d = (UV - 0.5) * vec2(1200.0, 600.0); float r = length(d);
	float core = exp(-r * r / 30.0) * 3.0 + exp(-r / 46.0) * 0.22 + exp(-r / 150.0) * 0.05 + exp(-abs(d.y) / 1.6) * exp(-abs(d.x) / 120.0) * 0.8;
	ALBEDO = vec3(1.0, 0.74, 0.42) * core * nib_on * smoothstep(300.0, 200.0, abs(d.y)) * smoothstep(600.0, 400.0, abs(d.x)) * (0.9 + 0.1 * sin(clock * 31.0));
}
