## Shows an item given, while its message is written and a moment after. The
## engine's scene uses Godot's default theme; a game points
## `wildgrass/screens/item_reveal` to its own. Keys go on to `forward`, the
## message box below, and the pointer's too (feature 44): a click anywhere
## is its confirm key, the right button and the wheel its own keys.
class_name WgItemReveal
extends WgScreen

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## The `TextureRect` of the item's icon.
@export var icon: NodePath = ^"Panel/Icon"
## What fades in as it opens and out as it closes; empty: the screen.
@export var fading: NodePath = ^""
## Seconds of each fade; 0: it shows and goes at once.
@export var fade_seconds := 0.0

## The item shown.
var item: WgItem
var forward: WgScreen

## The opacity the fade under way goes to, a whole fade's worth each
## `fade_seconds`.
var _fade_to := 1.0
## True once closed: the fade out under way, freed as it ends.
var _fading_out := false
var _pointer: Control


func _init() -> void:
	# Shown over the map, with its message.
	stills_map = false


func _on_open(args: Dictionary) -> void:
	item = args.get("item")
	forward = args.get("forward")
	var shown := get_node_or_null(icon) as TextureRect
	if shown != null and item != null:
		shown.texture = item.icon
	if fade_seconds > 0.0:
		_faded().modulate.a = 0.0
	_pointer = _Pointer.confirm_anywhere(self)


func _on_input(event: InputEvent) -> bool:
	return is_instance_valid(forward) and forward._on_input(event)


func _takes_pointer_keys() -> bool:
	return is_instance_valid(forward) and forward._takes_pointer_keys()


func _pointer_key(key: String) -> String:
	return forward._pointer_key(key) if is_instance_valid(forward) else ""


func _process(delta: float) -> void:
	advance(delta)


## Moves its fade on by `delta` seconds; the fade out ended, it is freed.
func advance(delta: float) -> void:
	var faded := _faded()
	if fade_seconds > 0.0:
		faded.modulate.a = move_toward(faded.modulate.a, _fade_to, delta / fade_seconds)
	if _fading_out and faded.modulate.a <= 0.0:
		queue_free()


## Closed at once, for its message; its picture fades out after, then goes.
func _close_now() -> void:
	if fade_seconds <= 0.0 or not is_inside_tree():
		super._close_now()
		return
	_leaving = false
	if not _finish():
		return
	_fading_out = true
	# Fading, it lets the pointer through to what is under it.
	if _pointer != null:
		_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# From where the fade in stands: a share of the time.
	_fade_to = 0.0


func _faded() -> CanvasItem:
	var found := get_node_or_null(fading) as CanvasItem if not fading.is_empty() else null
	return found if found != null else self
