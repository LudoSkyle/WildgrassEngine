## The party screen (feature 25): a place per Pokémon, two columns, the
## right one lower, as the reference lays them. Up and down go a column,
## left and right a place, round the party. Confirm asks, in the message box,
## what to do with the Pokémon under the cursor: use one of its moves on the
## map, see its summary, move it, give it an item or take its own. The
## party config's `move` and `move_item` keys start moving a Pokémon or a
## held item. Cancel goes back a step, then closes. The engine's scene uses
## Godot's default theme; a game points `wildgrass/screens/party` to its own.
##
## `Wildgrass.screens.open(&"party")`; arguments: `mode`: `menu` (the
## default), `choose` (one Pokémon: Select closes with it as `chosen`),
## `give` (the bag's Give: Give hands `item` to a Pokémon, then closes with
## it as `chosen`), `use` (the bag's Use of `item`, an item that works on a
## Pokémon: Use on one it helps closes with it as `chosen` and how many
## were used up as `used`) or `team` (a team of `count` Pokémon, 1 to 6, entered and
## withdrawn, none of the `excluded` species: validated with `count`, it
## closes with it as `team`) or `battle` (a Pokémon sent into the battle,
## feature 33: Switch closes with it as `chosen`, refused for any while
## the one switching out is `trapped`, for an egg, one fainted or the one
## already `out` (a double's `outs`), its index) or `battle_item` (the
## bag's item used in a battle, feature 33: each Pokémon's note from
## `refusal`, `func(index) -> String`, the battle's; Confirm on one it can
## take closes with it as `chosen`, and for an item that asks a move
## (`asks_move`) the move of `battle_moves`, `func(index) ->
## Array[WgMoveSlot]`, chosen on the summary, as `chosen_move`; nothing is
## used here, the battle uses it; in both, the battle's own Pokémon,
## `fighting`, are shown in place of the party's) or `fuse` (as the reference's absofusion:
## Confirm picks a Pokémon of species `base`, then one of the `partners`
## species to fuse into it, `fuse()` of the party; closes once fused) or
## `separate` (Confirm on a fused Pokémon of species `base` separates it,
## `separate()` of the party; closes once separated); `leave` (true): false,
## cancel does not close; `pokemon` (the `choose`, `team`, `use` and
## `give` modes): 1 to 6 Pokémon shown in place of the party's, `chosen`
## the index among them; `party`, `bag`, `dialogue`, `texts`, `items`, `moves`, `audio`,
## `screens`, the services (the engine's). Closed on a move used on the
## map, `used_move` is its common event and `chosen` the Pokémon's index;
## on a move whose work runs on the map (`WgFieldMoves`, feature 42),
## `used_call` is that work. The `team`, `fuse` and `separate` modes' work
## is `party_screen_modes.gd`'s; where the cursor goes, `party_screen_cursor.gd`'s;
## the menu of a Pokémon, `party_screen_menu.gd`'s; held items,
## `party_screen_held_items.gd`'s; the `use` and `battle_item` modes' items,
## `party_screen_item_use.gd`'s.
class_name WgPartyScreen
extends WgScreen

## Another Pokémon picked (`pick_other()`): its index, -1 if cancelled.
signal other_picked(at: int)

## Where the screen stands: looking, or moving a Pokémon or an item (picking
## the first, then the second).
enum Step { NORMAL, MOVE_WHICH, MOVE_WHERE, ITEM_WHICH, ITEM_WHERE, OTHER }

const _Party := preload("res://addons/wildgrass/party/party.gd")
const _Bag := preload("res://addons/wildgrass/bag/bag.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Items := preload("res://addons/wildgrass/bag/items.gd")
const _Moves := preload("res://addons/wildgrass/pokemon/moves.gd")
const _ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const _Cursor := preload("res://addons/wildgrass/party/party_screen_cursor.gd")
const _Modes := preload("res://addons/wildgrass/party/party_screen_modes.gd")
const _Menu := preload("res://addons/wildgrass/party/party_screen_menu.gd")
const _HeldItems := preload("res://addons/wildgrass/party/party_screen_held_items.gd")
const _ItemUse := preload("res://addons/wildgrass/party/party_screen_item_use.gd")

@export_group("Nodes")
## The `Control` the places go in.
@export var places: NodePath = ^"Places"
## Put over the place under the cursor.
@export var cursor: NodePath = ^"Cursor"
## The `Label` that says what the player is asked; hidden when nothing is.
@export var prompt: NodePath = ^"Prompt"
## The `Label` of the keys and what they do.
@export var keys: NodePath = ^"Keys"
## A place: a `WgPartyPlace`.
@export var place_scene: PackedScene = preload("res://addons/wildgrass/party/party_place.tscn")
## Where each place stands, in order: the reference's layout.
@export var positions: Array[Vector2] = [
	Vector2(2, 4),
	Vector2(162, 28),
	Vector2(2, 68),
	Vector2(162, 92),
	Vector2(2, 132),
	Vector2(162, 156)
]

@export_group("Texts")
## Asked with the choices; `{pokemon}` is its name.
@export_multiline var selected_text := "wg.party.selected"
@export var summary_choice := "wg.party.summary"
@export var move_choice := "wg.party.move"
@export var give_choice := "wg.party.give"
@export var take_choice := "wg.party.take"
@export var cancel_choice := "wg.cancel"
@export var move_which_text := "wg.party.move_which"
@export var move_where_text := "wg.party.move_where"
@export var item_which_text := "wg.party.move_item_which"
@export var item_where_text := "wg.party.move_item_where"
## `{pokemon}`, `{item}`.
@export_multiline var given_text := "wg.party.given"
## `{pokemon}`, `{item}` (taken), `{item2}` (given).
@export_multiline var swapped_text := "wg.party.swapped_item"
## `{pokemon}`, `{item}`.
@export_multiline var taken_text := "wg.party.taken"
@export_multiline var egg_text := "wg.party.egg_holds_nothing"
@export var keys_text := "wg.party.keys"
## The keys when the screen can't be left (`leave` false): no cancel.
@export var forced_keys_text := "wg.party.keys_forced"
## Asked while choosing (`choose`, `team`).
@export var choose_text := "wg.party.choose"
## The line while choosing who holds the bag's item (the `give` mode).
@export var give_to_text := "wg.party.give_to"
## The `use` mode: its line, each place's note, its choice, a move's.
@export var use_on_text := "wg.party.use_on"
@export var able_text := "wg.party.able"
@export var unable_text := "wg.party.unable"
@export var use_choice := "wg.party.use"
@export_multiline var no_effect_text := "wg.bag.no_effect"
## Asked for a PP item in a battle (feature 33).
@export var which_move_text := "wg.party.which_move_pp"
@export var select_choice := "wg.party.select"
@export var enter_choice := "wg.party.enter"
@export var withdraw_choice := "wg.party.withdraw"
@export var validate_choice := "wg.party.validate"
## The `battle` mode: its choice, and why a Pokémon cannot be sent:
## `{pokemon}` the one held in, already in the battle, fainted; an egg.
@export var switch_choice := "wg.party.switch"
@export var trapped_text := "wg.party.trapped"
@export var in_battle_text := "wg.party.in_battle"
@export var no_energy_text := "wg.party.no_energy"
@export var egg_battle_text := "wg.party.egg_cannot_battle"
## A place's note in a team: not in it, its species excluded, its rank.
@export var not_entered_text := "wg.party.not_entered"
## The `fuse` and `separate` modes: a Pokémon that can't be fused or
## separated; which to fuse with; the second one refused: not of the
## `partners`, or the first again; fainted; an egg; the party full to
## separate; done, `{pokemon}` the first's name.
@export_multiline var unfit_text := "wg.party.no_effect"
@export var fuse_which_text := "wg.party.fuse_which"
@export_multiline var cannot_fuse_text := "wg.party.cannot_fuse"
@export_multiline var fainted_fuse_text := "wg.party.cannot_fuse_fainted"
@export_multiline var egg_fuse_text := "wg.party.cannot_fuse_egg"
@export_multiline var no_room_text := "wg.party.no_room_to_separate"
@export_multiline var changed_form_text := "wg.party.changed_form"
@export var banned_text := "wg.party.banned"
@export var rank_texts: Array[String] = [
	"wg.party.rank_first",
	"wg.party.rank_second",
	"wg.party.rank_third",
	"wg.party.rank_fourth",
	"wg.party.rank_fifth",
	"wg.party.rank_sixth"
]
## Said validating a team short of `count`, one a count from 1.
@export var needs_texts: Array[String] = [
	"wg.party.needs_one",
	"wg.party.needs_two",
	"wg.party.needs_three",
	"wg.party.needs_four",
	"wg.party.needs_five",
	"wg.party.needs_six"
]
## Said entering one more than `count`, one a count from 1.
@export var no_more_texts: Array[String] = [
	"wg.party.no_more_one",
	"wg.party.no_more_two",
	"wg.party.no_more_three",
	"wg.party.no_more_four",
	"wg.party.no_more_five"
]

var party: _Party
var bag: _Bag
var dialogue: _Dialogue
var texts: _Texts
var items: _Items
var moves: _Moves
## The audio service (`Wildgrass.audio`): any object answering it.
var audio: WgAudioService
var screens: _ScreenRegistry
var mode: StringName = &"menu"
## In the `give` mode, the item to hand over; in the `use` mode, to use.
var item: StringName = &""
## In the `use` mode, how many items were used up.
var used := 0
## The place under the cursor.
var index := 0
var step := Step.NORMAL
## Closed on a move used on the map: its common event, else 0.
var used_move := 0
## Closed on a move whose work runs on the map: that work, else not valid.
var used_call := Callable()
## In the `choose` mode: the move the one chosen will be taught, each place
## noting whether its Pokémon can learn it, or knows it; empty: no note.
## `anyone`: any but an egg can, its form learning it or not.
var lesson: StringName = &""
var anyone := false
## The index of the Pokémon chosen, -1 if none.
var chosen := -1
## In the `battle_item` mode: the move chosen for an item that asks one,
## -1 if none.
var chosen_move := -1
## In the `battle_item` mode: why the item cannot be used on a Pokémon,
## `func(index: int) -> String`; its moves in the battle, `func(index: int)
## -> Array[WgMoveSlot]`; and whether it asks a move.
var refusal := Callable()
var battle_moves := Callable()
var asks_move := false
## In the `team` mode: the team, in the order entered; emptied if cancelled.
var team: Array[WgPokemon] = []
## In the `team` mode: how many Pokémon, and the species that can't enter.
var count := 0
var excluded: Array[StringName] = []
## In the `fuse` and `separate` modes: the species fused into, and those
## fused into it.
var base: StringName = &""
var partners: Array[StringName] = []
## In the `fuse` mode: the first Pokémon picked, null until then.
var fusing: WgPokemon = null
## False: cancel does not close.
var leave := true
## In the `battle` mode: the index of the Pokémon in the battle, -1 if none;
## in a double (feature 33, step 8) those of both, `outs`.
var out := -1
var outs: Array[int] = []
## The `battle` mode's Pokémon held in (Wrap), -1 if none: none is sent.
var trapped := -1
## The Pokémon shown instead of the party's: in the `battle` and
## `battle_item` modes the battle's own, in its order (a team chosen, a
## level cap's copies); else those given (`pokemon`). Empty: the party's.
var fighting: Array[WgPokemon] = []

var _places: Array[WgPartyPlace] = []
## The arguments it was opened with: the services it hands on.
var _picked := -1
var _other := -1
var _busy := false


func _on_open(args: Dictionary) -> void:
	party = services.party
	bag = services.bag
	dialogue = services.dialogue
	texts = services.texts
	items = services.items
	moves = services.moves
	audio = services.audio
	screens = services.screens
	if party == null or dialogue == null or texts == null:
		push_error("party screen: no party, dialogue or texts service")
		close()
		return
	mode = StringName(args.get("mode", &"menu"))
	item = StringName(str(args.get("item", "")))
	lesson = StringName(str(args.get("move", "")))
	anyone = bool(args.get("anyone", false))
	leave = bool(args.get("leave", true))
	out = int(args.get("out", -1))
	outs.assign(args.get("outs", [out]))
	trapped = int(args.get("trapped", -1))
	fighting.assign(args.get("fighting", []))
	refusal = args.get("refusal", Callable())
	battle_moves = args.get("battle_moves", Callable())
	asks_move = bool(args.get("asks_move", false))
	base = StringName(str(args.get("base", "")))
	for species: Variant in args.get("partners", []):
		partners.append(StringName(str(species)))
	if mode == &"team":
		count = int(args.get("count", 0))
		for species: Variant in args.get("excluded", []):
			excluded.append(StringName(str(species)))
		if count < 1 or count > 6:
			party.log.error(&"party", "a team of %d Pokémon: from 1 to 6" % count)
			close()
			return
	if args.get("pokemon") != null and not _Modes.show_list(self, args["pokemon"]):
		close()
		return
	if shown().is_empty():
		party.log.warn(&"party", "the party screen opened with no Pokémon")
		close()
		return
	if (
		mode == &"use"
		and (
			items == null
			or items.item(item) == null
			or items.pokemon_use_of(items.item(item)).is_empty()
		)
	):
		party.log.warn(&"party", "the party screen cannot use '%s' on a Pokémon" % item)
		close()
		return
	_build()
	_Modes.show_team(self)
	_ItemUse.show_able(self)
	party.changed.connect(_on_party_changed)
	_set_label(keys, texts.label(keys_text if leave else forced_keys_text))
	_ask_nothing()
	_show_cursor()


func _on_close() -> void:
	if party != null and party.changed.is_connected(_on_party_changed):
		party.changed.disconnect(_on_party_changed)


func _on_input(event: InputEvent) -> bool:
	if _busy:
		return true
	if dialogue.is_action(event, "cancel"):
		_back()
	elif dialogue.is_action(event, "confirm"):
		_confirm()
	elif dialogue.is_action(event, "up"):
		_go(_Cursor.above(index, _places.size()))
	elif dialogue.is_action(event, "down"):
		_go(_Cursor.below(index, _places.size()))
	elif dialogue.is_action(event, "left"):
		_go(wrapi(index - 1, 0, _places.size()))
	elif dialogue.is_action(event, "right"):
		_go(wrapi(index + 1, 0, _places.size()))
	elif _is_key(event, "move"):
		_start(Step.MOVE_WHICH)
	elif _is_key(event, "move_item"):
		_start(Step.ITEM_WHICH)
	else:
		return false
	return true


## The Pokémon shown, in order: the battle's or those given (`fighting`),
## else the party's. Every mode reads them here or by `pokemon_at()`.
func shown() -> Array[WgPokemon]:
	return party.all() if fighting.is_empty() else fighting.duplicate()


## The Pokémon shown at `at`, null past them.
func pokemon_at(at: int) -> WgPokemon:
	var listed := shown()
	return listed[at] if at >= 0 and at < listed.size() else null


## The places, a Pokémon each.
func _build() -> void:
	var holder := get_node_or_null(places)
	if holder == null:
		holder = self
	# Out at once, freed later: a click on one may be rebuilding them.
	for place in _places:
		holder.remove_child(place)
		place.queue_free()
	_places.clear()
	for at in shown().size():
		var place := place_scene.instantiate() as WgPartyPlace
		place.texts = texts
		place.items = items
		_made(place)
		holder.add_child(place)
		if at < positions.size():
			place.position = positions[at]
		place.show_pokemon(pokemon_at(at))
		_Cursor.listen(self, place, at)
		_places.append(place)


## Called on a place made, before it shows its Pokémon: a look gives it what
## it needs.
func _made(_place: WgPartyPlace) -> void:
	pass


## The party changed while open (a Pokémon added, moved or gone): the
## places shown again, the cursor kept within them.
func _on_party_changed() -> void:
	if shown().is_empty():
		close()
		return
	_build()
	_Modes.show_team(self)
	_ItemUse.show_able(self)
	index = mini(index, _places.size() - 1)
	if _picked >= _places.size():
		_reset()
	elif _picked >= 0:
		_places[_picked].picked = true
	_show_cursor()


## The pointer over place `at`: the cursor there.
func point_at(at: int) -> void:
	_Cursor.point_at(self, at)


## A click on place `at`: confirmed there, as the confirm key.
func click_on(at: int) -> void:
	_Cursor.click_on(self, at)


func _takes_pointer_keys() -> bool:
	return true


func _go(at: int) -> void:
	index = at
	_show_cursor()


func _show_cursor() -> void:
	var mark := get_node_or_null(cursor) as Control
	if mark != null and index < _places.size():
		mark.position = _places[index].position - Vector2(1, 1)
		mark.size = _places[index].size + Vector2(2, 2)


func _back() -> void:
	if step != Step.NORMAL:
		_reset()
		return
	if not leave:
		_buzz()
		return
	team.clear()
	close()


func _confirm() -> void:
	match step:
		Step.NORMAL:
			var act: Callable = (
				{
					&"battle_item": _ItemUse.use_in_battle.bind(self),
					&"fuse": _Modes.fuse.bind(self),
					&"separate": _Modes.separate.bind(self),
				}
				. get(mode, Callable())
			)
			if act.is_valid():
				_busy = true
				await act.call()
				_busy = false
			else:
				_ask_what()
		Step.MOVE_WHICH:
			_pick(Step.MOVE_WHERE, move_where_text)
		Step.MOVE_WHERE:
			_swap()
		Step.ITEM_WHICH:
			if pokemon_at(index).held_item.is_empty():
				_buzz()
				return
			_pick(Step.ITEM_WHERE, item_where_text)
		Step.ITEM_WHERE:
			_HeldItems.swap(self)
		Step.OTHER:
			_other = index
			_reset()


## Starts moving a Pokémon or an item: in the menu, with two Pokémon or
## more, as the reference's X and Y.
func _start(wanted: Step) -> void:
	if mode == &"team" and wanted == Step.MOVE_WHICH:
		_busy = true
		await _Modes.validate(self)
		_busy = false
		return
	if mode != &"menu" or step != Step.NORMAL or shown().size() <= 1:
		_buzz()
		return
	step = wanted
	if wanted == Step.ITEM_WHICH:
		_ask(item_which_text)
		_show_items(true)
	else:
		_ask(move_which_text)


func _pick(next: Step, asked: String) -> void:
	_picked = index
	_places[index].picked = true
	step = next
	_ask(asked)


func _swap() -> void:
	if _picked == index:
		_buzz()
		return
	party.swap(_picked, index)
	_reset()


## Back to looking: nothing picked, nothing asked, no item shown.
func _reset() -> void:
	if _picked >= 0 and _picked < _places.size():
		_places[_picked].picked = false
	var was_other := step == Step.OTHER
	_picked = -1
	step = Step.NORMAL
	_show_items(false)
	_ask_nothing()
	if was_other:
		var at := _other
		_other = -1
		other_picked.emit(at)


## Asks `asked` and waits for another Pokémon picked, the one under the
## cursor marked: its index, -1 if cancelled (a move's use, feature 42).
func pick_other(asked: String) -> int:
	_pick(Step.OTHER, asked)
	var was_busy := _busy
	_busy = false
	var at: int = await other_picked
	_busy = was_busy
	return at


## Every place shown again (HP changed by a move's use).
func refresh_places() -> void:
	for place in _places:
		place.refresh()


## Asks what to do with the Pokémon under the cursor, and does it: the
## choices are `party_screen_menu.gd`'s. The wait is the screen's own, so
## that it ends with the screen.
func _ask_what() -> void:
	var menu := _Menu.choices_of(self)
	if menu.is_empty():
		_buzz()
		return
	_busy = true
	var values := {"pokemon": pokemon_at(index).display_name()}
	var picked := await _choose(selected_text, menu["choices"], values, menu["cancel"])
	var acts: Array = menu["acts"]
	if picked >= 0 and picked < acts.size() and (acts[picked] as Callable).is_valid():
		await (acts[picked] as Callable).call()
	_busy = false


## A move's use of the engine's own (`WgFieldMoves`): its test refusing
## says "It won't have any effect.", the menu staying; on the screen, done
## here (it may wait for another Pokémon picked, `pick_other()`); on the
## map, the screen closes with it as `used_call`. The screen's own, so
## that a wait on the screen ends with it.
func _use_field(use: Dictionary) -> void:
	var pokemon := pokemon_at(index)
	if not party.field_moves.can_use(use, pokemon):
		await dialogue.say(no_effect_text)
		return
	var callable: Callable = use["callable"]
	if not use["on_map"]:
		await callable.call(self, pokemon)
		return
	used_call = callable.bind(pokemon)
	chosen = index
	close()


## Gives the Pokémon under the cursor an item chosen in the bag
## (`party_screen_held_items.gd`).
func _give() -> void:
	await _HeldItems.give(self)


## Asks `text` (its placeholders `values`) with `choices`, returning the
## one taken: in the message box (`Wildgrass.dialogue.ask()`). `cancel`, what
## the cancel key answers (the last choice without it). A look asks its own
## way.
func _choose(text: String, choices: Array, values := {}, cancel := -1) -> int:
	var options := {"values": values}
	if cancel >= 0:
		options["cancel"] = cancel
	return await dialogue.ask(text, choices, options)


func _show_items(shown: bool) -> void:
	for place in _places:
		place.show_item(shown)


func _ask(text: String) -> void:
	_set_label(prompt, texts.label(text))
	var node := get_node_or_null(prompt) as CanvasItem
	if node != null:
		node.show()


## Nothing asked of the player: while choosing, which Pokémon.
func _ask_nothing() -> void:
	if mode != &"menu":
		_ask(
			{&"give": give_to_text, &"use": use_on_text, &"battle_item": use_on_text}.get(
				mode, choose_text
			)
		)
		return
	var node := get_node_or_null(prompt) as CanvasItem
	if node != null:
		node.hide()


## The `buzzer` alone: the key refused is taken without its own sound.
func _buzz() -> void:
	take_quietly()
	if audio != null:
		audio.play(&"buzzer")


## True if `event` presses the party config's key `key`, an action of the
## input map (none: never).
func _is_key(event: InputEvent, key: String) -> bool:
	var action := str(party.config().actions.get(key, ""))
	return not action.is_empty() and InputMap.has_action(action) and event.is_action_pressed(action)


func _set_label(path: NodePath, text: String) -> void:
	var node := get_node_or_null(path) as Label
	if node != null:
		node.text = text
