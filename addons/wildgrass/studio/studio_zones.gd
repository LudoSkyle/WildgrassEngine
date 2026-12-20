## A Studio project's zones (`Data/Studio/zones/<dbSymbol>.json`) and world
## maps (`Data/Studio/worldmaps/`), read the first time they are asked for:
## sources of the zones service. A zone's name is its line of the zone
## names' texts, its banner `panel_<panelId>` (none for panel 0); its maps,
## world maps and the world maps' cells, numbers in Studio, by their ids;
## a world map keeps its number for Studio's scripts (`number_of`).
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")

const FOLDER := "Studio/zones/"
const WORLD_MAPS := "Studio/worldmaps/"
const MAPS := "Studio/maps/"
## A world map's picture, in Studio's interface pictures.
const PICTURES := "interface/"
const NAME_TEXTS := 100010
## The meta keeping a world map's number in Studio.
const NUMBER := &"studio_number"
## The weather a zone forces (`forcedWeather`), by Studio's number.
const WEATHERS: Array[StringName] = [&"none", &"rain", &"sunny", &"sandstorm", &"snow", &"fog"]

@warning_ignore("shadowed_global_identifier") var log: _Log

var _paths: _Paths
var _warned: Dictionary[String, bool] = {}
## The id of each number: zones', world maps' and maps'; each read once.
var _zone_ids: Dictionary[int, StringName] = {}
var _map_ids: Dictionary[int, StringName] = {}
## The world maps' records by id, the later file winning as in the
## reference.
var _world_map_records: Dictionary[StringName, Dictionary] = {}
var _world_map_ids: Dictionary[int, StringName] = {}
var _numbers_read := false


func _init(paths: _Paths, logger: _Log) -> void:
	_paths = paths
	log = logger


## The zone `id`, or null if the project has none.
func read(id: StringName) -> WgZone:
	var path := _paths.resolve(&"data", FOLDER + "%s.json" % id)
	if not FileAccess.file_exists(path):
		return null
	var parser := JSON.new()
	var parsed: Variant = (
		parser.data if parser.parse(FileAccess.get_file_as_string(path)) == OK else null
	)
	var data: Dictionary = parsed if parsed is Dictionary else {}
	if (
		not parsed is Dictionary
		or str(data.get("dbSymbol", "")) != str(id)
		or not data.get("id") is float
	):
		if not _warned.has(path):
			_warned[path] = true
			log.error(&"studio", "%s: not a Studio zone" % path.get_file())
		return null
	var zone := WgZone.new()
	zone.id = id
	zone.set_meta(NUMBER, int(data["id"]))
	zone.name = "{text:%d:%d}" % [NAME_TEXTS, int(data["id"])]
	zone.banner = StringName("panel_%d" % int(data.get("panelId", 0)))
	# Studio's panel 0: none (feature 30).
	zone.shows_banner = int(data.get("panelId", 0)) > 0
	var forced: Variant = data.get("forcedWeather")
	if forced is float and int(forced) >= 0 and int(forced) < WEATHERS.size():
		zone.weather = WEATHERS[int(forced)]
	elif forced != null:
		var number := str(int(forced)) if forced is float else str(forced)
		log.error(&"studio", "%s: no weather %s" % [path.get_file(), number])
	_read_numbers()
	for number: Variant in _list(data, "maps"):
		if _map_ids.has(int(number)):
			zone.maps.append(_map_ids[int(number)])
	for number: Variant in _list(data, "worldmaps"):
		if _world_map_ids.has(int(number)):
			zone.world_maps.append(_world_map_ids[int(number)])
	var position: Dictionary = data.get("position") if data.get("position") is Dictionary else {}
	if position.get("x") is float and position.get("y") is float:
		zone.position = Vector2i(int(position["x"]), int(position["y"]))
	var warp: Dictionary = data.get("warp") if data.get("warp") is Dictionary else {}
	if warp.get("x") is float and warp.get("y") is float and not zone.maps.is_empty():
		zone.fly_point = {"map": zone.maps[0], "cell": Vector2i(int(warp["x"]), int(warp["y"]))}
	for group: Variant in _list(data, "wildGroups"):
		zone.encounters.append(StringName(str(group)))
	return zone


## The world map `id`, or null if the project has none: its picture in
## Studio's interface pictures, its region's name a text, its cells' zones
## by their ids (a number no zone has: none).
func read_world_map(id: StringName) -> WgWorldMap:
	_read_numbers()
	if not _world_map_records.has(id):
		return null
	var data := _world_map_records[id]
	var world_map := WgWorldMap.new()
	world_map.id = id
	world_map.set_meta(NUMBER, int(data["id"]))
	var region: Dictionary = data.get("regionName") if data.get("regionName") is Dictionary else {}
	var file := int(region.get("csvFileId", 0))
	world_map.name = (
		"{text:%d:%d}"
		% [file + 100000 if file < 100000 else file, int(region.get("csvTextIndex", 0))]
	)
	world_map.image_path = _paths.resolve(
		&"graphics", PICTURES + "%s.png" % str(data.get("image", ""))
	)
	var rows := _list(data, "grid")
	world_map.width = (rows[0] as Array).size() if not rows.is_empty() and rows[0] is Array else 0
	for row: Variant in rows:
		var cells: Array = row if row is Array else []
		for x in world_map.width:
			var number := int(cells[x]) if x < cells.size() and cells[x] is float else -1
			world_map.grid.append(_zone_ids.get(number, &""))
	return world_map


## Studio's number of `world_map`, or of a zone; -1 if none.
static func number_of(world_map: Resource) -> int:
	return int(world_map.get_meta(NUMBER, -1)) if world_map != null else -1


## The id of the zone Studio numbers `number` among `zones`'; empty if none.
static func zone_numbered(zones: WgZonesService, number: int) -> StringName:
	for id in zones.ids() if zones != null else ([] as Array[StringName]):
		if number_of(zones.find(id)) == number:
			return id
	return &""


## The ids of the project's world maps.
func world_map_ids() -> Array[StringName]:
	_read_numbers()
	var found: Array[StringName] = []
	found.assign(_world_map_records.keys())
	return found


func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	var folder := _paths.resolve(&"data", FOLDER)
	if not DirAccess.dir_exists_absolute(folder):
		return found
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			found.append(StringName(file.get_basename()))
	return found


## Reads, once, the number of each zone, world map and map. World maps'
## files are read in order, a later one of the same id winning.
func _read_numbers() -> void:
	if _numbers_read:
		return
	_numbers_read = true
	for file in _json_files(FOLDER):
		var data := _parsed(FOLDER + file)
		if data.get("id") is float:
			_zone_ids[int(data["id"])] = StringName(str(data.get("dbSymbol", "")))
	for file in _json_files(MAPS):
		var data := _parsed(MAPS + file)
		if data.get("id") is float:
			_map_ids[int(data["id"])] = StringName(file.get_basename())
	for file in _json_files(WORLD_MAPS):
		var data := _parsed(WORLD_MAPS + file)
		var id := StringName(str(data.get("dbSymbol", "")))
		if data.get("id") is float and not id.is_empty():
			_world_map_records[id] = data
			_world_map_ids[int(data["id"])] = id


## The `.json` files of `folder`, sorted.
func _json_files(folder: String) -> Array[String]:
	var found: Array[String] = []
	var path := _paths.resolve(&"data", folder)
	if DirAccess.dir_exists_absolute(path):
		for file in DirAccess.get_files_at(path):
			if file.ends_with(".json"):
				found.append(file)
	found.sort()
	return found


## The record of `file`; {} if broken (`read` says so).
func _parsed(file: String) -> Dictionary:
	var parser := JSON.new()
	var text := FileAccess.get_file_as_string(_paths.resolve(&"data", file))
	return parser.data if parser.parse(text) == OK and parser.data is Dictionary else {}


func _list(data: Dictionary, key: String) -> Array:
	return data.get(key) if data.get(key) is Array else []
