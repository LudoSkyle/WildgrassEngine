// A ripple on the map (feature 48): a ring spreads from a point once a
// clock unit, bending the map under it and tinting it, fading as it grows.
shader_type canvas_item;

#include "res://addons/wildgrass/overlays/overlay_common.gdshaderinc"

// The point, in screen fractions.
uniform vec2 point = vec2(0.5);

const float WIDTH = 0.098;
const float STRENGTH = 0.008;

void fragment() {
	float spread = fract(time);
	float away = length(SCREEN_UV - point);
	float ring = (1.0 - smoothstep(spread - WIDTH, spread, away))
		* smoothstep(spread - 2.0 * WIDTH, spread - WIDTH, away);
	float fade = clamp(1.2 - spread, 0.0, 1.0);
	vec2 toward = away > 0.0 ? (SCREEN_UV - point) / away : vec2(0.0);
	vec4 bent = under_at(SCREEN_UV - toward * STRENGTH * ring * fade) + ring * fade * color;
	vec4 under = under_at(SCREEN_UV);
	COLOR = vec4(clamp(blended(under.rgb, toned(bent.rgb), 1.0), 0.0, 1.0), 1.0);
}
