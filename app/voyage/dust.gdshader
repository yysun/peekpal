shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
#include "noise.gdshaderinc"
// Dust that stays where it is while the ship flies through it. Each grain is stretched along the way it seems to move.
uniform float box = 120.0;
uniform float grain = 0.03;
uniform float gain = 1.0;
uniform vec3 flight; // How far the ship moves in one second.
uniform vec3 drift; // Extra backward flow, so the speed can be felt.
global uniform float busy;
global uniform float think;
uniform float near = 1.0; // Fades out over the map of the whole journey.
varying vec3 col;
varying vec2 q;
void vertex(){
	int id = VERTEX_ID / 4, c = VERTEX_ID % 4; vec3 eye = CAMERA_POSITION_WORLD;
	vec3 mid = eye - INV_VIEW_MATRIX[2].xyz * box * 0.36;
	vec3 p = vec3(hh(id, 0), hh(id, 1), hh(id, 2)) * box - drift * (0.6 + 0.8 * hh(id, 7));
	p = mod(p - mid + box * 0.5, box) + mid - box * 0.5;
	float edge = 1.0 - smoothstep(0.36, 0.5, length((p - mid) / box));
	vec3 vel = flight * 0.030; float far = distance(p, eye);
	vec3 a = p + vel * 0.5, b = p - vel * 0.5;
	vec4 va = VIEW_MATRIX * vec4(a, 1.0), vb = VIEW_MATRIX * vec4(b, 1.0);
	float px = far * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y); // One pixel, in units.
	float w = max(grain * (0.4 + 1.2 * hh(id, 4) * hh(id, 4)), px * 0.75), thin = clamp(grain / (px * 0.75), 0.15, 1.0);
	vec2 way = va.xy / -va.z - vb.xy / -vb.z; way = length(way) > 1e-5 ? normalize(way) : vec2(1.0, 0.0);
	vec2 across = vec2(-way.y, way.x); float s = c == 0 || c == 3 ? -1.0 : 1.0, e = c < 2 ? 1.0 : -1.0;
	vec4 v = e > 0.0 ? va : vb; v.xy += (across * s + way * e) * w;
	q = vec2(s, e);
	float h = hh(id, 5);
	vec3 k = h < 0.52 ? vec3(0.42, 0.58, 1.0) : h < 0.74 ? vec3(0.72, 0.50, 1.0) : h < 0.90 ? vec3(1.0, 0.72, 0.42) : vec3(0.35, 1.0, 0.78);
	k = mix(k, vec3(0.70, 0.35, 1.0), think * 0.8);
	col = k * near * gain * thin * edge * (0.25 + 1.3 * hh(id, 6) * hh(id, 6)) * (1.0 + busy * 0.6 + think * 0.8) * smoothstep(0.8, 5.0, far);
	POSITION = -va.z < 0.3 || -vb.z < 0.3 ? vec4(0.0, 0.0, -9.0, 1.0) : PROJECTION_MATRIX * v;
}
void fragment(){ ALBEDO = col * smoothstep(1.0, 0.0, abs(q.x)) * smoothstep(1.0, 0.35, abs(q.y)); }
