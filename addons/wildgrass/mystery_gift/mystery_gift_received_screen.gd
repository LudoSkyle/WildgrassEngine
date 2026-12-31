## The gifts the player received, the newest first, seven shown from the one
## under the cursor. Confirm opens it on what it held, left and right turning
## its pages, as a click on the page's number; cancel closes it, then the
## screen. The engine's scene uses
## Godot's default theme; a game points
## `wildgrass/screens/mystery_gift_received` to its own.
class_name WgMysteryGiftReceivedScreen
extends WgScreen

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## The gifts shown at a time.
const SHOWN := 7

@export var none_text := "wg.gift.none"

@export_group("Nodes")
## Holds `SHOWN` lines, made as it opens.
@export var list: NodePath = ^"Panel/Rows/List"
## What the gift open held, a `WgMysteryGiftContents`.
@export var contents: NodePath = ^"Panel/Rows/Contents"
## Said when no gift was received.
@export var none: NodePath = ^"Panel/Rows/None"

## The gifts received, `Wildgrass.mystery_gifts.received()`'s, newest first.
var gifts: Array[Dictionary] = []
var cursor := 0
## True while the gift under the cursor is open.
var is_unfolded := false

var _rows: Array[Control] = []


func _on_open(_args: Dictionary) -> void:
	gifts = services.mystery_gifts.received()
	gifts.reverse()
	var said := get_node_or_null(none) as Label
	if said != null:
		_write(said, services.texts.label(none_text))
		said.visible = gifts.is_empty()
	for slot in SHOWN:
		var row := _make_line(slot)
		_rows.append(row)
		_Pointer.listen(row, _nothing, click_on.bind(slot))
	_Pointer.listen(_contents().page_mark(), _nothing, _Pointer.press.bind(self, "right"))
	_Pointer.scroll_at_edges(self, _rows, _can_step)
	refresh()


## Shows the gifts from the one under the cursor, and what it held if open.
func refresh() -> void:
	for slot in _rows.size():
		var at := cursor + slot
		_rows[slot].visible = at < gifts.size() and (slot == 0 or not is_unfolded)
		if at < gifts.size():
			_write(_line_label(slot), WgMysteryGift.title_in(gifts[at]["title"]))
	_contents().visible = is_unfolded
	if not _rows.is_empty():
		_rows[0].modulate = Color(1, 1, 0.6)


## A click on a line: the cursor on its gift, then opened, as confirm; on the
## gift open, nothing.
func click_on(slot: int) -> void:
	if is_closed() or is_unfolded or _is_moving() or cursor + slot >= gifts.size():
		return
	_play(&"confirm")
	if slot > 0:
		_move(slot)
	unfold()


## Opens the gift under the cursor.
func unfold() -> void:
	if gifts.is_empty() or is_unfolded:
		return
	is_unfolded = true
	_contents().show_gift(gifts[cursor], services)
	refresh()


func fold() -> void:
	is_unfolded = false
	refresh()


## The cursor `direction` gifts on.
func _move(direction: int) -> void:
	cursor = clampi(cursor + direction, 0, gifts.size() - 1)
	refresh()


## True while a look moves the list: no key is taken.
func _is_moving() -> bool:
	return false


func _make_line(_slot: int) -> Control:
	var row := Label.new()
	row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.clip_text = true
	get_node(list).add_child(row)
	return row


func _line_label(slot: int) -> Label:
	return _rows[slot] as Label


func _contents() -> WgMysteryGiftContents:
	return get_node(contents) as WgMysteryGiftContents


func _takes_pointer_keys() -> bool:
	return true


## On a gift open, the wheel turns its pages.
func _pointer_key(key: String) -> String:
	return {"up": "left", "down": "right"}.get(key, key) if is_unfolded else key


func _on_input(event: InputEvent) -> bool:
	var dialogue := services.dialogue
	if _is_moving():
		take_quietly()
	elif dialogue.is_action(event, "cancel"):
		if is_unfolded:
			fold()
		else:
			close()
	elif is_unfolded:
		var turned := false
		if dialogue.is_action(event, "left"):
			turned = _contents().turn(-1)
		elif dialogue.is_action(event, "right"):
			turned = _contents().turn(1)
		if not turned:
			take_quietly()
	elif dialogue.is_action(event, "up") and _can_step(-1):
		_move(-1)
	elif dialogue.is_action(event, "down") and _can_step(1):
		_move(1)
	elif dialogue.is_action(event, "confirm") and not gifts.is_empty():
		unfold()
	else:
		take_quietly()
	return true


func _can_step(direction: int) -> bool:
	var at := cursor + direction
	return not is_unfolded and not _is_moving() and at >= 0 and at < gifts.size()


func _nothing() -> void:
	pass


func _write(written: Label, text: String) -> void:
	written.text = text


func _play(role: StringName) -> void:
	if services.audio != null:
		services.audio.play(role)
