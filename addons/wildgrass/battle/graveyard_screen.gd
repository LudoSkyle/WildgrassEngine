## The Nuzlocke mode's graveyard (feature 33), the reference's parade of
## the buried: on a black background, each one's front picture in grey
## under its window, "In memory of: {name}", the first buried first. The
## first slides from the right to the middle in `slide` seconds and stays
## `stay`; each next one slides in while the one in the middle slides out
## to the left; the last slides out, then `last_stay`, and it closes by
## itself. Linear moves, the window's x a whole number (the reference's
## "discreet" move). Keys wait meanwhile. With the mode off or nobody
## buried, it closes at once, as the reference shows nothing then.
##
## The reference shows it only inside its Hall of Fame: here the Hall of
## Fame opens it (feature 48), a script, `show_graveyard()`, or code,
## `Wildgrass.screens.open(&"graveyard")`. The engine's scene draws a plain
## window; a game points `wildgrass/screens/graveyard` to its own.
class_name WgGraveyardScreen
extends WgScreen

const _Tone := preload("res://addons/wildgrass/screen/tone.gdshader")

## The steps, in seconds.
@export var slide := 1.0
@export var stay := 2.0
@export var last_stay := 1.0

@export_group("Places")
## The picture's top left: its y, and its x at the right, in the middle and
## at the left, as the reference's on 320 × 240.
@export var picture_y := 100.0
@export var picture_right := 422.0
@export var picture_middle := 112.0
@export var picture_left := -198.0
## The window's top left, the same way.
@export var window_y := 80.0
@export var window_right := 320.0
@export var window_middle := 10.0
@export var window_left := -300.0

@export_group("Nodes")
## The window drawn for each one, hidden: duplicated, its `Label` at
## `text_label` (under it) given the words.
@export var window_template: NodePath = ^"Window"
@export var text_label: NodePath = ^"Text"
## Where the pictures and windows go.
@export var parade: NodePath = ^"Parade"

@export_group("Texts")
## Before the name, as the reference's line 9004:0.
@export var memory_text := "wg.graveyard.memory"

## The buried shown, the first buried first.
var buried: Array[WgPokemon] = []
## Seconds in; -1 once ended or before it opens.
var clock := -1.0

var _pictures: Array[TextureRect] = []
var _windows: Array[Control] = []


func _on_open(_args: Dictionary) -> void:
	var nuzlocke: WgNuzlockeService = services.nuzlocke if services != null else null
	buried.clear()
	if nuzlocke != null and nuzlocke.is_on():
		buried.assign(nuzlocke.graveyard)
	if buried.is_empty():
		close()
		return
	_build()
	clock = 0.0
	draw_at(0.0)


func _process(delta: float) -> void:
	advance(delta)


## How long it shows, in seconds: each one's slide and stay, then the last
## one's slide out and `last_stay`.
func length() -> float:
	return buried.size() * (slide + stay) + slide + last_stay


## Moves it on by `delta` seconds: drawn, closed at the end.
func advance(delta: float) -> void:
	if clock < 0.0 or is_closed():
		return
	clock += delta
	draw_at(clock)
	if clock >= length():
		clock = -1.0
		close()


## Draws it `seconds` in: each picture and window where it is.
func draw_at(seconds: float) -> void:
	for index in buried.size():
		var where := place(index, seconds)
		_pictures[index].position = Vector2(_between(picture_xs(), where), picture_y)
		_windows[index].position = Vector2(int(_between(window_xs(), where)), window_y)


## Where buried `index` is `seconds` in: 0 at the right, 1 in the middle, 2
## at the left, linear between.
func place(index: int, seconds: float) -> float:
	var at := seconds - index * (slide + stay)
	if at < slide:
		return _ratio(at, slide)
	at -= slide + stay
	return 1.0 + _ratio(at, slide)


## The picture's x at the right, in the middle, at the left.
func picture_xs() -> Vector3:
	return Vector3(picture_right, picture_middle, picture_left)


## The window's x at the right, in the middle, at the left.
func window_xs() -> Vector3:
	return Vector3(window_right, window_middle, window_left)


## The words of buried `index`'s window.
func words_of(index: int) -> String:
	var texts: WgTextsService = services.texts if services != null else null
	var memory := texts.label(memory_text) if texts != null else memory_text
	var named := buried[index].display_name()
	return "%s %s" % [memory, texts.label(named) if texts != null else named]


func _on_input(_event: InputEvent) -> bool:
	return true


## A picture and a window for each one, at the right.
func _build() -> void:
	var holder := get_node(parade)
	var template := get_node(window_template) as Control
	template.visible = false
	for picture: TextureRect in _pictures:
		picture.queue_free()
	for window: Control in _windows:
		window.queue_free()
	_pictures.clear()
	_windows.clear()
	for index in buried.size():
		var picture := TextureRect.new()
		picture.texture = buried[index].picture(&"front")
		var grey := ShaderMaterial.new()
		grey.shader = _Tone
		grey.set_shader_parameter(&"tone", Vector4(0.0, 0.0, 0.0, 255.0))
		picture.material = grey
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(picture)
		_pictures.append(picture)
		var window := template.duplicate() as Control
		window.visible = true
		holder.add_child(window)
		(window.get_node(text_label) as Label).text = words_of(index)
		_windows.append(window)


## `xs`' right, middle, left at `where` (0 to 2).
static func _between(xs: Vector3, where: float) -> float:
	if where <= 1.0:
		return lerpf(xs.x, xs.y, where)
	return lerpf(xs.y, xs.z, where - 1.0)


## `part` of `whole`, from 0 to 1; a step of no length is done.
static func _ratio(part: float, whole: float) -> float:
	return clampf(part / whole, 0.0, 1.0) if whole > 0.0 else (1.0 if part >= 0.0 else 0.0)
