shader_type spatial;
render_mode shadows_disabled;
// Solid letters: a light face on dark sides, bright enough to read in any shade.
uniform vec3 face : source_color = vec3(1.0, 0.96, 0.86);
uniform vec3 side : source_color = vec3(0.10, 0.12, 0.30);
uniform float beam = -1000.0; // Where the light of a new message is, from the start of this word.
varying float front;
varying float x;
void vertex(){ front = NORMAL.z; x = VERTEX.x; }
void fragment(){
	vec3 c = mix(side, face, step(0.8, front));
	float light = exp(-pow((x - beam) / 3.2, 2.0));
	c = mix(c, vec3(1.0, 0.50, 0.08) * mix(0.5, 1.25, step(0.8, front)), light * 0.9);
	ALBEDO = c * 0.35; EMISSION = c * (0.75 + light * 0.5); ROUGHNESS = 0.8;
}
