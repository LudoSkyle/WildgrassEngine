## The Poké Radar (`Wildgrass.encounters.radar`), as Platinum's: used in the
## grass, up to four patches around the player rustle, one a ring, each
## holding a wild Pokémon drawn at once. The same species met from patch to
## patch makes a chain; the longer it is, the likelier a patch shines, its
## Pokémon shiny for sure. The battery, walked back, is saved; the chain and
## the patches are not. Nothing is drawn before its first use, its chance
## its own: a game without it plays as before. Its numbers are the
## `encounters` config's.
class_name WgPokeRadar
extends RefCounted

## The patches rustling changed: `patches`, empty once all are still.
signal patches_changed
## The chain grew, or ended (0).
signal chain_changed(count: int)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _Tiles := preload("res://addons/wildgrass/tiles/tiles.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const _EncounterDraw := preload("res://addons/wildgrass/wild/encounter_draw.gd")

## The tool of the tables whose Pokémon come out of its patches only; the
## `tool` of each one met there.
const TOOL := &"poke_radar"
## What `use()` says: patches rustle; the battery is not full; nothing
## rustles here; not at this moment (on a bike, surfing, a map changing).
const USED := &"used"
const CHARGING := &"charging"
const NOTHING := &"nothing"
const NOT_NOW := &"not_now"
## The results of a battle that keep the chain.
const KEEPING: Array[StringName] = [&"won", &"caught"]


## A patch rustling.
class Patch:
	extends RefCounted
	var cell := Vector2i.ZERO
	var level := 0
	## How far it is from where the player stood, from 1.
	var ring := 1
	## It shines: its Pokémon is shiny.
	var shiny := false
	## The wild Pokémon in it, as `draw()` of the encounters service gives it.
	var pokemon := {}


## Every patch rustling, the nearest first.
var patches: Array[Patch] = []
## The Pokémon of one species met in a row, each beaten or caught.
var chain := 0
## The species and form chained; empty with no chain.
var species: StringName = &""
var form := 0
## The steps left before the battery is full; saved.
var steps_left := 0
## The walkers and the ride, held weakly: they hold the encounters.
var walkers: WgWalkersService:
	get:
		return _walkers.get_ref() if _walkers != null else null
	set(value):
		_walkers = weakref(value) if value != null else null
var ride: WgRideService:
	get:
		return _ride.get_ref() if _ride != null else null
	set(value):
		_ride = weakref(value) if value != null else null

var _encounters: WeakRef
var _walkers: WeakRef
var _ride: WeakRef
var _config: _ConfigRegistry
var _maps: _Maps
var _tiles: _Tiles
var _rng := RandomNumberGenerator.new()
var _draw: _EncounterDraw
## The Pokémon of the patch walked into, until its battle is over.
var _taken := {}
## The level of the last one chained.
var _level := 1


func _init(
	encounters: WgEncountersService,
	logger: _Log,
	config_registry: _ConfigRegistry,
	maps: _Maps,
	tiles: _Tiles,
	species_data: _SpeciesData
) -> void:
	_encounters = weakref(encounters)
	_config = config_registry
	_maps = maps
	_tiles = tiles
	_rng.randomize()
	_draw = _EncounterDraw.new(logger, config_registry, species_data, _rng)
	maps.map_changed.connect(_on_map_changed)
	maps.cleared.connect(stop)


## Makes its chance repeatable.
@warning_ignore("shadowed_global_identifier")
func seed(value: int) -> void:
	_rng.seed = value


## What `use()` would say now, patches found: `USED`, `CHARGING`, `NOTHING`
## or `NOT_NOW`. Changes nothing.
func check() -> StringName:
	var player := _player()
	if (
		player == null
		or not player.is_inside_tree()
		or _maps.current == null
		or _maps.is_changing
		or (walkers != null and walkers.is_scripted(player))
		or (ride != null and not ride.mode.is_empty())
	):
		return NOT_NOW
	if steps_left > 0:
		return CHARGING
	return USED if _lives_at(player.cell) else NOTHING


## Uses it where the player stands: new patches rustle, the chain kept, the
## battery emptied. With none (`NOTHING`), the battery stays full; in the
## grass, the chain ends.
func use() -> StringName:
	var answer := check()
	if answer != USED:
		return answer
	_rustle(false)
	if patches.is_empty():
		stop()
		return NOTHING
	steps_left = _rules().radar_steps
	return USED


## The steps walked since the last use, up to the config's `radar_steps`:
## the battery full.
func charge() -> int:
	return maxi(_rules().radar_steps - steps_left, 0)


## Every patch still, the chain ended.
func stop() -> void:
	_taken = {}
	species = &""
	form = 0
	if chain != 0:
		chain = 0
		chain_changed.emit(0)
	_calm()


## The patch rustling in `cell` on `level`, or null.
func patch_at(cell: Vector2i, level := 0) -> Patch:
	for patch in patches:
		if patch.cell == cell and patch.level == level:
			return patch
	return null


## The chance, from 0 to 1, that a patch keeping a chain of `count` shines,
## as the main games': none with no chain, the best at `radar_chain_max`.
func shiny_chance(count: int) -> float:
	var rules := _rules()
	if count <= 0:
		return 0.0
	var one_in := (
		rules.radar_shiny_from - rules.radar_shiny_step * mini(count, rules.radar_chain_max)
	)
	return ceilf(65535.0 / one_in) / 65536.0


## The Pokémon of the patch in `cell`, every patch then still; {} if none
## rustles there. The encounters service's step takes it, then meets it.
func take(cell: Vector2i, level := 0) -> Dictionary:
	var patch := patch_at(cell, level)
	if patch == null:
		return {}
	_taken = patch.pokemon
	_calm()
	return _taken


## True if `pokemon` is the one taken last, met now.
func is_taken(pokemon: Dictionary) -> bool:
	return not pokemon.is_empty() and is_same(pokemon, _taken)


## The battle against `met`, out of a patch, ended with `result`: won or
## caught, one of the chain's species makes it grow and patches rustle again
## around the player, the battery left as it is; else the chain ends. Not
## once the map changed or a game was loaded meanwhile.
func ended(met: Dictionary, result: StringName) -> void:
	if _taken.is_empty():
		return
	_taken = {}
	var found := StringName(str(met.get("species", "")))
	if result not in KEEPING or chain > 0 and found != species:
		stop()
		return
	species = found
	form = int(met.get("form", 0))
	_level = int(met.get("level", 1))
	chain += 1
	chain_changed.emit(chain)
	_rustle(result == &"caught")
	if patches.is_empty():
		stop()


## The traveller's step ended (`traveller_stepped` of the walkers): one
## `counted` charges the battery.
func step(counted: bool) -> void:
	if counted and steps_left > 0:
		steps_left -= 1


## The battery as the save keeps it; null, no part written, while it is full.
func saved_state() -> Variant:
	return {"steps_left": steps_left} if steps_left > 0 else null


## Puts back what `saved_state()` gave; the chain and the patches of the game
## played before are gone.
func restore(saved: Dictionary) -> void:
	stop()
	var left: Variant = saved.get("steps_left", 0)
	steps_left = clampi(int(left), 0, _rules().radar_steps) if left is int or left is float else 0


func reset() -> void:
	restore({})


## The ride's mode changed: on a bike or surfing, it ends.
func follow_ride(mode: StringName) -> void:
	if not mode.is_empty():
		stop()


## `walker` came to `cell`, by a step or put there: the traveller farther
## than `radar_reach` from every patch, all are left behind.
func follow_walker(walker: WgWalker, cell: Vector2i, _how: StringName) -> void:
	if patches.is_empty() or walker != _maps.traveller:
		return
	var reach := _rules().radar_reach
	for patch in patches:
		var away := (patch.cell - cell).abs()
		if away.x <= reach.x and away.y <= reach.y:
			return
	stop()


## Patches around the player, in place of those rustling: in each ring, one
## cell drawn, none if it is not fit. In a chain, a patch keeps it by its
## ring's chance, better after a catch: it holds the species chained, and it
## alone may shine. The others hold whoever lives there.
func _rustle(after_catch: bool) -> void:
	patches.clear()
	var player := _player()
	var rules := _rules()
	for at in rules.radar_rates.size() if player != null else 0:
		var ring := at + 1
		var cell := player.cell + _ring_cell(ring, _rng.randi_range(0, 8 * ring - 1))
		if not _is_fit(cell, player):
			continue
		var rate := rules.radar_rates[at] + (rules.radar_catch_bonus if after_catch else 0.0)
		var keeps := chain > 0 and _rng.randf() * 100.0 < rate
		var pokemon := _pokemon_at(cell, keeps)
		if pokemon.is_empty():
			continue
		if (
			keeps
			and not pokemon.has("shiny")
			and int(pokemon.get("shiny_rate", 0)) >= 0
			and _rng.randf() < shiny_chance(chain)
		):
			pokemon["shiny"] = true
		var patch := Patch.new()
		patch.cell = cell
		patch.level = player.level
		patch.ring = ring
		patch.shiny = pokemon.get("shiny") == true
		patch.pokemon = pokemon
		patches.append(patch)
	patches_changed.emit()


## The cell `index` of the square ring `ring` cells away, from its top left,
## clockwise.
static func _ring_cell(ring: int, index: int) -> Vector2i:
	var along := index % (2 * ring)
	match floori(index / (2.0 * ring)):
		0:
			return Vector2i(along - ring, -ring)
		1:
			return Vector2i(ring, along - ring)
		2:
			return Vector2i(ring - along, ring)
	return Vector2i(-ring, ring - along)


## Who is in the patch of `cell`: drawn among the terrain's tables, those of
## steps and the Radar's own; to keep the chain, among their entries of the
## species chained, or, none left there, that species at its last level.
## One at a time, whatever a table's `count`; more with trainers beside the
## player. A Repel keeps none away and the lead scares none off.
func _pokemon_at(cell: Vector2i, keeps: bool) -> Dictionary:
	var encounters := _service()
	var at := encounters.terrain_at(cell)
	var tables: Array[WgEncounterTable] = []
	for table in _tables_at(at):
		var single := WgEncounterTable.new()
		single.id = table.id
		for entry in table.pokemon:
			if not keeps or _is_chained(entry):
				single.pokemon.append(entry)
		if not single.pokemon.is_empty():
			tables.append(single)
	if keeps and tables.is_empty():
		var last := WgEncounterTable.new()
		last.pokemon.append({"species": species, "form": form, "min_level": _level})
		tables.append(last)
	var drawn := _draw.draw(tables, encounters.lead(), false, encounters.amount, false)
	if not drawn.is_empty():
		drawn["terrain"] = at[0]
		drawn["tool"] = TOOL
	return drawn


func _is_chained(entry: Dictionary) -> bool:
	return (
		StringName(str(entry.get("species", ""))) == species and int(entry.get("form", 0)) == form
	)


## The tables of the terrain and area `at`, those of steps first.
func _tables_at(at: Array) -> Array[WgEncounterTable]:
	var encounters := _service()
	var tables := encounters.tables_for(at[0], &"", at[1])
	tables.append_array(encounters.tables_for(at[0], TOOL, at[1]))
	return tables


## True if wild Pokémon live in the grass of `cell`, and may come out.
func _lives_at(cell: Vector2i) -> bool:
	var encounters := _service()
	if encounters == null or encounters.disabled or encounters.forced == 0:
		return false
	var at := encounters.terrain_at(cell)
	return String(at[0]) in _rules().radar_terrains and not _tables_at(at).is_empty()


## True if `cell` may rustle for `player`: grass of the current map where
## wild Pokémon live, on the player's level, with nothing solid, nobody and
## no event, interactable, trigger or door on it.
func _is_fit(cell: Vector2i, player: WgWalker) -> bool:
	if (
		_maps.map_at(_tiles.center_of(cell)) != _maps.current
		or not _lives_at(cell)
		or player.level > 0 and _tiles.data(cell, &"floor") != player.level
		or _tiles.is_solid(cell, player.level)
	):
		return false
	return not _is_occupied(cell, player)


func _is_occupied(cell: Vector2i, player: WgWalker) -> bool:
	var level := player.level
	var service := walkers
	if service != null and service.door_at(cell) != null:
		return true
	for walker: WgWalker in service.all() if service != null else []:
		if walker.level == level and cell in [walker.cell, walker.destination]:
			return true
	for node: Node in player.get_tree().get_nodes_in_group(WgInteractable.GROUP):
		var thing := node as WgInteractable
		var origin := _tiles.cell_of(thing.global_position)
		if thing.level == level and Rect2i(origin, thing.size).has_point(cell):
			return true
	for node: Node in player.get_tree().get_nodes_in_group(WgTrigger.GROUP):
		var trigger := node as WgTrigger
		if trigger.covers(_tiles.cell_of(trigger.global_position), cell, level):
			return true
	return false


func _calm() -> void:
	if not patches.is_empty():
		patches.clear()
		patches_changed.emit()


func _on_map_changed(_map: WgMap) -> void:
	stop()


func _player() -> WgWalker:
	return _maps.traveller as WgWalker


func _service() -> WgEncountersService:
	return _encounters.get_ref() as WgEncountersService


func _rules() -> WgEncountersConfig:
	return _config.get_config(&"encounters") as WgEncountersConfig
