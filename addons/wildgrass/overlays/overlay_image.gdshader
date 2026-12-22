// A picture over the map (feature 48), still or drifting: the
// `static_image` and `scroll` presets, and a map's fog. Clear toward the
// middle of the screen if it has a clear middle.
shader_type canvas_item;

#include "res://addons/wildgrass/overlays/overlay_common.gdshaderinc"

uniform sampler2D picture : filter_nearest, repeat_enable;

void fragment() {
	vec2 size = vec2(textureSize(picture, 0));
	vec4 drawn = texture(picture, fract(picture_uv(SCREEN_UV, size)));
	vec4 under = under_at(SCREEN_UV);
	float alpha = min(middle_share(SCREEN_UV), drawn.a);
	COLOR = vec4(clamp(blended(under.rgb, toned(drawn.rgb), alpha), 0.0, 1.0), 1.0);
}
