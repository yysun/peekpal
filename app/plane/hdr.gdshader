shader_type canvas_item;
// Nothing brighter than white.
render_mode unshaded, blend_disabled;
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
void fragment(){ COLOR = vec4(min(textureLod(screen, SCREEN_UV, 0.0).rgb, vec3(1.0)), 1.0); }
