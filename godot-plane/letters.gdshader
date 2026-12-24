shader_type spatial;
render_mode shadows_disabled;
// Solid letters: a light face on dark sides, bright enough to read in any shade.
// While `shown`, they are moved in front of all scenery. Their own faces keep their order, which turning off the depth test would not do.
uniform vec3 face : source_color = vec3(1.0, 0.96, 0.86);
uniform vec3 side : source_color = vec3(0.10, 0.12, 0.30);
instance uniform float shown = 0.0;
varying float front;
void vertex(){
	front = NORMAL.z;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = mix(POSITION.z, POSITION.w * 0.8 + POSITION.z * 0.1, shown); // Depth is reversed: 1 is nearest.
}
void fragment(){
	vec3 c = mix(side, face, step(0.8, front));
	ALBEDO = c * 0.35; EMISSION = c * 0.75; ROUGHNESS = 0.8;
}
