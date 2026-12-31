# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## Wild Pokémon: the tables found by id (registered, then
## `res://encounters/<id>.tres`, then what sources give), and drawing one
## among the current map's tables.
class_name WgEncountersService
extends RefCounted

## A wild Pokémon came out: `{species, form, level, shiny_rate, gender,
## table}`.
signal encountered(pokemon: Dictionary)

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Catalog := preload("res://addons/wildgrass/pokemon/catalog.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _Story := preload("res://addons/wildgrass/story/story.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const _Tiles := preload("res://addons/wildgrass/tiles/tiles.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Pokedex := preload("res://addons/wildgrass/pokedex/pokedex.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _DrawnPokemon := preload("res://addons/wildgrass/wild/drawn_pokemon.gd")
const _EncounterDraw := preload("res://addons/wildgrass/wild/encounter_draw.gd")

## What the engine's `start` says.
const ANNOUNCE := "wg.wild.appeared"
## What of a wild Pokémon the maker takes as its options.
const MAKER_OPTIONS := _DrawnPokemon.MAKER_OPTIONS
## The rods, whose Pokémon met in a row make a fishing chain.
const RODS: Array[StringName] = [&"old_rod", &"good_rod", &"super_rod"]
## A fishing chain counts this many at most, each giving this many more
## tries at a shiny code.
const CHAIN_MAX := 20
const CHAIN_TRIES := 2

@warning_ignore("shadowed_global_identifier") var log: _Log
## -1: the chance; 1: every step that can; 0: never.
var forced := -1
## True: no wild Pokémon comes out of a step (RPG Maker's Change
## Encounter), the countdowns standing still and drawn again once allowed;
## the debug tool's `forced` 1 neither. Saved.
var disabled := false:
	set(value):
		if value != disabled:
			_countdowns.clear()
		disabled = value
## How many wild Pokémon came out.
var count := 0
## The last one.
var last := {}
## Awaited with a wild Pokémon once it came out: the engine sets its wild
## battle (`Wildgrass.battles.start_wild`); `announce` only says it
## appeared.
var start: Callable
## The trainers beside the player in the wild (`func() ->
## Array[StringName]`, the battles service's `wild_allies`: the first's id,
## the second's, each empty for none): a table then brings at least two
## Pokémon, three with a second, as the reference's. None: never.
var allied: Callable
## The party, whose lead changes what comes out (feature 31), and the
## weather some of its abilities need: given by the engine. Two of its
## Pokémon swapped draw the countdowns again, the new lead's ability
## counting at once.
var party: WgPartyService:
	set(value):
		if party != null:
			party.changed.disconnect(_on_party_changed)
		party = value
		if party != null:
			party.changed.connect(_on_party_changed)
		_order = _order_of()
var weather: WgWeatherService
## The items and the bag a Repel is read from and used up in (feature 31).
var items: WgItemsService
var bag: WgBagService
## The Repel's words: used, still on, worn off, worn off with another in
## the bag.
var repel_used_text := "wg.bag.used"
var repel_linger_text := "wg.repel.linger"
var repel_off_text := "wg.repel.off"
var repel_again_text := "wg.repel.again"
## A wild Pokémon a tool brought out (a rod, Rock Smash, Headbutt),
## waiting for an event's wild battle (feature 31); {} if none.
var pending := {}
## The steps the Repel has left, and the item used; saved.
var repel_steps := 0
var repel_item: StringName = &""
## The roaming Pokémon: one comes out instead of a wild Pokémon where it is.
var roaming: WgRoaming
## The Poké Radar: its patches, its chain, its battery.
var radar: WgPokeRadar
## The Pokémon met in a row with a rod, as the reference's fishing chain:
## each one met is made with `CHAIN_TRIES` more tries at a shiny code for
## each before it (`CHAIN_MAX` at most). A bite missed, one met otherwise,
## a shiny one met and another map end it. Not saved.
var fishing_chain := 0

var _config: _ConfigRegistry
var _maps: _Maps
var _story: _Story
var _species: _SpeciesData
var _catalog: _Catalog
var _tiles: _Tiles
var _hooks: _Hooks
var _pokedex: _Pokedex
var _dialogue: _Dialogue
var _rng := RandomNumberGenerator.new()
## Draws among the tables, with the same chance.
var _draw: _EncounterDraw
## Each terrain's countdown on the current map (feature 31): `"terrain
## area"` -> steps left; drawn again on arriving and after an encounter.
var _countdowns: Dictionary[String, int] = {}
var _repel_ended := false
## A game just loaded: its map's arrival moves no roamer, as the reference's.
var _loaded := false
## The party's Pokémon in order, by instance id, as last seen.
var _order: Array[int] = []


func _init(
	paths: _Paths,
	logger: _Log,
	config_registry: _ConfigRegistry,
	maps: _Maps,
	story: _Story,
	species: _SpeciesData,
	tiles: _Tiles,
	hooks: _Hooks,
	pokedex: _Pokedex,
	dialogue: _Dialogue
) -> void:
	log = logger
	_tiles = tiles
	_hooks = hooks
	_pokedex = pokedex
	_dialogue = dialogue
	start = announce
	_config = config_registry
	_maps = maps
	_story = story
	_species = species
	roaming = WgRoaming.new(hooks, maps, _rng)
	_draw = _EncounterDraw.new(logger, config_registry, species, _rng)
	radar = WgPokeRadar.new(self, logger, config_registry, maps, tiles, species)
	_catalog = _Catalog.new(
		paths, logger, &"encounters", WgEncounterTable, &"encounters", "encounter table"
	)
	maps.map_changed.connect(_on_map_changed)
	_rng.randomize()


func config() -> WgEncountersConfig:
	return _config.get_config(&"encounters") as WgEncountersConfig


## Makes `table` known by its id; it wins over a resource or a source's.
func register(table: WgEncounterTable) -> void:
	_catalog.register(table, table.id)


## Adds an origin of tables: `read` is given an id the engine does not have
## and returns its `WgEncounterTable`, or null; `ids` returns the ids it has.
func add_source(read: Callable, ids := Callable()) -> void:
	_catalog.add_source(read, ids)


## The table of that id; null, logged once, if unknown.
func find(id: StringName) -> WgEncounterTable:
	return _catalog.find(id) as WgEncounterTable


## The id of every table known, none read.
func ids() -> Array[StringName]:
	return _catalog.ids()


## Makes the chance repeatable.
@warning_ignore("shadowed_global_identifier")
func seed(value: int) -> void:
	_rng.seed = value
	radar.seed(value)


## The current map's `WgEncounters` node, or null.
func map_node() -> WgEncounters:
	return _find_node(_maps.current) if _maps.current != null else null


## The tables of the current map that fit the terrain, the tool and the area,
## their condition holding.
func tables_for(terrain: StringName, tool := &"", area := 0) -> Array[WgEncounterTable]:
	var found: Array[WgEncounterTable] = []
	var node := map_node()
	if node == null:
		return found
	for table in _tables_of(node):
		if table != null and table.fits(terrain, tool, area) and _story.check(table.condition):
			found.append(table)
	return found


## A wild Pokémon of the current map's tables, `{species, form, level,
## shiny_rate, gender, table}` (and the `nature` and `held_item` the lead gave
## it), or {} if none fits or the lead scared it off. Each entry is drawn
## first (its level, its gender), then weighed by what the lead favours
## (feature 31). A table of a `count` above 1 brings `others` with it, the
## rest of its double, triple or horde, each as the first without
## `terrain` and `tool`; or no one if too few can. A trainer beside the
## player (`allied`) makes a single table's a double, a second one beside
## it a triple.
func draw(terrain: StringName, tool := &"", area := 0) -> Dictionary:
	# A Repel keeps none away from a tool.
	var chosen := _draw.draw(
		tables_for(terrain, tool, area), lead(), repel_steps > 0 and tool.is_empty(), amount
	)
	if chosen.is_empty():
		return {}
	# What a battle's balls read (feature 33): the terrain, the tool.
	chosen["terrain"] = terrain
	chosen["tool"] = tool
	return chosen


## How many come out at once from `table`: its `count`, at least two with
## a trainer beside the player and three with a second (`allied`).
func amount(table: WgEncounterTable) -> int:
	var wanted := table.count
	var allies: Array = allied.call() if allied.is_valid() else []
	for place in allies.size():
		if not str(allies[place]).is_empty():
			wanted = maxi(wanted, place + 2)
	return wanted


## The terrain and area of the cell `walker` faces: [terrain, area].
func faced(walker: WgWalker) -> Array:
	return terrain_at(walker.cell + walker.facing)


## The terrain and area of `cell`: its `encounter` and `encounter_area`
## data, [terrain, area]; a tile naming no terrain, or no tile, is
## `WgEncounterTable.GROUND`, as the reference's.
func terrain_at(cell: Vector2i) -> Array:
	var terrain: Variant = _tiles.data(cell, &"encounter")
	var area: Variant = _tiles.data(cell, &"encounter_area")
	return [
		(
			StringName(str(terrain))
			if terrain != null and not str(terrain).is_empty()
			else WgEncounterTable.GROUND
		),
		int(area) if area != null else 0
	]


## The battle's place of `cell` (design 41, batch 12): its `battle_place`
## data; empty if none names it (regular ground).
func place_at(cell: Vector2i) -> StringName:
	var place: Variant = _tiles.data(cell, &"battle_place")
	return StringName(str(place)) if place != null else &""


## Where the player stands, for a Pokémon made there (Burmy's cloak,
## `where` of `WgPokemonService`): `{place, outside}`, its cell's battle
## place and whether the map is outside; empty with no player or no map.
func player_place() -> Dictionary:
	var walker := _maps.traveller as WgWalker if _maps != null else null
	var map: WgMap = _maps.current if _maps != null else null
	if walker == null or map == null:
		return {}
	return {"place": place_at(walker.cell), "outside": map.outside}


## True if `tool` brings a wild Pokémon out of the cell `walker` faces
## (feature 31: a rod on water, Rock Smash, Headbutt).
func can_draw_facing(walker: WgWalker, tool: StringName) -> bool:
	var at := faced(walker)
	return not tables_for(at[0], tool, at[1]).is_empty()


## A wild Pokémon `tool` brings out of the cell `walker` faces, kept as
## `pending` for an event's wild battle; {} if none.
func draw_facing(walker: WgWalker, tool: StringName) -> Dictionary:
	var at := faced(walker)
	pending = draw(at[0], tool, at[1])
	return pending


## The wild Pokémon a tool brought out, now taken; {} if none.
func take_pending() -> Dictionary:
	var taken := pending
	pending = {}
	return taken


## True if a fish bites `rod` (feature 31), as the reference's: certain when
## 3 or more of the cells around the one faced are not its water; else the
## rod's chance (`rod_bites`), times `bite_favour` for the lead's
## `bite_abilities`, times 1 + 0.1 a cell around not water. A bite missed
## ends the fishing chain.
func fishing_bite(walker: WgWalker, rod: StringName) -> bool:
	var at := faced(walker)
	var cell := walker.cell + walker.facing
	var creek := 0
	for side: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var around: Variant = _tiles.data(cell + side, &"encounter")
		if around == null or StringName(str(around)) != at[0]:
			creek += 1
	if creek >= 3:
		return true
	var rules := config()
	var rate := float(rules.rod_bites.get(String(rod), 30.0))
	var leader := lead()
	if leader != null and String(leader.ability) in rules.bite_abilities:
		rate *= rules.bite_favour
	rate *= 1.0 + 0.1 * creek
	var bit := _rng.randf() * 100.0 < rate
	if not bit:
		fishing_chain = 0
	return bit


## Uses Repel `id` (an item of kind `repel`, `data.steps`): its steps
## from now on, then "{player} used the {item}."; one still on says so and
## none is used. True if used.
func use_repel(id: StringName) -> bool:
	if repel_steps > 0:
		await _dialogue.say(repel_linger_text)
		return false
	var found: WgItem = items.item(id) if items != null else null
	if found == null or int(found.data.get("steps", 0)) <= 0:
		return false
	repel_steps = int(found.data["steps"])
	repel_item = id
	await _dialogue.say(repel_used_text, {"values": {"item": found.name}})
	return true


## True once, after the step that wore the Repel off.
func repel_ended() -> bool:
	var ended := _repel_ended
	_repel_ended = false
	return ended


## Says the Repel wore off; with another of it in the bag, asks whether to
## use it, Yes using it (feature 31). No ends it only: the reference's No
## lost the next encounter.
func end_repel() -> void:
	if bag == null or not bool(bag.has(repel_item)):
		await _dialogue.say(repel_off_text)
		return
	if await _dialogue.confirm(repel_again_text):
		var found: WgItem = items.item(repel_item) if items != null else null
		if found != null and bag.remove(repel_item, 1):
			repel_steps = int(found.data.get("steps", 0))


## The Repel, the roaming Pokémon and `disabled`, as the save keeps them.
func state() -> Dictionary:
	return {
		"repel_steps": repel_steps,
		"repel_item": String(repel_item),
		"roamers": roaming.state(),
		"disabled": disabled,
	}


func restore(saved: Dictionary) -> void:
	repel_steps = int(saved.get("repel_steps", 0))
	repel_item = StringName(str(saved.get("repel_item", "")))
	disabled = bool(saved.get("disabled", false))
	_repel_ended = false
	roaming.restore(saved.get("roamers", []))
	_loaded = not saved.is_empty()


func reset() -> void:
	restore({})


## The party's first Pokémon not fainted and not an egg: the lead whose
## ability and held item change what comes out; null if none.
func lead() -> WgPokemon:
	if party == null:
		return null
	for member: WgPokemon in party.all():
		if member.is_alive():
			return member
	return null


## The steps' factor the lead gives (feature 31): its ability's and its
## held item's; when they pull opposite ways, the ability's, as the
## reference's.
func frequency_factor() -> float:
	var leader := lead()
	if leader == null:
		return 1.0
	var rules := config()
	var by_ability := 1.0
	var given: Variant = rules.frequency_abilities.get(String(leader.ability))
	if given is Dictionary:
		var rule: Dictionary = given
		if weather != null and weather.shown() == StringName(str(rule.get("weather", ""))):
			by_ability = float(rule.get("factor", 1.0))
	elif given != null:
		by_ability = float(given)
	var by_item := float(rules.frequency_items.get(String(leader.held_item), 1.0))
	if by_ability >= 1.0 and by_item >= 1.0 or by_ability <= 1.0 and by_item <= 1.0:
		return by_ability * by_item
	return by_ability


## What a step of `walker` brings out: a wild Pokémon, or {} (feature 31,
## the reference's countdown). A roaming Pokémon there comes out first, a
## Repel not keeping it away (`roamer_of`). Each terrain of the map's step tables has
## its countdown; every step `counted` (not a jump, nor a slide) counts all
## of them down, wherever the walker is. On the step one reaches zero, a
## Pokémon of that terrain comes out if the walker stands on it; otherwise
## that chance is lost. A countdown at zero is drawn again. A patch the
## Poké Radar made rustle comes before them all: its Pokémon comes out, no
## countdown counted.
func roll(walker: WgWalker, counted := true) -> Dictionary:
	if not counted:
		return {}
	if repel_steps > 0:
		repel_steps -= 1
		_repel_ended = repel_steps == 0
	if forced == 0 or disabled:
		return {}
	var rustling := radar.take(walker.cell, walker.level)
	if not rustling.is_empty():
		return rustling
	var at := terrain_at(walker.cell)
	var here := "%s %d" % at
	var hit := false
	_draw_missing()
	for key: String in _countdowns.keys():
		_countdowns[key] -= 1
		if _countdowns[key] <= 0:
			hit = hit or key == here
			_countdowns[key] = _countdown_of(key)
	if not (hit or forced == 1):
		return {}
	var roamer := roaming.appearing(at[0], at[1])
	if roamer != null:
		return roamer_of(roamer, at[0])
	return draw(at[0], &"", at[1])


## A wild Pokémon of the ground `walker` stands on, at once, no countdown
## counted (Sweet Scent, feature 42): a roaming Pokémon there first, else a
## draw of its step tables; {} if none.
func draw_here(walker: WgWalker) -> Dictionary:
	var at := terrain_at(walker.cell)
	var roamer := roaming.appearing(at[0], at[1])
	if roamer != null:
		return roamer_of(roamer, at[0])
	return draw(at[0], &"", at[1])


## The wild Pokémon `roamer` comes out as, out of `terrain`: its Pokémon
## itself, fought as it is, running away as soon as it may.
func roamer_of(roamer: WgRoamer, terrain: StringName) -> Dictionary:
	var pokemon := roamer.pokemon
	return {
		"species": pokemon.species,
		"form": pokemon.form,
		"level": pokemon.level,
		"gender": pokemon.gender,
		"pokemon": pokemon,
		"foe_flees": true,
		"roamer": roamer,
		"terrain": terrain,
		"tool": &"",
	}


## Steps left on the countdown of `terrain` and `area` on the current map;
## -1 if it has none.
func countdown(terrain: StringName, area := 0) -> int:
	_draw_missing()
	return _countdowns.get("%s %d" % [terrain, area], -1)


## A new map: its countdowns drawn as it is walked, the fishing chain
## ended; the roamers may go elsewhere, but on a loaded game's map. A method, not a lambda: the maps
## would keep this alive.
func _on_map_changed(_map: WgMap) -> void:
	_countdowns.clear()
	fishing_chain = 0
	if _loaded:
		_loaded = false
		roaming.drop_fainted()
	else:
		roaming.arrived()


## The party changed: the same Pokémon in another order draw the
## countdowns again, as the reference's party screen.
func _on_party_changed() -> void:
	var order := _order_of()
	var was := _order.duplicate()
	var now := order.duplicate()
	was.sort()
	now.sort()
	var swapped := order != _order and was == now
	_order = order
	if swapped:
		redraw()


func _order_of() -> Array[int]:
	var order: Array[int] = []
	for member: WgPokemon in party.all() if party != null else []:
		order.append(member.get_instance_id())
	return order


## Draws every countdown again: after an encounter, as the reference.
func redraw() -> void:
	_countdowns.clear()
	_draw_missing()


## A countdown for each terrain of the map's step tables that has none.
func _draw_missing() -> void:
	for key: String in _terrains():
		if not _countdowns.has(key):
			_countdowns[key] = _countdown_of(key)


## Each terrain and area of the map's step tables (no tool), in order, and
## its steps on average: the first table's own, else the map's.
func _terrains() -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {}
	var node := map_node()
	if node == null:
		return found
	for table in _tables_of(node):
		if table == null or not table.tool.is_empty():
			continue
		var key := "%s %d" % [table.terrain, table.area]
		if not found.has(key):
			found[key] = table.steps if table.steps > 0 else node.steps
	return found


## The reference's countdown: `rand(steps) + rand(steps) + 1`, 1 to
## `2 × steps - 1`, most often near `steps`, times the lead's factor; none
## (a huge one) for 0.
func _countdown_of(key: String) -> int:
	var average: int = _terrains().get(key, 0)
	if average <= 0:
		return 1 << 30
	return maxi(
		roundi(
			(
				(_rng.randi_range(0, average - 1) + _rng.randi_range(0, average - 1) + 1)
				* frequency_factor()
			)
		),
		1
	)


func _tables_of(node: WgEncounters) -> Array[WgEncounterTable]:
	var all: Array[WgEncounterTable] = node.tables.duplicate()
	for id in node.table_ids:
		var table := find(id)
		if table != null:
			all.append(table)
	return all


## A wild Pokémon comes out: the hook `wild_encounter` may change it or return
## {} to cancel it; then it is counted, seen in the Pokédex, and `start` is
## awaited. Met with a rod, each is made with the fishing chain's tries
## (`shiny_tries`), then counted in it, a shiny one ending it; met
## otherwise, the chain ends. A roaming one's battle over, the roaming
## Pokémon are told (`WgRoaming.ended`). One out of a patch of the Poké
## Radar goes on with its chain (`WgPokeRadar.ended`), any other ends it; the
## patch shining, it stays shiny unless the hook says. False if cancelled, or if the
## party has no Pokémon able to fight, as the reference.
func meet(pokemon: Dictionary) -> bool:
	if party != null and lead() == null:
		return false
	var rustling := radar.is_taken(pokemon)
	var shining: bool = rustling and pokemon.get("shiny") == true
	var filtered: Variant = _hooks.filter(&"wild_encounter", pokemon)
	var met: Dictionary = filtered if filtered is Dictionary else {}
	if met.is_empty():
		return false
	if shining and not met.has("shiny"):
		met["shiny"] = true
	if not rustling:
		radar.stop()
	count += 1
	last = met
	redraw()
	var fishing := StringName(str(met.get("tool", ""))) in RODS
	if not fishing:
		fishing_chain = 0
	var met_all: Array = [met]
	var others: Variant = met.get("others", [])
	met_all.append_array(others if others is Array else [])
	for one: Dictionary in met_all if fishing_chain > 0 else []:
		one["shiny_tries"] = CHAIN_TRIES * mini(fishing_chain, CHAIN_MAX)
	# A shiny one made for its battle ends the chain.
	var shiny := [false]
	var on_made := func(drawn: WgPokemon) -> void: shiny[0] = shiny[0] or drawn.is_shiny()
	var maker := roaming.maker
	if maker != null:
		maker.pokemon_made.connect(on_made)
	encountered.emit(met)
	_pokedex.see(met["species"], int(met.get("form", 0)))
	var result: Variant = await start.call(met)
	if maker != null:
		maker.pokemon_made.disconnect(on_made)
	if fishing:
		fishing_chain = 0 if shiny[0] else fishing_chain + met_all.size()
	if rustling:
		radar.ended(met, StringName(str(result)) if result != null else &"")
	var roamer: Variant = met.get("roamer")
	if roamer is WgRoamer:
		roaming.ended(roamer, StringName(str(result)) if result != null else &"")
	return true


## The engine's `start`: "A wild {name} appeared!".
func announce(pokemon: Dictionary) -> void:
	var found := _species.find(pokemon["species"])
	await _dialogue.say(
		ANNOUNCE, {"values": {"name": found.name if found != null else str(pokemon["species"])}}
	)


static func _find_node(node: Node) -> WgEncounters:
	if node is WgEncounters:
		return node
	for child in node.get_children():
		var found := _find_node(child)
		if found != null:
			return found
	return null
