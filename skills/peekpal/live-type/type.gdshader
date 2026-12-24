shader_type canvas_item;
#include "common.gdshaderinc"
uniform float t_write = 1.0e6;
uniform float dur = 1.5;
uniform float line_h = 40.0;
uniform float tight = 0.0; // How far a line reaches into the next one.
uniform float width = 900.0;
uniform float lines = 1.0;
uniform bool leaving = false;
uniform vec2 at;
uniform float awake = 1.0;
uniform float sweep = 0.0; // Warm light crossing a live title. The letters stay put.
uniform float dim = 0.0; // An old title steps back.
varying vec2 lp;
void vertex(){ lp = VERTEX; }
void fragment(){
	float ord = (floor(clamp((lp.y - tight) / line_h, 0.0, lines - 1.0)) + clamp(lp.x / width, 0.0, 1.0)) / lines;
	float t = clock - t_write - ord * dur;
	float a = leaving ? 1.0 - smoothstep(0.0, 0.28, t) : smoothstep(1.45, 1.95, t);
	// The light that is writing also falls on settled words nearby. They never move.
	vec2 d = at + lp - nib; float l = nib_on * exp(-dot(d, d) / 30000.0);
	// A bright centre with a wide amber edge. The rest of the title dims a little, so the light stands out.
	float beam = fract(clock * 0.28) * (width + 1100.0) - 550.0;
	float off = lp.x + lp.y * 0.25 - beam;
	float edge = exp(-off * off / 78000.0), core = exp(-off * off / 6500.0);
	vec3 lit = mix(COLOR.rgb * 0.62, vec3(1.0, 0.42, 0.08) * 1.5, edge);
	lit = mix(lit, vec3(1.0, 0.90, 0.62) * 2.2, core);
	COLOR.rgb = mix(COLOR.rgb, lit, sweep * (1.0 - dim)) * mix(1.0, 0.30, dim);
	COLOR.rgb *= (1.0 + l * 0.55) * mix(0.4, 1.0, awake); COLOR.a *= a;
}
