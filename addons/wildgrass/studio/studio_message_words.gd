## Studio's words for events' scripts that show messages: a message and its
## choices the script waits for, a yes or a no, Studio's system messages by
## name, the player's name asked. The script context extends it, its own
## file being full; its chain holds it between the events' words and the
## overlays'. The Studio layer's; nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_event_words.gd"

const _StudioBag := preload("res://addons/wildgrass/studio/studio_bag.gd")
const _StudioText := preload("res://addons/wildgrass/studio/studio_text.gd")
const _StudioTrainer := preload("res://addons/wildgrass/studio/studio_trainer.gd")

## Studio's system messages (`show_message(:name)`), as the reference's: the
## line of Studio's files each is, `[file, line]` (its `text_get` files
## from 100000).
const SYSTEM_MESSAGES := {
	&"received_pokemon": [8999, 15],
	&"give_nickname_question": [8999, 16],
	&"is_nickname_correct_qesion": [8999, 17],
	&"pokemon_stored_to_box": [8999, 18],
	&"bag_store_item_in_pocket": [100041, 9],
	&"pokemon_shop_unavailable": [9003, 1],
}
## Studio's switch that keeps the player from turning to the event speaking
## (`MSG_Noturn`).
const NO_TURN_SWITCH := &"switch_28"
## The question the naming screen asks the player by default, as the
## reference's (`text_get(43, 0)`).
const NAMING_QUESTION := [43, 0]
## A name's gender and state ending, as the reference's
## `remove_action_state_suffix` reads it: `_m_walk`, `_f_cycle_roll`, `_nb`.
const STATE_SUFFIX := "_(m|f|nb)(.*)$"


## Shows `text` (or the line of Studio's file it names, `"19, 168"`), the
## script waiting until it is read; the player turns to this event first
## unless Studio's switch 28 is on. With `choices`, asks them and returns the
## one taken, from 0; `cancel_type`, the one cancelling takes, from 1, 0 none.
## -1 without a dialogue (logged).
func message(text: Variant, cancel_type := 0, ...choices: Array) -> int:
	return await _message(_studio_text(str(text)), cancel_type, choices)


## Asks `text` with a yes and a no (`yes`, `no` for other words), cancelling
## taking the no; true if the yes is taken.
func yes_no_choice(text: Variant, yes: Variant = null, no: Variant = null) -> bool:
	var choices := [yes if yes != null else "wg.yes", no if no != null else "wg.no"]
	return await message(text, 2, choices[0], choices[1]) == 0


## Shows Studio's system message `name`, as `message()`. `options`, Ruby's
## keyword arguments, give its values: `pokemon` (`pokemon_1`, the second
## one…) a Pokémon's name and nickname, `item` (`item_1`…) an item's name,
## `num1`, `num2`, `num3` (`num1_1`…) a number, `header` a text before it,
## any other key (`"[TEAM]"`) its own token's value. A name it has not:
## logged.
func show_message(name: Variant, options: Variant = {}) -> void:
	var line: Array = SYSTEM_MESSAGES.get(StringName(str(name)), [])
	if line.is_empty():
		_unsupported("show_message of %s" % name)
		return
	var given: Dictionary = options if options is Dictionary else {}
	var shown := _line_text(int(line[0]), int(line[1]))
	var header: Variant = _Character._option(given, "header", null)
	if header != null:
		shown = str(header) + shown
	await _message(shown, 0, [], _values_of(given))


## Asks the player's name on the naming screen, `default_name` to start with,
## `max_char` letters at most, `character_filename`'s sheet beside it; the
## name confirmed is the trainer's. `options`, Ruby's keyword arguments:
## `message`, the question as `[file, line]` of Studio's `text_get` files
## (`[43, 0]`); `set_appearance` (true), the player's look from then
## `character_filename`'s, without its gender and state (`_m_walk`), which
## gives the gender played (`m` a boy, `f` a girl).
func name_player(
	default_name: Variant, character_filename: Variant, max_char: Variant = 12, options := {}
) -> void:
	if max_char is Dictionary:
		options = max_char
		max_char = 12
	var events := _events()
	var screens: WgScreensService = events.walkers.screens if events.walkers != null else null
	var trainer: WgTrainerService = events.trainer
	if screens == null or trainer == null or str(screens.scene_path(&"naming")).is_empty():
		_unsupported("naming the player (no naming screen or trainer)")
		return
	var asked: Variant = _Character._option(options, "message", NAMING_QUESTION)
	var filename := str(character_filename)
	var shown := {
		"name": str(default_name),
		"max": int(max_char),
		"character": _character_sheet(filename),
		"phrase": _asked(asked),
	}
	var screen := screens.open(&"naming", shown) as WgNamingScreen
	if screen == null:
		return
	if not screen.is_closed():
		await screen.closed
	# The gender first: the engine's trainer keeps a name for each.
	if bool(_Character._option(options, "set_appearance", true)):
		var player := _Character.new(events.maps.traveller as WgWalker, events)
		player.set_appearance_set(_without_state(filename, _StudioTrainer.new(events)))
	trainer.name = screen.result


## Says or asks `shown`, as `message()`; `values`, the dialogue's.
func _message(shown: String, cancel_type: int, choices: Array, values := {}) -> int:
	var dialogue: WgDialogueService = _events().dialogue
	if dialogue == null:
		_unsupported("messages (no dialogue)")
		return -1
	await _events().messages.map_shown(self)
	_turn_to_speaker()
	var options := _events().message_options()
	if not values.is_empty():
		options["values"] = values
	if choices.is_empty():
		await dialogue.say(shown, options)
		return 0
	options["cancel"] = cancel_type - 1
	var listed := choices.map(func(choice: Variant) -> String: return _studio_text(str(choice)))
	return int(await dialogue.ask(shown, listed, options))


## The player turned to this event, unless Studio's switch 28 is on.
func _turn_to_speaker() -> void:
	var player := _events().maps.traveller as WgWalker
	if this != null and player != null and not flag(NO_TURN_SWITCH):
		player.turn_toward(this)


## Line `line` of Studio's file `file`, its values left to the dialogue.
func _line_text(file: int, line: int) -> String:
	var texts: WgTextsService = _events().texts
	var key := "dialogs.%d.%d" % [file, line]
	if texts == null:
		return key
	var found := str(texts.translate(key))
	return found if found != key else "{text:%d:%d}" % [file, line]


## The question of the naming screen: `[file, line]` of Studio's `text_get`
## files, else as a text.
func _asked(asked: Variant) -> String:
	if asked is Array and (asked as Array).size() == 2:
		var line: Array = asked
		return ext_text(int(line[0]) + 100000, int(line[1]))
	return _studio_text(str(asked))


## The dialogue's values of `options`, as the reference's `parse_opts`.
func _values_of(options: Dictionary) -> Dictionary:
	var values := {}
	var numbered := RegEx.create_from_string("_([0-9]+)$")
	for key: Variant in options:
		var named := str(key)
		var found := numbered.search(named)
		var index := found.get_string(1).to_int() if found != null else 0
		var given: Variant = options[key]
		if named.begins_with("pokemon"):
			values["pkname_%d" % index] = _species_name(given)
			values["pknick_%d" % index] = _nickname(given)
		elif named.begins_with("item"):
			values["item2_%d" % index] = _item_name(given)
		elif named.begins_with("num1") or named.begins_with("num2") or named.begins_with("num3"):
			values["%s_%d" % [named.left(4), index]] = given
		else:
			values[String(_StudioText.name_of(named))] = str(given)
	return values


func _nickname(pokemon: Variant) -> String:
	var found := _StudioPokemon.engine_of(pokemon)
	return found.display_name() if found != null else str(pokemon)


func _species_name(pokemon: Variant) -> String:
	var found := _StudioPokemon.engine_of(pokemon)
	if found == null:
		return str(pokemon)
	var species := found.species_data()
	return species.name if species != null else String(found.species)


## The name of item `id` (a symbol or Studio's number), its id if unknown.
func _item_name(id: Variant) -> String:
	var events := _events()
	var item := _StudioBag.new(events.bag, events.items, events.story).item_id(id)
	var found: WgItem = events.items.item(item) if events.items != null else null
	return found.name if found != null else String(item)


## The sheet of the game's character `filename`, or null.
static func _character_sheet(filename: String) -> Texture2D:
	var setting := str(ProjectSettings.get_setting("wildgrass/paths/graphics", "res://graphics/"))
	return _Character._sheet(setting.trim_suffix("/") + "/characters/%s.png" % filename)


## `filename` without its gender and state ending, the gender it gives played.
static func _without_state(filename: String, trainer: _StudioTrainer) -> String:
	var found := RegEx.create_from_string(STATE_SUFFIX).search(filename)
	if found == null:
		return filename
	if found.get_string(1) != "nb":
		trainer.define_gender(found.get_string(1) == "f")
	return filename.left(found.get_start())
