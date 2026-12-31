## A wild Pokémon drawn among tables (feature 31): each entry drawn (its
## level, its gender) and weighed by what the party's lead favours, one
## chosen, the others of its double, triple or horde with it. Its chance is
## the encounters service's.
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const _DrawnPokemon := preload("res://addons/wildgrass/wild/drawn_pokemon.gd")

var _log: _Log
var _config: _ConfigRegistry
var _species: _SpeciesData
var _rng: RandomNumberGenerator
var _warned: Dictionary[String, bool] = {}


func _init(
	logger: _Log,
	config_registry: _ConfigRegistry,
	species: _SpeciesData,
	rng: RandomNumberGenerator
) -> void:
	_log = logger
	_config = config_registry
	_species = species
	_rng = rng


## A wild Pokémon of `tables`, as `draw()` of the encounters service gives
## it, its `terrain` and `tool` aside; {} if none can come out or `leader`
## scared it off. `repelled`: none below the lead's level. `amount` says how
## many come out at once from a table; `scares` false, `leader` scares none off.
func draw(
	tables: Array[WgEncounterTable],
	leader: WgPokemon,
	repelled: bool,
	amount: Callable,
	scares := true
) -> Dictionary:
	var rules := _rules()
	var ability := String(leader.ability) if leader != null else ""
	var highest := ability in rules.max_level_abilities and _rng.randi_range(0, 99) < 50
	var pool: Array[Array] = []
	for table in tables:
		for index in table.pokemon.size():
			var row := _weighed(table, index, repelled, leader, ability, highest)
			if not row.is_empty():
				pool.append(row)
	var at := _pick(pool)
	if at < 0:
		return {}
	var chosen: Dictionary = pool[at][0]
	var drawn_from: WgEncounterTable = pool[at][2]
	var wanted: int = amount.call(drawn_from)
	var others := _others(drawn_from, wanted, pool[at][3], repelled, leader, ability, highest)
	if others.size() < wanted - 1:
		return {}
	var all: Array[Dictionary] = [chosen]
	all.append_array(others)
	# One weak among them scares them all off, half the time.
	var weak := false
	if scares and leader != null and ability in rules.scare_abilities:
		for made in all:
			weak = weak or int(made["level"]) <= leader.level - rules.scare_levels
	if weak and _rng.randi_range(0, 99) < 50:
		return {}
	for made in all:
		if leader != null and ability in rules.nature_abilities and _rng.randi_range(0, 99) < 50:
			made["nature"] = leader.nature
		if leader != null and ability in rules.item_abilities:
			made["held_item"] = _held_item(made)
	if wanted > 1:
		chosen["others"] = others
	return chosen


## Entry `index` of `table` drawn and weighed: `[made, weight, table,
## index]`, or [] if it cannot come out (wrong, or `repelled` below the
## lead's level).
func _weighed(
	table: WgEncounterTable,
	index: int,
	repelled: bool,
	leader: WgPokemon,
	ability: String,
	highest: bool
) -> Array:
	var entry := table.pokemon[index]
	if not _valid(entry, table):
		return []
	var made := _candidate(entry, table.id, highest)
	if repelled and leader != null and int(made["level"]) < leader.level:
		return []
	return [made, float(entry.get("weight", 1.0)) * _favour(made, leader, ability), table, index]


## The index of a row of `pool` drawn by its weight, or -1 if none can be.
func _pick(pool: Array[Array]) -> int:
	var total := 0.0
	for row in pool:
		total += float(row[1])
	if pool.is_empty() or total <= 0.0:
		return -1
	var pick := _rng.randf() * total
	for at in pool.size() - 1:
		pick -= float(pool[at][1])
		if pick < 0.0:
			return at
	return pool.size() - 1


## The others of a double, a triple or a horde (`wanted` in all), as the
## reference: its entries that many times over, each drawn on its own,
## the first's copy of entry `first` taken out; then drawn by weight, none
## twice. Fewer than wanted if too few can come out.
func _others(
	table: WgEncounterTable,
	wanted: int,
	first: int,
	repelled: bool,
	leader: WgPokemon,
	ability: String,
	highest: bool
) -> Array[Dictionary]:
	var others: Array[Dictionary] = []
	if wanted <= 1:
		return others
	var pool: Array[Array] = []
	for copy in wanted:
		for index in table.pokemon.size():
			if copy > 0 or index != first:
				var row := _weighed(table, index, repelled, leader, ability, highest)
				if not row.is_empty():
					pool.append(row)
	while others.size() < wanted - 1:
		var at := _pick(pool)
		if at < 0:
			break
		others.append(pool[at][0])
		pool.remove_at(at)
	return others


## An entry drawn: its level (its highest if `highest`), its gender, and
## the rate its shininess is drawn at when it is made (feature 23), with
## its `shiny_chance`; then its `setup`, the maker's options it gives
## (`MAKER_OPTIONS`, its gender), over what was drawn.
func _candidate(entry: Dictionary, table: StringName, highest: bool) -> Dictionary:
	var low := int(entry.get("min_level", 1))
	var high := int(entry.get("max_level", low))
	var shiny_rate := int(entry.get("shiny_rate", 0))
	if shiny_rate == 0:
		shiny_rate = _rules().shiny_rate
	var species := StringName(str(entry["species"]))
	var form := int(entry.get("form", 0))
	var data := _species.form(species, form)
	var gender := WgPokemon.Gender.NONE
	if data != null and data.female_rate >= 0.0:
		gender = (
			WgPokemon.Gender.FEMALE
			if _rng.randf() * 100.0 < data.female_rate
			else WgPokemon.Gender.MALE
		)
	var made := {
		"species": species,
		"form": form,
		"level": high if highest else _rng.randi_range(low, high),
		"shiny_rate": shiny_rate,
		"gender": gender,
		"table": table,
	}
	if entry.has("shiny_chance"):
		made["shiny_chance"] = float(entry["shiny_chance"])
	var setup: Variant = entry.get("setup", {})
	if setup is Dictionary:
		made.merge(setup, true)
	return made


## The item `made` holds with the lead's `item_abilities` (feature 31)
## (`held_item()` of `drawn_pokemon.gd`), or empty.
func _held_item(made: Dictionary) -> StringName:
	var data := _species.form(made["species"], int(made["form"]))
	return _DrawnPokemon.held_item(data, _rules(), _rng) if data != null else &""


## How much the lead's ability favours `made` (`favour()` of
## `drawn_pokemon.gd`).
func _favour(made: Dictionary, leader: WgPokemon, ability: String) -> float:
	var data := _species.form(made["species"], int(made["form"]))
	return _DrawnPokemon.favour(made, data, leader, ability, _rules())


## True for an entry that can be drawn; a wrong one is logged once.
func _valid(entry: Dictionary, table: WgEncounterTable) -> bool:
	var species := StringName(str(entry.get("species", "")))
	var low := int(entry.get("min_level", 1))
	var high := int(entry.get("max_level", low))
	var problem := ""
	if not _species.has(species):
		problem = "unknown species '%s'" % species
	elif low < 1 or high < low:
		problem = "levels %d to %d" % [low, high]
	elif float(entry.get("weight", 1.0)) <= 0.0:
		problem = "no weight"
	if problem.is_empty():
		return true
	var message := "encounter table '%s': %s, left out" % [table.id, problem]
	if not _warned.has(message):
		_warned[message] = true
		_log.warn(&"encounters", message)
	return false


func _rules() -> WgEncountersConfig:
	return _config.get_config(&"encounters") as WgEncountersConfig
