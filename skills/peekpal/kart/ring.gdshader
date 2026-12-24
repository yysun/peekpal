shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Voyage's ring of light running outwards. It covers instead of adding light, which a day sky would swallow, and always faces the camera.
uniform vec3 tint = vec3(1.0);
uniform float age = 0.0; // Seconds.
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment(){
	float w = length(UV * 2.0 - 1.0) - (1.0 - exp(-age * 1.5)) * 0.94;
	float line = exp(-w * w * 1100.0), trail = exp(-abs(w) * 9.0) * step(w, 0.0) * 0.55;
	float ground = 1.0 - smoothstep(0.40, 0.55, UV.y); // The ends fade out before they reach the road.
	ALBEDO = mix(tint, vec3(1.0), line * line * 0.35); ALPHA = min(line + trail, 1.0) * exp(-age * 0.9) * ground;
}
