shader_type spatial;
render_mode shadows_disabled;
// Solid letters: a light face on dark sides, bright enough to read in any shade.
uniform vec3 face : source_color = vec3(1.0, 0.96, 0.86);
uniform vec3 side : source_color = vec3(0.10, 0.12, 0.30);
uniform float beam = -1000.0; // Where the light of a new message is, from the start of this word.
const float SLANT = 0.5; // The light leans like a stroke. pops.gd uses the same number between lines.
varying float front;
varying float along;
void vertex(){ front = NORMAL.z; along = VERTEX.x - VERTEX.y * SLANT; }
void fragment(){
	float lit = step(0.8, front);
	vec3 c = mix(side, face, lit);
	float off = along - beam;
	float core = exp(-pow(off / 0.7, 2.0));
	float edge = exp(-pow(off / 3.0, 2.0));
	// Amber around a narrow white glint, which would not show on the light face alone. The dark sides catch it too.
	c = mix(c, vec3(1.15, 0.58, 0.04) * mix(0.7, 1.0, lit), edge * 0.95);
	c = mix(c, vec3(1.0, 0.97, 0.88) * mix(0.9, 1.3, lit), core);
	ALBEDO = c * 0.35; EMISSION = c * (0.75 + core * 0.6); ROUGHNESS = 0.8;
}
