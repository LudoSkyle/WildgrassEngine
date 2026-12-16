// A picture turned orange by `glow` (0: as it is, 1: all orange), its
// shape kept: the hatching egg's glow, the reference's orange.
shader_type canvas_item;

uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform vec3 orange : source_color = vec3(1.0, 0.70588, 0.0);

void fragment() {
	vec4 drawn = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(mix(drawn.rgb, orange, glow), drawn.a);
}
