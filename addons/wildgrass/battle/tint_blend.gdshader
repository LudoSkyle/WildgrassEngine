// A status's tint blended over a Pokémon's picture, its alpha how far: the
// reference's (`WgBattleScreen.tint_blend`).
shader_type canvas_item;

uniform vec4 tint = vec4(0.0);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, tint.rgb, tint.a);
}
