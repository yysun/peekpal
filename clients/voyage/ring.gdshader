shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
#include "noise.gdshaderinc"
// Flat rings in a quad: a wave running outwards (kind 0), or the bands around a planet (kind 1).
global uniform float clock; uniform float born; uniform float kind = 0.0; uniform float inner = 0.60; uniform vec3 tint = vec3(0.3, 1.0, 0.6);
varying vec2 q;
void vertex(){ q = UV * 2.0 - 1.0; }
void fragment(){
	float l = length(q), t = clock - born, g;
	if (kind < 0.5) { float r = 1.0 - exp(-t * 1.5); float w = l - r * 0.96; g = (exp(-w * w * 5000.0) * 1.4 + exp(-abs(w) * 26.0) * step(w, 0.0) * 0.25) * exp(-t * 1.3); }
	else g = smoothstep(inner, inner + 0.03, l) * smoothstep(1.0, 0.97, l) * (0.15 + 0.8 * vn3(vec3(l * 60.0, 0.0, 0.0))) * 0.55 * smoothstep(0.8, 2.6, t);
	ALBEDO = tint * g;
}
