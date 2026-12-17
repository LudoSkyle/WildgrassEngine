## The items of the PC's box screen (`WgBoxesScreen`): one given to a
## Pokémon from the bag, one taken back to it, said in the message box with
## the screen's words. The screen says which Pokémon; this moves the items.
extends RefCounted

var _screen: WgBoxesScreen
## Shows the screen again once an item has moved, before it is said.
var _refill: Callable


func _init(screen: WgBoxesScreen, refill: Callable) -> void:
	_screen = screen
	_refill = refill


## Gives `pokemon` an item chosen in the bag, the one it held back in the
## bag; an egg holds nothing.
func give(pokemon: WgPokemon) -> void:
	if pokemon.is_egg():
		await _screen.dialogue.say(_screen.egg_text)
		return
	var opened := (
		_screen.screens.open(
			&"bag", {"mode": &"hold", "pockets": _screen.party.config().hold_pockets}
		)
		as WgBagScreen
	)
	if opened == null:
		return
	if not opened.is_closed():
		await opened.closed
	var given := opened.result
	var held := pokemon.held_item
	if given == held or not _screen.bag.remove(given, 1):
		return
	pokemon.held_item = given
	_refill.call()
	var values := {"pokemon": pokemon.display_name(), "item": name_of(given)}
	if not held.is_empty():
		_screen.bag.add(held, 1)
		values = {"pokemon": pokemon.display_name(), "item": name_of(held), "item2": name_of(given)}
	var said := _screen.swapped_text if not held.is_empty() else _screen.given_text
	await _screen.dialogue.say(said, {"values": values})


## Puts `pokemon`'s item back in the bag; false, nothing done, if the bag
## cannot take it.
func take(pokemon: WgPokemon) -> bool:
	var held := pokemon.held_item
	if not _screen.bag.add(held, 1):
		return false
	pokemon.held_item = &""
	_refill.call()
	await _screen.dialogue.say(
		_screen.taken_text, {"values": {"pokemon": pokemon.display_name(), "item": name_of(held)}}
	)
	return true


## The name of item `id`, its id if the game has no such item.
func name_of(id: StringName) -> String:
	var item := _screen.items.item(id) if _screen.items != null else null
	return item.name if item != null else String(id)
