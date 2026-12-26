shader_type spatial;
// Lighter water along the coasts, and slow bands of light on it.
uniform sampler2D land : filter_linear, repeat_enable;
varying vec3 dir;
void vertex(){ dir = normalize(VERTEX); }
// Sun glints: a few small points that flash and go out, each in its own place and time.
float glints(vec3 q, float pixel){
	vec3 cell = floor(q);
	vec3 r = fract(sin(vec3(dot(cell, vec3(127.1, 311.7, 74.7)), dot(cell, vec3(269.5, 183.3, 246.1)), dot(cell, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
	float size = 0.14 + pixel; // Never smaller than a pixel, or far ones would flicker.
	float dot_ = smoothstep(size, 0.0, distance(q, cell + 0.25 + 0.5 * r)) * (0.14 / size);
	return dot_ * pow(max(sin(TIME * (0.6 + r.x) + r.y * TAU), 0.0), 6.0) * smoothstep(0.2, 0.08, pixel); // None from far away, where they would look like dust.
}
void fragment(){
	vec3 d = normalize(dir);
	float near = textureLod(land, vec2(atan(d.x, d.z) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI), 0.0).r;
	float swell = sin(d.x * 190.0 + sin(d.z * 70.0) * 2.0 + TIME * 0.5) * sin(d.y * 230.0 + sin(d.x * 60.0) * 2.0 - TIME * 0.4);
	ALBEDO = mix(vec3(0.03, 0.17, 0.46), vec3(0.09, 0.50, 0.68), smoothstep(0.02, 0.5, near)) + smoothstep(0.72, 1.0, swell) * vec3(0.05, 0.09, 0.10);
	ROUGHNESS = 0.45; SPECULAR = 0.35;
	vec3 q = d * 70.0;
	EMISSION = vec3(1.0, 0.95, 0.82) * glints(q, length(fwidth(q))) * 2.5;
}
