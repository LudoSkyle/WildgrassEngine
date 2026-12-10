## Studio's records of its maps, read for the map importer (feature 10
## ter): the maps, their links to each other, their zones and the zones'
## wild groups, each list read once.
extends RefCounted

const _StudioEncounters := preload("res://addons/wildgrass/studio/studio_encounters.gd")

## A Studio map link's lists, in the order Studio reads them, and the side
## of the map each touches.
const SIDES: Dictionary[String, WgMapLink.Side] = {
	"northMaps": WgMapLink.Side.NORTH,
	"eastMaps": WgMapLink.Side.EAST,
	"southMaps": WgMapLink.Side.SOUTH,
	"westMaps": WgMapLink.Side.WEST,
}

## Problems met, each a line: the importer's list, appended to.
var problems: Array[String] = []
## The Studio project's `Data` folder.
var data_folder := ""

## Zone id of each map id.
var _zones: Dictionary[int, StringName] = {}
## Each map's zone's wild groups, in order.
var _zone_groups: Dictionary[int, Array] = {}
## The maps whose zone is outside.
var _outside: Dictionary[int, bool] = {}
## The maps whose zone no one warps out of (`isWarpDisallowed`).
var _no_warp: Dictionary[int, bool] = {}
## The dbSymbol of each map id; the project's map links, by id.
var _symbols: Dictionary[int, String] = {}
var _map_links: Array[Dictionary] = []


func _init(data: String, problems_list: Array[String]) -> void:
	data_folder = data
	problems = problems_list


## The dbSymbols of the project's maps, sorted.
func map_symbols() -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(data_folder.path_join("Studio/maps")):
		if file.ends_with(".json"):
			found.append(file.get_basename())
	found.sort()
	return found


## The Studio record of a map, or {} with a problem.
func map_record(symbol: String) -> Dictionary:
	var path := data_folder.path_join("Studio/maps/%s.json" % symbol)
	var parsed: Variant = (
		JSON.parse_string(FileAccess.get_file_as_string(path))
		if FileAccess.file_exists(path)
		else null
	)
	if not parsed is Dictionary:
		problems.append("%s: no Studio map record" % symbol)
		return {}
	return parsed


## The `.tmx` of a map record.
func tmx_path(record: Dictionary) -> String:
	return data_folder.path_join("Tiled/Maps/%s.tmx" % str(record.get("tiledFilename", "")))


## The maps shown against the sides of map `map_id`: those of the first
## map link (by id) Studio keeps for it. A link to no map, to the map itself,
## or to a map already linked is a problem, left out.
func links_of(symbol: String, map_id: int) -> Array[WgMapLink]:
	var found: Array[WgMapLink] = []
	var record := {}
	for map_link in _links():
		if int(map_link.get("mapId", -1)) == map_id:
			record = map_link
			break
	var linked: Array[StringName] = []
	for key: String in SIDES:
		var side := key.trim_suffix("Maps")
		var listed: Variant = record.get(key, [])
		for entry: Variant in listed if listed is Array else []:
			var other := int((entry as Dictionary).get("mapId", 0)) if entry is Dictionary else 0
			var other_symbol := _symbol_of(other)
			if other_symbol.is_empty():
				problems.append(
					"%s: linked %s to map %d, which is no map; left out" % [symbol, side, other]
				)
			elif other == map_id:
				problems.append("%s: linked %s to itself; left out" % [symbol, side])
			elif StringName(other_symbol) in linked:
				problems.append(
					"%s: linked %s to %s, already linked; left out" % [symbol, side, other_symbol]
				)
			else:
				var link := WgMapLink.new()
				link.side = SIDES[key]
				link.map = StringName(other_symbol)
				link.offset = int((entry as Dictionary).get("offset", 0))
				found.append(link)
				linked.append(link.map)
	return found


## The zone of map `map_id`, by its dbSymbol; &"" if none.
func zone_of(map_id: int) -> StringName:
	if _zones.is_empty():
		var folder := data_folder.path_join("Studio/zones")
		for file in (
			DirAccess.get_files_at(folder)
			if DirAccess.dir_exists_absolute(folder)
			else PackedStringArray()
		):
			var parsed: Variant = JSON.parse_string(
				FileAccess.get_file_as_string(folder.path_join(file))
			)
			if parsed is Dictionary:
				var zone: Dictionary = parsed
				for listed: Variant in zone.get("maps", []):
					_zones[int(listed)] = StringName(str(zone.get("dbSymbol", "")))
					_outside[int(listed)] = (
						zone.get("isFlyAllowed") == true and zone.get("isWarpDisallowed") != true
					)
					_no_warp[int(listed)] = zone.get("isWarpDisallowed") == true
					_zone_groups[int(listed)] = (
						(zone.get("wildGroups", []) as Array).map(
							func(group: Variant) -> StringName: return StringName(str(group))
						)
						if zone.get("wildGroups") is Array
						else []
					)
	return _zones.get(map_id, &"")


## Whether map `map_id` is outside: the day's tone shows on it (feature 16).
## As the reference: its zone lets the player fly from it and warp out.
func outside_of(map_id: int) -> bool:
	zone_of(map_id)
	return _outside.get(map_id, false)


## Whether no one warps out of map `map_id` (its zone's
## `isWarpDisallowed`): no flying, digging or Escape Rope from it.
func no_warp_of(map_id: int) -> bool:
	zone_of(map_id)
	return _no_warp.get(map_id, false)


## The wild encounters of map `map_id` (feature 31): its zone's groups, in
## order, but those whose `mapId` conditions name another map, by their
## ids; its `steps` the map's `stepsAverage`. Null if none.
func encounters_of(map_id: int, steps: int) -> WgEncounters:
	zone_of(map_id)
	var ids: Array[StringName] = []
	for group: StringName in _zone_groups.get(map_id, []):
		if _group_on_map(group, map_id):
			ids.append(group)
	if ids.is_empty():
		return null
	var made := WgEncounters.new()
	made.name = "Encounters"
	made.steps = steps
	made.table_ids = ids
	return made


## The project's map links, sorted by id.
func _links() -> Array[Dictionary]:
	if _map_links.is_empty():
		var folder := data_folder.path_join("Studio/maplinks")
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
			if parsed is Dictionary:
				_map_links.append(parsed)
		_map_links.sort_custom(
			func(a: Dictionary, b: Dictionary) -> bool:
				return int(a.get("id", 0)) < int(b.get("id", 0))
		)
	return _map_links


## The dbSymbol of map `map_id`, or "" if no map has it.
func _symbol_of(map_id: int) -> String:
	if _symbols.is_empty():
		for symbol in map_symbols():
			var path := data_folder.path_join("Studio/maps/%s.json" % symbol)
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			var map: Dictionary = parsed if parsed is Dictionary else {}
			if map.has("id"):
				_symbols[int(map["id"])] = symbol
	return _symbols.get(map_id, "")


## True if group `group`'s `mapId` conditions, if any, name `map_id`.
func _group_on_map(group: StringName, map_id: int) -> bool:
	var path := data_folder.path_join("Studio/groups/%s.json" % group)
	var parsed: Variant = (
		JSON.parse_string(FileAccess.get_file_as_string(path))
		if FileAccess.file_exists(path)
		else null
	)
	if not parsed is Dictionary:
		return false
	var data: Dictionary = parsed
	return _StudioEncounters.can_hold_on(
		_StudioEncounters.terms_of(data.get("customConditions", [])), map_id
	)
