shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
#include "noise.gdshaderinc"
global uniform float clock; global uniform float busy; uniform vec3 app = vec3(1.0, 0.5, 0.2);
uniform float flare = 1.0;
varying float z; varying vec3 lp;
void vertex(){ z = UV.y; lp = VERTEX; VERTEX.xz *= 1.0 + 0.10 * sin(clock * 37.0 + z * 9.0) * z; }
void fragment(){
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6), n = vn3(vec3(lp.x * 5.0, lp.y * 2.2 + clock * 16.0, lp.z * 5.0));
	ALBEDO = mix(vec3(1.0, 0.92, 0.80), app, smoothstep(0.0, 0.45, z)) * edge * pow(1.0 - z, 1.7) * (0.6 + 0.8 * n) * (1.3 + busy * 1.2) * flare;
}
