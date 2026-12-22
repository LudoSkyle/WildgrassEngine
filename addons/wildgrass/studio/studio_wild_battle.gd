## The wild encounters as the reference's scripts call them (`$wild_battle`,
## feature 31): a rod's bite, whether a rod, Rock Smash or Headbutt brings
## a Pokémon out of the cell the player faces, and that Pokémon kept for
## the event's wild battle; the roaming Pokémon; a wild battle of the
## script's own; the fishing chain; whether one can come out here.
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
var _call_wild: Callable


## `events` gives the maps, the texts and the log; `from_hash` makes a
## Pokémon of Studio's hash (the script context's `pokemon_from_hash`);
## `call_wild` plays a wild battle once the script ends (its
## `call_battle_wild`).
func _init(
	encounters: WgEncountersService,
	player: WgWalker,
	events: WgEventsService = null,
	from_hash := Callable(),
	call_wild := Callable()
) -> void:
	_encounters = encounters
	_player = player
	_events = weakref(events) if events != null else null
	_from_hash = from_hash
	_call_wild = call_wild


## A wild battle against the species `id` at `level` (a symbol or a
## national number), then `others`' species and levels in turn; or against
## `id`, a Pokémon ready, and `others`, Pokémon too (`start_battle`): played
## once the script ends, never lost (the script context's
## `call_battle_wild`). It ends the fishing chain, as any not met with a
## rod. Studio's `battle_id` is not given: the battle's events are the
## map's.
func start_battle(id: Variant, level: Variant = 70, ...others: Array) -> void:
	if not _call_wild.is_valid():
		_log_error("start_battle: no wild battle here")
		return
	_call_wild.callv([id, level] + others)


## The same Pokémon kept for the next event's wild battle (`init_battle`,
## the encounters' `pending`), not started.
func init_battle(id: Variant, level: Variant = 70, ...others: Array) -> void:
	if _encounters == null:
		return
	var first := _StudioPokemon.engine_of(id)
	var met: Array[Dictionary] = []
	if first != null:
		met.append({"pokemon": first, "species": first.species})
		for other: Variant in others:
			var ready := _StudioPokemon.engine_of(other)
			if ready != null:
				met.append({"pokemon": ready, "species": ready.species})
	else:
		met.append({"species": _species_of(id), "level": int(level)})
		for at in range(0, others.size() - 1, 2):
			met.append({"species": _species_of(others[at]), "level": int(others[at + 1])})
	var found := met[0]
	if met.size() > 1:
		found["others"] = met.slice(1)
	_encounters.pending = found


## True if a wild Pokémon can come out (`available?`): the party has one
## able to fight, and a tool brought one out, or the player stands on a
## step table's terrain where a roaming Pokémon is (its chance not drawn),
## or whose Pokémon a Repel does not all keep away (all below the level of
## the party's first), as the reference's.
func available() -> bool:
	if not _ready() or _encounters.lead() == null:
		return false
	if not _encounters.pending.is_empty():
		return true
	var at := _encounters.terrain_at(_player.cell)
	var tables := _encounters.tables_for(at[0], &"", at[1])
	if tables.is_empty():
		return false
	var events := _events_service()
	var here: StringName = events.maps.current_id if events != null else &""
	if _encounters.roaming.all().any(func(r: WgRoamer) -> bool: return r.is_at(here, at[0], at[1])):
		return true
	var party := _encounters.party
	if _encounters.repel_steps <= 0 or party == null or party.all().is_empty():
		return true
	var first: WgPokemon = party.all()[0]
	return tables[0].pokemon.any(
		func(entry: Dictionary) -> bool:
			return int(entry.get("max_level", entry.get("min_level", 1))) >= first.level
	)


## True if `pokemon` roams (`is_roaming?`, as `roaming?`).
func is_roaming(pokemon: Variant) -> bool:
	return roaming(pokemon)


## How many come out at once from group `group` (its id, or the table)
## (`encounter_amount`): its count, raised by the trainers beside the
## player; 1 for an unknown group.
func encounter_amount(group: Variant) -> int:
	var table: WgEncounterTable = group if group is WgEncounterTable else null
	if table == null and _encounters != null:
		table = _encounters.find(StringName(str(group)))
	return _encounters.amount(table) if table != null else 1


## The fishing chain (`compute_fishing_chain`): the Pokémon met in a row
## with a rod, 20 at most.
func compute_fishing_chain() -> int:
	if _encounters == null:
		return 0
	return mini(_encounters.fishing_chain, WgEncountersService.CHAIN_MAX)


## Ends the fishing chain (`reset_encounters_history`).
func reset_encounters_history() -> void:
	if _encounters != null:
		_encounters.fishing_chain = 0


## The map's groups read again (`load_groups`): the engine reads them at
## each step; their countdowns are drawn again.
func load_groups() -> void:
	if _encounters != null:
		_encounters.redraw()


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
	return _StudioPokemon.new(made.pokemon, events.texts, events.party) if made != null else null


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
		var party: WgPartyService = events.party if events != null else null
		block.call(
			_StudioPokemon.new(roamer.pokemon, events.texts if events != null else null, party)
		)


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


## The species `id` names (a symbol or a national number), as its id.
func _species_of(id: Variant) -> StringName:
	var events := _events_service()
	var species: WgSpeciesService = events.species if events != null else null
	var found: WgSpecies = species.of_number(id) if id is int and species != null else null
	return found.id if found != null else StringName(str(id))


func _log_error(message: String) -> void:
	var events := _events_service()
	if events != null:
		events.log.error(&"events", message)
