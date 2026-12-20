## Choosing the move a Pokémon forgets for a new one (feature 29): the
## Pokémon's name, the move under the cursor's type, category, power,
## accuracy and description, the new move, and the four known in a grid,
## as the reference shows them. `Wildgrass.party.teach()` opens it and asks
## the questions; `choose()` waits for the player. The engine's scene uses
## Godot's default theme; a game points `wildgrass/screens/move_teaching`
## to its own.
##
## `Wildgrass.screens.open(&"move_teaching", {pokemon, move})`: the
## Pokémon, the new move's id; `maker` (its moves), `texts`, `dialogue`,
## `audio`, `types`, the services (the engine's).
class_name WgMoveTeachingScreen
extends WgScreen

## The player chose (0 to 3: a known move; -1: the new one, or cancel).
signal chosen(index: int)

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## The new move's place among the cursor's: the four known are 0 to 3.
const NEW := 4

@export_group("Texts")
@export var new_text := "wg.teach.new"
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
## The move under the cursor: `Type`, `Category`, `Power`, `Accuracy` and
## `Description` labels.
@export var info: NodePath = ^"Panel/Rows/Info"
## The new move: `Label`, `Name`, `Type`, `Pp`.
@export var new_move: NodePath = ^"Panel/Rows/New"
## The four known, each `Name`, `Type`, `Pp`.
@export var known: NodePath = ^"Panel/Rows/Known"

var texts: _Texts
var dialogue: _Dialogue
var audio: WgAudioService
var types: WgTypesService
var maker: WgPokemonService
var pokemon: WgPokemon
var move: StringName = &""
## The cursor: 0 to 3 a known move, `NEW` the new one.
var cursor := NEW
## The known move marked to forget, -1 if none.
var marked := -1
## True while `choose()` waits.
var choosing := false


func _on_open(args: Dictionary) -> void:
	texts = services.texts
	dialogue = services.dialogue
	audio = services.audio
	types = services.types
	maker = services.pokemon
	pokemon = args.get("pokemon")
	move = StringName(str(args.get("move", "")))
	if pokemon == null or maker == null or maker.move_of(move) == null:
		close()
		return
	for at in WgPokemon.MOVES + 1:
		var row := _pointer_row(at)
		if row != null:
			_Pointer.listen(row, point_at.bind(at), click_on.bind(at))
	refresh()


## Waits for the player to choose: the index of a known move, or -1 for the
## new one or cancel.
func choose() -> int:
	choosing = true
	var picked: int = await chosen
	return picked


## The pointer over place `at` (0 to 3 a known move, `NEW` the new one):
## the cursor there, with its sound (feature 45).
func point_at(at: int) -> void:
	if not _pointable(at) or at == cursor:
		return
	cursor = at
	refresh()
	_play(&"cursor")


## A click on place `at`: the cursor there, then chosen, as confirm.
func click_on(at: int) -> void:
	if not _pointable(at):
		return
	if at != cursor:
		cursor = at
		refresh()
	_play(&"confirm")
	_pick(-1 if at == NEW else at)


## The wheel and the right button reach it as keys while it waits.
func _takes_pointer_keys() -> bool:
	return true


## Place `at`'s row, which the pointer reads: `NEW` the new move's; a look
## gives its own.
func _pointer_row(at: int) -> Control:
	var path := String(new_move) if at == NEW else String(known) + "/Move%d" % at
	return get_node_or_null(path) as Control


## While it waits, on the new move or a known one.
func _pointable(at: int) -> bool:
	return choosing and not is_closed() and (at == NEW or at < pokemon.moves.size())


func _play(role: StringName) -> void:
	if audio != null:
		audio.play(role)


## Marks known move `index` to forget (green), -1 for none.
func mark(index: int) -> void:
	marked = index
	refresh()


## The move chosen may not be forgotten: the buzzer alone, back to choosing.
func refuse() -> void:
	take_quietly()
	if audio != null:
		audio.play(&"buzzer")


## Shows the Pokémon, the moves and the one under the cursor.
func refresh() -> void:
	_set_text(pokemon_name, _label(pokemon.display_name()))
	var shown := move if cursor == NEW else pokemon.moves[cursor].move
	_show_info(maker.move_of(shown))
	var fresh: WgMove = maker.move_of(move)
	_set_text(String(new_move) + "/Label", _label(new_text))
	_set_text(String(new_move) + "/Name", _label(fresh.name))
	_set_text(String(new_move) + "/Type", _type_name(fresh.type))
	_set_text(String(new_move) + "/Pp", "%d %s" % [fresh.pp, _label(pp_text)])
	for at in WgPokemon.MOVES:
		var slot: WgMoveSlot = pokemon.moves[at] if at < pokemon.moves.size() else null
		var found: WgMove = maker.move_of(slot.move) if slot != null else null
		_set_text(String(known) + "/Move%d/Name" % at, _label(found.name) if found != null else "")
		_set_text(
			String(known) + "/Move%d/Type" % at, _type_name(found.type) if found != null else ""
		)
		_set_text(
			String(known) + "/Move%d/Pp" % at,
			"%d/%d %s" % [slot.pp, slot.max_pp, _label(pp_text)] if slot != null else ""
		)
	_show_cursor()


## The cursor and the mark as the engine's scene shows them: a row's
## colour. A game's scene draws its own.
func _show_cursor() -> void:
	for at in WgPokemon.MOVES + 1:
		var row := (
			get_node_or_null(String(new_move) if at == NEW else String(known) + "/Move%d" % at)
			as CanvasItem
		)
		if row != null:
			row.modulate = (
				Color(0.4, 1, 0.4)
				if at == marked
				else (Color(1, 1, 0.6) if at == cursor else Color.WHITE)
			)


func _show_info(shown: WgMove) -> void:
	if shown == null:
		return
	var row := String(info)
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


func _type_name(type: StringName) -> String:
	var found: WgType = types.find(type) if types != null else null
	return _label(found.name) if found != null else String(type).capitalize()


func _on_input(event: InputEvent) -> bool:
	if not choosing or dialogue == null:
		return true
	var before := cursor
	if dialogue.is_action(event, "up"):
		cursor = NEW if cursor in [0, 1] else (cursor - 2 if cursor in [2, 3] else cursor)
	elif dialogue.is_action(event, "down"):
		cursor = 0 if cursor == NEW else (cursor + 2 if cursor in [0, 1] else cursor)
	elif dialogue.is_action(event, "left"):
		cursor = cursor - 1 if cursor in [1, 3] else cursor
	elif dialogue.is_action(event, "right"):
		cursor = cursor + 1 if cursor in [0, 2] else cursor
	elif dialogue.is_action(event, "confirm"):
		_pick(-1 if cursor == NEW else cursor)
		return true
	elif dialogue.is_action(event, "cancel"):
		_pick(-1)
		return true
	if cursor != NEW and cursor >= pokemon.moves.size():
		cursor = before
	if cursor != before:
		refresh()
	else:
		take_quietly()
	return true


func _pick(index: int) -> void:
	choosing = false
	chosen.emit(index)


func _set_text(path: String, text: String) -> void:
	var found := get_node_or_null(path) as Label
	if found != null:
		found.text = text


func _label(text: String) -> String:
	return texts.label(text) if texts != null else text
