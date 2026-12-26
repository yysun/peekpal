shader_type spatial;
// Lighter water along the coasts, and slow bands of light on it.
uniform sampler2D land : filter_linear, repeat_enable;
varying vec3 dir;
void vertex(){ dir = normalize(VERTEX); }
void fragment(){
	vec3 d = normalize(dir);
	float near = textureLod(land, vec2(atan(d.x, d.z) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI), 0.0).r;
	float swell = sin(d.x * 190.0 + sin(d.z * 70.0) * 2.0 + TIME * 0.5) * sin(d.y * 230.0 + sin(d.x * 60.0) * 2.0 - TIME * 0.4);
	ALBEDO = mix(vec3(0.03, 0.17, 0.46), vec3(0.09, 0.50, 0.68), smoothstep(0.02, 0.5, near)) + smoothstep(0.72, 1.0, swell) * vec3(0.05, 0.09, 0.10);
	ROUGHNESS = 0.45; SPECULAR = 0.35;
}
