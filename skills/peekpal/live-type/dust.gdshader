shader_type canvas_item;
render_mode blend_add, unshaded;
#include "common.gdshaderinc"
uniform float busy = 0.0;
varying vec4 col;
void vertex(){
	int id = VERTEX_ID; float z = hh(id,2);
	vec2 p = vec2(hh(id,0) * 2000.0, hh(id,1) * 1160.0) + vec2(clock * (4.0 + 12.0 * z), 0.0);
	p.x = mod(p.x, 2000.0) - 40.0; p.y -= 40.0;
	p += flow(p, clock * 0.25) * 26.0 * (1.0 + busy * 1.4);
	vec2 d = p - nib; float l = nib_on * exp(-dot(d, d) / 52000.0);
	p += normalize(d + 0.01) * l * 34.0;
	VERTEX = p; POINT_SIZE = 1.0 + 1.6 * z;
	col = vec4(mix(vec3(0.20, 0.27, 0.42) * 0.30, vec3(1.0, 0.82, 0.55), l) * (0.25 + 0.75 * z) * (1.0 + busy * (0.6 + 0.9 * sin(clock * 1.7 + z * 40.0))), 1.0);
}
void fragment(){ COLOR = col; }
