## The party screen's held items (feature 25), as the reference's: Give,
## an item chosen in the bag or the bag's own (the `give` mode); Take, the
## item back in the bag; and an item moved from one Pokémon to another (the
## party config's `move_item` key). A Pokémon whose form follows its item
## (`follow_item()` of `WgPokemon`) and changes it says so after, as the
## reference's. Each takes the screen; it holds nothing.
extends RefCounted


## Gives the Pokémon under the cursor an item chosen in the bag, the one it
## held back in the bag, as the reference.
static func give(screen: WgPartyScreen) -> void:
	var pokemon := screen.pokemon_at(screen.index)
	if pokemon.is_egg():
		await screen.dialogue.say(screen.egg_text)
		return
	if screen.bag == null or screen.screens == null:
		return
	var args := {"mode": &"hold", "pockets": screen.party.config().hold_pockets}
	var opened := screen.screens.open(&"bag", args) as WgBagScreen
	if opened == null:
		return
	if not opened.is_closed():
		await opened.closed
	var chosen_item := opened.result
	if not chosen_item.is_empty():
		await hand(screen, chosen_item)


## The `give` mode's Give: the bag's item to the Pokémon under the cursor,
## then closed; an egg holds nothing, and the screen stays.
static func give_and_close(screen: WgPartyScreen) -> void:
	if screen.pokemon_at(screen.index).is_egg():
		await screen.dialogue.say(screen.egg_text)
		return
	await hand(screen, screen.item)
	screen.chosen = screen.index
	screen.close()


## Hands `given` to the Pokémon under the cursor, the one it held back in
## the bag, and says so; nothing if it already holds it or the bag has none.
static func hand(screen: WgPartyScreen, given: StringName) -> void:
	var pokemon := screen.pokemon_at(screen.index)
	var held := pokemon.held_item
	var bag := screen.bag
	if held == given or bag == null:
		return
	if not bag.remove(given, 1):
		return
	var was := pokemon.form
	pokemon.held_item = given
	if not held.is_empty():
		bag.add(held, 1)
		await screen.dialogue.say(
			screen.swapped_text,
			{
				"values":
				{
					"pokemon": pokemon.display_name(),
					"item": _item_name(screen, held),
					"item2": _item_name(screen, given)
				}
			}
		)
	else:
		await screen.dialogue.say(
			screen.given_text,
			{"values": {"pokemon": pokemon.display_name(), "item": _item_name(screen, given)}}
		)
	screen._places[screen.index].refresh()
	await _say_form(screen, pokemon, was)


## Puts the item of the Pokémon under the cursor back in the bag.
static func take(screen: WgPartyScreen) -> void:
	var pokemon := screen.pokemon_at(screen.index)
	var held := pokemon.held_item
	if held.is_empty() or screen.bag == null:
		return
	if not screen.bag.add(held, 1):
		screen._buzz()
		return
	var was := pokemon.form
	pokemon.held_item = &""
	screen._places[screen.index].refresh()
	await screen.dialogue.say(
		screen.taken_text,
		{"values": {"pokemon": pokemon.display_name(), "item": _item_name(screen, held)}}
	)
	await _say_form(screen, pokemon, was)


## The items of the Pokémon picked and of the one under the cursor swapped,
## the picked one's form said first; the same Pokémon twice, the buzzer.
## The screen waits meanwhile.
static func swap(screen: WgPartyScreen) -> void:
	var picked := screen._picked
	if picked == screen.index:
		screen._buzz()
		return
	screen._busy = true
	var first := screen.pokemon_at(picked)
	var second := screen.pokemon_at(screen.index)
	var held := first.held_item
	var was := first.form
	first.held_item = second.held_item
	screen._places[picked].refresh()
	await _say_form(screen, first, was)
	was = second.form
	second.held_item = held
	screen._places[screen.index].refresh()
	await _say_form(screen, second, was)
	screen._busy = false
	screen._reset()


## "changed Forme!" if `pokemon`'s form is no longer `was`.
static func _say_form(screen: WgPartyScreen, pokemon: WgPokemon, was: int) -> void:
	if pokemon.form != was:
		await screen.dialogue.say(
			screen.changed_form_text, {"values": {"pokemon": pokemon.display_name()}}
		)


static func _item_name(screen: WgPartyScreen, id: StringName) -> String:
	var item := screen.items.item(id) if screen.items != null else null
	return item.name if item != null else String(id)
