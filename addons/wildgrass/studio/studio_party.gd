# gdlint: disable=max-public-methods
# Studio's `$pokemon_party` API: each public method is a word Studio's scripts call.
## The party's words as Studio's scripts call them (`$pokemon_party`,
## feature 23): the party, the level limit, the money, the Repel, the steps.
## A species is its id or Studio's number, a move or an ability its id or
## Studio's number. The Studio layer's; nothing of the engine depends on it.
extends RefCounted

const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

## The set of tones of the day (`tint_time_set`, feature 16):
## `Wildgrass.daytime.tone_set`.
var tint_time_set: StringName:
	get:
		return (_daytime.get_ref() as WgDaytimeService).tone_set
	set(value):
		(_daytime.get_ref() as WgDaytimeService).tone_set = value
## The highest level a Pokémon reaches (`level_max_limit`): the Pokémon
## maker's `level_limit`, kept by the save; 0 without it.
var level_max_limit: int:
	get:
		var maker := _maker()
		return maker.level_limit if maker != null else 0
	set(value):
		var maker := _maker()
		if maker != null:
			maker.level_limit = value
## The player's money (`money`): the bag's, set within 0 and the bag's
## most.
var money: int:
	get:
		var bag := _bag()
		return bag.money if bag != null else 0
	set(value):
		var bag := _bag()
		if bag != null:
			bag.add_money(value - bag.money)
## The steps the Repel has left (`repel_count`): the encounters'
## `repel_steps`; set, its value without its sign, as the reference's.
var repel_count: int:
	get:
		var events: WgEventsService = _events.get_ref()
		var found := events.encounters if events != null else null
		return found.repel_steps if found != null else 0
	set(value):
		var events: WgEventsService = _events.get_ref()
		var found := events.encounters if events != null else null
		if found != null:
			found.repel_steps = absi(value)
## The steps the player has taken (`steps`), as the field steps count them.
var steps: int:
	get:
		var events: WgEventsService = _events.get_ref()
		var walkers := events.walkers if events != null else null
		var field := walkers.field_steps if walkers != null else null
		return field.steps if field != null else 0

var _party: WeakRef
var _daytime: WeakRef
var _moves: WeakRef
var _events: WeakRef


func _init(
	party: WgPartyService,
	daytime: WgDaytimeService,
	moves: WgMovesService = null,
	events: WgEventsService = null
) -> void:
	_party = weakref(party)
	_daytime = weakref(daytime)
	_moves = weakref(moves)
	_events = weakref(events)


## Each one's HP, status and PP restored.
func heal_party() -> void:
	var party: WgPartyService = _party.get_ref()
	if party != null:
		party.heal()


## How many are alive among the first `among` (all with -1).
func pokemon_alive(among := -1) -> int:
	var party: WgPartyService = _party.get_ref()
	return int(party.alive_count(among)) if party != null else 0


## True if the party cannot start a battle: empty, or none able to fight
## (`dead?`).
func dead() -> bool:
	return first_pokemon_alive_index() == null


## True if the party can start a battle (`alive?`).
func alive() -> bool:
	return not dead()


## The index of the first one able to fight, null if none
## (`first_pokemon_alive_index`).
func first_pokemon_alive_index() -> Variant:
	var all := _all()
	for at in all.size():
		if all[at].is_alive():
			return at
	return null


## True if one of species `id` is able to fight (`specific_alive?`); with
## `test`, given Studio's view of each, one it holds for too (a null `id`:
## of any species), as the reference's block.
func specific_alive(id: Variant, test := Callable()) -> bool:
	for pokemon in _all():
		if not pokemon.is_alive() or id != null and not _is_species(pokemon, id):
			continue
		if not test.is_valid() or bool(test.call(_view(pokemon))):
			return true
	return false


func size() -> int:
	var party: WgPartyService = _party.get_ref()
	return int(party.size()) if party != null else 0


func empty() -> bool:
	return size() == 0


func full() -> bool:
	var party: WgPartyService = _party.get_ref()
	return party != null and bool(party.is_full())


## The highest level in the party, 0 if empty (`max_level`).
func max_level() -> int:
	var highest := 0
	for pokemon in _all():
		highest = maxi(highest, pokemon.level)
	return highest


## Takes `pokemon` (Studio's or the engine's) in, as the reference's
## `add_pokemon`: the party if it has room, else a box. True in the party,
## the box's number in a box, false if it had nowhere to go.
func add_pokemon(pokemon: Variant) -> Variant:
	var party: WgPartyService = _party.get_ref()
	var given := _StudioPokemon.engine_of(pokemon)
	if party == null:
		return false
	var received := party.receive(given)
	match received["where"]:
		&"party":
			return true
		&"box":
			return received["box"]
	return false


## Takes Pokémon out, the others closing up (`remove_pokemon`): the one at
## index `which`; with `by_id`, the first of species `which` (every one with
## `all`). A species' id without `by_id` takes the first of it too.
# Better than the reference: it reads a species' id without `by_id` as an
# index, its national number.
func remove_pokemon(which: Variant, by_id := false, all := false) -> void:
	var party: WgPartyService = _party.get_ref()
	if party == null:
		return
	if not by_id and which is int:
		party.remove(which)
		return
	var at := 0
	while at < party.size():
		if _is_species(party.at(at), which):
			party.remove(at)
			if not all:
				return
		else:
			at += 1


## Swaps the Pokémon at `first` and `second` (`switch_pokemon`); one of them
## past the party's end, the other goes last, as the reference's.
func switch_pokemon(first: int, second: int) -> void:
	var party: WgPartyService = _party.get_ref()
	if party == null:
		return
	var count := party.size()
	if first < count and second < count:
		party.swap(first, second)
	elif mini(first, second) < count:
		_send_last(party, mini(first, second))


## The reference's `has_skill?`: true if a Pokémon of the party knows
## `move` (feature 36), a name or Studio's number; with `index`, the first
## one's index; false if none. Not an egg: the reference's counts one, which
## could then use the move.
func has_skill(move: Variant, index := false) -> Variant:
	var party: WgPartyService = _party.get_ref()
	var count := party.all().size() if party != null else 0
	for at in count:
		if knows(at, move):
			return at if index else true
	return false


## The index of the first that knows `move`, false if none
## (`pokemon_skill_index`).
func pokemon_skill_index(move: Variant) -> Variant:
	return has_skill(move, true)


## True if the party's Pokémon at `at`, not an egg, knows `move` (a name or
## Studio's number); false past the party's end.
func knows(at: int, move: Variant) -> bool:
	var party: WgPartyService = _party.get_ref()
	var all: Array[WgPokemon] = party.all() if party != null else []
	return at >= 0 and at < all.size() and not all[at].is_egg() and all[at].knows(_move_named(move))


## True if a Pokémon of the party has ability `ability` (`has_ability?`), an
## id or Studio's number; with `index`, the first one's index; false if
## none.
func has_ability(ability: Variant, index := false) -> Variant:
	var named := _ability_named(ability)
	var all := _all()
	for at in all.size():
		if not named.is_empty() and all[at].ability == named:
			return at if index else true
	return false


## The index of the first with `ability`, false if none
## (`pokemon_ability_index`).
func pokemon_ability_index(ability: Variant) -> Variant:
	return has_ability(ability, true)


## True if a Pokémon of the party can learn `move` (`can_learn?`), as each
## one's `can_learn`: not one that knows it already, nor an egg; with
## `index`, the first one's index; false if none.
func can_learn(move: Variant, index := false) -> Variant:
	var named := _move_named(move)
	var all := _all()
	for at in all.size():
		if all[at].can_learn(named) == true:
			return at if index else true
	return false


## The index of the first that can learn `move`, false if none
## (`can_learn_index`).
func can_learn_index(move: Variant) -> Variant:
	return can_learn(move, true)


## True if a Pokémon of the party can learn `move` or knows it
## (`can_learn_or_learnt?`); with `index`, the first one's index; false if
## none.
func can_learn_or_learnt(move: Variant, index := false) -> Variant:
	var named := _move_named(move)
	var all := _all()
	for at in all.size():
		if all[at].can_learn(named) != false:
			return at if index else true
	return false


func can_learn_or_learnt_index(move: Variant) -> Variant:
	return can_learn_or_learnt(move, true)


## True if a Pokémon of species `id` (a name, or Studio's number) is in the
## party, an egg too, as the reference's `has_pokemon?`; of that `level`,
## `form`, shininess if given; with `index`, the first one's index.
func has_pokemon(
	id: Variant, level: Variant = null, form: Variant = null, shiny: Variant = null, index := false
) -> Variant:
	var all := _all()
	for at in all.size():
		var pokemon := all[at]
		if (
			_is_species(pokemon, id)
			and (level == null or pokemon.level == int(level))
			and (form == null or pokemon.form == int(form))
			and (shiny == null or pokemon.is_shiny() == bool(shiny))
		):
			return at if index else true
	return false


func contain_matching_pokemon(
	id: Variant, level: Variant = null, form: Variant = null, shiny: Variant = null, index := false
) -> Variant:
	return has_pokemon(id, level, form, shiny, index)


## The index of the first such Pokémon, false if none (`pokemon_index`).
func pokemon_index(
	id: Variant, level: Variant = null, form: Variant = null, shiny: Variant = null
) -> Variant:
	return has_pokemon(id, level, form, shiny, true)


## The first Pokémon whose properties, read on Studio's view of it, are
## all `criteria`'s values (`find_pokemon`): `{"db_symbol": &"eevee",
## "level": 5}`; null if none. No criteria: the first.
func find_pokemon(criteria: Dictionary) -> _StudioPokemon:
	for pokemon in _all():
		var seen := _view(pokemon)
		var matched := true
		for property: Variant in criteria:
			# Studio's property names, as the reference sends them.
			if seen.get(StringName(str(property))) != criteria[property]:
				matched = false
				break
		if matched:
			return seen
	return null


## True if the player can choose a team of variable 6's count (1 to the
## party's size) among the Pokémon not of `banned`'s species
## (`has_enough_selectable_pokemon?`): never more than the party has.
# Better than the reference: its own raises before answering.
func has_enough_selectable_pokemon(banned: Array = []) -> bool:
	var events: WgEventsService = _events.get_ref()
	var wanted := int(events.story.value(&"variable_6")) if events != null else 0
	if wanted < 1:
		return false
	var count := 0
	for pokemon in _all():
		if not banned.any(func(id: Variant) -> bool: return _is_species(pokemon, id)):
			count += 1
	return wanted <= count


func contain_enough_selectable_pokemon(banned: Array = []) -> bool:
	return has_enough_selectable_pokemon(banned)


## Gives the player `amount` money (`add_money`), takes it below 0.
func add_money(amount: int) -> void:
	money += amount


## Takes `amount` money from the player, none left at worst (`lose_money`);
## gives it below 0.
func lose_money(amount: int) -> void:
	money -= amount


func set_repel_count(count: int) -> void:
	repel_count = count


func get_repel_count() -> int:
	return repel_count


## The party's Pokémon, empty without the party.
func _all() -> Array[WgPokemon]:
	var party: WgPartyService = _party.get_ref()
	return party.all() if party != null else ([] as Array[WgPokemon])


## Puts the party's Pokémon at `at` last, the others closing up.
static func _send_last(party: WgPartyService, at: int) -> void:
	var moved := party.remove(at)
	party.put(party.size(), moved)


## True if `pokemon` is of species `id`: an id, or Studio's number.
static func _is_species(pokemon: WgPokemon, id: Variant) -> bool:
	if id is int:
		var species := pokemon.species_data()
		return species != null and species.number == id
	return pokemon.species == StringName(str(id))


func _view(pokemon: WgPokemon) -> _StudioPokemon:
	var events: WgEventsService = _events.get_ref()
	return _StudioPokemon.new(pokemon, events.texts if events != null else null, _party.get_ref())


## A move's name: `move` itself, or the move of Studio's number `move`;
## empty if none has it.
func _move_named(move: Variant) -> StringName:
	if not move is int:
		return StringName(str(move))
	var moves: WgMovesService = _moves.get_ref()
	for found in moves.all() if moves != null else []:
		if found.number == move:
			return found.id
	return &""


## An ability's id: `ability` itself, or the ability of Studio's number
## `ability`; empty if none has it.
func _ability_named(ability: Variant) -> StringName:
	if not ability is int:
		return StringName(str(ability))
	var events: WgEventsService = _events.get_ref()
	var battles := events.battles if events != null else null
	var abilities := battles.abilities if battles != null else null
	for found in abilities.all() if abilities != null else []:
		if found.number == ability:
			return found.id
	return &""


func _maker() -> WgPokemonService:
	var events: WgEventsService = _events.get_ref()
	return events.pokemon if events != null else null


func _bag() -> WgBagService:
	var events: WgEventsService = _events.get_ref()
	return events.bag if events != null else null
