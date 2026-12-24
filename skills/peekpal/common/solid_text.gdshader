shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Solid letters that always face the viewer. Their depth leans to one side, so it shows even in a small line.
uniform vec3 face = vec3(1.0);
uniform vec3 side = vec3(0.05, 0.07, 0.14);
uniform float depth = 0.1;
uniform float alpha = 1.0;
varying float front;
varying float back;
void vertex(){
	front = step(0.7, abs(NORMAL.z)); back = 0.5 - VERTEX.z / depth;
	vec3 v = VERTEX; v.xy += vec2(0.55 + 0.25 * sin(TIME * 0.45), -0.6) * back * depth;
	v *= length(MODEL_MATRIX[0].xyz);
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0) + vec4(v, 0.0);
	vec4 p = PROJECTION_MATRIX * at;
	p.z = mix(p.z, p.w, 0.9); // In front of the scene, while the letters still cover their own backs.
	POSITION = p;
}
void fragment(){
	// It fades by losing grains, as see-through solid letters would show their insides.
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= alpha) discard;
	ALBEDO = mix(side * (1.6 - back), face, front * step(back, 0.5));
}
