shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled;
#include "common.gdshaderinc"
// Letters with depth: the same text drawn in layers, back to front. The reveal and the light on a live title are Living Type's.
uniform sampler2D ink_tex : filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(100.0);
uniform float pad = 40.0;
uniform float layers = 1.0;
uniform float thick = 0.0; // Pixels from front to back.
uniform vec3 ink = vec3(1.0);
uniform vec3 side = vec3(0.5);
uniform float shade = 0.85; // Darkens what is behind, so the words stay readable over anything.
uniform float t_write = 1.0e6;
uniform float dur = 1.5;
uniform float line_h = 40.0;
uniform float tight = 0.0;
uniform float width = 900.0;
uniform float lines = 1.0;
uniform bool leaving = false;
uniform float awake = 1.0;
uniform float sweep = 0.0;
varying vec2 lp;
varying vec3 wp;
varying flat float k;
varying flat float first;
varying flat float face_on;
void vertex(){
	// 0 is the back, 1 the face. Seen from behind, the layers are drawn the other way round.
	float from = dot(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz, MODEL_MATRIX[2].xyz) >= 0.0 ? 1.0 : 0.0;
	k = layers > 1.0 ? float(INSTANCE_ID) / (layers - 1.0) : 1.0; first = INSTANCE_ID == 0 ? 1.0 : 0.0;
	if (from < 0.5 && layers > 1.0) k = 1.0 - k;
	face_on = k > 0.999 ? 1.0 : (from < 0.5 && k < 0.001 ? 0.5 : 0.0);
	lp = UV * (size + 2.0 * pad) - pad;
	VERTEX = vec3(lp.x, -lp.y, (k - 1.0) * thick);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment(){
	vec2 uv = lp / size;
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float a = texture(ink_tex, uv).a * inside;
	float ord = (floor(clamp((lp.y - tight) / line_h, 0.0, lines - 1.0)) + clamp(lp.x / width, 0.0, 1.0)) / lines;
	float t = clock - t_write - ord * dur;
	float on = leaving ? 1.0 - smoothstep(0.0, 0.28, t) : smoothstep(1.45, 1.95, t);
	vec3 d = wp - nib; float l = nib_on * exp(-dot(d, d) / (3.0 * nib_reach * nib_reach));
	float beam = fract(clock * 0.28) * (width + 1100.0) - 550.0, off = lp.x + lp.y * 0.25 - beam;
	float edge = exp(-off * off / 78000.0), core = exp(-off * off / 6500.0);
	vec3 face = ink * 1.25;
	vec3 lit = mix(face * 0.62, vec3(1.0, 0.42, 0.08) * 1.5, edge); lit = mix(lit, vec3(1.0, 0.90, 0.62) * 2.2, core);
	face = mix(face, lit, sweep);
	on *= past_hole(wp, CAMERA_POSITION_WORLD);
	vec3 c = face_on > 0.75 ? face : face_on > 0.25 ? mix(side, ink, 0.3) * 0.7 : side * mix(0.05, 0.75, k * k) * (1.0 + sweep * (edge * 2.0 + core * 3.0));
	c *= (1.0 + l * (face_on > 0.75 ? 0.55 : 2.6)) * mix(0.4, 1.0, awake);
	if (first > 0.5) {
		float blur = (textureLod(ink_tex, clamp(uv, 0.0, 1.0), 4.0).a + textureLod(ink_tex, clamp(uv, 0.0, 1.0), 5.0).a) * 0.5;
		vec2 out_by = max(max(-lp, lp - size), 0.0);
		float s = smoothstep(0.0, 0.30, blur) * shade * exp(-dot(out_by, out_by) / 300.0);
		float top = a;
		ALBEDO = c * top / max(top + s * (1.0 - top), 0.001); ALPHA = (top + s * (1.0 - top)) * on;
	} else { ALBEDO = c; ALPHA = a * on; }
}
