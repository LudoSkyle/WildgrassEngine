## A wild Pokémon drawn: what of it the maker takes, and what the party's
## lead does to it (feature 31), as the reference's: the items it may hold
## with the lead's `item_abilities`, how much the lead's ability favours
## it.
extends RefCounted

## What of a wild Pokémon drawn the maker takes as its options (`make()`
## of `WgPokemonService`), when its battle makes it.
const MAKER_OPTIONS: Array[String] = [
	"shiny_rate",
	"shiny",
	"shiny_chance",
	"shiny_tries",
	"nature",
	"held_item",
	"nickname",
	"ball",
	"ability",
	"friendship",
	"moves",
	"ivs",
	"evs",
	"trainer_name",
	"trainer_id",
]


## The item a Pokémon of form `data` holds with the lead's
## `item_abilities`, or empty: one draw of `rng` from 0 to 99 walking down
## its species' chances, each raised by `rules`. The reference draws the
## plain chances first, then the raised ones if that gave none: 20 % comes
## out 24 %, 60 % comes out 80 %; and it reads every item against that one
## number, so of two 50 % items the second never comes.
static func held_item(
	data: WgSpeciesForm, rules: WgEncountersConfig, rng: RandomNumberGenerator
) -> StringName:
	var draw := float(rng.randi_range(0, 99))
	for held: Dictionary in data.held_items:
		var chance := float(held.get("chance", 0))
		chance *= rules.item_low_factor if chance <= rules.item_low_chance else rules.item_factor
		if draw < chance:
			return StringName(str(held.get("item", "")))
		draw -= chance
	return &""


## How much `leader`'s ability favours `made` (of form `data`): its
## type's, the other gender's (`rules`); 1 with no lead.
static func favour(
	made: Dictionary,
	data: WgSpeciesForm,
	leader: WgPokemon,
	ability: String,
	rules: WgEncountersConfig
) -> float:
	if leader == null:
		return 1.0
	var factor := 1.0
	if (
		rules.type_abilities.has(ability)
		and data != null
		and StringName(str(rules.type_abilities[ability])) in data.types
	):
		factor *= rules.favour
	if (
		ability in rules.gender_abilities
		and leader.gender != WgPokemon.Gender.NONE
		and made["gender"] != WgPokemon.Gender.NONE
		and made["gender"] != leader.gender
	):
		factor *= rules.favour
	return factor
