shader_type spatial;
// Only a small, sharp reflection of the sun, added over the paint.
render_mode blend_add, ambient_light_disabled, fog_disabled, shadows_disabled;
uniform float strength = 1.8;
uniform bool wing = false; // A wing is so flat that all of it or nothing would shine. Rounder normals let the light run along it as it banks.
varying vec3 bent;
void vertex(){
	vec3 n = vec3(VERTEX.x * 0.35, sign(VERTEX.y) * max(abs(VERTEX.y), 0.8), VERTEX.z * 1.3);
	bent = normalize(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)) * n);
}
void fragment(){ ALBEDO = vec3(0.0); SPECULAR = 0.0; if (wing) NORMAL = normalize((VIEW_MATRIX * vec4(normalize(bent), 0.0)).xyz); }
void light(){
	float facing = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * strength * (pow(facing, 700.0) + 0.10 * pow(facing, 60.0));
}
