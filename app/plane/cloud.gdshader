shader_type spatial;
render_mode depth_prepass_alpha;

uniform vec3 plane;
uniform float opacity = 1.0;
#include "res://plane/headline.gdshaderinc"
uniform int wake_count = 0;
uniform vec4 starts[16]; // World position and opening fraction.
uniform vec4 ends[16];   // Last contact and speed-dependent strength.
varying vec3 world;
varying float height;

void vertex() {
	height = INSTANCE_CUSTOM.x + VERTEX.y * INSTANCE_CUSTOM.y;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Keep the chase camera clear even when another plane is in the bank.
	vec3 path = plane - CAMERA_POSITION_WORLD;
	vec3 here = world - CAMERA_POSITION_WORLD;
	float along = clamp(dot(here, path) / max(dot(path, path), 0.001), 0.0, 1.0);
	float clearance = smoothstep(1.8, 5.0, length(here - path * along));
	// Each plane cuts its own soft channel. A bright lip rolls back in on exit.
	float opening = 0.0;
	float rim = 0.0;
	for (int i = 0; i < wake_count; i++) {
		vec3 track = ends[i].xyz - starts[i].xyz;
		vec3 delta = world - starts[i].xyz;
		float t = clamp(dot(delta, track) / max(dot(track, track), 0.001), 0.0, 1.0);
		float radius = starts[i].w * (1.25 + 0.65 * ends[i].w);
		float edge = length(delta - t * track) - radius;
		opening = max(opening, starts[i].w * (1.0 - smoothstep(-0.6, 0.9, edge)));
		rim = max(rim, starts[i].w * (1.0 - smoothstep(0.0, 1.1, abs(edge - 0.55))));
	}
	ALBEDO = vec3(1.0);
	EMISSION = vec3(0.31, 0.36, 0.45) + rim * vec3(0.32, 0.42, 0.50);
	ROUGHNESS = 0.9;
	float words = IN_SHADOW_PASS ? 0.0 : headline_cover(SCREEN_UV);
	ALPHA = opacity * clearance * (1.0 - opening) * (1.0 - words);
}

void light() {
	// Blend the soft bank gradient with direct sunlight so overlapping puffs stay distinct.
	float facing = dot(NORMAL, LIGHT);
	float bank = smoothstep(-0.65, 1.23, height);
	float puff = smoothstep(-0.55, 1.0, facing);
	float soft = 0.69 * mix(bank, puff, 0.25) * mix(0.90, 1.0, ATTENUATION);
	float direct = max(facing, 0.0) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(soft, direct, 0.5) / PI;
}
