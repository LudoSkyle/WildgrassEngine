## The Pokédex as Studio's scripts call it (`$pokedex`): a species marked
## seen or asked whether caught, the Pokédex shown (`variant`) and the player's (`seen_variants`),
## the species seen counted. A species is its symbol. The Studio layer's;
## nothing of the engine depends on it.
extends RefCounted

## While off, the Pokédex marks nothing a script does not force (Studio's
## switch 100).
const ENABLED_FLAG := &"switch_100"
## While on, every species is open to the Pokédex (Studio's switch 99).
const NATIONAL_FLAG := &"switch_99"

## The Pokédex shown; set to one the player lacks, it is theirs, last. An
## unknown one changes nothing.
var variant: StringName:
	get:
		return _pokedex.dex
	set(value):
		_pokedex.add_dex(value)
		_pokedex.dex = value
## The player's Pokédexes, in order (a copy).
var seen_variants: Array[StringName]:
	get:
		return _pokedex.dexes

var _pokedex: WgPokedexService
var _story: WgStoryService


func _init(pokedex: WgPokedexService, story: WgStoryService) -> void:
	_pokedex = pokedex
	_story = story


## Marks form `form` of species `id` seen. Unless `forced`, only while the
## Pokédex is on, and for a species of the Pokédex shown or with switch 99.
func mark_seen(id: StringName, form := 0, forced := false) -> void:
	if not forced:
		if not _story.has(ENABLED_FLAG):
			return
		var shown := _pokedex.find(_pokedex.dex)
		var open := _pokedex.dex == &"national" or shown != null and shown.has(id)
		if not open and not _story.has(NATIONAL_FLAG):
			return
	_pokedex.see(id, form)


## Takes Pokédex `id` from the player (`seen_variants.delete(id)`); their
## last one stays.
func delete_seen_variant(id: StringName) -> void:
	_pokedex.remove_dex(id)


## True if species `id` was caught (`creature_caught?`); with `form`, that
## form.
func creature_caught(id: StringName, form := -1) -> bool:
	return _pokedex.is_caught(id, form)


## How many of species `id` were caught (`creature_caught_count`).
func creature_caught_count(id: StringName) -> int:
	return _pokedex.times_caught(id)


## Sets how many of species `id` were caught (`set_creature_caught_count`).
func set_creature_caught_count(id: StringName, count: int) -> void:
	_pokedex.set_times_caught(id, count)


## How many species were seen, in any Pokédex.
func pokemon_seen() -> int:
	return _pokedex.seen_count(&"national")
