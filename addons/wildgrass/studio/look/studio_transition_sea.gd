## The sea's wild transitions over the map (feature 33, step 9), as the
## reference's: the map waving, its time 0 to 5 in `SECONDS`; the fourth
## games' its lines swaying, bubbles rising over it with a wave and black
## behind them; Diamond's its lines swaying, a picture going black over it
## as its pixels say; the fifth generation's rippling from the middle.
## Shaders draw the map and the picture.
extends Control

## The screen.
const SCREEN := Vector2(320, 240)
## How long it plays; its waves' time at its end.
const SECONDS := 1.5
const TIME := 5.0
## The fourth games': the bubbles rise from under the screen to as far
## over it in `SECONDS`, swaying `SWAY` aside, first to the left in
## `SWAY_FIRST`, then twice each way in `SWAY_SECONDS`; the wave, then
## black under it, rise as far in `RISE` from `RISE_AFTER`.
const SWAY := 10.0
const SWAY_FIRST := 0.3
const SWAY_SECONDS := 0.6
const RISE := 1.0
const RISE_AFTER := 0.5
## Diamond's picture goes black from `RISE_AFTER`, its time 0 to `FADE_TO`
## in `RISE`.
const FADE_TO := 2.0
const SWAY_SHADER := """
shader_type canvas_item;
uniform sampler2D map : hint_screen_texture, filter_nearest;
uniform float time = 0.0;
void fragment() {
	float shift = 0.01 * sin(SCREEN_UV.y * 50.0 + time * 10.0);
	COLOR = texture(map, vec2(SCREEN_UV.x + shift, SCREEN_UV.y));
}
"""
const RIPPLE_SHADER := """
shader_type canvas_item;
uniform sampler2D map : hint_screen_texture, filter_nearest;
uniform float time = 0.0;
void fragment() {
	vec2 to_middle = SCREEN_UV - vec2(0.5);
	float wave = 0.01 * sin(length(to_middle) * 30.0 - time * 5.0);
	vec2 from = length(to_middle) > 0.0 ? SCREEN_UV + normalize(to_middle) * wave : SCREEN_UV;
	COLOR = texture(map, from);
}
"""
const FADE_SHADER := """
shader_type canvas_item;
uniform float t = 0.0;
void fragment() {
	COLOR = texture(TEXTURE, UV).r < t ? vec4(0.0, 0.0, 0.0, 1.0) : vec4(0.0);
}
"""

var _map: ColorRect
var _bubbles: TextureRect
var _wave: TextureRect
var _black: TextureRect
var _fade: TextureRect


## The map swaying, else rippling; `pictures` over it: the bubbles, the
## wave and black (the fourth games'), or the one going black
## (Diamond's), or none.
func setup(sways: bool, pictures: Array[Texture2D]) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SCREEN
	_map = ColorRect.new()
	_map.name = "Map"
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.size = SCREEN
	_map.material = _shaded(SWAY_SHADER if sways else RIPPLE_SHADER)
	add_child(_map)
	if pictures.size() == 3:
		_bubbles = _picture("Bubbles", pictures[0])
		_wave = _picture("Wave", pictures[1])
		_black = _picture("Black", pictures[2])
	elif pictures.size() == 1:
		_fade = _picture("Fade", pictures[0])
		_fade.material = _shaded(FADE_SHADER)
		_fade.position.y = (SCREEN.y - _fade.size.y) / 2.0


func _picture(rect_name: String, texture: Texture2D) -> TextureRect:
	var made := TextureRect.new()
	made.name = rect_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.texture = texture
	if texture != null:
		made.size = Vector2(texture.get_size()) * SCREEN.x / texture.get_width()
	add_child(made)
	return made


static func _shaded(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var made := ShaderMaterial.new()
	made.shader = shader
	return made


## It `seconds` in, 0 to `SECONDS`.
func show_at(seconds: float) -> void:
	(_map.material as ShaderMaterial).set_shader_parameter(&"time", seconds / SECONDS * TIME)
	var rising := clampf((seconds - RISE_AFTER) / RISE, 0.0, 1.0)
	if _bubbles != null:
		_bubbles.position = Vector2(
			bubbles_x(seconds), lerpf(SCREEN.y, -SCREEN.y, seconds / SECONDS)
		)
		_wave.visible = seconds >= RISE_AFTER
		_wave.position.y = lerpf(SCREEN.y, -SCREEN.y, rising)
		_black.visible = _wave.visible
		_black.position.y = _wave.position.y + _wave.size.y
	if _fade != null:
		(_fade.material as ShaderMaterial).set_shader_parameter(&"t", rising * FADE_TO)


## Where the fourth games' bubbles are, sideways, `seconds` in: eased to
## `SWAY` left in `SWAY_FIRST`; then each `SWAY_SECONDS`, from there, a
## sine's turn `2 × SWAY` wide.
static func bubbles_x(seconds: float) -> float:
	if seconds < SWAY_FIRST:
		var at := seconds / SWAY_FIRST
		return -SWAY * (1.0 - pow(cos(PI / 2.0 * pow(at, 1.5)), 5.0))
	return -SWAY + 2.0 * SWAY * sin(TAU * (seconds - SWAY_FIRST) / SWAY_SECONDS)
