## The wild encounters as the reference's scripts call them (`$wild_battle`,
## feature 31): a rod's bite, whether a rod, Rock Smash or Headbutt brings
## a Pokémon out of the cell the player faces, and that Pokémon kept for
## the event's wild battle; the roaming Pokémon.
extends RefCounted

const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

## The reference's rods and hidden Pokémon, as the engine's tools.
const TOOLS: Dictionary[StringName, StringName] = {
	&"normal": &"old_rod",
	&"super": &"good_rod",
	&"mega": &"super_rod",
	&"rock": &"rock_smash",
	&"headbutt": &"headbutt",
}
## The terrains a rod fishes in: Studio's ponds and sea.
const WATERS: Array[StringName] = [&"pond", &"ocean"]
## The reference's zone types (`$env.get_zone_type`) as the engine's
## terrains; any other is regular ground.
const ZONE_TERRAINS: Dictionary[int, StringName] = {
	1: &"grass",
	2: &"tall_grass",
	3: &"cave",
	4: &"mountain",
	5: &"sand",
	6: &"pond",
	7: &"ocean",
	8: &"under_water",
	9: &"snow",
	10: &"ice",
}

## Where a roaming Pokémon roams, by the reference's `proc_id`: Studio's map
## numbers, its zone type and its terrain tag (`area`). The reference's
## own two; a game's script context may add its own.
static var routes: Dictionary[int, Dictionary] = {
	0: {"maps": [1], "zone_type": 1, "tag": 1},
	1: {"maps": [5, 20], "zone_type": 1, "tag": 0},
}

var _encounters: WgEncountersService
var _player: WgWalker
var _events: WeakRef
var _from_hash: Callable


## `events` gives the maps, the texts and the log; `from_hash` makes a
## Pokémon of Studio's hash (the script context's `pokemon_from_hash`).
func _init(
	encounters: WgEncountersService,
	player: WgWalker,
	events: WgEventsService = null,
	from_hash := Callable()
) -> void:
	_encounters = encounters
	_player = player
	_events = weakref(events) if events != null else null
	_from_hash = from_hash


## Makes a Pokémon roam (`add_roaming_pokemon`): `pokemon`, a Pokémon or
## Studio's hash, over route `proc_id` (`routes`), one chance in `chance`;
## the Pokémon, or null, logged, for an unknown route or no Pokémon.
func add_roaming_pokemon(chance: int, proc_id: int, pokemon: Variant) -> _StudioPokemon:
	var events := _events_service()
	var given := _StudioPokemon.engine_of(pokemon)
	if given == null and pokemon is Dictionary and _from_hash.is_valid():
		given = _StudioPokemon.engine_of(_from_hash.call(pokemon))
	var route: Dictionary = routes.get(proc_id, {})
	if given == null or route.is_empty() or events == null:
		if events != null:
			events.log.error(&"events", "add_roaming_pokemon: no Pokémon, or no route %d" % proc_id)
		return null
	var maps: Array[StringName] = []
	for number: Variant in route.get("maps", []):
		var named := events.maps.map_of_number(int(number))
		if named.is_empty():
			events.log.error(
				&"events", "no map numbered %d: give it in the map config's numbers" % int(number)
			)
		else:
			maps.append(named)
	var terrain: StringName = ZONE_TERRAINS.get(
		int(route.get("zone_type", 0)), WgEncounterTable.GROUND
	)
	var made := _encounters.roaming.add(given, maps, terrain, int(route.get("tag", 0)), chance)
	return _StudioPokemon.new(made.pokemon, events.texts) if made != null else null


## Stops `pokemon` from roaming (`remove_roaming_pokemon`).
func remove_roaming_pokemon(pokemon: Variant) -> void:
	_encounters.roaming.remove(_StudioPokemon.engine_of(pokemon))


## True if `pokemon` roams (`roaming?`).
func roaming(pokemon: Variant) -> bool:
	return _encounters.roaming.find(_StudioPokemon.engine_of(pokemon)) != null


## The roaming Pokémon, each the engine's `WgRoamer` (`roaming_pokemons`).
func roaming_pokemons() -> Array[WgRoamer]:
	return _encounters.roaming.all()


## Calls `block` with each roaming Pokémon, as Studio's scripts see it
## (`each_roaming_pokemon`).
func each_roaming_pokemon(block: Callable) -> void:
	var events := _events_service()
	for roamer in _encounters.roaming.all():
		block.call(_StudioPokemon.new(roamer.pokemon, events.texts if events != null else null))


## The world map was seen: every roaming Pokémon is spotted
## (`on_map_viewed`).
func on_map_viewed() -> void:
	_encounters.roaming.spot()


## True if a fish bites the rod `type` (`:normal`, `:super`, `:mega`).
func check_fishing_chances(type: Variant) -> bool:
	return (
		_ready()
		and bool(_encounters.fishing_bite(_player, TOOLS.get(StringName(str(type)), &"old_rod")))
	)


## True if the rod `rod` brings a Pokémon out of the water faced, a pond or
## the sea, as the reference's; `start`: drawn and kept for the wild
## battle, null returned.
func any_fish(rod: Variant = &"normal", start := false) -> Variant:
	if not _ready() or _encounters.faced(_player)[0] not in WATERS:
		return false
	return _any(rod, start)


## The same for Rock Smash (`:rock`) and Headbutt (`:headbutt`).
func any_hidden_pokemon(rod: Variant = &"rock", start := false) -> Variant:
	return _any(rod, start)


func _any(rod: Variant, start: bool) -> Variant:
	var tool: StringName = TOOLS.get(StringName(str(rod)), &"")
	if not _ready() or tool.is_empty() or not bool(_encounters.can_draw_facing(_player, tool)):
		return false
	if not start:
		return true
	_encounters.draw_facing(_player, tool)
	return null


func _ready() -> bool:
	return _encounters != null and _player != null


func _events_service() -> WgEventsService:
	return _events.get_ref() as WgEventsService if _events != null else null
