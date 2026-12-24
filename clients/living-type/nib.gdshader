shader_type canvas_item;
render_mode blend_add, unshaded;
#include "common.gdshaderinc"
varying vec2 wp;
void vertex(){ wp = VERTEX; }
void fragment(){
	vec2 d = wp - nib; float r = length(d);
	float core = exp(-r * r / 26.0) * 2.2 + exp(-r / 46.0) * 0.20 + exp(-r / 230.0) * 0.055;
	COLOR = vec4(vec3(1.0, 0.74, 0.42) * core * nib_on, 1.0);
}
