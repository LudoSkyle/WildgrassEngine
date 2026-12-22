## The party screen's item uses (feature 25): the bag's Use of an item that
## works on a Pokémon (the `use` mode), and an item used in a battle (the
## `battle_item` mode, feature 33), a move asked on the summary when it
## works on one; each place's note says whether it helps. Each takes the
## screen; it holds nothing.
extends RefCounted


## The `use` mode's Use: the item works on the Pokémon under the cursor,
## on a move asked first if it works on one; used up, the screen closes,
## unless the use `stays` and the bag has one more (a TM: another may learn
## it). One it can't help says so, and the screen stays.
static func use_on(screen: WgPartyScreen) -> void:
	var pokemon := screen.pokemon_at(screen.index)
	var found := screen.items.item(screen.item)
	var how := screen.items.pokemon_use_of(found)
	if not _helps(screen, pokemon):
		await screen.dialogue.say(screen.no_effect_text)
		return
	var result: Variant = 0
	if how.has("move_use"):
		var slot := await _ask_move(screen, found, pokemon, how)
		if slot == null:
			return
		result = await (how["move_use"] as Callable).call(found, pokemon, slot)
	else:
		result = await (how["use"] as Callable).call(found, pokemon)
	screen.used += int(result)
	screen._places[screen.index].refresh()
	if int(result) <= 0:
		return
	screen.chosen = screen.index
	if how.get("stays", false) and _more_held(screen, found):
		show_able(screen)
		return
	screen.close()


## The `battle_item` mode's choice: refused, said and the screen stays;
## else, a move asked if the item asks one, it closes with the Pokémon.
static func use_in_battle(screen: WgPartyScreen) -> void:
	var refusal := screen.refusal
	var refused := str(refusal.call(screen.index)) if refusal.is_valid() else ""
	if not refused.is_empty():
		var values := {"pokemon": screen.pokemon_at(screen.index).display_name()}
		await screen.dialogue.say(refused, {"values": values})
		return
	if screen.asks_move:
		var battle_moves := screen.battle_moves
		var slots: Array = battle_moves.call(screen.index) if battle_moves.is_valid() else []
		var can := func(at: int) -> bool:
			return (slots[at] as WgMoveSlot).pp < (slots[at] as WgMoveSlot).max_pp
		var picked := await _pick_move(screen, screen.which_move_text, can, slots)
		if picked < 0:
			return
		screen.chosen_move = picked
	screen.chosen = screen.index
	screen.close()


## Each place's note in the `use` mode: whether the item helps it; an item
## whose use has `notes` (able, unable, learned: a TM) says them, a third
## kind `learned` for a Pokémon it may not help again. In the `battle_item`
## mode, whether the battle lets it take the item; choosing whom to teach a
## move (`lesson`), whether it can learn it.
static func show_able(screen: WgPartyScreen) -> void:
	var places := screen._places
	var texts := screen.texts
	if screen.mode == &"battle_item":
		for at in places.size():
			var able := screen.refusal.is_valid() and str(screen.refusal.call(at)).is_empty()
			places[at].show_note(
				texts.label(screen.able_text if able else screen.unable_text),
				&"able" if able else &"unable"
			)
		return
	if screen.mode == &"choose" and not screen.lesson.is_empty():
		for at in places.size():
			_show_can(
				screen,
				at,
				_can_be_taught(screen, screen.pokemon_at(at)),
				screen.services.item_effects.apt_notes
			)
		return
	if screen.mode != &"use":
		return
	var notes: Array = screen.items.pokemon_use_of(screen.items.item(screen.item)).get(
		"notes", [screen.able_text, screen.unable_text, screen.unable_text]
	)
	for at in places.size():
		_show_can(screen, at, _can(screen, screen.pokemon_at(at)), notes)


## Place `at`'s note among `notes` (able, unable, learned) for `can`: true,
## false, or null for learned.
static func _show_can(screen: WgPartyScreen, at: int, can: Variant, notes: Array) -> void:
	var kind: StringName = &"learned" if can == null else &"able" if can else &"unable"
	var note: String = notes[2] if can == null else notes[0] if can else notes[1]
	screen._places[at].show_note(screen.texts.label(note), kind)


## Whether `pokemon` can be taught the screen's `lesson`, as
## `WgPokemon.can_learn()`: null if it knows it.
static func _can_be_taught(screen: WgPartyScreen, pokemon: WgPokemon) -> Variant:
	if screen.anyone and not pokemon.is_egg() and not pokemon.knows(screen.lesson):
		return true
	return pokemon.can_learn(screen.lesson)


## True if the bag holds one more `found` than those used.
static func _more_held(screen: WgPartyScreen, found: WgItem) -> bool:
	return not found.consumed or screen.bag != null and screen.bag.count(screen.item) > screen.used


## True if the item of the `use` mode would help `pokemon` now.
static func _helps(screen: WgPartyScreen, pokemon: WgPokemon) -> bool:
	return _can(screen, pokemon) == true


## What the item's `can` says of `pokemon`: true, false, or null for one
## it may not help again (a TM's move known: "learned").
static func _can(screen: WgPartyScreen, pokemon: WgPokemon) -> Variant:
	var found := screen.items.item(screen.item)
	var can: Callable = screen.items.pokemon_use_of(found).get("can", Callable())
	if not can.is_valid():
		return false
	var said: Variant = can.call(found, pokemon)
	return null if said == null else bool(said)


## Asks which move of `pokemon` the item works on, on its summary; null if
## cancelled.
static func _ask_move(
	screen: WgPartyScreen, found: WgItem, pokemon: WgPokemon, how: Dictionary
) -> WgMoveSlot:
	var item_can: Callable = how.get("move_can", Callable())
	var can := func(at: int) -> bool:
		return not item_can.is_valid() or bool(item_can.call(found, pokemon, pokemon.moves[at]))
	var picked := await _pick_move(screen, str(how.get("move_text", "")), can)
	return pokemon.moves[picked] if picked >= 0 else null


## The move chosen on the summary of the Pokémon under the cursor, as the
## reference asks it: `text` its question, `can`, `func(index) -> bool`,
## the moves the item helps (one it can't, said, and the summary stays),
## `slots` the moves shown (the Pokémon's, unless given: a battle's); -1 if
## cancelled, or with no summary screen.
static func _pick_move(
	screen: WgPartyScreen, text: String, can: Callable, slots: Variant = null
) -> int:
	var args := {
		"pokemon": screen.pokemon_at(screen.index),
		"choose_move": text,
		"move_can": can,
		"refused": screen.no_effect_text,
		"battle": screen.mode == &"battle_item"
	}
	if slots != null:
		args["moves"] = slots
	var opened := screen.screens.open(&"summary", args)
	if opened == null:
		return -1
	if not opened.is_closed():
		await opened.closed
	return int(opened.get("chosen_move"))
