// A picture turned orange by `glow` (0: as it is, 1: all orange), its
// shape kept: the hatching egg's glow, the reference's orange.
shader_type canvas_item;

uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform vec3 orange : source_color = vec3(1.0, 0.70588, 0.0);

void fragment() {
	// `COLOR` is the texture's already, times the node's.
	COLOR.rgb = mix(COLOR.rgb, orange, glow);
}
