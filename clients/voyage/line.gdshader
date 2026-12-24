shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Ribbons that keep a least width on screen. NORMAL is the way the line runs, UV.x its side, UV.y how far along.
global uniform float clock; instance uniform float from = -100.0; uniform float width = 0.1; uniform float least = 1.4; uniform float power = 1.0;
varying vec4 c; varying float side; varying float along;
void vertex(){
	vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0); vec3 way = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * NORMAL;
	vec3 out_by = normalize(cross(way, v.xyz) + 1e-6); float px = length(v.xyz) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	side = UV.x; along = UV.y; v.xyz += out_by * side * max(width, px * least); c = COLOR; POSITION = PROJECTION_MATRIX * v;
}
void fragment(){ float s = clamp(1.0 - abs(side), 0.0, 1.0); ALBEDO = c.rgb * c.a * (s * s * 0.7 + pow(s, 8.0) * 1.8) * power * smoothstep(along - 0.02, along + 0.02, (clock - from) * 0.55); }
