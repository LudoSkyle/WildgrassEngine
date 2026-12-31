## A gift received, opening: it falls, stays a moment, opens in a white flash,
## then its title and what it held show, with the `item` jingle and "You have
## received the gift …!". Left and right turn its pages, as a click on the
## page's number; confirm, cancel or a click elsewhere closes it. The gift is
## the player's before it opens. The engine's scene uses Godot's default
## theme; a game points `wildgrass/screens/mystery_gift_opening` to its own.
##
## `Wildgrass.screens.open(&"mystery_gift_opening", {gift})`: the gift, one of
## `Wildgrass.mystery_gifts.received()`.
class_name WgMysteryGiftOpeningScreen
extends WgScreen

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## The steps, in seconds: the gift falls from `FALL_START` to `FALL_END`,
## opens from `OPEN_START` to `OPEN_END`; the white comes from `WHITE_START`
## to `WHITE_FULL`; at `END` what it held shows.
const FALL_START := 1.0
const FALL_END := 2.0
const OPEN_START := 3.0
const OPEN_END := 3.4
const WHITE_START := 3.1
const WHITE_FULL := 3.5
const END := 3.9
## The drawings of the gift opening.
const DRAWINGS := 5

@export var received_text := "wg.gift.got"
## The gift's top, before it falls and after.
@export var fall_from := -60.0
@export var fall_to := 100.0

@export_group("Nodes")
## The gift and its ground, hidden once it is open.
@export var animation: NodePath = ^"Animation"
@export var gift_picture: NodePath = ^"Animation/Gift"
@export var white: NodePath = ^"White"
## What shows once it is open.
@export var summary: NodePath = ^"Summary"
@export var title: NodePath = ^"Summary/Title"
@export var contents: NodePath = ^"Summary/Contents"

var gift: Dictionary = {}
## Seconds into the animation; -1 once it ended.
var clock := 0.0

var _is_saying := false


func _on_open(args: Dictionary) -> void:
	var given: Variant = args.get("gift")
	if not given is Dictionary or (given as Dictionary).is_empty():
		clock = -1.0
		close()
		return
	gift = given
	_write(get_node(title) as Label, WgMysteryGift.title_in(gift["title"]))
	(get_node(contents) as WgMysteryGiftContents).show_gift(gift, services)
	(get_node(summary) as CanvasItem).visible = false
	_Pointer.listen_at(_Pointer.cover(self), func(_at: Vector2) -> void: pass, _click_at)
	draw_at(0.0)


## Draws the animation `seconds` in.
func draw_at(seconds: float) -> void:
	var falling := get_node(gift_picture) as Control
	falling.visible = seconds >= FALL_START
	falling.position.y = lerpf(
		fall_from, fall_to, clampf((seconds - FALL_START) / (FALL_END - FALL_START), 0.0, 1.0)
	)
	var opening := clampf((seconds - OPEN_START) / (OPEN_END - OPEN_START), 0.0, 1.0)
	_draw_gift(mini(int(opening * DRAWINGS), DRAWINGS - 1))
	var bright := (seconds - WHITE_START) / (WHITE_FULL - WHITE_START)
	(get_node(white) as CanvasItem).modulate.a = clampf(bright, 0.0, 1.0)


func _process(delta: float) -> void:
	if clock < 0.0:
		return
	clock += delta
	draw_at(minf(clock, END))
	if clock >= END:
		clock = -1.0
		_show_summary()


## True once the gift is open and its message read.
func is_done() -> bool:
	return clock < 0.0 and not _is_saying


func _show_summary() -> void:
	_is_saying = true
	(get_node(animation) as CanvasItem).visible = false
	(get_node(white) as CanvasItem).visible = false
	(get_node(summary) as CanvasItem).visible = true
	if services.audio != null:
		services.audio.play(&"item")
	await services.dialogue.say(
		received_text, {"values": {"gift": WgMysteryGift.title_in(gift["title"])}}
	)
	_is_saying = false


## A click on the page's number turns the page; elsewhere it confirms.
func _click_at(at: Vector2) -> void:
	var mark := (get_node(contents) as WgMysteryGiftContents).page_mark()
	var is_on_mark := (
		is_done()
		and mark.is_visible_in_tree()
		and mark.get_global_rect().has_point(get_global_transform() * at)
	)
	_Pointer.press(self, "right" if is_on_mark else "confirm")


## The gift's drawing `drawing`, 0 closed to 4 open: its lid higher.
func _draw_gift(drawing: int) -> void:
	var lid := get_node(gift_picture).get_node_or_null(^"Lid") as Control
	if lid != null:
		lid.position.y = -4.0 * drawing


func _takes_pointer_keys() -> bool:
	return true


## The wheel turns the pages.
func _pointer_key(key: String) -> String:
	return {"up": "left", "down": "right"}.get(key, key)


func _on_input(event: InputEvent) -> bool:
	var dialogue := services.dialogue
	var held := get_node(contents) as WgMysteryGiftContents
	if not is_done():
		take_quietly()
	elif dialogue.is_action(event, "confirm") or dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "left") and held.turn(-1):
		pass
	elif dialogue.is_action(event, "right") and held.turn(1):
		pass
	else:
		take_quietly()
	return true


func _write(written: Label, text: String) -> void:
	written.text = text
