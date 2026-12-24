shader_type canvas_item;
// Letters of an activity word drop in one after another, flash, then settle. `sweep` keeps light moving through a line that is still true.
uniform float clock;
uniform float born = 0.0;
uniform float sweep = 0.0;
uniform float width = 300.0;
uniform float fade_left = 0.0;
varying float gx;
varying float age;
varying float sx;
void vertex(){
	gx = VERTEX.x;
	age = clock - born - gx / 900.0;
	VERTEX.y -= 26.0 * exp(-max(age, 0.0) * 7.0) * step(0.0, age) * cos(age * 13.0);
	sx = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}
void fragment(){
	float at = fract(clock * 0.42) * (width + 360.0) - 180.0;
	float light = sweep * exp(-pow((gx - at) / 70.0, 2.0)) * 1.5 + 2.4 * exp(-max(age, 0.0) * 2.6);
	COLOR.rgb *= 1.0 + light;
	COLOR.a *= smoothstep(0.0, 0.12, age) * mix(1.0, smoothstep(60.0, 620.0, sx), fade_left);
}
