shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// An event. It never shrinks below a few pixels, so it is seen as a point long before it arrives.
global uniform float clock;
instance uniform vec3 tint = vec3(1.0);
instance uniform float born = 0.0;
instance uniform float met = 1.0e6; // When the ship passed it.
instance uniform float size = 1.0;
varying vec2 q; varying float lit;
void vertex(){
	q = VERTEX.xy * 2.0; vec3 p = MODEL_MATRIX[3].xyz; float far = distance(p, CAMERA_POSITION_WORLD);
	float grow = smoothstep(0.0, 0.5, clock - born), pop = exp(-max(clock - born, 0.0) * 2.2), hail = clock > met ? exp(-(clock - met) * 1.6) : 0.0;
	float r = max(size * 2.7, far * 0.020 * mix(1.0, 0.45, smoothstep(300.0, 1200.0, far))) * grow * (1.0 + pop * 1.4 + hail * 0.9);
	vec4 v = VIEW_MATRIX * vec4(p, 1.0); v.xy += q * r; lit = (0.85 + 0.15 * sin(clock * 5.0 + p.x)) * (1.0 + pop + hail * 1.4) * smoothstep(0.8, 5.0, far);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment(){
	float l = length(q); vec2 a = abs(q);
	float core = exp(-l * l * 420.0) * 5.0, halo = exp(-l * 9.0) * 1.3 + exp(-l * 3.6) * 0.16;
	float ray = exp(-a.y * 95.0) * exp(-a.x * 4.6) + exp(-a.x * 95.0) * exp(-a.y * 3.6);
	vec2 d = abs(vec2(q.x + q.y, q.x - q.y)) * 0.7071; ray += 0.35 * (exp(-d.y * 95.0) * exp(-d.x * 11.0) + exp(-d.x * 95.0) * exp(-d.y * 11.0));
	ALBEDO = (mix(tint, vec3(1.0), 0.6) * core + tint * (halo + ray * 1.5)) * lit * smoothstep(1.0, 0.7, l);
}
