## A Studio project's zones (`Data/Studio/zones/<dbSymbol>.json`), read the
## first time they are asked for: a source of the zones service. A zone's
## name is its line of the zone names' texts, its banner `panel_<panelId>`
## (none for panel 0).
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")

const FOLDER := "Studio/zones/"
const NAME_TEXTS := 100010
## The weather a zone forces (`forcedWeather`), by Studio's number.
const WEATHERS: Array[StringName] = [&"none", &"rain", &"sunny", &"sandstorm", &"snow", &"fog"]

@warning_ignore("shadowed_global_identifier") var log: _Log

var _paths: _Paths
var _warned: Dictionary[String, bool] = {}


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
	return zone


func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	var folder := _paths.resolve(&"data", FOLDER)
	if not DirAccess.dir_exists_absolute(folder):
		return found
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			found.append(StringName(file.get_basename()))
	return found
