shader_type spatial;
render_mode unshaded, cull_disabled;
#include "noise.gdshaderinc"
// Solid letters: bright faces, dark sides lit by the story's own colour. They appear where the dust lands.
global uniform float clock;
uniform float write = -100.0; // When the dust starts to land.
uniform float dur = 1.6;
uniform vec2 span = vec2(-1.0, 1.0); // Left and right end of the text.
uniform vec3 face = vec3(1.0, 0.97, 0.90);
uniform vec3 tint = vec3(1.0, 0.6, 0.35);
uniform float depth = 1.0;
uniform float dim = 1.0;
uniform float sweep = 0.0;
varying vec3 lp; varying vec3 ln;
void vertex(){ lp = VERTEX; ln = NORMAL; }
void fragment(){
	float x = (lp.x - span.x) / max(span.y - span.x, 0.01), t = clock - write - x * dur - 0.15;
	if (t < 0.55 && h3(floor(lp * 9.0) + 3.0) > smoothstep(0.0, 0.55, t)) discard;
	float hot = exp(-max(t, 0.0) * 1.9); float front = step(0.7, abs(ln.z));
	float z = clamp(lp.z / depth + 0.5, 0.0, 1.0);
	float beam = fract(clock * 0.16) * 2.6 - 0.8 - x; float shine = exp(-beam * beam * 90.0) * sweep;
	vec3 a = face * (1.30 + 0.10 * clamp(lp.y * 0.05, -1.0, 1.0)) + vec3(1.0, 0.62, 0.25) * (hot * 1.6 + shine * 0.9);
	float up = 0.5 + 0.5 * ln.y;
	vec3 b = mix(vec3(0.010, 0.014, 0.034), tint * (0.10 + 0.34 * up * up), 0.25 + 0.75 * z * z) + tint * (hot * 0.9 + shine * 0.7);
	ALBEDO = mix(b, a, front) * dim;
}
