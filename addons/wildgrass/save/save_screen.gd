## Saves the game, asking in the message box: which file (when the config
## lets the game write in any), whether to save, whether to overwrite a game
## already there. A summary of the game shows in a corner meanwhile. The
## engine's scene uses Godot's default theme; a game points
## `wildgrass/screens/save` to its own.
##
## `Wildgrass.screens.open(&"save")`; arguments: `save`, `dialogue`, `texts`,
## the services (the engine's).
class_name WgSaveScreen
extends WgScreen

## Emitted once, before the screen closes: true if the game was written.
signal done(saved: bool)

const _Save := preload("res://addons/wildgrass/save/save.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

@export_group("Nodes")
## The `Label` of where the game is: its zone, else its map.
@export var place: NodePath = ^"Summary/Margin/Box/Place"
## The `Label` of the play time.
@export var time: NodePath = ^"Summary/Margin/Box/Time"

@export_group("Texts")
@export_multiline var save_text := "wg.save.question"
@export_multiline var overwrite_text := "wg.save.overwrite"
@export_multiline var saved_text := "wg.save.saved"
@export_multiline var failed_text := "wg.save.failed"
## Asked when the game may be written in any file.
@export_multiline var file_text := "wg.save.which_file"
## A file holding a game; `{slot}`, `{place}`, `{time}`.
@export var file_choice := "wg.save.file_choice"
## A free file; `{slot}`.
@export var new_file_choice := "wg.save.new_file_choice"
@export var cancel_choice := "wg.cancel"
## Seconds the saved text stays, then the screen closes by itself.
@export var saved_seconds := 1.0

@export_group("Steps")
## True: "Would you like to save the game?" before writing.
@export var ask_to_save := true
## True: a file holding a game is written over only once the player agrees.
@export var ask_to_overwrite := true
## True: "The game was saved." once written; false: the screen closes at
## once (a failure is always said).
@export var say_saved := true

var save: _Save
var dialogue: _Dialogue
var texts: _Texts


func _on_open(_args: Dictionary) -> void:
	save = services.save
	dialogue = services.dialogue
	texts = services.texts
	if save == null or dialogue == null or texts == null:
		push_error("save screen: no save, dialogue or texts service")
		close()
		return
	var summary: Variant = save.summary_now()
	_show_summary(summary if summary is Dictionary else {})
	_run.call_deferred()


## Where a game is and how long it was played, as a card shows them: the
## zone's name (its label read through `texts`), else the zone, else the map.
static func describe(summary: Dictionary, texts: _Texts = null) -> Dictionary:
	var where := str(summary.get("place", ""))
	if not where.is_empty() and texts != null:
		where = texts.label(where)
	if where.is_empty() or texts == null:
		where = str(summary.get("zone", ""))
	if where.is_empty():
		where = str(summary.get("map", ""))
	var seconds := int(float(summary.get("seconds", 0.0)))
	return {"place": where, "time": "%d:%02d" % [seconds / 3600, (seconds / 60) % 60]}


func _run() -> void:
	if is_closed():
		return
	var target := await _choose_file(save.slot if save.slot > 0 else save.first_empty())
	if target <= 0 or is_closed():
		_end(false)
		return
	if ask_to_save and not await _confirm(save_text):
		_end(false)
		return
	if ask_to_overwrite and save.has(target) and not await _confirm(overwrite_text):
		_end(false)
		return
	var written := save.write(target)
	if written and not say_saved:
		_end(true)
		return
	await _tell(saved_text if written else failed_text, written)
	_end(written)


## Asks `text` (a key), yes or no: true for yes, cancel saying no. In the
## message box; a game's screen may ask its own way.
func _confirm(text: String) -> bool:
	return await dialogue.confirm(text)


## Says `text` (a key): the game written (`written`), for `saved_seconds`,
## no key hurrying it; else until read. In the message box; a game's screen
## may say it its own way.
func _tell(text: String, written: bool) -> void:
	await dialogue.say(text, {"locked": written, "auto": saved_seconds if written else 0.0})


## The file to write, 0 to write none: `current`, the game's (else the
## first free one), or, when the game may be written in any, the one asked
## for (`_ask_file()`). A game's screen may show its own choice here.
func _choose_file(current: int) -> int:
	if save.config().save_anywhere:
		return await _ask_file(current)
	return current


## The file chosen in the message box, 0 if cancelled.
func _ask_file(current: int) -> int:
	var shown := save.slots()
	var choices: Array = []
	for number in shown:
		var summary := save.summary(number)
		var values := describe(summary, texts)
		values["slot"] = number
		choices.append(
			texts.label(
				new_file_choice if summary.is_empty() or summary.has("damaged") else file_choice,
				values
			)
		)
	choices.append(cancel_choice)
	var picked := await dialogue.ask(file_text, choices, {"default": maxi(shown.find(current), 0)})
	return shown[picked] if picked >= 0 and picked < shown.size() else 0


func _show_summary(summary: Dictionary) -> void:
	var shown := describe(summary, texts)
	var place_label := get_node_or_null(place) as Label
	if place_label != null:
		place_label.text = shown["place"]
	var time_label := get_node_or_null(time) as Label
	if time_label != null:
		time_label.text = shown["time"]


func _end(saved: bool) -> void:
	if is_closed():
		return
	done.emit(saved)
	close()
