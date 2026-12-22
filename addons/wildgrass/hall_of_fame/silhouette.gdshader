// A picture's shape filled with one colour (`fill`, its alpha how much),
// as the reference's coloured shadow of a Pokémon in its Hall of Fame.
shader_type canvas_item;

uniform vec4 fill : source_color = vec4(1.0);

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	COLOR = vec4(mix(color.rgb, fill.rgb, fill.a), color.a * COLOR.a);
}
