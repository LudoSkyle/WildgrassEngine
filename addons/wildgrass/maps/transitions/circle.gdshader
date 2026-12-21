// The circle transition's veil: black outside the circle, then three rings
// a quarter lighter each, clear inside (circle_transition.gd's darkness_at).
shader_type canvas_item;

// In game pixels: the veil's size, the circle's radius, a ring's width.
uniform vec2 rect_size = vec2(320.0, 240.0);
uniform float radius = 0.0;
uniform float ring = 10.0;

void fragment() {
	float away = distance(UV * rect_size, rect_size / 2.0);
	float dark = 0.0;
	for (int step = 0; step < 4; step++) {
		if (away >= radius - ring * float(step)) {
			dark = 1.0 - float(step) * 0.25;
			break;
		}
	}
	COLOR = vec4(0.0, 0.0, 0.0, dark);
}
