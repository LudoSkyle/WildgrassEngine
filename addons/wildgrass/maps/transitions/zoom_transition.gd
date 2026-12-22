## Keeps the last picture of the screen, then, over the new map, zooms it
## slowly for `length`, and faster while it fades out for `fading`.
extends WgTransition

## How long the picture zooms before it fades, in seconds.
@export var length := 1.0
## How long it fades out, zooming faster, in seconds.
@export var fading := 0.5

var _picture: TextureRect
var _shown := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_picture = TextureRect.new()
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)


## Takes the picture shown now, at once: nothing to wait for.
func cover() -> void:
	var shown := WgScreensService.picture_shown(get_viewport())
	if shown != null:
		_picture.texture = shown


func uncover() -> void:
	if _picture.texture == null:
		_set_shown(length + fading)
		return
	_set_shown(0.0)
	if length + fading <= 0.0:
		return
	var tween := create_tween()
	tween.tween_method(_set_shown, 0.0, length + fading, length + fading)
	await tween.finished


## How much the picture is zoomed `seconds` into the uncover: half a
## hundredth more each sixtieth of a second, then a hundredth while fading.
func zoom_at(seconds: float) -> float:
	var slow := minf(seconds, length) * 60.0
	var fast := clampf(seconds - length, 0.0, fading) * 60.0
	return pow(1.005, slow) * pow(1.01, fast)


## How opaque the picture is `seconds` into the uncover: whole, then
## losing 9 of 255 each sixtieth of a second while fading.
func opacity_at(seconds: float) -> float:
	if _picture.texture == null:
		return 0.0
	return clampf(1.0 - maxf(seconds - length, 0.0) * 60.0 * 9.0 / 255.0, 0.0, 1.0)


## The picture's opacity now, 0 to 1; 0 with none.
func opacity() -> float:
	return opacity_at(_shown)


func _set_shown(seconds: float) -> void:
	_shown = seconds
	_picture.pivot_offset = _picture.size / 2.0
	_picture.scale = Vector2.ONE * zoom_at(seconds)
	_picture.modulate.a = opacity_at(seconds)
