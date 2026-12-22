## The `display` config's pointer: its picture drawn over everything, in
## game pixels, its top left corner on the pointer's tip, shown while the
## pointer is over the window; `off`, every mouse event dropped before
## anything on screen reads it.
extends CanvasLayer

const NODE := &"Pointer"

var picture: Texture2D
var off := false

var _sprite: Sprite2D


func _init() -> void:
	name = NODE
	layer = 128
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.visible = false
	add_child(_sprite)


func _ready() -> void:
	_sprite.texture = picture


func _input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	if off:
		get_viewport().set_input_as_handled()
		return
	_sprite.position = (event as InputEventMouse).position
	_sprite.visible = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_sprite.visible = false
	elif what == NOTIFICATION_WM_MOUSE_ENTER:
		_sprite.visible = not off
