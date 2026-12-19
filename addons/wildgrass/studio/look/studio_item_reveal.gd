## Studio's item reveal: the engine's (`WgItemReveal`), drawn in Studio's
## look: a key item received, its icon in the middle of a `SIZE` window
## (its scene's) of the message frame the player picked
## (`WgDialogueService.style`, else the look's first), across the middle of
## the screen, `GAP` pixels above the message box (below it when the box
## stands in the top half), fading in and out in `FADE` seconds.
## Point `wildgrass/screens/item_reveal` to its scene.
class_name WgStudioItemReveal
extends WgItemReveal

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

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
	var box := _Look.window(look, skin_name())
	if box != null:
		panel.add_theme_stylebox_override(&"panel", box)
	panel.position = place()


## The skin of its window: the message frame the player picked, else the
## look's first.
func skin_name() -> String:
	var dialogue: WgDialogueService = services.dialogue if services != null else null
	if dialogue != null and not dialogue.style.is_empty():
		return dialogue.style
	var first: Variant = look.frames[0] if not look.frames.is_empty() else {}
	return str((first as Dictionary).get("skin", "message")) if first is Dictionary else "message"


## Where its window stands: across the middle, above the message box's
## frame, or below it in the top half; in the middle of the screen without one.
func place() -> Vector2:
	var screen := get_viewport_rect().size
	var x := floorf((screen.x - SIZE.x) / 2.0)
	var box := forward as WgMessageBox
	var frame := box.get_node_or_null(box.frame) as Control if box != null else null
	if frame == null or not frame.is_visible_in_tree():
		return Vector2(x, floorf((screen.y - SIZE.y) / 2.0))
	var shown := frame.get_global_rect()
	if shown.get_center().y >= screen.y / 2.0:
		return Vector2(x, shown.position.y - GAP - SIZE.y)
	return Vector2(x, shown.end.y + GAP)
