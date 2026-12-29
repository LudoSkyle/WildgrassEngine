// A picture's shape filled with one colour (`fill`, its alpha how much),
// as the reference's coloured shadow of a Pokémon in its Hall of Fame.
shader_type canvas_item;

uniform vec4 fill : source_color = vec4(1.0);

void fragment() {
	// `COLOR` is the texture's already, times the node's.
	COLOR.rgb = mix(COLOR.rgb, fill.rgb, fill.a);
}
