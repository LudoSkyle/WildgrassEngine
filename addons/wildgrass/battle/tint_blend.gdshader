// A status's tint blended over a Pokémon's picture, its alpha how far: the
// reference's (`WgBattleScreen.tint_blend`). Its `mosaic`, Ally Switch's:
// blocks of that many pixels, each its centre's colour, within the frame
// `area` (its UV corner and size).
shader_type canvas_item;

uniform vec4 tint = vec4(0.0);
uniform float mosaic = 1.0;
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);

varying vec4 shade;

void vertex() {
	shade = COLOR;
}

void fragment() {
	if (mosaic > 1.0) {
		vec2 block = TEXTURE_PIXEL_SIZE * mosaic;
		vec2 inside = (floor((UV - area.xy) / block) + 0.5) * block;
		inside = clamp(inside, TEXTURE_PIXEL_SIZE * 0.5, area.zw - TEXTURE_PIXEL_SIZE * 0.5);
		COLOR = texture(TEXTURE, area.xy + inside) * shade;
	}
	COLOR.rgb = mix(COLOR.rgb, tint.rgb, tint.a);
}
