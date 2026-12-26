shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Solid letters. Their depth is cut at a slant, so it shows even in a small line seen from the front.
uniform vec3 face = vec3(1.0);
uniform vec3 side = vec3(0.05, 0.07, 0.14);
uniform float depth = 0.1;
uniform float alpha = 1.0;
varying float front;
varying float back;
void vertex(){
	front = step(0.7, abs(NORMAL.z)); back = 0.5 - VERTEX.z / depth;
	VERTEX.xy += vec2(0.45, -0.55) * back * depth;
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	p.z = mix(p.z, p.w, 0.9); // In front of the scene, while the letters still cover their own backs.
	POSITION = p;
}
void fragment(){
	// It fades by losing grains, as see-through solid letters would show their insides.
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= alpha) discard;
	ALBEDO = mix(side * (1.6 - back), face, front * step(back, 0.5));
}
