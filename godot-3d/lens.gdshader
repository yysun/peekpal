shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float hit = 0.0; // A failure or a shock splits the colours for a moment.
void fragment(){
	vec2 d = SCREEN_UV - 0.5; float r = dot(d, d); vec2 s = d * (0.0012 + hit * 0.014) * (0.3 + r * 3.0);
	vec3 c = vec3(texture(screen, SCREEN_UV + s).r, texture(screen, SCREEN_UV).g, texture(screen, SCREEN_UV - s).b);
	COLOR = vec4(c * (1.0 - smoothstep(0.18, 0.62, r) * 0.55), 1.0);
}
