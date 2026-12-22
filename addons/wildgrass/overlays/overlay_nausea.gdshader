// The map swaying (feature 48): it zooms in and out a little and turns
// back and forth about the middle of the screen.
shader_type canvas_item;

#include "res://addons/wildgrass/overlays/overlay_common.gdshaderinc"

void fragment() {
	float scale = 0.95 + 0.05 * cos(time * PI);
	float angle = sin(time * TAU) / 40.0;
	mat2 turn = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	vec2 seen = vec2(0.5) - turn * ((vec2(0.5) - SCREEN_UV) * scale);
	vec4 under = under_at(SCREEN_UV);
	COLOR = vec4(clamp(blended(under.rgb, toned(under_at(seen).rgb), 1.0), 0.0, 1.0), 1.0);
}
