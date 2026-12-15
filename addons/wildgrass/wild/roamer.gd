## A Pokémon roaming from map to map (`Wildgrass.encounters.roaming`): it
## comes out instead of a wild one where it is, runs away, and keeps what
## its battles did to it until it is caught or fainted.
class_name WgRoamer
extends RefCounted

## The Pokémon itself: its HP, status and PP stay from one battle to the next.
var pokemon: WgPokemon
## One chance in `chance` that it comes out, where it is, on a step that
## brings a wild Pokémon out.
var chance := 1
## The maps it roams over.
var maps: Array[StringName] = []
## The tiles it comes out of on its map: their `encounter` and
## `encounter_area` data.
var terrain: StringName = &"grass"
var area := 0
## The map it is on; empty until it is placed.
var map: StringName = &""
## True once the player met it (or saw where it is): arriving on its map
## then sends it to another.
var spotted := true


## True if it may come out on `on_map`, on `on_terrain` and `on_area`: alive,
## and there.
func is_at(on_map: StringName, on_terrain: StringName, on_area: int) -> bool:
	return (
		pokemon != null
		and pokemon.is_alive()
		and map == on_map
		and terrain == on_terrain
		and area == on_area
	)


## Everything it is, as a Dictionary JSON holds.
func to_data() -> Dictionary:
	return {
		"pokemon": pokemon.to_data() if pokemon != null else {},
		"chance": chance,
		"maps": maps.map(func(id: StringName) -> String: return String(id)),
		"terrain": String(terrain),
		"area": area,
		"map": String(map),
		"spotted": spotted,
	}


## A roamer from `to_data()`'s, its Pokémon not bound; null without one.
static func from_data(data: Dictionary) -> WgRoamer:
	var kept: Variant = data.get("pokemon")
	if not kept is Dictionary or (kept as Dictionary).is_empty():
		return null
	var roamer := WgRoamer.new()
	roamer.pokemon = WgPokemon.from_data(kept)
	roamer.chance = maxi(int(data.get("chance", 1)), 1)
	var listed: Variant = data.get("maps", [])
	for id: Variant in listed if listed is Array else []:
		roamer.maps.append(StringName(str(id)))
	roamer.terrain = StringName(str(data.get("terrain", "grass")))
	roamer.area = int(data.get("area", 0))
	roamer.map = StringName(str(data.get("map", "")))
	roamer.spotted = bool(data.get("spotted", true))
	return roamer
