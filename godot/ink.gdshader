shader_type canvas_item;
render_mode blend_add, unshaded;
#include "common.gdshaderinc"
// Every particle leaves a letter of the old sentence and lands on a letter of the new one.
uniform sampler2D old_tex : filter_nearest;
uniform sampler2D new_tex : filter_nearest;
uniform float t_write = 1.0e6;
uniform float dur = 1.5;
uniform vec3 ink = vec3(1.0);
uniform vec3 tint = vec3(1.0);
uniform float lift = 150.0;
varying vec4 col;
void vertex(){
	int id = VERTEX_ID; ivec2 tc = ivec2(id % 256, id / 256);
	vec4 o = texelFetch(old_tex, tc, 0), n = texelFetch(new_tex, tc, 0);
	float r1 = hh(id,0), r2 = hh(id,1), r3 = hh(id,2);
	float b = n.a > 0.0 ? n.b : o.b;
	float w = clamp((clock - t_write - b * dur - r3 * 0.30) / 1.55, 0.0, 1.0);
	// With no old sentence, light gathers from across the screen.
	vec2 from = o.a > 0.0 ? o.xy : n.xy + vec2((r1 - 0.62) * 1500.0, (r2 - 0.5) * 900.0);
	vec2 to = n.a > 0.0 ? n.xy : o.xy + vec2(400.0 * r1, -500.0 * r2);
	float e = w * w * w * (w * (w * 6.0 - 15.0) + 10.0);
	vec2 p = mix(from, to, e);
	float air = sin(e * PI);
	p += vec2(0.55, -0.42) * air * lift * (0.25 + r2 * r2);
	p += flow(p + vec2(r1 * 50.0), clock * 0.9) * air * lift * 0.55;
	float started = step(0.0001, w);
	float landed = clock - (t_write + b * dur + r3 * 0.30 + 1.55);
	float alpha = started * (o.a > 0.0 ? 1.0 : smoothstep(0.0, 0.35, w));
	alpha *= n.a > 0.0 ? 1.0 - smoothstep(0.1, 0.8, landed) : 1.0 - w;
	vec3 k = mix(ink, tint * 1.5, smoothstep(0.0, 0.35, air));
	k = mix(k, vec3(1.0, 0.80, 0.5) * 2.0, exp(-pow((w - 0.93) * 11.0, 2.0)) * 0.6);
	VERTEX = p; POINT_SIZE = mix(1.5, 2.4, air * r1);
	col = vec4(k * alpha * mix(0.55, 0.42, air), 1.0);
}
void fragment(){ COLOR = col; }
