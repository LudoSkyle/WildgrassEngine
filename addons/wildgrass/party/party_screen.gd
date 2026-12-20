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
## used here, the battle uses it) or `fuse` (as the reference's absofusion:
## Confirm picks a Pokémon of species `base`, then one of the `partners`
## species to fuse into it, `fuse()` of the party; closes once fused) or
## `separate` (Confirm on a fused Pokémon of species `base` separates it,
## `separate()` of the party; closes once separated); `leave` (true): false,
## cancel does not close; `party`, `bag`, `dialogue`, `texts`, `items`, `moves`, `audio`,
## `screens`, the services (the engine's). Closed on a move used on the
## map, `used_move` is its common event and `chosen` the Pokémon's index;
## on a move whose work runs on the map (`WgFieldMoves`, feature 42),
## `used_call` is that work.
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
	leave = bool(args.get("leave", true))
	out = int(args.get("out", -1))
	outs.assign(args.get("outs", [out]))
	trapped = int(args.get("trapped", -1))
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
	if party.is_empty():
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
	_show_team()
	_show_able()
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
	for at in party.size():
		var place := place_scene.instantiate() as WgPartyPlace
		place.texts = texts
		place.items = items
		_made(place)
		holder.add_child(place)
		if at < positions.size():
			place.position = positions[at]
		place.show_pokemon(party.at(at))
		_Cursor.listen(self, place, at)
		_places.append(place)


## Called on a place made, before it shows its Pokémon: a look gives it what
## it needs.
func _made(_place: WgPartyPlace) -> void:
	pass


## The party changed while open (a Pokémon added, moved or gone): the
## places shown again, the cursor kept within them.
func _on_party_changed() -> void:
	if party.is_empty():
		close()
		return
	_build()
	_show_team()
	_show_able()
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
				{&"battle_item": _use_in_battle, &"fuse": _fuse, &"separate": _separate}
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
			if party.at(index).held_item.is_empty():
				_buzz()
				return
			_pick(Step.ITEM_WHERE, item_where_text)
		Step.ITEM_WHERE:
			_swap_items()
		Step.OTHER:
			_other = index
			_reset()


## Starts moving a Pokémon or an item: in the menu, with two Pokémon or
## more, as the reference's X and Y.
func _start(wanted: Step) -> void:
	if mode == &"team" and wanted == Step.MOVE_WHICH:
		_busy = true
		await _validate()
		_busy = false
		return
	if mode != &"menu" or step != Step.NORMAL or party.size() <= 1:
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


func _swap_items() -> void:
	if _picked == index:
		_buzz()
		return
	var first := party.at(_picked)
	var second := party.at(index)
	var held := first.held_item
	first.held_item = second.held_item
	second.held_item = held
	_places[_picked].refresh()
	_places[index].refresh()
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


## Asks what to do with the Pokémon under the cursor, and does it.
func _ask_what() -> void:
	var pokemon := party.at(index)
	var choices: Array = []
	var acts: Array[Callable] = []
	if mode == &"menu" and not pokemon.is_egg() and moves != null:
		for slot: WgMoveSlot in pokemon.moves:
			if slot == null:
				continue
			var move := moves.find(slot.move)
			var use := party.field_moves.use_of(slot.move) if party.field_moves != null else {}
			if move != null and (move.map_use > 0 or not use.is_empty()):
				choices.append(texts.label(move.name))
				acts.append(
					_use_move.bind(move.map_use) if use.is_empty() else _use_field.bind(use)
				)
	# The engine's choices' ids, for those a game adds (`party.add_choice()`).
	var ids: Array[StringName] = []
	ids.resize(choices.size())
	if screens != null and not screens.scene_path(&"summary").is_empty():
		choices.append(summary_choice)
		acts.append(_summary)
		ids.append(&"summary")
	# A choice that can't be taken isn't shown (the reference greys it).
	if mode == &"menu":
		if party.size() > 1:
			choices.append(move_choice)
			acts.append(_pick.bind(Step.MOVE_WHERE, move_where_text))
			ids.append(&"move")
		if not pokemon.is_egg():
			choices.append(give_choice)
			acts.append(_give)
			ids.append(&"give")
			if not pokemon.held_item.is_empty():
				choices.append(take_choice)
				acts.append(_take)
				ids.append(&"take")
		for added: Dictionary in party.choices(pokemon):
			var at := ids.find(added["before"])
			at = at if at >= 0 and not StringName(added["before"]).is_empty() else ids.size()
			choices.insert(at, added["text"])
			acts.insert(at, (added["callable"] as Callable).bind(pokemon))
			ids.insert(at, added["id"])
	if mode == &"choose":
		choices.push_front(select_choice)
		acts.push_front(_select)
	elif mode == &"give":
		choices.push_front(give_choice)
		acts.push_front(_give_and_close)
	elif mode == &"use":
		choices.push_front(use_choice)
		acts.push_front(_use_on)
	elif mode == &"battle":
		choices.push_front(switch_choice)
		acts.push_front(_send)
	elif mode == &"team":
		var banned := pokemon.species in excluded
		if pokemon in team:
			choices.push_front(withdraw_choice)
			acts.push_front(_withdraw)
		elif not banned:
			choices.push_front(enter_choice)
			acts.push_front(_enter)
		choices.append(validate_choice)
		acts.append(_validate)
	# On the menu and in a battle the reference has no cancel choice: the
	# cancel key answers, none taken.
	var cancel := choices.size()
	if not mode in [&"menu", &"battle"]:
		choices.append(cancel_choice)
		acts.append(Callable())
		cancel = -1
	elif choices.is_empty():
		_buzz()
		return
	_busy = true
	var values := {"pokemon": pokemon.display_name()}
	var picked := await _choose(selected_text, choices, values, cancel)
	if picked >= 0 and picked < acts.size() and acts[picked].is_valid():
		await acts[picked].call()
	_busy = false


## Closes with the Pokémon under the cursor chosen.
func _select() -> void:
	chosen = index
	close()


## Closes with the Pokémon under the cursor sent into the battle, unless one
## is `trapped`, it is an egg, fainted or already there (said, as the reference).
func _send() -> void:
	var pokemon := party.at(index)
	var values := {"values": {"pokemon": pokemon.display_name()}}
	if trapped >= 0 and party.at(trapped) != null:
		await dialogue.say(trapped_text, {"values": {"pokemon": party.at(trapped).display_name()}})
	elif pokemon.is_egg():
		await dialogue.say(egg_battle_text)
	elif not pokemon.is_alive():
		await dialogue.say(no_energy_text, values)
	elif index == out or index in outs:
		await dialogue.say(in_battle_text, values)
	else:
		_select()


## Enters the Pokémon in the team, unless it is full.
func _enter() -> void:
	if team.size() >= count:
		if count - 1 < no_more_texts.size():
			await dialogue.say(no_more_texts[count - 1])
		return
	team.append(party.at(index))
	_show_team()


func _withdraw() -> void:
	team.erase(party.at(index))
	_show_team()


## Closes with the team if it has its count, else says how many are needed.
func _validate() -> void:
	if team.size() < count:
		await dialogue.say(needs_texts[count - 1])
		return
	close()


## The `fuse` mode, as the reference's: the first Pokémon picked of species
## `base`, not fused, fainted nor an egg; then one of the `partners`
## species, not fainted nor an egg, fused into it.
func _fuse() -> void:
	var pokemon := party.at(index)
	if fusing == null:
		if pokemon.species != base or pokemon.is_fused() or pokemon.is_egg() or pokemon.hp <= 0:
			await dialogue.say(unfit_text)
			return
		fusing = pokemon
		await dialogue.say(fuse_which_text)
		_ask(fuse_which_text)
		return
	if pokemon == fusing or pokemon.species not in partners:
		await dialogue.say(cannot_fuse_text)
	elif pokemon.hp <= 0:
		await dialogue.say(fainted_fuse_text)
	elif pokemon.is_egg():
		await dialogue.say(egg_fuse_text)
	else:
		party.fuse(fusing, pokemon)
		await _changed_form(fusing)


## The `separate` mode, as the reference's: a fused Pokémon of species
## `base`, not fainted nor an egg, separated while the party has room.
func _separate() -> void:
	var pokemon := party.at(index)
	if pokemon.species != base or not pokemon.is_fused() or pokemon.is_egg() or pokemon.hp <= 0:
		await dialogue.say(unfit_text)
	elif party.is_full():
		await dialogue.say(no_room_text)
	else:
		party.separate(pokemon)
		await _changed_form(pokemon)


## Says `pokemon` changed form, then closes: the reference says it even
## when its form could not change.
func _changed_form(pokemon: WgPokemon) -> void:
	await dialogue.say(changed_form_text, {"values": {"pokemon": pokemon.display_name()}})
	close()


## Each place's note in the team: its rank, not entered, or banned.
func _show_team() -> void:
	if mode != &"team":
		return
	for at in _places.size():
		var pokemon := party.at(at)
		var note := not_entered_text
		var kind := &"none"
		if pokemon in team:
			note = rank_texts[team.find(pokemon)]
			kind = &"rank"
		elif pokemon.species in excluded:
			note = banned_text
			kind = &"banned"
		_places[at].show_note(texts.label(note), kind)
		_places[at].picked = pokemon in team


## Closes on a move used on the map: its common event runs once the menu
## is shut. The `map_move_usable` filter hook may refuse it (Surf with no
## water ahead, feature 36): "It won't have any effect.", the menu stays.
func _use_move(common_event: int) -> void:
	var hooks := services.hooks if services != null else null
	if (
		hooks != null
		and not bool(hooks.filter(&"map_move_usable", true, [party.at(index), common_event]))
	):
		await dialogue.say(no_effect_text)
		return
	used_move = common_event
	chosen = index
	close()


## A move's use of the engine's own (`WgFieldMoves`): its test refusing
## says "It won't have any effect.", the menu staying; on the screen, done
## here; on the map, the screen closes with it as `used_call`.
func _use_field(use: Dictionary) -> void:
	var pokemon := party.at(index)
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


func _summary() -> void:
	var opened := screens.open(
		&"summary",
		{
			"pokemon": party.at(index),
			"list": party.all(),
			"battle": mode in [&"battle", &"battle_item"]
		}
	)
	if opened != null and not opened.is_closed():
		await opened.closed
	_places[index].refresh()


## Gives the Pokémon an item chosen in the bag, the one it held back in
## the bag, as the reference.
func _give() -> void:
	var pokemon := party.at(index)
	if pokemon.is_egg():
		await dialogue.say(egg_text)
		return
	if bag == null or screens == null:
		return
	var opened := (
		screens.open(&"bag", {"mode": &"hold", "pockets": party.config().hold_pockets})
		as WgBagScreen
	)
	if opened == null:
		return
	if not opened.is_closed():
		await opened.closed
	var chosen_item := opened.result
	if not chosen_item.is_empty():
		await _hand(chosen_item)


## The `give` mode's Give: the bag's item to the Pokémon under the cursor,
## then closed; an egg holds nothing, and the screen stays.
func _give_and_close() -> void:
	if party.at(index).is_egg():
		await dialogue.say(egg_text)
		return
	await _hand(item)
	chosen = index
	close()


## The `use` mode's Use: the item works on the Pokémon under the cursor,
## on a move asked first if it works on one; used up, the screen closes,
## unless the use `stays` and the bag has one more (a TM: another may learn
## it). One it can't help says so, and the screen stays.
func _use_on() -> void:
	var pokemon := party.at(index)
	var found := items.item(item)
	var how := items.pokemon_use_of(found)
	if not _helps(pokemon):
		await dialogue.say(no_effect_text)
		return
	var result: Variant = 0
	if how.has("move_use"):
		var slot := await _ask_move(found, pokemon, how)
		if slot == null:
			return
		result = await (how["move_use"] as Callable).call(found, pokemon, slot)
	else:
		result = await (how["use"] as Callable).call(found, pokemon)
	used += int(result)
	_places[index].refresh()
	if int(result) <= 0:
		return
	chosen = index
	if how.get("stays", false) and _more_held(found):
		_show_able()
		return
	close()


## The `battle_item` mode's choice: refused, said and the screen stays;
## else, a move asked if the item asks one, it closes with the Pokémon.
func _use_in_battle() -> void:
	var refused := str(refusal.call(index)) if refusal.is_valid() else ""
	if not refused.is_empty():
		await dialogue.say(refused, {"values": {"pokemon": party.at(index).display_name()}})
		return
	if asks_move:
		var slots: Array = battle_moves.call(index) if battle_moves.is_valid() else []
		var can := func(at: int) -> bool:
			return (slots[at] as WgMoveSlot).pp < (slots[at] as WgMoveSlot).max_pp
		var picked := await _pick_move(which_move_text, can, slots)
		if picked < 0:
			return
		chosen_move = picked
	chosen = index
	close()


## True if the bag holds one more `found` than those used.
func _more_held(found: WgItem) -> bool:
	return not found.consumed or bag != null and bag.count(item) > used


## True if the item of the `use` mode would help `pokemon` now.
func _helps(pokemon: WgPokemon) -> bool:
	return _can(pokemon) == true


## What the item's `can` says of `pokemon`: true, false, or null for one
## it may not help again (a TM's move known: "learned").
func _can(pokemon: WgPokemon) -> Variant:
	var found := items.item(item)
	var can: Callable = items.pokemon_use_of(found).get("can", Callable())
	if not can.is_valid():
		return false
	var said: Variant = can.call(found, pokemon)
	return null if said == null else bool(said)


## Asks which move of `pokemon` the item works on, on its summary; null if
## cancelled.
func _ask_move(found: WgItem, pokemon: WgPokemon, how: Dictionary) -> WgMoveSlot:
	var item_can: Callable = how.get("move_can", Callable())
	var can := func(at: int) -> bool:
		return not item_can.is_valid() or bool(item_can.call(found, pokemon, pokemon.moves[at]))
	var picked := await _pick_move(str(how.get("move_text", "")), can)
	return pokemon.moves[picked] if picked >= 0 else null


## The move chosen on the summary of the Pokémon under the cursor, as the
## reference asks it: `text` its question, `can`, `func(index) -> bool`,
## the moves the item helps (one it can't, said, and the summary stays),
## `slots` the moves shown (the Pokémon's, unless given: a battle's); -1 if
## cancelled, or with no summary screen.
func _pick_move(text: String, can: Callable, slots: Variant = null) -> int:
	var args := {
		"pokemon": party.at(index),
		"choose_move": text,
		"move_can": can,
		"refused": no_effect_text,
		"battle": mode == &"battle_item"
	}
	if slots != null:
		args["moves"] = slots
	var opened := screens.open(&"summary", args)
	if opened == null:
		return -1
	if not opened.is_closed():
		await opened.closed
	return int(opened.get("chosen_move"))


## Asks `text` (its placeholders `values`) with `choices`, returning the
## one taken: in the message box (`Wildgrass.dialogue.ask()`). `cancel`, what
## the cancel key answers (the last choice without it). A look asks its own
## way.
func _choose(text: String, choices: Array, values := {}, cancel := -1) -> int:
	var options := {"values": values}
	if cancel >= 0:
		options["cancel"] = cancel
	return await dialogue.ask(text, choices, options)


## Each place's note in the `use` mode: whether the item helps it; an item
## whose use has `notes` (able, unable, learned: a TM) says them, a third
## kind `learned` for a Pokémon it may not help again.
func _show_able() -> void:
	if mode == &"battle_item":
		for at in _places.size():
			var able := refusal.is_valid() and str(refusal.call(at)).is_empty()
			_places[at].show_note(
				texts.label(able_text if able else unable_text), &"able" if able else &"unable"
			)
		return
	if mode != &"use":
		return
	var notes: Array = items.pokemon_use_of(items.item(item)).get(
		"notes", [able_text, unable_text, unable_text]
	)
	for at in _places.size():
		var can: Variant = _can(party.at(at))
		var kind: StringName = &"learned" if can == null else &"able" if can else &"unable"
		var note: String = notes[2] if can == null else notes[0] if can else notes[1]
		_places[at].show_note(texts.label(note), kind)


## Hands `given` to the Pokémon under the cursor, the one it held back in
## the bag, and says so; nothing if it already holds it or the bag has none.
func _hand(given: StringName) -> void:
	var pokemon := party.at(index)
	var held := pokemon.held_item
	if held == given or bag == null:
		return
	if not bag.remove(given, 1):
		return
	pokemon.held_item = given
	if not held.is_empty():
		bag.add(held, 1)
		await dialogue.say(
			swapped_text,
			{
				"values":
				{
					"pokemon": pokemon.display_name(),
					"item": _item_name(held),
					"item2": _item_name(given)
				}
			}
		)
	else:
		await dialogue.say(
			given_text, {"values": {"pokemon": pokemon.display_name(), "item": _item_name(given)}}
		)
	_places[index].refresh()


## Puts the Pokémon's item back in the bag.
func _take() -> void:
	var pokemon := party.at(index)
	var held := pokemon.held_item
	if held.is_empty() or bag == null:
		return
	if not bag.add(held, 1):
		_buzz()
		return
	pokemon.held_item = &""
	_places[index].refresh()
	await dialogue.say(
		taken_text, {"values": {"pokemon": pokemon.display_name(), "item": _item_name(held)}}
	)


func _item_name(id: StringName) -> String:
	var item := items.item(id) if items != null else null
	return item.name if item != null else String(id)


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
