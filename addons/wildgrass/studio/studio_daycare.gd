## The day care's words as Studio's scripts call them (`$daycare`): its
## Pokémon and eggs given and taken as Studio's Pokémon. The Studio layer's;
## nothing of the engine depends on it.
extends RefCounted

const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

var _daycare: WeakRef
var _texts: WeakRef


func _init(daycare: WgDaycareService, texts: WgTextsService) -> void:
	_daycare = weakref(daycare)
	_texts = weakref(texts)


## Leaves `pokemon` (Studio's or the engine's) in day care `id`; false if it
## is full or there is none.
func store(id: int, pokemon: Variant) -> bool:
	var daycare: WgDaycareService = _daycare.get_ref()
	var given := _StudioPokemon.engine_of(pokemon)
	return daycare != null and daycare.store(id, given)


## Takes back the Pokémon at `index` of day care `id`; null if none.
func retrieve_pokemon(id: int, index: int) -> _StudioPokemon:
	var daycare: WgDaycareService = _daycare.get_ref()
	return _seen(daycare.withdraw(id, index) if daycare != null else null)


func retreive_pokemon(id: int, index: int) -> _StudioPokemon:
	return retrieve_pokemon(id, index)


func withdraw_pokemon(id: int, index: int) -> _StudioPokemon:
	return retrieve_pokemon(id, index)


## What taking back the Pokémon at `index` of day care `id` costs.
func price(id: int, index: int) -> int:
	var daycare: WgDaycareService = _daycare.get_ref()
	return daycare.price(id, index) if daycare != null else 0


## A property of the Pokémon at `index` of day care `id` (`:name`,
## `:given_name`…), as Studio's Pokémon gives it; null if there is none.
func get_pokemon(id: int, index: int, property: StringName) -> Variant:
	var daycare: WgDaycareService = _daycare.get_ref()
	var seen := _seen(daycare.pokemon_at(id, index) if daycare != null else null)
	return seen.get(property) if seen != null else null


func full(id: int) -> bool:
	var daycare: WgDaycareService = _daycare.get_ref()
	return daycare != null and daycare.is_full(id)


func empty(id: int) -> bool:
	var daycare: WgDaycareService = _daycare.get_ref()
	return daycare == null or daycare.is_empty(id)


func has_egg(id: int) -> bool:
	var daycare: WgDaycareService = _daycare.get_ref()
	return daycare != null and daycare.has_egg(id)


func layed_egg(id: int) -> bool:
	return has_egg(id)


## Takes the egg laid in day care `id`; null if none.
func retrieve_egg(id: int) -> _StudioPokemon:
	var daycare: WgDaycareService = _daycare.get_ref()
	return _seen(daycare.take_egg(id) if daycare != null else null)


func retreive_egg(id: int) -> _StudioPokemon:
	return retrieve_egg(id)


## The chance in 100 of an egg at each try in day care `id`.
func retrieve_egg_rate(id: int) -> int:
	var daycare: WgDaycareService = _daycare.get_ref()
	return daycare.egg_rate(id) if daycare != null else 0


func retreive_egg_rate(id: int) -> int:
	return retrieve_egg_rate(id)


func _seen(pokemon: WgPokemon) -> _StudioPokemon:
	return _StudioPokemon.new(pokemon, _texts.get_ref()) if pokemon != null else null
