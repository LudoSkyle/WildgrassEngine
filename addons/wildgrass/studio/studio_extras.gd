## The import's extras (feature 42): what a game made from a Studio project
## adds of its own, kept through a fresh import. The game keeps them in one
## versioned file, `res://studio/extras/extras.json`, in the engine's shapes
## only, and the import lays them over what it writes from Studio:
##   {"version": 1,
##    "zones": {"zone_2": {"fly_point": "{\"map\": &\"map020\", \"cell\": Vector2i(7, 9)}"}},
##    "events": {"map020": ["res://studio/extras/honey_tree.tscn"]},
##    "pages": {"map007": {"27": "res://studio/extras/ladder.tscn"}},
##    "configs": {"movement": {"stairs_factor": 0.8}},
##    "pictures": ["res://graphics/battlebacks/back_*.png"],
##    "credits": "# My game\n\n## Maps\nAnn"}
## A zone's field takes its value as Godot writes one (`var_to_str`); a map
## gets each event scene (a `WgEvent`) among its events, as its own nodes,
## marked `import_extra` (`META`); one of Studio's events, by its number,
## runs the pages of an event scene instead of its own; a config the import
## adds Studio's fields to keeps the game's for those named; a picture the
## game has at a path named (`*`: any characters) stays the game's when the
## maps' import copies Studio's; the credits' text rolls before Studio's. An
## extra on a zone
## Studio has not, a field a zone has not or a value of another type, an event
## whose number an event of the map has, or pages for a number none has, is
## left out, noted; so is a section the import does not know, or of another
## type, and a config it lays no field over. No file: nothing added.
extends RefCounted

const PATH := "res://studio/extras/extras.json"
const VERSION := 1
## Set on each event added, so a tool comparing the game with Studio's data
## can leave it out.
const META := &"import_extra"
## Each section, and an empty value of its type.
const SECTIONS := {
	"zones": {}, "events": {}, "pages": {}, "configs": {}, "pictures": [], "credits": ""
}
## The configs the import lays the extras' fields over: those it adds
## Studio's to (`_merge_config`), the look and the moves' animations.
const CONFIGS: Array[String] = [
	"battle",
	"battle_animations",
	"dialogue",
	"lights",
	"look",
	"movement",
	"nuzlocke",
	"options",
	"particles",
	"pokedex",
	"reflections",
	"ride",
	"safari",
]

## What went wrong, to show: each noted once, taken by the importer.
var problems: Array[String] = []

var _zones: Dictionary = {}
var _events: Dictionary = {}
var _pages: Dictionary = {}
var _configs: Dictionary = {}
var _pictures: Array = []
var _credits := ""


func _init(path := PATH) -> void:
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		problems.append("%s: not a JSON object, left out" % path)
		return
	var version: Variant = (parsed as Dictionary).get("version")
	if not (version is float or version is int) or int(version) != VERSION:
		var shown: Variant = int(version) if version is float else version
		problems.append("%s: version %s, the import reads %d; left out" % [path, shown, VERSION])
		return
	var read: Dictionary = parsed
	for section: String in read:
		if section != "version" and not SECTIONS.has(section):
			problems.append("extras: no section %s; left out" % section)
	_zones = _section(read, "zones")
	_events = _section(read, "events")
	_pages = _section(read, "pages")
	_configs = _section(read, "configs")
	_pictures = _section(read, "pictures")
	_credits = _section(read, "credits")
	for named: String in _configs:
		if not named in CONFIGS:
			problems.append("extras: the import lays nothing over config %s; left out" % named)
		elif not _configs[named] is Dictionary:
			problems.append("extras: config %s is no object; left out" % named)


## What `read` has under `section`; empty, noted, if of another type.
func _section(read: Dictionary, section: String) -> Variant:
	var empty: Variant = SECTIONS[section]
	var found: Variant = read.get(section, empty)
	if typeof(found) == typeof(empty):
		return found
	problems.append("extras: %s is no %s; left out" % [section, type_string(typeof(empty))])
	return empty


## The zones the extras name.
func zone_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: Variant in _zones:
		ids.append(StringName(str(id)))
	return ids


## Lays the extras' fields of `zone` over it.
func apply_to_zone(zone: WgZone) -> void:
	var fields: Variant = _zones.get(str(zone.id))
	if not fields is Dictionary:
		return
	var known := {}
	for property: Dictionary in zone.get_property_list():
		known[property["name"]] = property["type"]
	for field: Variant in fields:
		var name := str(field)
		if not known.has(name):
			problems.append("extras: zone %s has no field %s; left out" % [zone.id, name])
			continue
		var value: Variant = str_to_var(str(fields[field]))
		if typeof(value) != known[name]:
			problems.append(
				(
					"extras: zone %s's %s is no %s; left out"
					% [zone.id, name, type_string(known[name])]
				)
			)
			continue
		zone.set(name, value)


## The extras' events of map `symbol`, made: each a `WgEvent` of its own
## nodes, marked `META`. One whose number is in `taken` (Studio's events',
## then the extras' before it) is left out; each one kept adds its number.
func events_of(symbol: String, taken: Array[int]) -> Array[WgEvent]:
	var made: Array[WgEvent] = []
	var listed: Variant = _events.get(symbol, [])
	for path: Variant in listed if listed is Array else []:
		var event := _event_in(str(path))
		if event == null:
			continue
		if event.event_id in taken:
			problems.append(
				"extras: %s's event %d is taken on %s; left out" % [path, event.event_id, symbol]
			)
			event.free()
			continue
		# Its own nodes: the map's scene holds them (its pages too, as the
		# scene is packed), not the file's.
		event.scene_file_path = ""
		event.set_meta(META, true)
		taken.append(event.event_id)
		made.append(event)
	return made


## Gives the events under `entities`, map `symbol`'s, the pages the extras
## name for them.
func replace_pages(symbol: String, entities: Node) -> void:
	var listed: Variant = _pages.get(symbol, {})
	var asked: Dictionary = listed if listed is Dictionary else {}
	for number: Variant in asked:
		var found := entities.get_children().filter(
			func(child: Node) -> bool:
				return child is WgEvent and str((child as WgEvent).event_id) == str(number)
		)
		if found.is_empty():
			problems.append("extras: no event %s on %s; its pages left out" % [number, symbol])
			continue
		var event := _event_in(str(asked[number]))
		if event != null:
			(found[0] as WgEvent).pages = event.pages
			event.free()


## The event scene at `path`, made; null, noted, if it is none.
func _event_in(path: String) -> WgEvent:
	var scene: PackedScene = load(path) as PackedScene if ResourceLoader.exists(path) else null
	var root: Node = scene.instantiate() if scene != null else null
	if root is WgEvent:
		return root
	problems.append("extras: %s is no event scene; left out" % path)
	if root != null:
		root.free()
	return null


## The fields of config `config_name` (`movement`…) the game sets itself.
func config(config_name: String) -> Dictionary:
	var named: Variant = _configs.get(config_name, {})
	return (named as Dictionary).duplicate(true) if named is Dictionary else {}


## Whether the picture at `path` is the game's own, left as it is by the
## import: named by the extras, and there (else Studio's is copied).
func keeps_picture(path: String) -> bool:
	return (
		_pictures.any(func(named: Variant) -> bool: return path.match(str(named)))
		and FileAccess.file_exists(path)
	)


## Studio's credits, `text`, after the game's own.
func credits_before(text: String) -> String:
	return text if _credits.is_empty() else _credits.strip_edges(false) + "\n\n" + text


## The problems noted since the last call, forgotten.
func take_problems() -> Array[String]:
	var taken := problems.duplicate()
	problems.clear()
	return taken
