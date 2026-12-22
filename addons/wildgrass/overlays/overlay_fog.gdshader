// A fog over the map (feature 48): two layers of the noise, one wobbling,
// one drifting, in one colour, thicker toward the edges.
shader_type canvas_item;

#include "res://addons/wildgrass/overlays/overlay_common.gdshaderinc"

uniform sampler2D picture : filter_linear, repeat_enable;

void fragment() {
	vec2 wobble = vec2(cos(time) * 0.03, sin(time) * 0.05);
	float first = texture(picture, fract(SCREEN_UV + wobble)).r;
	float second = texture(picture, fract(picture_uv(SCREEN_UV, vec2(1.0)))).r;
	float energy = first * second;
	float alpha = clamp(length(SCREEN_UV - vec2(0.5)) * clear_middle + energy, 0.0, 1.0);
	vec4 under = under_at(SCREEN_UV);
	COLOR = vec4(clamp(blended(under.rgb, toned(color.rgb), alpha), 0.0, 1.0), 1.0);
}
