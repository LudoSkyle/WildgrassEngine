## The options: a row per option shown, its name and value, and the
## description of the one under the cursor. Up and down move, stopping at the
## ends; left and right change the value, applied at once, kept as the screen
## closes (each step of a slider written, the file was written again and
## again); confirm on an entry opens its screen (the controls); cancel
## closes it. A key that changes nothing makes no sound, a
## value that cannot change plays the `buzzer`. The engine's scene uses
## Godot's default theme; a game points `wildgrass/screens/options` to its
## own, and a look draws the rows through `_show_rows()`, `_show_value()` and
## `_show_cursor()`.
##
## `Wildgrass.screens.open(&"options")`; arguments: `options`, `dialogue`,
## `texts`, the services (the engine's).
class_name WgOptionsScreen
extends WgScreen

const _Options := preload("res://addons/wildgrass/options/options.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

@export_group("Nodes")
## The `Tree` of the options: their names, then their values.
@export var list: NodePath = ^"Box/List"
## The `Label` of the description of the option under the cursor.
@export var description: NodePath = ^"Box/Description"
## The width of the values' column.
@export var value_width := 110

@export_group("Texts")
## Said in the frame chosen when confirm is pressed on `message_frame`;
## empty: the frame's name, as Studio says it.
@export_multiline var frame_sample_text := "wg.options.frame_sample"

var options: _Options
var dialogue: _Dialogue
var texts: _Texts
## The ids of the options shown, in order.
var rows: Array[StringName] = []
## The index of the row under the cursor.
var cursor := 0
## True once a value changed: written as it closes.
var _changed := false


func _on_open(_args: Dictionary) -> void:
	options = services.options
	dialogue = services.dialogue
	texts = services.texts
	if options == null or dialogue == null or texts == null:
		push_error("options screen: no options, dialogue or texts service")
		close()
		return
	var tree := get_node_or_null(list) as Tree
	if tree != null and tree.columns > 1:
		tree.set_column_expand(1, false)
		tree.set_column_custom_minimum_width(1, value_width)
	if tree != null:
		_Pointer.listen_rows(tree, point_at, click_on)
	texts.language_changed.connect(_on_language_changed)
	refresh()


func _on_close() -> void:
	if texts != null and texts.language_changed.is_connected(_on_language_changed):
		texts.language_changed.disconnect(_on_language_changed)
	if _changed and options != null:
		options.write()


func _on_input(event: InputEvent) -> bool:
	if dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "confirm"):
		if not _sample() and not _open_entry():
			take_quietly()
	elif dialogue.is_action(event, "up"):
		_move(-1)
	elif dialogue.is_action(event, "down"):
		_move(1)
	elif dialogue.is_action(event, "left"):
		_change(-1)
	elif dialogue.is_action(event, "right"):
		_change(1)
	else:
		return false
	return true


## The pointer over row `at`: the cursor there, with its sound (feature 45).
func point_at(at: int) -> void:
	if at == cursor or not _pointable(at):
		return
	cursor = at
	_show_cursor()
	_play(&"cursor")


## A click on row `at`: the cursor there, then confirm, as its key: the
## frame's sample, or the screen it opens, with the confirm sound; on any
## other option nothing more, silently.
func click_on(at: int) -> void:
	if not _pointable(at):
		return
	if at != cursor:
		cursor = at
		_show_cursor()
	if _sample() or _open_entry():
		_play(&"confirm")


## The wheel and the right button reach the options as keys.
func _takes_pointer_keys() -> bool:
	return true


func _pointable(at: int) -> bool:
	return not is_closed() and at >= 0 and at < rows.size()


func _play(role: StringName) -> void:
	if services != null and services.audio != null:
		services.audio.play(role)


## The id of the option under the cursor.
func selected() -> StringName:
	return rows[cursor] if cursor < rows.size() else &""


## Writes the rows again: the options shown, their names and values.
func refresh() -> void:
	rows = options.shown()
	cursor = clampi(cursor, 0, maxi(rows.size() - 1, 0))
	_show_rows()
	_show_cursor()


## The name of option `id`, in words.
func name_of(id: StringName) -> String:
	return texts.label(str(options.option(id).get("name", id)))


## The value of option `id`, in words.
func value_text_of(id: StringName) -> String:
	return texts.label(options.text_of(id))


## The description of option `id`, in words.
func description_of(id: StringName) -> String:
	return texts.label(str(options.option(id).get("description", "")))


## Draws every row (`rows`): the engine's fills its `Tree`.
func _show_rows() -> void:
	var tree := get_node_or_null(list) as Tree
	if tree != null:
		tree.clear()
		var root := tree.create_item()
		for id in rows:
			var row := tree.create_item(root)
			row.set_text(0, name_of(id))
			if tree.columns > 1:
				row.set_text(1, value_text_of(id))
				row.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)


## Draws row `at`'s value again, its option changed: only that row, as the
## reference updates one button.
func _show_value(at: int) -> void:
	var tree := get_node_or_null(list) as Tree
	if tree != null and tree.columns > 1 and at < tree.get_root().get_child_count():
		tree.get_root().get_child(at).set_text(1, value_text_of(rows[at]))


## Shows the cursor on its row and that option's description.
func _show_cursor() -> void:
	var tree := get_node_or_null(list) as Tree
	if tree != null and cursor < rows.size():
		var row := tree.get_root().get_child(cursor)
		row.select(0)
		tree.scroll_to_item(row)
	var shown := get_node_or_null(description) as Label
	if shown != null:
		shown.text = description_of(selected()) if not rows.is_empty() else ""


## The cursor moved by `step`; at an end, nothing, without a sound.
func _move(step: int) -> void:
	var next := clampi(cursor + step, 0, maxi(rows.size() - 1, 0))
	if rows.is_empty() or next == cursor:
		take_quietly()
		return
	cursor = next
	_show_cursor()


## The next value, round the values; a slider stops at its ends, where the
## `buzzer` plays instead.
func _change(step: int) -> void:
	var id := selected()
	if id.is_empty() or not options.opens(id).is_empty():
		take_quietly()
		return
	var values := options.values_of(id)
	var at := values.find(options.value(id))
	var next := (
		clampi(at + step, 0, values.size() - 1)
		if options.option(id).get("slider", false)
		else wrapi(at + step, 0, values.size())
	)
	if next == at:
		take_quietly()
		if services != null and services.audio != null:
			services.audio.play(&"buzzer")
		return
	options.set_value(id, values[next], false)
	_changed = true
	# A language changed writes every row again (`_on_language_changed`).
	_show_value(cursor)


## On `message_frame`, a message in the frame chosen, already applied: the
## sample text, or the frame's name. False on another option.
func _sample() -> bool:
	if selected() != &"message_frame":
		return false
	dialogue.say(
		frame_sample_text if not frame_sample_text.is_empty() else value_text_of(selected())
	)
	return true


## On an entry that opens a screen (the controls), that screen, over this
## one. False on an option.
func _open_entry() -> bool:
	var opened := options.opens(selected())
	if opened.is_empty() or services == null or services.screens == null:
		return false
	services.screens.open(opened)
	return true


func _on_language_changed(_code: String) -> void:
	refresh()
