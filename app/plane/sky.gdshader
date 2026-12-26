shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// A ball around the camera. "Up" is away from the Earth, so the sky turns with the flight. From far away it is dark, with stars.
uniform vec3 low : source_color = vec3(0.45, 0.74, 0.96);
uniform vec3 high : source_color = vec3(0.07, 0.30, 0.72);
uniform vec3 up = vec3(0.0, 1.0, 0.0);
uniform float space = 0.0;
varying vec3 dir;
void vertex(){ dir = VERTEX; }
float dice(vec3 p){ return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void fragment(){
	vec3 d = normalize(dir);
	vec3 day = mix(low, high, smoothstep(-0.40, 0.55, dot(d, up)));
	vec3 cell = floor(d * 90.0), at = fract(d * 90.0) - 0.5;
	float star = step(0.985, dice(cell)) * smoothstep(0.30, 0.05, length(at)) * (0.4 + 0.6 * dice(cell + 7.0));
	ALBEDO = mix(day, vec3(0.002, 0.004, 0.016) + star, space);
}
