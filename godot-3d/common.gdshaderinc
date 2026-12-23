uniform float clock;
uniform vec3 nib = vec3(0.0, 0.0, -900.0);
uniform float nib_on = 0.0;
uniform float nib_reach = 1.0; // Things far away are built larger, and so is the light on them.
uniform vec3 hole;
uniform float hole_size = 1.85;
// 0 where the hole stands between the camera and this point.
float past_hole(vec3 p, vec3 from){
	vec3 to = p - from; float far = length(to); to /= far; float near = dot(hole - from, to);
	return near > 0.0 && near < far ? smoothstep(2.4, 2.7, length(from + to * near - hole) / hole_size) : 1.0;
}
float hs(uint x){ x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return float(x & 0xffffffu) / 16777216.0; }
float hh(int id, int k){ return hs(uint(id) * 7u + uint(k) * 7919u + 13u); }
float h2(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p){
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0)), f.x), f.y);
}
float fbm(vec2 p){ float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * vn(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3; a *= 0.5; } return s; }
vec3 flow(vec3 p, float t){
	return vec3(sin(p.y * 2.1 + t) + sin(p.z * 3.7 - t * 1.3 + p.x) * 0.5, sin(p.z * 1.9 - t * 0.8) + sin(p.x * 3.1 + t) * 0.5, sin(p.x * 1.7 + t * 0.7) + sin(p.y * 3.3 - t) * 0.5);
}
