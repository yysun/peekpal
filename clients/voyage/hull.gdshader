shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
// Dark angular plates with worn edges, thin panel lines and a cold rim, so the ship reads against dark space.
global uniform float hit;
uniform vec3 app = vec3(1.0, 0.45, 0.16);
varying vec3 lp;
void vertex(){ lp = VERTEX; }
void fragment(){
	vec3 g = abs(fract(lp * vec3(1.9, 2.6, 1.25) + 0.13) - 0.5); float cut = 1.0 - smoothstep(0.012, 0.030, min(0.5 - g.x, 0.5 - g.z));
	float plate = h3(floor(lp * vec3(1.9, 2.6, 1.25) + 0.63)); vec3 c = mix(vec3(0.050, 0.056, 0.075), vec3(0.115, 0.125, 0.16), plate);
	c = mix(c, vec3(0.62, 0.20, 0.06), step(0.93, plate) * 0.9); ALBEDO = c * (1.0 - cut * 0.75) * (0.85 + 0.3 * vn3(lp * 14.0));
	METALLIC = 0.55; ROUGHNESS = 0.42; SPECULAR = 0.6; float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.4);
	EMISSION = vec3(0.16, 0.30, 0.85) * rim * 0.55 + app * cut * step(0.80, plate) * 0.9 + vec3(1.0, 0.08, 0.04) * hit * (0.2 + rim);
}
