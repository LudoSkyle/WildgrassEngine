// Water over the map (feature 48): two layers of the noise, one wobbling,
// one drifting, their product coloured through the gradient; thicker
// toward the edges.
shader_type canvas_item;

#include "res://addons/wildgrass/overlays/overlay_common.gdshaderinc"

uniform sampler2D picture : filter_linear, repeat_enable;
uniform sampler2D gradient : filter_linear;

void fragment() {
	vec2 wobble = vec2(cos(time) * 0.03, sin(time) * 0.05);
	float first = texture(picture, fract(SCREEN_UV + wobble)).r;
	float second = texture(picture, fract(picture_uv(SCREEN_UV, vec2(1.0)))).r;
	float energy = first * second;
	vec3 tint = overlay_mode(texture(gradient, vec2(energy, 0.5)).rgb, vec3(energy));
	float alpha = length(SCREEN_UV - vec2(0.5)) * clear_middle + energy;
	vec4 under = under_at(SCREEN_UV);
	COLOR = vec4(clamp(blended(under.rgb, toned(tint), alpha), 0.0, 1.0), 1.0);
}
