## The gifts of the list on the Internet, or of the game's own source: looked
## for as it opens, six shown at a time, the one taken received and its
## opening shown, then it closes. None left, or no answer: it says so and
## closes. Cancel asks whether to give up; while it looks for them, it gives
## up at once. The engine's scene uses Godot's default theme; a game points
## `wildgrass/screens/mystery_gift_online` to its own.
class_name WgMysteryGiftOnlineScreen
extends WgScreen

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")
const _Teller := preload("res://addons/wildgrass/mystery_gift/gift_teller.gd")

## The gifts shown at a time.
const SHOWN := 6

@export_group("Texts")
@export var found_text := "wg.gift.found"
@export var searching_text := "wg.gift.searching"
@export var none_text := "wg.gift.none"
@export var no_answer_text := "wg.gift.no_answer"
@export var choose_text := "wg.gift.choose"
@export var receiving_text := "wg.gift.receiving"
@export var give_up_text := "wg.gift.give_up"

@export_group("Nodes")
## Hidden until there are gifts to show.
@export var panel: NodePath = ^"Panel"
@export var title: NodePath = ^"Panel/Rows/Title"
## Holds `SHOWN` lines, made as it opens.
@export var list: NodePath = ^"Panel/Rows/List"

## The gifts to choose from.
var gifts: Array[WgMysteryGift] = []
## The gift under the cursor, and the first one shown.
var cursor := 0
var offset := 0

var _teller: _Teller
var _rows: Array[Control] = []
var _is_busy := true


func _on_open(_args: Dictionary) -> void:
	_teller = _Teller.new(self)
	_write(get_node_or_null(title) as Label, services.texts.label(found_text))
	for slot in SHOWN:
		var row := _make_line(slot)
		_rows.append(row)
		_Pointer.listen(row, point_at.bind(slot), click_on.bind(slot))
	_Pointer.scroll_at_edges(self, _rows, _can_step)
	refresh()
	_look()


## Shows the gifts and the cursor.
func refresh() -> void:
	var shown := get_node_or_null(panel) as CanvasItem
	if shown != null:
		shown.visible = not gifts.is_empty()
	for slot in SHOWN:
		var at := offset + slot
		_write(_line_label(slot), gifts[at].title_text() if at < gifts.size() else "")
	_show_cursor()


## Moves the cursor to `at`, the list following it.
func move_cursor(at: int) -> void:
	cursor = clampi(at, 0, maxi(gifts.size() - 1, 0))
	offset = clampi(offset, cursor - SHOWN + 1, cursor)
	refresh()


func point_at(slot: int) -> void:
	if not _pointable(slot) or offset + slot == cursor:
		return
	move_cursor(offset + slot)
	_play(&"cursor")


func click_on(slot: int) -> void:
	if not _pointable(slot):
		return
	move_cursor(offset + slot)
	_play(&"confirm")
	receive()


## Receives the gift under the cursor, shows it, then closes.
func receive() -> void:
	if _is_busy or is_closed() or gifts.is_empty():
		return
	_is_busy = true
	var chosen := gifts[cursor]
	var result: WgMysteryGiftResult = await _teller.wait_for(
		receiving_text, services.mystery_gifts.take.bind(chosen)
	)
	if _teller.is_over():
		return
	if result != null and result.is_received():
		await _teller.show_received(result)
	elif result != null:
		await _teller.say_problem(result)
	close()


## Looks for the gifts; without any to choose from, says why and closes.
func _look() -> void:
	var found: Variant = await _teller.wait_for(searching_text, services.mystery_gifts.online_gifts)
	if _teller.is_over():
		return
	if found is Array:
		gifts.assign(found)
	if not gifts.is_empty():
		refresh()
		await services.dialogue.say(choose_text)
		_is_busy = false
		return
	if not _teller.gave_up:
		await services.dialogue.say(none_text if found is Array else no_answer_text)
	close()


func _ask_to_give_up() -> void:
	_is_busy = true
	# Asked with "No" under the cursor, as the reference.
	var gives_up := await services.dialogue.confirm(give_up_text, {"default": 1})
	_is_busy = false
	if gives_up:
		close()


## A line's control, on the list, empty.
func _make_line(_slot: int) -> Control:
	var row := Label.new()
	row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.clip_text = true
	get_node(list).add_child(row)
	return row


## The label of line `slot`.
func _line_label(slot: int) -> Label:
	return _rows[slot] as Label


func _show_cursor() -> void:
	for slot in _rows.size():
		_rows[slot].modulate = Color(1, 1, 0.6) if offset + slot == cursor else Color.WHITE


func _takes_pointer_keys() -> bool:
	return true


func _on_input(event: InputEvent) -> bool:
	var dialogue := services.dialogue
	if _is_busy:
		if _teller.is_waiting and gifts.is_empty() and dialogue.is_action(event, "cancel"):
			_teller.give_up()
		else:
			take_quietly()
		return true
	if dialogue.is_action(event, "up"):
		_step(-1)
	elif dialogue.is_action(event, "down"):
		_step(1)
	elif dialogue.is_action(event, "confirm"):
		receive()
	elif dialogue.is_action(event, "cancel"):
		_ask_to_give_up()
	else:
		take_quietly()
	return true


## Closed while it looks for them: the answer is ignored.
func _on_close() -> void:
	if _teller != null:
		_teller.give_up()


func _step(direction: int) -> void:
	if _can_step(direction):
		move_cursor(cursor + direction)
	else:
		take_quietly()


func _can_step(direction: int) -> bool:
	return not _is_busy and cursor + direction >= 0 and cursor + direction < gifts.size()


func _pointable(slot: int) -> bool:
	return not _is_busy and not is_closed() and offset + slot < gifts.size()


func _write(written: Label, text: String) -> void:
	if written != null:
		written.text = text


func _play(role: StringName) -> void:
	if services.audio != null:
		services.audio.play(role)
