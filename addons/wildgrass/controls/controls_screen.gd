## The controls (feature 44): a row per action of the `controls` config,
## its name, four key cells and one pad cell, and a last row, Reset. The
## cursor is on a cell: up and down change row, round the rows; left and
## right change cell, stopping at the ends. Confirm on a cell waits for a
## key (a pad button on the pad cell) and puts it there, in the input map
## at once; Escape on a key cell asks whether to cancel or take it, on the
## pad cell it cancels. A key another row has asks whether to take it from
## there; one that would leave a needed action with nothing is refused.
## Confirm on Reset asks, then puts back every default. Cancel closes it,
## the changes kept with the options. The engine's scene uses Godot's
## default theme; a game points `wildgrass/screens/controls` to its own,
## and a look draws through `_show_rows()`, `_show_cell()`,
## `_show_cursor()` and `_show_waiting()`.
##
## `Wildgrass.screens.open(&"controls")`; it reads the engine's `controls`,
## `options`, `dialogue` and `texts` in its `services`.
class_name WgControlsScreen
extends WgScreen

const KEY_CELLS := WgControlsService.KEY_CELLS
const PAD_CELL := WgControlsService.PAD_CELL

@export_group("Nodes")
## The `Tree` of the rows: the names, then the cells.
@export var list: NodePath = ^"Box/List"
## The `Label` of the description of the row under the cursor, and of the
## prompt while a key is awaited.
@export var description: NodePath = ^"Box/Description"
## The width of each cell's column.
@export var cell_width := 48

@export_group("Texts")
@export var reset_text := "wg.controls.reset"
@export var reset_help_text := "wg.controls.reset_help"
@export var reset_ask_text := "wg.controls.reset_ask"
@export var press_text := "wg.controls.press"
@export var no_pad_text := "wg.controls.no_pad"
@export var escape_ask_text := "wg.controls.escape_ask"
@export var escape_cancel_text := "wg.controls.escape_cancel"
@export var escape_use_text := "wg.controls.escape_use"
## Asked for a key another row has; `{action}` is that row's name.
@export var taken_text := "wg.controls.taken"
## Said for a key a needed action would lose its last of; `{action}`.
@export var needed_text := "wg.controls.needed"

var controls: WgControlsService
var dialogue: WgDialogueService
var texts: WgTextsService
## The rows shown, the controls' (`rows()`); Reset comes after them.
var rows: Array[Dictionary] = []
## The row under the cursor; `rows.size()` is Reset.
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
		move_to(wrapi(row - 1, 0, rows.size() + 1), cell)
	elif dialogue.is_action(event, "down"):
		move_to(wrapi(row + 1, 0, rows.size() + 1), cell)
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
	return row >= rows.size()


## The cursor on row `at_row`, cell `at_cell`.
func move_to(at_row: int, at_cell: int) -> void:
	row = clampi(at_row, 0, rows.size())
	cell = clampi(at_cell, 0, PAD_CELL)
	_show_cursor()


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


## Draws every row and Reset: the engine's fills its `Tree`.
func _show_rows() -> void:
	var tree := get_node_or_null(list) as Tree
	if tree == null:
		return
	tree.clear()
	var root := tree.create_item()
	for at in rows.size() + 1:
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
		_ask_reset()
		return
	if cell == PAD_CELL and not has_joypad.call():
		_say(texts.label(no_pad_text))
		return
	waiting = true
	_show_waiting(true)


## A key while one is awaited: Escape asks on a key cell and cancels on the
## pad cell; the input a cell takes goes there.
func _capture(event: InputEvent) -> void:
	var key := event as InputEventKey
	var escape := (
		key != null and key.pressed and not key.echo and WgControlsService._code(key) == KEY_ESCAPE
	)
	if cell == PAD_CELL:
		if escape:
			_stop_waiting()
		elif WgControlsService.takes(event, true):
			_stop_waiting()
			_assign(event)
		return
	if not WgControlsService.takes(event, false):
		return
	if escape:
		_ask_escape(event)
		return
	_stop_waiting()
	_assign(event)


func _stop_waiting() -> void:
	waiting = false
	_show_waiting(false)


## Puts `event` in the cell under the cursor, after asking if another row
## has it; refused, said, when that row needs it.
func _assign(event: InputEvent) -> void:
	var action := selected()
	var owner := controls.owner_of(event, action)
	if not owner.is_empty():
		var owner_name := texts.label(str(_row_of(owner)["name"]))
		if controls.would_empty(owner, event):
			_say(texts.label(needed_text, {"action": owner_name}))
			return
		_busy = true
		var yes := await dialogue.confirm(texts.label(taken_text, {"action": owner_name}))
		_busy = false
		if not yes or is_closed():
			return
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


func _ask_reset() -> void:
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


func _show_row(at: int) -> void:
	for at_cell in PAD_CELL + 1:
		_show_cell(at, at_cell)


func _row_of(action: String) -> Dictionary:
	for found in rows:
		if str(found["action"]) == action:
			return found
	return {"name": action}
