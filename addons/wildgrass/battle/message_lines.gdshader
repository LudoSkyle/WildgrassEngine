// The battle box's text, shown only between `top` and `bottom` (the
// canvas' y): its lines sliding up leave the box at its text's top.
shader_type canvas_item;

uniform float top = -100000.0;
uniform float bottom = 100000.0;
varying float at;


void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}


void fragment() {
	if (at < top || at > bottom) {
		discard;
	}
}
