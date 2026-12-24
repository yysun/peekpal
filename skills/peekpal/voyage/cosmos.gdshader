shader_type sky;
#include "noise.gdshaderinc"
// Three painted nebulas wrapped around the sky, blended where they meet, with drawn stars in front.
uniform sampler2D n1 : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D n2 : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D n3 : source_color, filter_linear_mipmap, repeat_disable;
uniform float gain = 0.55;
vec3 paint(sampler2D t, vec2 p, float s){ return textureLod(t, vec2(p.x * s, -p.y) * vec2(0.36, 0.40) + 0.5, 0.0).rgb; }
vec3 stars(vec3 d, float n, float keep, float size){
	vec3 p = d * n, i = floor(p); vec3 c = vec3(0.0); float r = h3(i + 5.0);
	if (r > keep) {
		vec3 at = i + 0.25 + 0.5 * vec3(h3(i + 11.0), h3(i + 23.0), h3(i + 37.0)); float l = length(cross(normalize(at), d)) * n;
		float m = h3(i + 51.0); c = mix(vec3(0.62, 0.76, 1.0), vec3(1.0, 0.82, 0.62), step(0.72, m)) * exp(-l * l / (size * size)) * (0.25 + 1.8 * m * m * m);
	}
	return c;
}
void sky(){
	vec3 d = EYEDIR; vec3 warp = (vec3(fbm(d * 3.0, 2), fbm(d * 3.0 + 9.0, 2), fbm(d * 3.0 + 27.0, 2)) - 0.38) * 0.16;
	vec3 e = normalize(d + warp), a = abs(e), w = pow(a, vec3(7.0)); w /= w.x + w.y + w.z;
	vec3 c = paint(n1, e.xy / a.z, sign(e.z)) * w.z + paint(n2, e.zy / a.x, sign(e.x)) * w.x + paint(n3, e.xz / a.y, sign(e.y)) * w.y;
	c *= 0.80 + 0.4 * fbm(d * 11.0 + warp * 20.0, 4); c *= smoothstep(-0.02, 0.22, dot(c, vec3(0.4))); // Quiet parts fall to black.
	float veil = 1.0 - 0.6 * smoothstep(0.05, 0.4, dot(c, vec3(0.4)));
	COLOR = c * gain + vec3(0.002, 0.003, 0.009) + (stars(d, 210.0, 0.90, 0.16) * 0.45 + stars(d, 95.0, 0.93, 0.10) * 0.8 + stars(d, 38.0, 0.955, 0.055) * 1.7) * veil;
}
