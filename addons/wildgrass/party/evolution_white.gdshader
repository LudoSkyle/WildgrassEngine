// A picture turned white by `white` (0: as it is, 1: all white), its
// shape kept: the evolving Pokémon's glow (feature 29).
shader_type canvas_item;

uniform float white : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// `COLOR` is the texture's already, times the node's.
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), white);
}
