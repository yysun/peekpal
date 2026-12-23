shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "common.gdshaderinc"
// Everything far away, traced through the real scene for one camera. Near the hole each ray is bent step by step,
// so stars, the far side of the disc and its underside look right from anywhere.
uniform vec3 eye;
uniform mat3 look; // The camera's axes.
uniform vec2 lens = vec2(0.74, 0.415); // Half the view at distance 1.
uniform mat3 disc; // The disc's axes. The second one is its pole.
uniform float sea = -4.9;
uniform float busy = 0.0;
uniform float awake = 0.0;
uniform vec3 app = vec3(1.0, 0.62, 0.42);
uniform float think = 0.0;
uniform float fail = 0.0;
uniform float git = 0.0;
uniform float flare = 0.0; // A reply feeds the disc.
uniform float shock = 99.0; // Seconds since a turn began or ended.
uniform vec3 shock_tint = vec3(1.0);
const float EDGE = 16.0; // Rays bend inside this many hole radii.

float swirl(float r, float a, float t){
	float w = 5.0 / pow(r, 1.5), b = a + t * w;
	// Around the circle, not along an angle, so there is no seam.
	return fbm(vec2(r * 2.6 + cos(b) * 1.7, sin(b) * 1.7 + r * 0.6)) * 0.75 + vn(vec2(r * 9.0, cos(b) * 4.0 + sin(b) * 3.0)) * 0.42;
}
// Inner gas laps outer gas for ever, so two short lived copies cross-fade before either winds up.
float gas(float r, float a){
	float p = clock / 9.0, f1 = fract(p), f2 = fract(p + 0.5);
	return mix(swirl(r, a, f1 * 9.0), swirl(r, a + 2.4, f2 * 9.0), abs(f1 * 2.0 - 1.0));
}
float h3(vec3 p){ return h2(p.xy + p.z * vec2(17.13, 31.71)); }
float vn3(vec3 p){
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec3 heavens(vec3 d){
	float n = vn3(d * 3.0 + 3.0) * 0.55 + vn3(d * 6.3) * 0.3 + vn3(d * 13.0) * 0.15, m = vn3(d * 9.0 + n * 3.0);
	vec3 c = mix(vec3(0.0012, 0.0024, 0.0075), vec3(0.010, 0.008, 0.032), smoothstep(0.38, 0.72, n)) + vec3(0.024, 0.007, 0.011) * smoothstep(0.45, 0.8, m) * n;
	for (int k = 0; k < 2; k++) {
		float size = k == 0 ? 38.0 : 80.0; vec3 g = d * size, i = floor(g); float h = h3(i + float(k) * 31.0);
		if (h > 0.90) {
			vec3 o = g - i - 0.5 - (vec3(h3(i + 4.0), h3(i + 9.0), h3(i + 15.0)) - 0.5) * 0.5;
			c += mix(vec3(0.6, 0.75, 1.0), vec3(1.0, 0.8, 0.6), h3(i + 2.0)) * exp(-dot(o, o) * (k == 0 ? 160.0 : 70.0)) * (h - 0.90) * 18.0 * (0.7 + 0.3 * sin(clock * (1.0 + 3.0 * h) + h * 900.0));
		}
	}
	// Saved work in Git lights an aurora all around the horizon.
	if (git > 0.001 && d.y > 0.0) {
		vec2 a = normalize(d.xz);
		for (int k = 0; k < 3; k++) {
			float fk = float(k), base = 0.07 + 0.09 * fk + 0.16 * (fbm(a * 2.2 + vec2(fk * 5.0, clock * 0.05)) - 0.4);
			float h = d.y - base, rays = 0.30 + 1.0 * vn(a * 14.0 + vec2(clock * 0.25, fk * 9.0)) * vn(a * 60.0 - vec2(clock * 0.5, fk));
			c += mix(vec3(0.08, 1.0, 0.45), vec3(0.45, 0.25, 1.0), smoothstep(0.0, 0.30, h)) * smoothstep(-0.012, 0.02, h) * exp(-max(h, 0.0) * 8.0) * rays * git * 0.42;
		}
	}
	return c;
}
void fragment(){
	vec2 ndc = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) * lens;
	vec3 ray = normalize(look * vec3(ndc, -1.0)), rel = (eye - hole) / hole_size;
	vec3 lit = vec3(0.0); float clear = 1.0; bool fell = false;
	vec3 warm = mix(app, vec3(1.0, 0.10, 0.08), fail);
	float near = dot(-rel, ray), miss2 = dot(rel, rel) - near * near, half_way = EDGE * EDGE - miss2;
	vec3 last = ray;
	bool wet = eye.y > sea && ray.y < 0.0 && (sea - eye.y) / ray.y < 1900.0; // This ray would end in the water, unless the hole is in front of it.
	if (wet && (sea - eye.y) / ray.y < near * hole_size) half_way = -1.0;
	if (half_way > 0.0 && near + sqrt(half_way) > 0.0) {
		float skip = max(near - sqrt(half_way), 0.0);
		vec3 p = (rel + ray * skip) * disc, v = ray * disc; // Into the disc's own axes.
		vec3 c3 = cross(p, v); float l2 = dot(c3, c3), hot = mix(0.10, 1.0, busy) * awake;
		p += v * h2(FRAGCOORD.xy) * 0.3;
		for (int i = 0; i < 140; i++) {
			float r = length(p);
			if (r < 1.0) { fell = true; break; }
			if (r > EDGE && dot(p, v) > 0.0) break;
			float dt = clamp(0.10 * r, 0.05, 0.8);
			vec3 was = p;
			v += -1.5 * l2 * p / pow(r, 5.0) * dt; p += v * dt;
			// Thinking leaves along the poles.
			if (think > 0.01) {
				float up = abs(p.y), wide = 0.22 + up * 0.075, across = length(p.xz) / wide;
				lit += clear * vec3(0.62, 0.32, 1.0) * exp(-across * across) * exp(-up / 6.0) * smoothstep(0.9, 1.8, up) * smoothstep(EDGE, 11.0, r) * (0.4 + 1.2 * vn(vec2(p.x * 2.0 + p.z * 1.4, up * 1.4 - clock * 7.0))) * think * dt / wide * 1.5;
			}
			if (was.y * p.y < 0.0) {
				vec3 x = mix(was, p, was.y / (was.y - p.y)); float q = length(x.xz);
				if (q > 2.5 && q < 11.0) {
					float g = gas(q, atan(x.z, x.x));
					float dens = smoothstep(2.5, 3.1, q) * smoothstep(11.0, 5.0, q) * smoothstep(0.22, 0.85, g);
					float beam = pow(1.0 + 0.55 * dot(normalize(vec3(-x.z, 0.0, x.x)), normalize(v)), 3.0); // Gas coming at us is brighter.
					vec3 k = mix(warm * warm * 0.9, mix(warm, vec3(1.0, 0.93, 0.82), 0.65), smoothstep(6.5, 2.8, q));
					lit += clear * k * dens * beam * hot * (0.5 + 21.0 / (q * q)) * (1.0 + think * 0.5 + fail + flare);
					clear *= 1.0 - dens * 0.65;
				}
			}
		}
		last = normalize(disc * v);
	}
	vec3 c = lit;
	if (!fell && !wet) c += heavens(last) * clear * mix(0.5, 1.0, awake);
	// A turn beginning or ending is a shell of light growing out of the hole.
	float ring = sqrt(max(miss2, 0.0)) - shock * 13.0;
	if (near > 0.0) c += shock_tint * exp(-ring * ring * 1.6) * exp(-shock * 1.9) * 0.9 * step(0.02, shock);
	// Drawn over the sea: solid above the horizon, and below it only where the hole and its disc are.
	COLOR = vec4(c, wet ? (fell ? 1.0 : 1.0 - clear) : 1.0);
}
