// Light rays over the map (feature 48): bands of light fanning down from
// above the screen, two widths of them waving slowly, brighter at the top,
// fading toward the bottom and the sides.
shader_type canvas_item;

#include "res://addons/wildgrass/overlays/overlay_common.gdshaderinc"

const float FAN = 0.5;
const float EDGE = 0.1;
const float EDGE_FADE = 0.15;
const float BOTTOM_FADE = 0.2;
const float WIDE = 10.0;
const float NARROW = 30.0;
const float NARROW_SHARE = 0.3;

float hash(float at) {
	return fract(sin(at * 127.1) * 43758.5453);
}

// Smooth noise along a line: a random height at each whole number, eased
// between them.
float bands(float at) {
	float whole = floor(at);
	float part = fract(at);
	return mix(hash(whole), hash(whole + 1.0), part * part * (3.0 - 2.0 * part));
}

void fragment() {
	float down = SCREEN_UV.y;
	float across = (SCREEN_UV.x - 0.5) / (1.0 + down * FAN) + 0.5;
	float rays = bands(across * WIDE + sin(time * 0.3) * 2.0);
	rays += bands(across * NARROW + sin(time * 0.6) * 2.0) * NARROW_SHARE;
	rays = clamp(rays, 0.0, 1.0);
	rays *= step(EDGE, across) * step(EDGE, 1.0 - across);
	rays *= smoothstep(EDGE, EDGE + EDGE_FADE, across);
	rays *= smoothstep(EDGE, EDGE + EDGE_FADE, 1.0 - across);
	rays *= smoothstep(0.0, BOTTOM_FADE, 1.0 - down);
	vec3 shine = rays * (color.rgb + vec3(1.0 - down) * 0.5);
	vec4 under = under_at(SCREEN_UV);
	COLOR = vec4(clamp(blended(under.rgb, toned(shine), rays * color.a), 0.0, 1.0), 1.0);
}
