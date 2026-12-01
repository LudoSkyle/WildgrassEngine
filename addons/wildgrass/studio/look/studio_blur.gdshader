// Studio's blur of the screen beneath, on game pixels: each one is itself
// x 0.30 plus its four neighbours, one game pixel away, x 0.175 each. Drawn
// on a rect covering the game, `game_size` game pixels; its color's alpha
// is the blur's opacity.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform vec2 game_size = vec2(320.0, 240.0);

void fragment() {
	// The screen's UV for a UV of the rect: its scale read off the derivatives.
	vec2 scale = vec2(dFdx(SCREEN_UV.x) / dFdx(UV.x), dFdy(SCREEN_UV.y) / dFdy(UV.y));
	vec2 step = 1.0 / game_size;
	vec2 centre = (floor(UV * game_size) + 0.5) * step;
	vec2 low = 0.5 * step;
	vec2 high = 1.0 - 0.5 * step;
	vec4 sum = texture(screen, SCREEN_UV + (centre - UV) * scale) * 0.30;
	sum += texture(screen, SCREEN_UV + (clamp(centre + vec2(step.x, 0.0), low, high) - UV) * scale) * 0.175;
	sum += texture(screen, SCREEN_UV + (clamp(centre - vec2(step.x, 0.0), low, high) - UV) * scale) * 0.175;
	sum += texture(screen, SCREEN_UV + (clamp(centre + vec2(0.0, step.y), low, high) - UV) * scale) * 0.175;
	sum += texture(screen, SCREEN_UV + (clamp(centre - vec2(0.0, step.y), low, high) - UV) * scale) * 0.175;
	COLOR = vec4(sum.rgb, COLOR.a);
}
