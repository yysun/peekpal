shader_type spatial;
render_mode shadows_disabled;
// Solid letters: a light face on dark sides, bright enough to read in any shade.
uniform vec3 face : source_color = vec3(1.0, 0.96, 0.86);
uniform vec3 side : source_color = vec3(0.10, 0.12, 0.30);
varying float front;
void vertex(){ front = NORMAL.z; }
void fragment(){
	vec3 c = mix(side, face, step(0.8, front));
	ALBEDO = c * 0.35; EMISSION = c * 0.75; ROUGHNESS = 0.8;
}
