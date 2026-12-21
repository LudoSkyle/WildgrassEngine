## The party screen's menu of a Pokémon (feature 25): what confirm offers
## for the Pokémon under the cursor, asked by the screen (`_ask_what()`),
## and what each choice does. The menu's choices: its moves used on the map,
## the summary, Move, Give and Take, and those a game adds
## (`party.add_choice()`); each other mode's own choice first. Each takes
## the screen; it holds nothing.
extends RefCounted

const _Modes := preload("res://addons/wildgrass/party/party_screen_modes.gd")
const _HeldItems := preload("res://addons/wildgrass/party/party_screen_held_items.gd")
const _ItemUse := preload("res://addons/wildgrass/party/party_screen_item_use.gd")


## What confirm offers for the Pokémon under the cursor:
## `{"choices": [its texts], "acts": [what each does], "cancel": what the
## cancel key answers}`; empty when there is nothing to offer.
static func choices_of(screen: WgPartyScreen) -> Dictionary:
	var pokemon := screen.pokemon_at(screen.index)
	var mode := screen.mode
	var choices: Array = []
	var acts: Array[Callable] = []
	if mode == &"menu" and not pokemon.is_egg() and screen.moves != null:
		var field_moves := screen.party.field_moves
		for slot: WgMoveSlot in pokemon.moves:
			if slot == null:
				continue
			var move := screen.moves.find(slot.move)
			var use := field_moves.use_of(slot.move) if field_moves != null else {}
			if move != null and (move.map_use > 0 or not use.is_empty()):
				choices.append(screen.texts.label(move.name))
				acts.append(
					(
						use_move.bind(screen, move.map_use)
						if use.is_empty()
						else screen._use_field.bind(use)
					)
				)
	# The engine's choices' ids, for those a game adds (`party.add_choice()`).
	var ids: Array[StringName] = []
	ids.resize(choices.size())
	if screen.screens != null and not screen.screens.scene_path(&"summary").is_empty():
		choices.append(screen.summary_choice)
		acts.append(summary.bind(screen))
		ids.append(&"summary")
	# A choice that can't be taken isn't shown (the reference greys it).
	if mode == &"menu":
		if screen.shown().size() > 1:
			choices.append(screen.move_choice)
			acts.append(screen._pick.bind(WgPartyScreen.Step.MOVE_WHERE, screen.move_where_text))
			ids.append(&"move")
		if not pokemon.is_egg():
			choices.append(screen.give_choice)
			acts.append(_HeldItems.give.bind(screen))
			ids.append(&"give")
			if not pokemon.held_item.is_empty():
				choices.append(screen.take_choice)
				acts.append(_HeldItems.take.bind(screen))
				ids.append(&"take")
		for added: Dictionary in screen.party.choices(pokemon):
			var at := ids.find(added["before"])
			at = at if at >= 0 and not StringName(added["before"]).is_empty() else ids.size()
			choices.insert(at, added["text"])
			acts.insert(at, (added["callable"] as Callable).bind(pokemon))
			ids.insert(at, added["id"])
	if mode == &"choose":
		choices.push_front(screen.select_choice)
		acts.push_front(select.bind(screen))
	elif mode == &"give":
		choices.push_front(screen.give_choice)
		acts.push_front(_HeldItems.give_and_close.bind(screen))
	elif mode == &"use":
		choices.push_front(screen.use_choice)
		acts.push_front(_ItemUse.use_on.bind(screen))
	elif mode == &"battle":
		choices.push_front(screen.switch_choice)
		acts.push_front(send.bind(screen))
	elif mode == &"team":
		var banned := pokemon.species in screen.excluded
		if pokemon in screen.team:
			choices.push_front(screen.withdraw_choice)
			acts.push_front(_Modes.withdraw.bind(screen))
		elif not banned:
			choices.push_front(screen.enter_choice)
			acts.push_front(_Modes.enter.bind(screen))
		choices.append(screen.validate_choice)
		acts.append(_Modes.validate.bind(screen))
	# On the menu and in a battle the reference has no cancel choice: the
	# cancel key answers, none taken.
	var cancel := choices.size()
	if not mode in [&"menu", &"battle"]:
		choices.append(screen.cancel_choice)
		acts.append(Callable())
		cancel = -1
	elif choices.is_empty():
		return {}
	return {"choices": choices, "acts": acts, "cancel": cancel}


## Closes with the Pokémon under the cursor chosen.
static func select(screen: WgPartyScreen) -> void:
	screen.chosen = screen.index
	screen.close()


## Closes with the Pokémon under the cursor sent into the battle, unless one
## is `trapped`, it is an egg, fainted or already there (said, as the reference).
static func send(screen: WgPartyScreen) -> void:
	var pokemon := screen.pokemon_at(screen.index)
	var values := {"values": {"pokemon": pokemon.display_name()}}
	var trapped := screen.pokemon_at(screen.trapped) if screen.trapped >= 0 else null
	if trapped != null:
		await screen.dialogue.say(
			screen.trapped_text, {"values": {"pokemon": trapped.display_name()}}
		)
	elif pokemon.is_egg():
		await screen.dialogue.say(screen.egg_battle_text)
	elif not pokemon.is_alive():
		await screen.dialogue.say(screen.no_energy_text, values)
	elif screen.index == screen.out or screen.index in screen.outs:
		await screen.dialogue.say(screen.in_battle_text, values)
	else:
		select(screen)


## Closes on a move used on the map: its common event runs once the menu
## is shut. The `map_move_usable` filter hook may refuse it (Surf with no
## water ahead, feature 36): "It won't have any effect.", the menu stays.
static func use_move(screen: WgPartyScreen, common_event: int) -> void:
	var hooks := screen.services.hooks if screen.services != null else null
	var pokemon := screen.pokemon_at(screen.index)
	if hooks != null and not bool(hooks.filter(&"map_move_usable", true, [pokemon, common_event])):
		await screen.dialogue.say(screen.no_effect_text)
		return
	screen.used_move = common_event
	screen.chosen = screen.index
	screen.close()


## The summary of the Pokémon under the cursor, among those shown.
static func summary(screen: WgPartyScreen) -> void:
	var opened := screen.screens.open(
		&"summary",
		{
			"pokemon": screen.pokemon_at(screen.index),
			"list": screen.shown(),
			"battle": screen.mode in [&"battle", &"battle_item"]
		}
	)
	if opened != null and not opened.is_closed():
		await opened.closed
	screen._places[screen.index].refresh()
