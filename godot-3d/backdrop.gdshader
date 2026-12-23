shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, blend_premul_alpha;
uniform sampler2D sky : filter_linear, repeat_disable;
void vertex(){ POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0); }
void fragment(){ vec4 c = texture(sky, SCREEN_UV); ALBEDO = c.rgb; ALPHA = c.a; }
