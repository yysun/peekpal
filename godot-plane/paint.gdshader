shader_type spatial;
// Two colours on one part of a plane or a balloon. `split` 0: the ends of a wing. 1: the belly. 2: stripes around a balloon.
uniform vec3 main : source_color = vec3(1.0);
uniform vec3 other : source_color = vec3(1.0);
uniform int split = 0;
uniform float at = 0.8;
varying vec3 p;
void vertex(){ p = VERTEX; }
void fragment(){
	float second = split == 0 ? step(at, abs(p.x)) : split == 1 ? step(p.y, at) : step(0.0, sin(atan(p.x, p.z) * at));
	ALBEDO = mix(main, other, second); ROUGHNESS = 0.55; SPECULAR = 0.4; RIM = 0.25;
}
