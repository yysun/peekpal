shader_type canvas_item;
#include "common.gdshaderinc"
uniform float t_write = 1.0e6;
uniform float dur = 1.5;
uniform float line_h = 40.0;
uniform float width = 900.0;
uniform float lines = 1.0;
uniform bool leaving = false;
uniform vec2 at;
uniform float awake = 1.0;
uniform float sweep = 0.0; // Warm light crossing a live title. The letters stay put.
varying vec2 lp;
void vertex(){ lp = VERTEX; }
void fragment(){
	float ord = (floor(clamp(lp.y / line_h, 0.0, lines - 1.0)) + clamp(lp.x / width, 0.0, 1.0)) / lines;
	float t = clock - t_write - ord * dur;
	float a = leaving ? 1.0 - smoothstep(0.0, 0.28, t) : smoothstep(1.45, 1.95, t);
	// The light that is writing also falls on settled words nearby. They never move.
	vec2 d = at + lp - nib; float l = nib_on * exp(-dot(d, d) / 30000.0);
	float beam = fract(clock * 0.15) * (width + 900.0) - 450.0;
	float off = (lp.x + lp.y * 0.25 - beam) / 170.0;
	float warm = sweep * exp(-off * off);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.66, 0.30) * 1.35, warm * 0.85);
	COLOR.rgb *= (1.0 + l * 0.55) * mix(0.4, 1.0, awake); COLOR.a *= a;
}
