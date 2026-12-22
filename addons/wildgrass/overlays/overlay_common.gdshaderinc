// What every map overlay's shader shares (feature 48): the screen under
// it, its settings (`WgOverlay`), the view's clock and places, the clear
// middle, RPG Maker's tone and the six blends.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform int blend = 0;
uniform float opacity = 1.0;
uniform vec4 color = vec4(1.0);
uniform float clear_middle = 0.0;
uniform vec4 tone = vec4(0.0);
// The overlay's clock: half a unit a second, from 0 to 100, then again.
uniform float time = 0.0;
// How far the picture drifted, in game pixels, wrapped by the view.
uniform vec2 offset = vec2(0.0);
// The screen's size, in game pixels.
uniform vec2 screen_size = vec2(320.0, 240.0);
// The map's game pixel at the screen's top-left corner, and how many
// screen pixels one of its pixels takes.
uniform vec2 map_origin = vec2(0.0);
uniform float map_scale = 1.0;
uniform bool on_map = false;
uniform float map_speed = 1.0;
uniform float zoom = 1.0;

// The overlay's share at a point of the screen: the distance to the
// middle times `clear_middle`, at most 1; everywhere without one.
float middle_share(vec2 uv) {
	if (clear_middle <= 0.0) {
		return 1.0;
	}
	return clamp(length(uv - vec2(0.5)) * clear_middle, 0.0, 1.0);
}

// Where a point of the screen falls on a picture of `size` pixels: on the
// map at `zoom`, or stretched over the screen; the drift taken away.
vec2 picture_uv(vec2 uv, vec2 size) {
	if (on_map) {
		vec2 pixel = uv * screen_size / map_scale + map_origin * map_speed - offset;
		return pixel / (size * zoom);
	}
	return uv - offset / screen_size;
}

vec3 toned(vec3 colour) {
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey), tone.w / 255.0);
	return clamp(colour + tone.rgb / 255.0, 0.0, 1.0);
}

vec3 overlay_mode(vec3 under, vec3 over) {
	vec3 low = 2.0 * under * over;
	vec3 high = 1.0 - 2.0 * (1.0 - under) * (1.0 - over);
	return mix(low, high, step(0.5, under));
}

// `over` laid on `under` by the blend, `alpha` its own share.
vec3 blended(vec3 under, vec3 over, float alpha) {
	float share = opacity * alpha;
	if (blend == 1) {
		return under + over * share;
	} else if (blend == 2) {
		return under - over * share;
	} else if (blend == 3) {
		return mix(under, under * over, share);
	} else if (blend == 4) {
		return mix(under, overlay_mode(under, over), opacity);
	} else if (blend == 5) {
		return mix(under, 1.0 - (1.0 - under) * (1.0 - over), opacity);
	}
	return mix(under, over, share);
}

// The screen under the overlay, at `uv`.
vec4 under_at(vec2 uv) {
	return texture(screen_texture, clamp(uv, vec2(0.0), vec2(1.0)));
}
