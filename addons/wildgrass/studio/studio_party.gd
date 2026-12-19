## The party's words as Studio's scripts call them (`$pokemon_party`,
## feature 23). The Studio layer's; nothing of the engine depends on it.
extends RefCounted

const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

## The set of tones of the day (`tint_time_set`, feature 16):
## `Wildgrass.daytime.tone_set`.
var tint_time_set: StringName:
	get:
		return (_daytime.get_ref() as WgDaytimeService).tone_set
	set(value):
		(_daytime.get_ref() as WgDaytimeService).tone_set = value

var _party: WeakRef
var _daytime: WeakRef
var _moves: WeakRef


func _init(party: WgPartyService, daytime: WgDaytimeService, moves: WgMovesService = null) -> void:
	_party = weakref(party)
	_daytime = weakref(daytime)
	_moves = weakref(moves)


## Each one's HP, status and PP restored.
func heal_party() -> void:
	var party: WgPartyService = _party.get_ref()
	if party != null:
		party.heal()


## How many are alive among the first `among` (all with -1).
func pokemon_alive(among := -1) -> int:
	var party: WgPartyService = _party.get_ref()
	return int(party.alive_count(among)) if party != null else 0


func size() -> int:
	var party: WgPartyService = _party.get_ref()
	return int(party.size()) if party != null else 0


func empty() -> bool:
	return size() == 0


func full() -> bool:
	var party: WgPartyService = _party.get_ref()
	return party != null and bool(party.is_full())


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


## Takes out the Pokémon at `index`, the others closing up
## (`remove_pokemon`).
func remove_pokemon(index: int) -> void:
	var party: WgPartyService = _party.get_ref()
	if party != null:
		party.remove(index)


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


## True if the party's Pokémon at `at`, not an egg, knows `move` (a name or
## Studio's number); false past the party's end.
func knows(at: int, move: Variant) -> bool:
	var party: WgPartyService = _party.get_ref()
	var all: Array[WgPokemon] = party.all() if party != null else []
	return at >= 0 and at < all.size() and not all[at].is_egg() and all[at].knows(_move_named(move))


## True if a Pokémon of species `id` (a name, or Studio's number) is in the
## party, an egg too, as the reference's `has_pokemon?`; of that `level`,
## `form`, shininess if given.
func has_pokemon(
	id: Variant, level: Variant = null, form: Variant = null, shiny: Variant = null
) -> bool:
	var party: WgPartyService = _party.get_ref()
	if party == null:
		return false
	for pokemon in party.all():
		var species := pokemon.species_data()
		var named := (
			species != null and species.number == int(id)
			if id is int
			else pokemon.species == StringName(str(id))
		)
		if (
			named
			and (level == null or pokemon.level == int(level))
			and (form == null or pokemon.form == int(form))
			and (shiny == null or pokemon.is_shiny() == bool(shiny))
		):
			return true
	return false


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
