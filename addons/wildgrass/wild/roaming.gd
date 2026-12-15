## The roaming Pokémon (`Wildgrass.encounters.roaming`), as the reference's:
## each on one map of its own at a time, coming out instead of a wild
## Pokémon there, running away from battle, keeping its HP, status and PP
## from one battle to the next, gone once caught or fainted. Saved with the
## encounters.
class_name WgRoaming
extends RefCounted

## A battle against `roamer` ended with `result` (`caught`, `won`, `fled`,
## `foe_fled`…, or &"" if none was played); it is already gone if caught or
## fainted.
signal fought(roamer: WgRoamer, result: StringName)

const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")

## Where a roamer goes: the hook `roamer_move`, whose engine's handler is
## `move_as_the_reference`.
const MOVE_HOOK := &"roamer_move"

## Binds the roamers of a loaded game to the game's data: given by the engine.
var maker: WgPokemonService

var _hooks: _Hooks
var _maps: _Maps
var _rng: RandomNumberGenerator
var _roamers: Array[WgRoamer] = []


func _init(hooks: _Hooks, maps: _Maps, rng: RandomNumberGenerator) -> void:
	_hooks = hooks
	_maps = maps
	_rng = rng


## Makes `pokemon` roam over `maps`, coming out of their `terrain` tiles of
## `area`, one chance in `chance`; placed at once on one of them, the map
## on screen as any other. A Pokémon already roaming (its code) roams so
## instead, never twice. Null if it has no map or no Pokémon.
func add(
	pokemon: WgPokemon,
	maps: Array[StringName],
	terrain: StringName = &"grass",
	area := 0,
	chance := 1
) -> WgRoamer:
	if pokemon == null or maps.is_empty():
		return null
	remove(pokemon)
	var roamer := WgRoamer.new()
	roamer.pokemon = pokemon
	roamer.maps = maps.duplicate()
	roamer.terrain = terrain
	roamer.area = area
	roamer.chance = maxi(chance, 1)
	_roamers.append(roamer)
	move(roamer)
	return roamer


## Stops `pokemon` (its code) from roaming; false if it was not.
func remove(pokemon: WgPokemon) -> bool:
	var found := find(pokemon)
	if found == null:
		return false
	_roamers.erase(found)
	return true


## The roamer of `pokemon` (its code), or null if it does not roam.
func find(pokemon: WgPokemon) -> WgRoamer:
	if pokemon == null:
		return null
	for roamer in _roamers:
		if roamer.pokemon.code == pokemon.code:
			return roamer
	return null


## Every roamer, in the order added.
func all() -> Array[WgRoamer]:
	return _roamers.duplicate()


## The player saw where each roams (a world map), or only `roamer` (a
## species' habitat): arriving on its map then sends it to another.
func spot(roamer: WgRoamer = null) -> void:
	for each in _roamers:
		if roamer == null or each == roamer:
			each.spotted = true


## The first roamer coming out on a step that brings a wild Pokémon out on
## `terrain` and `area` of the map on screen: there, alive, and its one
## chance in `chance` drawn. Null if none.
func appearing(terrain: StringName, area: int) -> WgRoamer:
	for roamer in _roamers:
		if (
			roamer.is_at(_maps.current_id, terrain, area)
			and _rng.randi_range(0, roamer.chance - 1) == 0
		):
			return roamer
	return null


## The player arrived on a map (a warp, a door, a crossing): the fainted
## roamers are gone and each other may go elsewhere (`move`).
func arrived() -> void:
	drop_fainted()
	for roamer: WgRoamer in _roamers.duplicate():
		move(roamer)


## A battle against `roamer` ended with `result`: caught or fainted, it is
## gone; else it was spotted. Then every roamer may go elsewhere, as after
## a warp.
func ended(roamer: WgRoamer, result: StringName) -> void:
	if result == &"caught":
		_roamers.erase(roamer)
	roamer.spotted = true
	arrived()
	fought.emit(roamer, result)


## Drops every roamer fainted.
func drop_fainted() -> void:
	for roamer: WgRoamer in _roamers.duplicate():
		if not roamer.pokemon.is_alive():
			_roamers.erase(roamer)


## Sends `roamer` where the hook `roamer_move` says, given the map on
## screen; a new map makes it unspotted.
func move(roamer: WgRoamer) -> void:
	var next: Variant = _hooks.filter(MOVE_HOOK, roamer.map, [roamer, _maps.current_id])
	var to := StringName(str(next)) if next != null else roamer.map
	if to != roamer.map:
		roamer.map = to
		roamer.spotted = false


## The engine's `roamer_move`, the reference's: a roamer not placed yet, or
## on map `here` once spotted, goes to another of its maps, drawn; else it
## stays on `map`. One of a single map stays on it.
func move_as_the_reference(map: StringName, roamer: WgRoamer, here: StringName) -> StringName:
	if not roamer.map.is_empty() and not (roamer.map == here and roamer.spotted):
		return map
	var others: Array[StringName] = []
	for id in roamer.maps:
		if id != roamer.map:
			others.append(id)
	if others.is_empty():
		return roamer.maps[0] if not roamer.maps.is_empty() else map
	return others[_rng.randi_range(0, others.size() - 1)]


## The roamers, as the save keeps them.
func state() -> Array:
	return _roamers.map(func(roamer: WgRoamer) -> Dictionary: return roamer.to_data())


## The roamers of `saved` (`state()`'s), each bound to the game's data.
func restore(saved: Variant) -> void:
	_roamers.clear()
	for data: Variant in saved if saved is Array else []:
		var roamer := WgRoamer.from_data(data) if data is Dictionary else null
		if roamer == null:
			continue
		if maker != null:
			maker.bind(roamer.pokemon)
		_roamers.append(roamer)
