## Studio's item reveal: the engine's (`WgItemReveal`), drawn in Studio's
## look: a key item received, its icon in the middle of a `SIZE` window
## (its scene's) of the message frame the player picked
## (`WgDialogueService.style`, else the look's first), across the middle of
## the screen, `GAP` pixels above the message box (below it when the box
## stands in the top half), fading in and out in `FADE` seconds.
## A frame with a message kit: in the kit's own item window, at its height.
## Point `wildgrass/screens/item_reveal` to its scene.
class_name WgStudioItemReveal
extends WgItemReveal

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Kit := preload("res://addons/wildgrass/studio/look/studio_message_kit.gd")

## The window's size, the icon in its middle.
const SIZE := Vector2(48, 48)
## Pixels between the window and the message box's frame.
const GAP := 2
const FADE := 0.2

var look: WgStudioLookConfig


func _init() -> void:
	super._init()
	fade_seconds = FADE
	fading = ^"Panel"


func _on_open(args: Dictionary) -> void:
	super._on_open(args)
	look = _Look.config_of(services.config if services != null else null)
	var panel := get_node(^"Panel") as Panel
	var kit := _kit()
	var box: StyleBox = kit.window("item") if kit != null else _Look.window(look, skin_name())
	if box != null:
		panel.add_theme_stylebox_override(&"panel", box)
	panel.size = window_size()
	var shown := panel.get_node(^"Icon") as Control
	shown.position = ((panel.size - shown.size) / 2.0).floor()
	panel.position = place()


## The skin of its window: the message frame the player picked, else the
## look's first.
func skin_name() -> String:
	var dialogue: WgDialogueService = services.dialogue if services != null else null
	if dialogue != null and not dialogue.style.is_empty():
		return dialogue.style
	return _Look.first_skin(look)


## Its window's size: `SIZE`, or its kit's picture's.
func window_size() -> Vector2:
	var kit := _kit()
	var drawn: Texture2D = kit.picture("item") if kit != null else null
	return drawn.get_size() if drawn != null else SIZE


## Where its window stands: across the middle, above the message box's
## frame, or below it in the top half; in the middle of the screen without one.
func place() -> Vector2:
	var screen := get_viewport_rect().size
	var kit := _kit()
	var gap := kit.gap if kit != null else GAP
	var window := window_size()
	var x := floorf((screen.x - window.x) / 2.0)
	var box := forward as WgMessageBox
	var frame := box.get_node_or_null(box.frame) as Control if box != null else null
	if frame == null or not frame.is_visible_in_tree():
		return Vector2(x, floorf((screen.y - window.y) / 2.0))
	var shown := frame.get_global_rect()
	if shown.get_center().y >= screen.y / 2.0:
		var above := shown.position.y - gap - window.y
		return Vector2(x, minf(above, kit.item_top) if kit != null else above)
	return Vector2(x, shown.end.y + gap)


func _kit() -> _Kit:
	return _Kit.of(look, skin_name()) as _Kit
