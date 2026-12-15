## The party's words as Studio's scripts call them (`$pokemon_party`,
## feature 23). The Studio layer's; nothing of the engine depends on it.
extends RefCounted

## The set of tones of the day (`tint_time_set`, feature 16):
## `Wildgrass.daytime.tone_set`.
var tint_time_set: StringName:
	get:
		return (_daytime.get_ref() as WgDaytimeService).tone_set
	set(value):
		(_daytime.get_ref() as WgDaytimeService).tone_set = value

var _party: WeakRef
var _daytime: WeakRef
var _bag: WeakRef


func _init(party: WgPartyService, daytime: WgDaytimeService, bag: WgBagService = null) -> void:
	_party = weakref(party)
	_daytime = weakref(daytime)
	_bag = weakref(bag)


## Each one's HP, status and PP restored.
func heal_party() -> void:
	var party: WgPartyService = _party.get_ref()
	if party != null:
		party.heal()


## The player's money raised by `amount` (`PFM.game_state.add_money`), or
## lowered for a negative one, never below 0.
func add_money(amount: int) -> void:
	var bag: WgBagService = _bag.get_ref()
	if bag != null:
		bag.add_money(amount)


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


## The reference's `has_skill?`: true if a Pokémon of the party knows
## `move` (feature 36); with `index`, the first one's index; false if none.
## Not an egg: the reference's counts one, which could then use the move.
func has_skill(move: Variant, index := false) -> Variant:
	var party: WgPartyService = _party.get_ref()
	var all: Array[WgPokemon] = party.all() if party != null else []
	for at in all.size():
		if not all[at].is_egg() and all[at].knows(StringName(str(move))):
			return at if index else true
	return false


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
