## Reminding a Pokémon of a move (feature 29), as the reference's move
## reminder: the moves `WgPokemon.remindable_moves()` offers, five shown at
## a time, the one under the cursor's type, category, power, accuracy and
## description; confirm teaches it (`Wildgrass.party.teach()`, its
## questions and the move teaching screen), learnt: the screen closes;
## cancel closes it. Left alone three seconds, it asks which move to learn.
## `Wildgrass.party.remind()` opens it. The engine's scene uses Godot's
## default theme; a game points `wildgrass/screens/move_reminder` to its own.
##
## `Wildgrass.screens.open(&"move_reminder", {pokemon, mode})`: the
## Pokémon, which moves (`remindable_moves()`'s `mode`); `maker` (its
## moves), `texts`, `dialogue`, `audio`, `types`, `party`, the services
## (the engine's).
class_name WgMoveReminderScreen
extends WgScreen

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Party := preload("res://addons/wildgrass/party/party.gd")
const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## The moves shown at a time, the cursor kept in the middle as it moves.
const SHOWN := 5
## Ticks (1/60 s) left alone before it asks which move to learn.
const ASK_AFTER := 180

@export_group("Texts")
## Asked after `ASK_AFTER` ticks with no key: `{pokemon}`.
@export var which_text := "wg.reminder.which"
@export var level_text := "wg.summary.level"
@export var pp_text := "wg.summary.pp"
@export var type_text := "wg.summary.type"
@export var category_text := "wg.summary.category"
@export var power_text := "wg.summary.power"
@export var accuracy_text := "wg.summary.accuracy"
@export var none_text := "wg.summary.none"
@export var category_texts: Array[String] = [
	"wg.summary.physical", "wg.summary.special", "wg.summary.status"
]

@export_group("Nodes")
@export var pokemon_name: NodePath = ^"Panel/Rows/Name"
@export var pokemon_level: NodePath = ^"Panel/Rows/Level"
## The moves shown: `Move0` to `Move4`, each `Name`, `Type`, `Pp`.
@export var list: NodePath = ^"Panel/Rows/List"
## The move under the cursor: `Type`, `Category`, `Power`, `Accuracy` and
## `Description` labels.
@export var info: NodePath = ^"Panel/Rows/Info"
## The question asked when left alone.
@export var help: NodePath = ^"Panel/Rows/Help"

var texts: _Texts
var dialogue: _Dialogue
var audio: WgAudioService
var types: WgTypesService
var maker: WgPokemonService
var party: _Party
var pokemon: WgPokemon
var mode := 0
## The moves offered, in order.
var moves: Array[StringName] = []
## The move under the cursor, in `moves`.
var cursor := 0
## The first move shown, in `moves`.
var offset := 0
## True once a move is learnt.
var learnt := false
## True while the move chosen is taught: the keys go to its questions.
var teaching := false
## Ticks with no key, while the question is not asked.
var idle := 0.0


func _on_open(args: Dictionary) -> void:
	texts = services.texts
	dialogue = services.dialogue
	audio = services.audio
	types = services.types
	maker = services.pokemon
	party = services.party
	pokemon = args.get("pokemon")
	mode = int(args.get("mode", 0))
	if pokemon == null or maker == null:
		close()
		return
	moves = pokemon.remindable_moves(mode)
	var rows: Array[Control] = []
	for slot in SHOWN:
		var row := _pointer_row(slot)
		if row != null:
			_Pointer.listen(row, point_at.bind(slot), click_on.bind(slot))
			rows.append(row)
	_Pointer.scroll_at_edges(self, rows, _can_step)
	refresh()


func _process(delta: float) -> void:
	if teaching or is_asking():
		return
	idle += delta * 60.0
	if idle > ASK_AFTER:
		_show_help(true)


## True while it asks which move to learn.
func is_asking() -> bool:
	var found := get_node_or_null(help) as CanvasItem
	return found != null and found.visible


## Shows the Pokémon, the moves shown and the one under the cursor.
func refresh() -> void:
	_set_text(String(pokemon_name), _label(pokemon.display_name()))
	_set_text(String(pokemon_level), "%s %d" % [_label(level_text), pokemon.level])
	for at in SHOWN:
		var row := String(list) + "/Move%d" % at
		var found: WgMove = (
			maker.move_of(moves[offset + at]) if offset + at < moves.size() else null
		)
		_set_text(row + "/Name", _label(found.name) if found != null else "")
		_set_text(row + "/Type", _type_name(found.type) if found != null else "")
		_set_text(row + "/Pp", "%d %s" % [found.pp, _label(pp_text)] if found != null else "")
	_show_info(maker.move_of(moves[cursor]) if cursor < moves.size() else null)
	_set_text(String(help), _label(which_text, {"pokemon": _label(pokemon.display_name())}))
	_show_cursor()


## Moves the cursor to `index`, from the last to the first and back, the
## list following as the reference's: the cursor in its middle, but at its
## ends.
func move_cursor(index: int) -> void:
	if moves.is_empty():
		return
	cursor = posmod(index, moves.size())
	offset = _offset_for(cursor)
	refresh()


## The pointer over the row `slot` of those shown: the cursor on its move,
## with its sound (feature 45); nothing where the list would move under the
## pointer, bringing another row under it: its edges step it
## (`_Pointer.scroll_at_edges`).
func point_at(slot: int) -> void:
	if not _pointable(slot) or offset + slot == cursor or _offset_for(offset + slot) != offset:
		return
	_show_help(false)
	move_cursor(offset + slot)
	_play(&"cursor")


## A click on the row `slot`: the cursor on its move, then taught, as
## confirm.
func click_on(slot: int) -> void:
	if not _pointable(slot):
		return
	_show_help(false)
	move_cursor(offset + slot)
	_play(&"confirm")
	_teach()


## The wheel and the right button reach the reminder as keys.
func _takes_pointer_keys() -> bool:
	return true


## The row `slot` of those shown, which the pointer reads; a look gives its
## own.
func _pointer_row(slot: int) -> Control:
	return get_node_or_null(String(list) + "/Move%d" % slot) as Control


func _pointable(slot: int) -> bool:
	return not teaching and not is_closed() and offset + slot < moves.size()


## The first move shown with the cursor on `index`: the cursor in the
## list's middle, but at its ends, as the reference's.
func _offset_for(index: int) -> int:
	var middle := SHOWN / 2
	if moves.size() <= SHOWN or index <= middle:
		return 0
	return mini(index - middle, moves.size() - SHOWN)


## A step `direction` stays in the list, nothing running.
func _can_step(direction: int) -> bool:
	var at := cursor + direction
	return not teaching and not is_closed() and at >= 0 and at < moves.size()


func _play(role: StringName) -> void:
	if audio != null:
		audio.play(role)


## The cursor as the engine's scene shows it: a row's colour. A game's
## scene draws its own.
func _show_cursor() -> void:
	for at in SHOWN:
		var row := get_node_or_null(String(list) + "/Move%d" % at) as CanvasItem
		if row != null:
			row.modulate = Color(1, 1, 0.6) if offset + at == cursor else Color.WHITE


func _show_info(shown: WgMove) -> void:
	var row := String(info)
	var parts := ["Type", "Category", "Power", "Accuracy", "Description"]
	if shown == null:
		for part: String in parts:
			_set_text(row + "/" + part, "")
		return
	_set_text(row + "/Type", "%s %s" % [_label(type_text), _type_name(shown.type)])
	_set_text(
		row + "/Category",
		"%s %s" % [_label(category_text), _label(category_texts[clampi(shown.category, 0, 2)])]
	)
	_set_text(
		row + "/Power",
		"%s %s" % [_label(power_text), str(shown.power) if shown.power > 0 else _label(none_text)]
	)
	_set_text(
		row + "/Accuracy",
		(
			"%s %s"
			% [
				_label(accuracy_text),
				str(shown.accuracy) if shown.accuracy > 0 else _label(none_text)
			]
		)
	)
	_set_text(row + "/Description", _label(shown.description))


func _show_help(shown: bool) -> void:
	var found := get_node_or_null(help) as CanvasItem
	if found != null:
		found.visible = shown
	idle = 0.0


func _type_name(type: StringName) -> String:
	var found: WgType = types.find(type) if types != null else null
	return _label(found.name) if found != null else String(type).capitalize()


func _on_input(event: InputEvent) -> bool:
	if teaching or dialogue == null:
		return true
	if event.is_pressed():
		_show_help(false)
	if dialogue.is_action(event, "up"):
		move_cursor(cursor - 1)
	elif dialogue.is_action(event, "down"):
		move_cursor(cursor + 1)
	elif dialogue.is_action(event, "confirm"):
		_teach()
	elif dialogue.is_action(event, "cancel"):
		close()
	else:
		take_quietly()
	return true


## Teaches the move under the cursor; learnt, the screen closes. With none
## to offer, the buzzer.
func _teach() -> void:
	if cursor >= moves.size() or party == null:
		take_quietly()
		if audio != null:
			audio.play(&"buzzer")
		return
	teaching = true
	var done := await party.teach(pokemon, moves[cursor])
	teaching = false
	idle = 0.0
	if done:
		learnt = true
		close()


func _set_text(path: String, text: String) -> void:
	var found := get_node_or_null(path) as Label
	if found != null:
		found.text = text


func _label(text: String, values := {}) -> String:
	return texts.label(text, values) if texts != null else text.format(values)
