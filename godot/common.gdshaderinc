uniform float clock;
uniform vec2 nib = vec2(-900.0);
uniform float nib_on = 0.0;
float hs(uint x){ x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return float(x & 0xffffffu) / 16777216.0; }
float hh(int id, int k){ return hs(uint(id) * 7u + uint(k) * 7919u + 13u); }
vec2 flow(vec2 p, float t){
	p *= 0.0042;
	return vec2(sin(p.y * 2.1 + t) + sin(p.y * 4.7 - t * 1.3 + p.x) * 0.5, sin(p.x * 1.9 - t * 0.8) + sin(p.x * 4.1 + t + p.y * 1.7) * 0.5);
}
