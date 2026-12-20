## The controls (feature 44): a row per action of the `controls` config,
## its name, four key cells and one pad cell, and a last row, Reset. The
## cursor is on a cell: up and down change row, round the rows; left and
## right change cell, stopping at the ends. Confirm on a cell waits for a
## key (a pad button on the pad cell) and puts it there, in the input map
## at once; Escape on a key cell asks whether to cancel or take it, on the
## pad cell it cancels. A key another row has asks whether to take it from
## there; one that would leave a needed action with nothing is refused.
## Confirm on Reset asks, then puts back every default (`ask_reset()`; a
## look without the Reset row, `reset_row` off, calls it from its own key).
## A look may refuse an input its pictures cannot show (`_refusal()`).
## Cancel closes it, the changes kept with the options. The engine's scene
## uses Godot's default theme; a game points `wildgrass/screens/controls`
## to its own, and a look draws through `_show_rows()`, `_show_cell()`,
## `_show_cursor()` and `_show_waiting()`.
##
## `Wildgrass.screens.open(&"controls")`; it reads the engine's `controls`,
## `options`, `dialogue` and `texts` in its `services`.
class_name WgControlsScreen
extends WgScreen

const KEY_CELLS := WgControlsService.KEY_CELLS
const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")
const PAD_CELL := WgControlsService.PAD_CELL

@export_group("Nodes")
## The `Tree` of the rows: the names, then the cells.
@export var list: NodePath = ^"Box/List"
## The `Label` of the description of the row under the cursor, and of the
## prompt while a key is awaited.
@export var description: NodePath = ^"Box/Description"
## The width of each cell's column.
@export var cell_width := 48
## True if Reset is a row, the last; off, a look resets from its own key.
@export var reset_row := true

@export_group("Texts")
@export var reset_text := "wg.controls.reset"
@export var reset_help_text := "wg.controls.reset_help"
@export var reset_ask_text := "wg.controls.reset_ask"
@export var press_text := "wg.controls.press"
@export var no_pad_text := "wg.controls.no_pad"
@export var escape_ask_text := "wg.controls.escape_ask"
@export var escape_cancel_text := "wg.controls.escape_cancel"
@export var escape_use_text := "wg.controls.escape_use"
## Asked for a key other rows have; `{action}` is their names.
@export var taken_text := "wg.controls.taken"
## Said for a key a needed action would lose its last of; `{action}`.
@export var needed_text := "wg.controls.needed"

var controls: WgControlsService
var dialogue: WgDialogueService
var texts: WgTextsService
## The rows shown, the controls' (`rows()`); Reset comes after them.
var rows: Array[Dictionary] = []
## The row under the cursor; `rows.size()` is Reset (`reset_row`).
var row := 0
## The cell under the cursor: 0 to 3 a key, 4 the pad.
var cell := 0
## True while a key is awaited.
var waiting := false
## True if a joypad is plugged in: the pad cell waits only then.
var has_joypad := func() -> bool: return not Input.get_connected_joypads().is_empty()
## True while a question or a message runs.
var _busy := false
## True once a cell changed: kept as it closes.
var _changed := false


func _on_open(_args: Dictionary) -> void:
	controls = services.controls if services != null else null
	dialogue = services.dialogue if services != null else null
	texts = services.texts if services != null else null
	if controls == null or dialogue == null or texts == null:
		push_error("controls screen: no controls, dialogue or texts service")
		close()
		return
	rows = controls.rows()
	_build()
	_show_rows()
	_show_cursor()


func _on_close() -> void:
	if _changed and controls != null:
		controls.keep()
		if services.options != null:
			services.options.write()


func _on_input(event: InputEvent) -> bool:
	if _busy:
		return true
	if waiting:
		_capture(event)
		return true
	if dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "confirm"):
		_confirm()
	elif dialogue.is_action(event, "up"):
		move_to(wrapi(row - 1, 0, _row_count()), cell)
	elif dialogue.is_action(event, "down"):
		move_to(wrapi(row + 1, 0, _row_count()), cell)
	elif dialogue.is_action(event, "left"):
		_step_cell(-1)
	elif dialogue.is_action(event, "right"):
		_step_cell(1)
	else:
		return false
	return true


## The action of the row under the cursor; "" on Reset.
func selected() -> String:
	return str(rows[row]["action"]) if row < rows.size() else ""


## True on the Reset row.
func on_reset() -> bool:
	return reset_row and row >= rows.size()


## The cursor on row `at_row`, cell `at_cell`.
func move_to(at_row: int, at_cell: int) -> void:
	row = clampi(at_row, 0, maxi(_row_count() - 1, 0))
	cell = clampi(at_cell, 0, PAD_CELL)
	_show_cursor()


## The pointer over cell `at_cell` of row `at` (-1: the row, its cell
## kept): the cursor there, with the cursor's sound; nothing if it is there
## already, or while a key is awaited or a question asked.
func point_at(at: int, at_cell: int) -> void:
	var to_cell := _cell_for(at, at_cell)
	if (at == row and to_cell == cell) or not _pointable(at, to_cell):
		return
	move_to(at, to_cell)
	_play(&"cursor")


## A click on cell `at_cell` of row `at`: the cursor there, confirmed as the
## confirm key, waiting for a key; on a row's name (-1), the row only, but
## Reset asked.
func click_on(at: int, at_cell: int) -> void:
	if at_cell < 0 and not (reset_row and at == rows.size()):
		point_at(at, at_cell)
		return
	var to_cell := _cell_for(at, at_cell)
	if not _pointable(at, to_cell):
		return
	move_to(at, to_cell)
	_play(&"confirm")
	_confirm()


func _takes_pointer_keys() -> bool:
	return true


## The cell the pointer puts the cursor on: `at_cell`, but the one it is on
## over a row's name (-1) and on Reset, which has none.
func _cell_for(at: int, at_cell: int) -> int:
	return cell if at_cell < 0 or at >= rows.size() else at_cell


func _pointable(at: int, at_cell: int) -> bool:
	return (
		not _busy
		and not waiting
		and not is_closed()
		and at >= 0
		and at < _row_count()
		and at_cell <= PAD_CELL
	)


func _play(role: StringName) -> void:
	if services.audio != null:
		services.audio.play(role)


## The name of row `at`, in words; Reset's past the rows.
func name_of(at: int) -> String:
	return texts.label(str(rows[at]["name"]) if at < rows.size() else reset_text)


## The description of row `at`, in words.
func description_of(at: int) -> String:
	return texts.label(str(rows[at]["description"]) if at < rows.size() else reset_help_text)


## The name of cell `at_cell` of row `at`: its key or button; empty if none.
func cell_text(at: int, at_cell: int) -> String:
	if at >= rows.size():
		return ""
	return WgControlsService.name_of(controls.cell(str(rows[at]["action"]), at_cell))


## Builds what the rows need once: the engine's sets its columns.
func _build() -> void:
	var tree := get_node_or_null(list) as Tree
	if tree == null:
		return
	tree.columns = PAD_CELL + 2
	for column in range(1, PAD_CELL + 2):
		tree.set_column_expand(column, false)
		tree.set_column_custom_minimum_width(column, cell_width)
	# Column 0 is the row's name: the row, its cell kept.
	_Pointer.listen_cells(
		tree,
		func(at: int, column: int) -> void: point_at(at, column - 1),
		func(at: int, column: int) -> void: click_on(at, column - 1)
	)


## Draws every row and Reset: the engine's fills its `Tree`.
func _show_rows() -> void:
	var tree := get_node_or_null(list) as Tree
	if tree == null:
		return
	tree.clear()
	var root := tree.create_item()
	for at in _row_count():
		var line := tree.create_item(root)
		line.set_text(0, name_of(at))
		for at_cell in PAD_CELL + 1:
			line.set_text(at_cell + 1, cell_text(at, at_cell))
			line.set_text_alignment(at_cell + 1, HORIZONTAL_ALIGNMENT_CENTER)


## Draws cell `at_cell` of row `at` again.
func _show_cell(at: int, at_cell: int) -> void:
	var tree := get_node_or_null(list) as Tree
	if tree != null and at < tree.get_root().get_child_count():
		tree.get_root().get_child(at).set_text(at_cell + 1, cell_text(at, at_cell))


## Shows the cursor on its cell (the name on Reset) and the row's
## description.
func _show_cursor() -> void:
	var tree := get_node_or_null(list) as Tree
	if tree != null and row < tree.get_root().get_child_count():
		var line := tree.get_root().get_child(row)
		line.select(0 if on_reset() else cell + 1)
		tree.scroll_to_item(line)
	_show_waiting(waiting)


## Shows that a key is awaited, or not: the prompt, else the description.
func _show_waiting(on: bool) -> void:
	var shown := get_node_or_null(description) as Label
	if shown != null:
		shown.text = texts.label(press_text) if on else description_of(row)


func _step_cell(step: int) -> void:
	var next := clampi(cell + step, 0, PAD_CELL)
	if on_reset() or next == cell:
		take_quietly()
		return
	move_to(row, next)


func _confirm() -> void:
	if on_reset():
		ask_reset()
		return
	if row >= rows.size():
		take_quietly()
		return
	if cell == PAD_CELL and not has_joypad.call():
		_say(texts.label(no_pad_text))
		return
	waiting = true
	_show_waiting(true)


## A key while one is awaited: Escape asks on a key cell and cancels on the
## pad cell, as the pointer's right button does on every cell; the input a
## cell takes goes there, unless the look refuses it.
func _capture(event: InputEvent) -> void:
	# The pointer's right button, cancel as an action: no key is awaited.
	if event is InputEventAction and dialogue.is_action(event, "cancel"):
		_stop_waiting()
		return
	var key := event as InputEventKey
	var escape := (
		key != null and key.pressed and not key.echo and WgControlsService._code(key) == KEY_ESCAPE
	)
	if cell == PAD_CELL:
		if escape:
			_stop_waiting()
		elif WgControlsService.takes(event, true):
			_stop_waiting()
			_take_or_refuse(event)
		return
	if not WgControlsService.takes(event, false):
		return
	if escape:
		_ask_escape(event)
		return
	_stop_waiting()
	_take_or_refuse(event)


## What a look says to refuse `event`, an input its pictures cannot show;
## empty: taken. The engine's takes every input.
func _refusal(_event: InputEvent) -> String:
	return ""


func _take_or_refuse(event: InputEvent) -> void:
	var refused := _refusal(event)
	if refused.is_empty():
		_assign(event)
	else:
		_say(refused)


func _stop_waiting() -> void:
	waiting = false
	_show_waiting(false)


## Puts `event` in the cell under the cursor, after asking if other rows
## have it, then taken from them all; refused, said, when one needs it.
func _assign(event: InputEvent) -> void:
	var action := selected()
	var owners := controls.owners_of(event, action)
	if not owners.is_empty():
		var names: Array[String] = []
		for owner in owners:
			var owner_name := texts.label(str(_row_of(owner)["name"]))
			if controls.would_empty(owner, event):
				_say(texts.label(needed_text, {"action": owner_name}))
				return
			names.append(owner_name)
		_busy = true
		var asked := texts.label(taken_text, {"action": ", ".join(names)})
		var yes := await dialogue.confirm(asked)
		_busy = false
		if not yes or is_closed():
			return
		for owner in owners:
			controls.take(owner, event)
			_show_row(rows.find(_row_of(owner)))
	controls.set_cell(action, cell, event)
	_changed = true
	_show_row(row)


func _ask_escape(event: InputEvent) -> void:
	_busy = true
	var picked := await dialogue.ask(
		texts.label(escape_ask_text),
		[texts.label(escape_cancel_text), texts.label(escape_use_text)],
		{"cancel": 0}
	)
	_busy = false
	if is_closed():
		return
	_stop_waiting()
	if picked == 1:
		_assign(event)


## Asks, then puts back every default: Reset confirmed, or a look's key.
func ask_reset() -> void:
	_busy = true
	var yes := await dialogue.confirm(texts.label(reset_ask_text))
	_busy = false
	if not yes or is_closed():
		return
	controls.reset()
	_changed = true
	_show_rows()
	_show_cursor()


func _say(text: String) -> void:
	_busy = true
	await dialogue.say(text)
	_busy = false


## The rows, and Reset if it is one.
func _row_count() -> int:
	return rows.size() + (1 if reset_row else 0)


func _show_row(at: int) -> void:
	for at_cell in PAD_CELL + 1:
		_show_cell(at, at_cell)


func _row_of(action: String) -> Dictionary:
	for found in rows:
		if str(found["action"]) == action:
			return found
	return {"name": action}
