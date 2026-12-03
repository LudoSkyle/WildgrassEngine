// A picture turned white by `white` (0: as it is, 1: all white), its
// shape kept: the evolving Pokémon's glow (feature 29).
shader_type canvas_item;

uniform float white : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 drawn = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(mix(drawn.rgb, vec3(1.0), white), drawn.a);
}
