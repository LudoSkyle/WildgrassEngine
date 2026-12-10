## Team Rocket's trainer transition over the map (feature 33, step 9), as
## the reference's fourth games': strobes running a screen left over it in
## `STROBES` as it flashes; then the map's halves opening, up and down, in
## `SPLIT`, a first background behind; from `SECOND_AT`, a second one over
## it in `SECOND_IN`; from `MUGSHOT_AT`, the trainer's mugshot (its `mugshot`),
## `MUGSHOT_ZOOM` times as big, and its name coming from the right to the
## middle in `MUGSHOT_IN`, a white flash as they stop; `MUGSHOT_STAY`
## later, both leaving left as fast; from `WHITE_AT`, the screen going
## white in `WHITE`; black at `BLACK_AT`, done at `SECONDS`. The halves
## read the map drawn under it; the backgrounds show in their gap. The
## transition's veil draws the flashes, the white and the black.
extends Control

## The screen.
const SCREEN := Vector2(320, 240)
const STROBES := 0.5
const SPLIT := 0.1
const SECOND_AT := 1.0
const SECOND_IN := 0.15
const MUGSHOT_AT := 1.0
const MUGSHOT_ZOOM := 1.4
const MUGSHOT_Y := 115.0
const MUGSHOT_IN := 0.15
const MUGSHOT_STAY := 1.0
## Its name's line, and its right edge from the mugshot's left.
const NAME_Y := 198.0
const NAME_SHIFT := 105.0
## Twenty frames.
const FLASH := 1.0 / 3.0
const WHITE_AT := 2.45
const WHITE := 0.25
const BLACK_AT := 2.8
const SECONDS := 3.05
const HALF_SHADER := """
shader_type canvas_item;
uniform sampler2D map : hint_screen_texture, filter_nearest;
uniform float shift = 0.0;
void fragment() {
	COLOR = texture(map, SCREEN_UV + vec2(0.0, shift));
}
"""

## The trainer's name, its right edge on its x.
var written: Label
var _top: ColorRect
var _bottom: ColorRect
var _behind: Control
var _first: TextureRect
var _second: TextureRect
var _strobes: TextureRect
var _mugshot: TextureRect


## Its two `backgrounds`, its `strobes` and the trainer's `mugshot` (none:
## not drawn).
func setup(backgrounds: Array[Texture2D], strobes: Texture2D, mugshot: Texture2D) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SCREEN
	_top = _half("Top")
	_bottom = _half("Bottom")
	_behind = Control.new()
	_behind.name = "Behind"
	_behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_behind.clip_contents = true
	add_child(_behind)
	_first = _picture(_behind, "First", backgrounds[0])
	_second = _picture(_behind, "Second", backgrounds[1])
	_strobes = _picture(self, "Strobes", strobes)
	_mugshot = _picture(self, "Mugshot", mugshot, MUGSHOT_ZOOM)


func _half(rect_name: String) -> ColorRect:
	var made := ColorRect.new()
	made.name = rect_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.size = Vector2(SCREEN.x, SCREEN.y / 2.0)
	var shader := Shader.new()
	shader.code = HALF_SHADER
	var shaded := ShaderMaterial.new()
	shaded.shader = shader
	made.material = shaded
	add_child(made)
	return made


## A picture under `parent`, `zoom` times as big, else the screen's width.
func _picture(parent: Node, rect_name: String, texture: Texture2D, zoom := 0.0) -> TextureRect:
	var made := TextureRect.new()
	made.name = rect_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.texture = texture
	if texture != null:
		var scaled := zoom if zoom > 0.0 else SCREEN.x / texture.get_width()
		made.size = Vector2(texture.get_size()) * scaled
	parent.add_child(made)
	return made


## It `seconds` in, 0 to `SECONDS`.
func show_at(seconds: float) -> void:
	_strobes.visible = seconds < STROBES
	_strobes.position.x = lerpf(0.0, -SCREEN.x, seconds / STROBES)
	var opened := opened_at(seconds)
	_top.position.y = -opened
	_bottom.position.y = SCREEN.y / 2.0 + opened
	for half: ColorRect in [_top, _bottom]:
		(half.material as ShaderMaterial).set_shader_parameter(
			&"shift", (opened if half == _top else -opened) / SCREEN.y
		)
	_behind.position.y = SCREEN.y / 2.0 - opened
	_behind.size = Vector2(SCREEN.x, opened * 2.0)
	for background: TextureRect in [_first, _second]:
		background.position.y = (SCREEN.y - background.size.y) / 2.0 - _behind.position.y
	_second.modulate.a = clampf((seconds - SECOND_AT) / SECOND_IN, 0.0, 1.0)
	var places := mugshot_at(seconds, _mugshot.size.x)
	_mugshot.position = Vector2(places[0], MUGSHOT_Y)
	written.position.x = places[1] - written.size.x


## How far each of the map's halves has gone `seconds` in.
static func opened_at(seconds: float) -> float:
	return SCREEN.y / 2.0 * clampf((seconds - STROBES) / SPLIT, 0.0, 1.0)


## Where the mugshot, `width` wide, and its name's right edge are,
## sideways, `seconds` in: the name in whole pixels as the reference moves
## it, off the screen until they come.
static func mugshot_at(seconds: float, width: float) -> Array[float]:
	var middle := SCREEN.x / 2.0 - width / 2.0
	if seconds < MUGSHOT_AT:
		return [SCREEN.x, -1.0]
	var leaving := seconds - MUGSHOT_AT - MUGSHOT_IN - MUGSHOT_STAY
	if leaving < 0.0:
		var coming := minf((seconds - MUGSHOT_AT) / MUGSHOT_IN, 1.0)
		return [
			lerpf(SCREEN.x, middle, coming),
			int(lerpf(SCREEN.x, middle + NAME_SHIFT, coming)),
		]
	var gone := minf(leaving / MUGSHOT_IN, 1.0)
	return [lerpf(middle, -width, gone), int(lerpf(middle + NAME_SHIFT, -width, gone))]


## Its veil `seconds` in, after its strobes' flashes: the flash as the
## mugshot stops, the white, then black.
static func veil_at(seconds: float) -> Color:
	if seconds >= BLACK_AT:
		return Color(0, 0, 0, 1)
	if seconds >= WHITE_AT:
		return Color(1, 1, 1, minf((seconds - WHITE_AT) / WHITE, 1.0))
	var stopped := seconds - MUGSHOT_AT - MUGSHOT_IN
	return Color(1, 1, 1, maxf(1.0 - stopped / FLASH, 0.0) if stopped >= 0.0 else 0.0)
