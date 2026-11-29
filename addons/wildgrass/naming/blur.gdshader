// The map behind the naming screen, blurred, as the reference's.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 2.0;

void fragment() {
	COLOR = textureLod(screen, SCREEN_UV, strength);
}
