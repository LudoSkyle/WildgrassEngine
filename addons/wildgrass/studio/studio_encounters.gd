## A Studio project's wild groups (`Data/Studio/groups/<dbSymbol>.json`),
## read as they are the first time they are asked for: a source of the
## encounters service's tables.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")

## Studio's system tags the reference names otherwise than in snake case.
const TERRAINS: Dictionary[String, StringName] = {"HeadButt": &"headbutt"}
## Studio's `vsType`: how many come out at once.
const COUNTS: Dictionary[String, int] = {"simple": 1, "double": 2, "triple": 3, "horde": 5}
const FOLDER := "Studio/groups/"
## The condition kinds the reference reads; another is never true there.
const KINDS: Array[String] = ["enabledSwitch", "mapId"]

@warning_ignore("shadowed_global_identifier") var log: _Log

var _paths: _Paths
var _warned: Dictionary[String, bool] = {}
## Studio's map numbers -> their ids (`dbSymbol`), read when a condition
## first names one.
var _map_ids: Dictionary[int, StringName] = {}
var _maps_read := false


func _init(paths: _Paths, logger: _Log) -> void:
	_paths = paths
	log = logger


## The table of group `id`, or null if the project has none.
func read(id: StringName) -> WgEncounterTable:
	var path := _paths.resolve(&"data", FOLDER + "%s.json" % id)
	if not FileAccess.file_exists(path):
		return null
	var parser := JSON.new()
	var parsed: Variant = (
		parser.data if parser.parse(FileAccess.get_file_as_string(path)) == OK else null
	)
	var data: Dictionary = parsed if parsed is Dictionary else {}
	if not parsed is Dictionary or str(data.get("dbSymbol", "")) != str(id):
		_warn_once(&"error", "%s: not a Studio group" % path.get_file())
		return null
	var table := WgEncounterTable.new()
	table.id = id
	table.terrain = _terrain(str(data.get("systemTag", "")))
	table.area = int(data.get("terrainTag", 0))
	table.tool = (
		StringName(str(data["tool"]).to_snake_case()) if data.get("tool") is String else &""
	)
	# Headbutt is reached by its tool only, as the reference reads it.
	if table.terrain == &"headbutt":
		table.tool = &"headbutt"
	table.steps = int(data.get("stepsAverage", 0))
	table.count = COUNTS.get(str(data.get("vsType", "")), 1)
	table.condition = _condition(id, data.get("customConditions", []))
	var encounters: Variant = data.get("encounters", [])
	for encounter: Variant in encounters if encounters is Array else []:
		if encounter is Dictionary:
			table.pokemon.append(_pokemon(encounter))
	return table


func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	var folder := _paths.resolve(&"data", FOLDER)
	if not DirAccess.dir_exists_absolute(folder):
		return found
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			found.append(StringName(file.get_basename()))
	return found


## A system tag as the engine's terrain: in snake case (`TallGrass`,
## `tall_grass`; `RegularGround`, `WgEncounterTable.GROUND`), but those the
## reference names otherwise; a custom one (`Custom_Lava`) in lower case.
static func _terrain(system_tag: String) -> StringName:
	if TERRAINS.has(system_tag):
		return TERRAINS[system_tag]
	if system_tag.begins_with("Custom_"):
		return StringName(system_tag.to_lower())
	return StringName(system_tag.to_snake_case())


## A group's conditions as terms that must all hold, each a list of
## alternatives (`{type, value}`), read as the reference reads them: left to
## right, without precedence (`a AND b OR c` is `(a AND b) OR c`); an AND
## adds a term, an OR adds an alternative to every term. The first counts
## whatever its relation (the reference's never reads a first OR). Kinds
## the reference does not read are left out.
static func terms_of(conditions: Variant) -> Array[Array]:
	var terms: Array[Array] = []
	for written: Variant in conditions if conditions is Array else []:
		if not written is Dictionary:
			continue
		var condition: Dictionary = written
		if str(condition.get("type", "")) not in KINDS:
			continue
		var alternative := {"type": str(condition["type"]), "value": int(condition.get("value", 0))}
		if terms.is_empty() or str(condition.get("relationWithPreviousCondition", "AND")) != "OR":
			terms.append([alternative])
		else:
			for term: Array in terms:
				term.append(alternative)
	return terms


## False if `terms` can never hold on map `map_id`: a term of maps only,
## none of them `map_id`.
static func can_hold_on(terms: Array[Array], map_id: int) -> bool:
	for term: Array in terms:
		var open := false
		for alternative: Dictionary in term:
			open = open or not _is_map(alternative) or alternative["value"] == map_id
		if not open:
			return false
	return true


## Its conditions as a story condition: a switch is the story flag
## `switch_<n>`, a map under an OR `map:<its id>`, read at each step; a term
## of maps only is the map importer's (`can_hold_on`: the table is not on
## the other maps), left out; another kind is logged once and ignored.
func _condition(id: StringName, conditions: Variant) -> String:
	for written: Variant in conditions if conditions is Array else []:
		var kind := str((written as Dictionary).get("type", "")) if written is Dictionary else ""
		if not kind.is_empty() and kind not in KINDS:
			_warn_once(
				&"warn", "group %s: its condition '%s' is not read yet; ignored" % [id, kind]
			)
	var written_terms := PackedStringArray()
	for term: Array in terms_of(conditions):
		if term.all(_is_map):
			continue
		var alternatives := PackedStringArray()
		for alternative: Dictionary in term:
			alternatives.append(_term(id, alternative))
		written_terms.append("|".join(alternatives))
	return ", ".join(written_terms)


static func _is_map(alternative: Dictionary) -> bool:
	return alternative["type"] == "mapId"


func _term(id: StringName, alternative: Dictionary) -> String:
	var value: int = alternative["value"]
	if alternative["type"] == "enabledSwitch":
		return "switch_%d" % value
	var map := _map_id(value)
	if map.is_empty():
		_warn_once(&"warn", "group %s: no map has the number %d" % [id, value])
		return "map:%d" % value
	return "map:%s" % map


## The id of Studio's map `number`, or empty if none has it.
func _map_id(number: int) -> StringName:
	if not _maps_read:
		_maps_read = true
		var folder := _paths.resolve(&"data", "Studio/maps/")
		for file in (
			DirAccess.get_files_at(folder)
			if DirAccess.dir_exists_absolute(folder)
			else PackedStringArray()
		):
			var parsed: Variant = (
				JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
				if file.ends_with(".json")
				else null
			)
			if parsed is Dictionary and (parsed as Dictionary).has("id"):
				var map: Dictionary = parsed
				_map_ids[int(map["id"])] = StringName(str(map.get("dbSymbol", "")))
	return _map_ids.get(number, &"")


func _pokemon(encounter: Dictionary) -> Dictionary:
	var drawn := drawn_pokemon(encounter)
	drawn["weight"] = float(encounter.get("randomEncounterChance", 1))
	return drawn


## A Pokémon of Studio's (a group's encounter, a trainer's party): its
## `species`, `form`, `min_level` and `max_level` (a fixed level is both),
## its `shiny_rate`: 0 Studio's automatic draw, -1 never (a rate of 0),
## else one chance in 1 ÷ the rate.
static func drawn_pokemon(encounter: Dictionary) -> Dictionary:
	var found_setup: Variant = encounter.get("levelSetup", {})
	var low := 1
	var high := 1
	if found_setup is Dictionary:
		var setup: Dictionary = found_setup
		var level: Variant = setup.get("level", 1)
		if level is Dictionary:
			var levels: Dictionary = level
			low = int(levels.get("minimumLevel", 1))
			high = int(levels.get("maximumLevel", low))
		else:
			low = int(level)
			high = low
	var found_shiny: Variant = encounter.get("shinySetup", {})
	var shiny: Dictionary = found_shiny if found_shiny is Dictionary else {}
	var shiny_rate := 0
	if str(shiny.get("kind", "")) == "rate":
		var chance := float(shiny.get("rate", 0.0))
		shiny_rate = maxi(1, roundi(1.0 / chance)) if chance > 0.0 else -1
	return {
		"species": StringName(str(encounter.get("specie", ""))),
		"form": int(encounter.get("form", 0)),
		"min_level": low,
		"max_level": high,
		"shiny_rate": shiny_rate,
	}


func _warn_once(level: StringName, message: String) -> void:
	if _warned.has(message):
		return
	_warned[message] = true
	if level == &"error":
		log.error(&"studio", message)
	else:
		log.warn(&"studio", message)
