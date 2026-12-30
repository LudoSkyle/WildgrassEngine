## The mystery gifts' menu (`Wildgrass.mystery_gifts.open()`): get one with a
## code, on the Internet, or look at those received. The Internet line shows
## with a `url` or a source only. A code is typed on the naming screen, looked
## for, then its gift opens; refused, the menu says why and asks whether to
## type one again. The engine's scene uses Godot's default theme; a game points
## `wildgrass/screens/mystery_gift` to its own.
class_name WgMysteryGiftScreen
extends WgScreen

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")
const _Codes := preload("res://addons/wildgrass/mystery_gift/gift_codes.gd")
const _Teller := preload("res://addons/wildgrass/mystery_gift/gift_teller.gd")

## The lines, in order.
const CODE := &"code"
const INTERNET := &"internet"
const RECEIVED := &"received"

@export_group("Texts")
@export var title_text := "wg.gift.title"
@export var code_text := "wg.gift.code"
@export var internet_text := "wg.gift.internet"
@export var received_text := "wg.gift.received"
@export var enter_text := "wg.gift.enter_code"
@export var searching_text := "wg.gift.searching"
@export var again_text := "wg.gift.again"

@export_group("Nodes")
@export var title: NodePath = ^"Panel/Rows/Title"
## Holds the lines, made as it opens.
@export var list: NodePath = ^"Panel/Rows/List"
## The code looked for, shown in place of the lines.
@export var code_label: NodePath = ^"Panel/Rows/Code"

## The lines shown.
var lines: Array[StringName] = []
## The line under the cursor.
var cursor := 0
## The code typed; empty while the lines show.
var code := ""

var _teller: _Teller
var _rows: Array[Control] = []
## True while something opened from it, or a message, goes on.
var _is_busy := false


func _on_open(_args: Dictionary) -> void:
	_teller = _Teller.new(self)
	_set_text(title, services.texts.label(title_text))
	lines = [CODE, INTERNET, RECEIVED]
	if not services.mystery_gifts.is_online():
		lines.erase(INTERNET)
	var texts := {CODE: code_text, INTERNET: internet_text, RECEIVED: received_text}
	for at in lines.size():
		var row := _make_line(at, services.texts.label(texts[lines[at]]))
		_rows.append(row)
		_Pointer.listen(row, point_at.bind(at), click_on.bind(at))
	refresh()


## Shows the lines and the cursor, or the code looked for.
func refresh() -> void:
	var holder := get_node_or_null(list) as CanvasItem
	if holder != null:
		holder.visible = code.is_empty()
	var typed := get_node_or_null(code_label) as CanvasItem
	if typed != null:
		typed.visible = not code.is_empty()
	_set_text(code_label, code)
	_show_cursor()


func point_at(at: int) -> void:
	if _is_busy or is_closed() or at == cursor:
		return
	cursor = at
	_play(&"cursor")
	_show_cursor()


func click_on(at: int) -> void:
	if _is_busy or is_closed():
		return
	cursor = at
	_show_cursor()
	_play(&"confirm")
	choose()


## Opens the line under the cursor.
func choose() -> void:
	if _is_busy or is_closed():
		return
	_is_busy = true
	match lines[cursor]:
		CODE:
			await _enter_codes()
		INTERNET:
			await _show(&"mystery_gift_online")
		RECEIVED:
			await _show(&"mystery_gift_received")
	_is_busy = false


## A line's control, showing `text`, on the list.
func _make_line(_at: int, text: String) -> Control:
	var row := Label.new()
	row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.text = text
	get_node(list).add_child(row)
	return row


func _show_cursor() -> void:
	for at in _rows.size():
		_rows[at].modulate = Color(1, 1, 0.6) if at == cursor else Color.WHITE


func _takes_pointer_keys() -> bool:
	return true


func _on_input(event: InputEvent) -> bool:
	var dialogue := services.dialogue
	if _is_busy:
		if _teller.is_waiting and dialogue.is_action(event, "cancel"):
			_teller.give_up()
		else:
			take_quietly()
		return true
	if dialogue.is_action(event, "up"):
		cursor = wrapi(cursor - 1, 0, lines.size())
		_show_cursor()
	elif dialogue.is_action(event, "down"):
		cursor = wrapi(cursor + 1, 0, lines.size())
		_show_cursor()
	elif dialogue.is_action(event, "confirm"):
		choose()
	elif dialogue.is_action(event, "cancel"):
		close()
	else:
		take_quietly()
	return true


## Closed while it looks for a gift: the answer gives nothing.
func _on_close() -> void:
	if _teller != null:
		_teller.give_up()


## Asks for a code until its gift is received, or the player gives up; an
## empty one goes back to the lines.
func _enter_codes() -> void:
	var gifts := services.mystery_gifts
	while not is_closed():
		var typed := await _ask_code()
		if is_closed() or typed.strip_edges().is_empty():
			break
		code = typed.to_upper()
		refresh()
		var result: WgMysteryGiftResult = await _teller.wait_for(
			searching_text, gifts.receive_code.bind(code)
		)
		if _teller.is_over() or result == null:
			break
		if result.is_received():
			await _teller.show_received(result)
			break
		if result.status == WgMysteryGiftResult.Status.CANCELLED:
			break
		await _teller.say_problem(result)
		if _teller.is_over() or not await services.dialogue.confirm(again_text):
			break
	code = ""
	if not is_closed():
		refresh()


func _ask_code() -> String:
	var opened := await _show(
		&"naming",
		{
			"max": _Codes.MAX_LENGTH,
			"name": code,
			"phrase": services.texts.label(enter_text),
			"character": _code_picture(),
		}
	)
	var naming := opened as WgNamingScreen
	return naming.result if naming != null else ""


## The sheet shown as the code is typed; none.
func _code_picture() -> Texture2D:
	return null


## Opens `screen_name` over it and waits until it closes.
func _show(screen_name: StringName, args := {}) -> WgScreen:
	var screen := services.screens.open(screen_name, args)
	if screen != null and not screen.is_closed():
		await screen.closed
	return screen


func _set_text(path: NodePath, text: String) -> void:
	var found := get_node_or_null(path) as Label
	if found != null:
		found.text = text


func _play(role: StringName) -> void:
	if services.audio != null:
		services.audio.play(role)
