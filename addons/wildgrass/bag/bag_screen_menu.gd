## What the bag screen offers (feature 8): the pockets it shows, confirm's
## choices for the item under the cursor, with what each does, and the sort
## key's ways. Each takes the screen, whose own methods do the work and
## wait, so that a wait ends with it; it holds nothing.
extends RefCounted


## The pockets the screen shows in its mode, in order: those `wanted`, else
## the config's for that mode; one the bag has not is logged.
static func pockets_of(screen: WgBagScreen, wanted: Array) -> Array[StringName]:
	var bag := screen.bag
	var mode := screen.mode
	var pockets: Array[StringName] = []
	var registering := bag.config().register and mode == &"menu"
	# Selling, unless pockets are given: no pocket that reveals, the key items.
	var hidden := mode == &"sell" and wanted.is_empty() and bag.config().sell_pockets.is_empty()
	for entry: Dictionary in bag.config().pockets:
		if (
			(registering or not entry.get("registered", false))
			and not (hidden and entry.get("reveal", false))
		):
			pockets.append(StringName(str(entry["id"])))
	if wanted.is_empty() and mode == &"battle":
		wanted = bag.config().battle_pockets
	if wanted.is_empty() and mode == &"sell":
		wanted = bag.config().sell_pockets
	if wanted.is_empty():
		return pockets
	var kept: Array[StringName] = []
	for id: Variant in wanted:
		if StringName(str(id)) in pockets:
			kept.append(StringName(str(id)))
		else:
			bag.log.warn(&"bag", "no pocket '%s' to show" % id)
	return kept


## What confirm offers for the item `id` in the `menu` mode, Cancel last:
## `{"choices": [its texts], "acts": [what each does]}`.
static func choices_of(screen: WgBagScreen, id: StringName) -> Dictionary:
	var bag := screen.bag
	var item := bag.item(id)
	var choices: Array = []
	var acts: Array[Callable] = []
	if bag.can_use(id):
		choices.append(screen.use_choice)
		acts.append(screen._use.bind(id))
	if item.holdable and screen._can_give():
		choices.append(screen.give_choice)
		acts.append(screen._give.bind(id))
	if bag.is_registered(id):
		choices.append(screen.unregister_choice)
		acts.append(bag.unregister.bind(id))
	elif bag.config().register and item.usable:
		choices.append(screen.register_choice)
		acts.append(screen._register.bind(id, item))
	if item.consumed:
		choices.append(screen.toss_choice)
		acts.append(screen._toss.bind(id, item))
	choices.append(screen.cancel_choice)
	return {"choices": choices, "acts": acts}


## True if a Pokémon of the party, not an egg, could hold an item, and the
## party screen can open.
static func can_give(screen: WgBagScreen) -> bool:
	if (
		screen.party == null
		or screen.screens == null
		or screen.screens.scene_path(&"party").is_empty()
	):
		return false
	return screen.party.all().any(func(pokemon: WgPokemon) -> bool: return not pokemon.is_egg())


## The ways the sort key offers, in order: `{"choices": [their texts],
## "ways": [each of `name`, `number`, `favourites`, `search`]}`. The sorts
## need two items `shown`, the search one in the pockets shown.
static func sorts_of(screen: WgBagScreen, shown: int) -> Dictionary:
	var bag := screen.bag
	var choices: Array = []
	var ways: Array[StringName] = []
	if shown >= 2:
		choices.append_array([screen.by_name_choice, screen.by_number_choice])
		ways.append_array([&"name", &"number"])
		if (
			bag.config().register
			and not bag.config().pocket(screen.pocket).get("registered", false)
		):
			choices.append(screen.favourites_first_choice)
			ways.append(&"favourites")
	if not bag.find(PackedStringArray([""]), screen.pockets).is_empty():
		choices.append(screen.search_choice)
		ways.append(&"search")
	return {"choices": choices, "ways": ways}
