## The third and fourth games' cave transitions over the map (feature 33,
## step 9), as the reference's: a picture the screen's width, in its
## middle, each of its pixels going black once its red is under the time
## passed; the fourth games' map zooming meanwhile from once to three
## times about the screen's middle. Shaders draw both.
extends Control

## The screen.
const SCREEN := Vector2(320, 240)
## The map's zoom at the end.
const ZOOM := 3.0
const FADE_SHADER := """
shader_type canvas_item;
uniform float t = 0.0;
void fragment() {
	COLOR = texture(TEXTURE, UV).r < t ? vec4(0.0, 0.0, 0.0, 1.0) : vec4(0.0);
}
"""
const ZOOM_SHADER := """
shader_type canvas_item;
uniform sampler2D map : hint_screen_texture, filter_nearest;
uniform float zoom = 1.0;
void fragment() {
	COLOR = texture(map, vec2(0.5) + (SCREEN_UV - vec2(0.5)) / zoom);
}
"""

var _fade: TextureRect
var _zoom: ColorRect


## Holds `picture` (none: nothing drawn but the zoom); the map zooming if
## `zooms`.
func setup(picture: Texture2D, zooms: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SCREEN
	if zooms:
		_zoom = ColorRect.new()
		_zoom.name = "Zoom"
		_zoom.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_zoom.size = SCREEN
		_zoom.material = _shaded(ZOOM_SHADER)
		add_child(_zoom)
	_fade = TextureRect.new()
	_fade.name = "Fade"
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade.texture = picture
	_fade.material = _shaded(FADE_SHADER)
	if picture != null:
		_fade.size = Vector2(picture.get_size()) * SCREEN.x / picture.get_width()
		_fade.position.y = (SCREEN.y - _fade.size.y) / 2.0
	add_child(_fade)


static func _shaded(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var made := ShaderMaterial.new()
	made.shader = shader
	return made


## It `at` of its way, 0 to 1.
func show_at(at: float) -> void:
	(_fade.material as ShaderMaterial).set_shader_parameter(&"t", at)
	if _zoom != null:
		(_zoom.material as ShaderMaterial).set_shader_parameter(&"zoom", lerpf(1.0, ZOOM, at))
