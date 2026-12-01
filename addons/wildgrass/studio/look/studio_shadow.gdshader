// A copy of a text drawn in Studio's shadow color, whatever its own colors:
// each glyph's coverage kept, its color the shadow's.
shader_type canvas_item;

uniform vec4 shadow : source_color = vec4(0.8157, 0.8157, 0.7843, 1.0);

void fragment() {
	COLOR = vec4(shadow.rgb, COLOR.a * shadow.a);
}
