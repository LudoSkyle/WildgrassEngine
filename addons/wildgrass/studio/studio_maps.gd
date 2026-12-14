## Studio's maps made Godot maps, once (feature 10 ter): a Tiled `.tmx` and
## its tilesets become a `WgMap` scene, one `TileMapLayer` per Tiled layer,
## and the TileSet every map shares, its textures halved to 16 px. The rules
## are Studio's: layer levels, special layers, each tile's priority. The
## import's other steps are its helpers': the Tiled files (`tiled`), the
## maps' records (`records`), their media (`media`), their events and the
## game's configs.
extends RefCounted

const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioTiled := preload("res://addons/wildgrass/studio/studio_tiled.gd")
const _StudioMapRecords := preload("res://addons/wildgrass/studio/studio_map_records.gd")
const _StudioMapMedia := preload("res://addons/wildgrass/studio/studio_map_media.gd")
const _StudioMapEvents := preload("res://addons/wildgrass/studio/studio_map_events.gd")
const _StudioMapConfigs := preload("res://addons/wildgrass/studio/studio_map_configs.gd")
const _StudioMessages := preload("res://addons/wildgrass/studio/studio_messages.gd")
const _StudioSave := preload("res://addons/wildgrass/studio/studio_save.gd")
## The engine's cell, and Studio's tiles: 16 px pictures drawn doubled.
const CELL := _StudioTiled.CELL
## The scene nodes of the special layers, in tree order: the last is read
## first, so a bridge's tags win over the ground's.
const SPECIAL_NODES: Dictionary[String, String] = {
	"passages": "Passages",
	"terrain_tag": "TerrainTags",
	"systemtags": "SystemTags",
	"systemtags_bridge1": "SystemTagsBridge1",
	"systemtags_bridge2": "SystemTagsBridge2",
}
## A system tag is this plus its tile in `systemtags.tsx`.
const TAG_BASE := 384
## The passage bits: each blocks a side, both ways.
const BLOCKS: Dictionary[int, Vector2i] = {
	0x01: Vector2i.DOWN, 0x02: Vector2i.LEFT, 0x04: Vector2i.RIGHT, 0x08: Vector2i.UP
}
const BUSH := 0x40
const COUNTER := 0x80
## Width of an edge strip, in px: the engine probes 2 px each side.
const EDGE := 3
## Tiled's flip bits, in the top nibble of a gid.
const FLIP_H := 8
const FLIP_V := 4
const FLIP_D := 2

## System tags by number: their name, given as data `system_tag`.
const TAG_NAMES: Dictionary[int, String] = {
	384: "empty",
	385: "ice",
	386: "wet_sand",
	387: "waterfall",
	388: "headbutt",
	389: "grass",
	390: "tall_grass",
	391: "cave",
	392: "jump_right",
	393: "rapids_left",
	394: "rapids_down",
	395: "rapids_up",
	396: "rapids_right",
	397: "mountain",
	398: "sand",
	399: "pond",
	400: "jump_left",
	401: "stop_slide",
	402: "bridge_up_down",
	403: "puddle",
	404: "bridge_left_right",
	405: "sea",
	406: "under_water",
	407: "snow",
	408: "jump_down",
	409: "cracked_soil",
	410: "hole",
	411: "acro_bike_up_down",
	412: "acro_bike_left_right",
	413: "mach_bike",
	414: "acro_bike",
	415: "slopes_left",
	416: "jump_up",
	417: "stairs_left",
	418: "stairs_down",
	419: "stairs_up",
	420: "stairs_right",
	421: "swamp_border",
	422: "deep_swamp",
	423: "slopes_right",
	424: "height_0",
	425: "height_1",
	426: "height_2",
	427: "height_3",
	428: "height_4",
	429: "height_5",
	430: "height_6",
	431: "road",
	432: "rocket_left",
	433: "rocket_down",
	434: "rocket_up",
	435: "rocket_right",
	436: "rocket_rotating_left",
	437: "rocket_rotating_down",
	438: "rocket_rotating_up",
	439: "rocket_rotating_right",
	445: "whirlpool",
	446: "rock_climb",
}
## The tags an encounter group names, as the Studio layer names them; every
## other tag is regular ground (`WgEncounterTable.GROUND`), as the
## reference's.
const ENCOUNTERS: Dictionary[int, String] = {
	385: "ice",
	388: "headbutt",
	389: "grass",
	390: "tall_grass",
	391: "cave",
	397: "mountain",
	398: "sand",
	399: "pond",
	403: "puddle",
	405: "ocean",
	406: "under_water",
	407: "snow",
}
const JUMPS: Dictionary[int, Vector2i] = {
	392: Vector2i.RIGHT, 400: Vector2i.LEFT, 408: Vector2i.DOWN, 416: Vector2i.UP
}
## Water (feature 36): the pond, the sea, under water, the rapids, the
## waterfall and the whirlpool; a swimmer's, a wall to a walker.
const WATER: Array[int] = [399, 405, 406, 393, 394, 395, 396, 387, 445]
## The water whose cell runs its own common event when a swimmer walks into
## it (the `ride` config's `water_events`).
const WATER_EVENTS: Dictionary[int, String] = {387: "waterfall", 445: "whirlpool"}
## The rapids: the way their current pushes a walker.
const CURRENTS: Dictionary[int, Vector2i] = {
	393: Vector2i.LEFT, 394: Vector2i.DOWN, 395: Vector2i.UP, 396: Vector2i.RIGHT
}
## The bikes (feature 36): the taller grass and both swamps no bike enters;
## the Mach Bike's slope, its way down down; the cracked floor, turning
## into the hole once stepped on, and the hole.
const NO_BIKE: Array[int] = [390, 421, 422]
const SLOPES: Dictionary[int, Vector2i] = {413: Vector2i.DOWN}
const CRACKS: Dictionary[int, int] = {409: 410}
const HOLE := 410
## A bridge's deck: crossed up and down, or left and right.
const BRIDGES: Array[int] = [402, 404]
## The Acro Bike's rails, by their axis: decks above the ground ridden on a
## bike; and its hop spot.
const RAILS: Dictionary[int, Vector2i] = {411: Vector2i(0, 1), 412: Vector2i(1, 0)}
const HOP := 414
## The height tags; from height 2 up, a walker on them stands above the
## ground, as at a bridge's end.
const HEIGHT_0 := 424
const HEIGHT_6 := 430
## The engine's level of a bridge's deck.
const DECK := 1
## The key of an animated tileset's own source, after its file name.
const ANIMATED := "#animated"
## The data layers the TileSet carries, and their type.
const DATA: Dictionary[String, int] = {
	"covers": TYPE_BOOL,
	"ice": TYPE_BOOL,
	"jump": TYPE_VECTOR2I,
	"encounter": TYPE_STRING,
	"system_tag": TYPE_STRING,
	"terrain_tag": TYPE_INT,
	"bush": TYPE_BOOL,
	"counter": TYPE_BOOL,
	"floor": TYPE_INT,
	"ramp": TYPE_BOOL,
	"encounter_area": TYPE_INT,
	"water": TYPE_BOOL,
	"water_event": TYPE_STRING,
	"current": TYPE_VECTOR2I,
	"no_bike": TYPE_BOOL,
	"slope": TYPE_VECTOR2I,
	"cracks_to": TYPE_VECTOR2I,
	"hole": TYPE_BOOL,
	"hop": TYPE_BOOL,
	"rail": TYPE_VECTOR2I,
}

## Problems met, each a line: a map or a tileset missing, a layer unread.
var problems: Array[String] = []
## The Studio project's `Data` folder.
var data_folder := ""
## Where maps go; the TileSet and the textures beside them.
var target_folder := "res://maps"
## Where the maps' music and ambiences go, each in its kind's folder.
var audio_folder := "res://audio"
## Where common events go.
var common_events_folder := "res://common_events"
## Where the game's configs are: the map numbers go into `map.json`.
var config_folder := "res://config"
## Where Studio's look goes (feature 27): its fonts and windowskins.
var fonts_folder := "res://fonts/"
var skins_folder := "res://graphics/windowskins/"
var interface_folder := "res://graphics/interface/"
## Where the game's translations of Studio's scripts are (feature 22);
## empty: none read, none written.
var scripts_folder := ""
## Where the game's battle scripts are (feature 33, step 11); empty: none
## read, none written.
var battle_scripts_folder := ""
## Gives the texture of a picture written, by its path. Default: `load()`,
## once Godot imported it.
var texture_of := Callable()
## The physics layers (1 to 32) of the solid tiles and of the edges.
var solid_layer := 1
var edge_layer := 4
## The Tiled files, each read once; the maps' records, links and zones; the
## textures and sounds they need; the game's configs it fills. Made with the
## importer, on its `data_folder` and `target_folder`; they add to its
## `problems`.
var tiled: _StudioTiled
var records: _StudioMapRecords
var media: _StudioMapMedia
var configs: _StudioMapConfigs
## The messages the maps' events said, as imported so far: their words and
## pictures.
var messages: _StudioMessages:
	get:
		return _events_reader().messages
## The reader of the maps' events, the messages it imports: it writes
## Studio's battle scripts to translate (`write_battle_scripts`).
var events: _StudioEvents:
	get:
		return _events_reader()

var _tile_set: TileSet
## Source id of each Tiled tileset, by its file name.
var _sources: Dictionary[String, int] = {}
var _events: _StudioEvents
var _map_events: _StudioMapEvents


func _init(data: String, target := "res://maps") -> void:
	data_folder = data
	target_folder = target
	texture_of = func(path: String) -> Texture2D: return load(path) as Texture2D
	tiled = _StudioTiled.new(data_folder, problems)
	records = _StudioMapRecords.new(data_folder, problems)
	media = _StudioMapMedia.new(data_folder, target_folder, problems, tiled, records)
	_map_events = _StudioMapEvents.new(data_folder, target_folder, problems, records)
	configs = _StudioMapConfigs.new(data_folder, problems, records)


## The dbSymbols of the project's maps, sorted.
func map_symbols() -> Array[String]:
	return records.map_symbols()


## Writes the textures the maps `symbols` need: each art tileset's picture,
## its key colour made transparent, halved. Returns the pictures written.
func write_textures(symbols: Array[String]) -> Array[String]:
	return media.write_textures(symbols)


## Copies the music and ambiences the maps `symbols` name into the game's
## audio folder, once each. Returns the files written.
func write_sounds(symbols: Array[String]) -> Array[String]:
	return media.write_sounds(symbols, audio_folder)


## Copies the sound effects the events of the maps `symbols` and the common
## events play into the game's audio folder, once each. Returns the files
## written.
func write_effects(symbols: Array[String]) -> Array[String]:
	return media.write_effects(_all_lists(symbols), audio_folder)


## Copies what the events of the maps `symbols` and the common events play
## and show into the game, once each: their music, ambiences, jingles and
## effects, their pictures and transition pictures. Returns the files
## written.
func write_media(symbols: Array[String]) -> Array[String]:
	return media.write_media(_all_lists(symbols), _events_reader(), audio_folder)


## Copies the character sheets the events of the maps `symbols` show into the
## game, once each. Returns the files written.
func write_sheets(symbols: Array[String]) -> Array[String]:
	return media.write_sheets(_events_reader(), _all_lists(symbols), symbols)


## Imports the map `symbol`: its scene, and its tiles into the TileSet.
## Call `save_tile_set()` once the maps are imported.
func import_map(symbol: String) -> bool:
	var record := records.map_record(symbol)
	if record.is_empty():
		return false
	var map := tiled.read_tmx(records.tmx_path(record))
	if map.is_empty():
		return false
	var tile_set := tile_set()
	var firsts: Array[Dictionary] = []
	for tileset: Dictionary in map["tilesets"]:
		var tsx := tiled.read_tsx(tileset["path"])
		if tsx.is_empty():
			continue
		var name := str(tileset["path"]).get_file()
		if not _sources.has(name):
			_sources[name] = _add_source(tile_set, name, tsx)
		var entry := {
			"first": tileset["first"],
			"source": _sources[name],
			"name": name,
			"columns": tsx["columns"],
			"tsx": tsx
		}
		if not (tsx["animated"] as Array).is_empty():
			if not _sources.has(name + ANIMATED):
				_sources[name + ANIMATED] = _add_animated_source(tile_set, name, tsx)
			entry["animated_source"] = _sources[name + ANIMATED]
		firsts.append(entry)
	firsts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["first"] > b["first"])
	_crack_pictures(symbol, record, firsts)
	var width: int = map["width"]
	var height: int = map["height"]
	var regular: Array[Dictionary] = []
	var special: Dictionary[String, PackedInt32Array] = {}
	for layer: Dictionary in map["layers"]:
		var name: String = layer["name"]
		if _StudioTiled.SPECIAL.has(name):
			if special.has(name):
				problems.append("%s: a second layer '%s', left out" % [symbol, name])
				continue
			special[name] = _special_values(symbol, layer, firsts, _StudioTiled.SPECIAL[name])
		else:
			regular.append(layer)
	var root := WgMap.new()
	root.name = symbol
	root.size = Vector2i(width, height)
	root.zone = records.zone_of(int(record.get("id", 0)))
	root.outside = records.outside_of(int(record.get("id", 0)))
	root.warp_out = not records.no_warp_of(int(record.get("id", 0)))
	root.links = records.links_of(symbol, int(record.get("id", 0)))
	_set_sounds(root, symbol, record)
	# The entities of neighbouring maps sort together, as Studio draws its
	# linked maps as one.
	root.y_sort_enabled = true
	var entities := Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	# Each tile of each layer, under the priority Studio gives it on its cell.
	var cells_of: Array[Dictionary] = []
	for layer in regular:
		cells_of.append({})
	for y in height:
		for x in width:
			var at := y * width + x
			var drawn: Array[int] = []
			for index in regular.size():
				if (regular[index]["gids"] as PackedInt64Array)[at] != 0:
					drawn.append(index)
			if drawn.is_empty():
				# A tag or a passage on a cell with no tile is dropped.
				for name: String in special:
					special[name][at] = 0
				continue
			var bridge := (
				(special.has("systemtags_bridge1") and special["systemtags_bridge1"][at] != 0)
				or (special.has("systemtags_bridge2") and special["systemtags_bridge2"][at] != 0)
			)
			var highest := 0
			for index in drawn:
				highest = maxi(highest, regular[index]["z"])
			for index in drawn:
				var z: int = regular[index]["z"]
				var priority := z
				if bridge and z > 0:
					priority = 3 if z <= 3 else 5
				elif z >= 2:
					priority = highest
				var cells: Dictionary = cells_of[index]
				if not cells.has(priority):
					cells[priority] = []
				(cells[priority] as Array).append(Vector2i(x, y))
	for index in regular.size():
		var layer := regular[index]
		var natural: int = layer["z"]
		var cells: Dictionary = cells_of[index]
		var priorities: Array = cells.keys()
		priorities.sort()
		for priority: int in priorities:
			var node := TileMapLayer.new()
			node.name = (
				layer["name"] if priority == natural else "%s p%d" % [layer["name"], priority]
			)
			node.tile_set = tile_set
			for cell: Vector2i in cells[priority]:
				_paint(
					node,
					cell,
					(layer["gids"] as PackedInt64Array)[cell.y * width + cell.x],
					firsts,
					symbol
				)
			if priority == 0:
				node.z_index = -1
				root.add_child(node)
			else:
				node.y_sort_enabled = true
				node.y_sort_origin = CELL * priority - 1
				entities.add_child(node)
	for event in _events_reader().events_of(int(record.get("id", 0))):
		entities.add_child(_events_reader().build_event(event, CELL))
	root.add_child(entities)
	var wild := records.encounters_of(int(record.get("id", 0)), int(record.get("stepsAverage", 0)))
	if wild != null:
		root.add_child(wild)
	for name: String in SPECIAL_NODES:
		if not special.has(name):
			continue
		var node := TileMapLayer.new()
		node.name = SPECIAL_NODES[name]
		node.tile_set = tile_set
		node.visible = false
		var source := _sources.get(_StudioTiled.SPECIAL[name], -1) as int
		var columns := (
			(tile_set.get_source(source) as TileSetAtlasSource).get_atlas_grid_size().x
			if source >= 0
			else 1
		)
		var values := special[name]
		for at in values.size():
			# Values are tile indices plus one: 0 is no tile.
			var index := values[at] - 1
			# No passage bit, no terrain tag: nothing to paint.
			if index < 0 or source < 0 or (index == 0 and not name.begins_with("systemtags")):
				continue
			node.set_cell(
				Vector2i(at % width, at / width), source, Vector2i(index % columns, index / columns)
			)
		root.add_child(node)
	_own(root, root)
	var scene := _StudioSave.pack(root)
	root.free()
	if scene == null:
		problems.append("%s: the scene cannot be packed" % symbol)
		return false
	DirAccess.make_dir_recursive_absolute(target_folder)
	return ResourceSaver.save(scene, target_folder.path_join("%s.tscn" % symbol)) == OK


## The TileSet the maps share: the one saved, else a new one.
func tile_set() -> TileSet:
	if _tile_set != null:
		return _tile_set
	var path := tile_set_path()
	if ResourceLoader.exists(path):
		_tile_set = load(path) as TileSet
	if _tile_set == null:
		_tile_set = TileSet.new()
		_tile_set.tile_size = Vector2i(CELL, CELL)
		_tile_set.add_physics_layer()
		_tile_set.set_physics_layer_collision_layer(0, 1 << (solid_layer - 1))
		_tile_set.add_physics_layer()
		_tile_set.set_physics_layer_collision_layer(1, 1 << (edge_layer - 1))
		# Its path now, before any map is packed: maps refer to it, never
		# hold a copy.
		_tile_set.take_over_path(path)
	# The data layers, those a TileSet saved by an older importer lacks too.
	for data: String in DATA:
		if _tile_set.get_custom_data_layer_by_name(data) == -1:
			_tile_set.add_custom_data_layer()
			var at := _tile_set.get_custom_data_layers_count() - 1
			_tile_set.set_custom_data_layer_name(at, data)
			_tile_set.set_custom_data_layer_type(at, DATA[data])
	var known: Variant = _tile_set.get_meta(&"studio_sources", {})
	if known is Dictionary:
		for name: String in known:
			_sources[name] = int(known[name])
	# The tags' data again: setting it twice changes nothing.
	if _sources.has("systemtags.tsx") and _tile_set.has_source(_sources["systemtags.tsx"]):
		_make_tags(_tile_set.get_source(_sources["systemtags.tsx"]) as TileSetAtlasSource)
	return _tile_set


func tile_set_path() -> String:
	return target_folder.path_join("studio_tiles.tres")


## Saves the TileSet, with the sources' names.
func save_tile_set() -> bool:
	var tile_set := tile_set()
	tile_set.set_meta(&"studio_sources", _sources.duplicate())
	return _StudioSave.save(tile_set, tile_set_path()) == OK


## The events of the maps `symbols`, written into their scenes by
## `import_map`; here the report, `events.txt` beside the maps: how many events
## and commands, and each command the engine has no class for yet, with its
## count. Returns {events, commands, raw}.
func write_event_report(symbols: Array[String]) -> Dictionary[String, int]:
	return _map_events.write_event_report(symbols, texture_of, scripts_folder)


## Writes Studio's common events as the engine's, `<number>.tres` in
## `common_events_folder`. Returns how many.
func write_common_events() -> int:
	return _map_events.write_common_events(_events_reader(), common_events_folder)


## Writes each Studio map's number and id into the game's map config
## (`numbers`, its other fields kept), for transfers by variables. Returns
## its path, or "" if it could not be written.
func write_map_numbers() -> String:
	return configs.write_map_numbers(config_folder)


## Writes where a new game starts, Studio's (`System.rxdata`'s start map and
## cell), into the game's title config (`start_map`, `start_cell`,
## `start_direction` down; its other fields kept, a start point dropped).
## Returns its path, or "" if Studio's start is not one of its maps.
func write_start() -> String:
	return configs.write_start(config_folder)


## Copies Studio's berry trees' sheets (`z_bp.png` planted, `z_b<number>.png`
## each berry's, found whatever their case) with the characters' and writes
## the `berries` config naming them (feature 28). Returns its path, or ""
## without them.
func write_berries() -> String:
	return configs.write_berries(_events_reader(), config_folder)


## Writes Studio's paces and cadence into the game's movement config
## (`movement.json`, its other fields kept). Returns its path, or "".
func write_movement() -> String:
	return configs.write_movement(config_folder)


## Writes the reference's switches and variables for battles into the
## game's battle config (`battle.json`, its other fields kept): an imported
## game runs without the Studio layer. Returns its path, or "".
func write_battle() -> String:
	return configs.write_battle(config_folder)


## Writes Studio's text colors into the `dialogue` config (`colors`), the
## rest of it kept: a script's messages color their words at play time.
## Returns its path, or "" without a palette.
func write_text_colors() -> String:
	return configs.write_text_colors(_events_reader(), config_folder)


## Studio's look (feature 27): copies its fonts into `res://fonts/`, its
## windowskins into the game's `graphics/windowskins/` and the interface
## pictures its screens use into `graphics/interface/`, writes the `look`
## config, and Studio's frames, scrolling advance and speed into the
## `dialogue` config, the rest of it kept. Returns the look's path, or "".
func write_look() -> String:
	return configs.write_look(config_folder, fonts_folder, skins_folder, interface_folder)


## Writes the words of the messages and choices imported so far into the
## translation file `dialogs.csv` beside the maps, which the game lists in its
## localization settings. Returns its path, or "".
func write_translations() -> String:
	var path := target_folder.path_join("dialogs.csv")
	return path if _events_reader().messages.write_translations(path) else ""


func _special_values(
	symbol: String, layer: Dictionary, firsts: Array[Dictionary], tileset: String
) -> PackedInt32Array:
	var values := PackedInt32Array()
	var gids: PackedInt64Array = layer["gids"]
	values.resize(gids.size())
	var first := -1
	for entry in firsts:
		if entry["name"] == tileset:
			first = entry["first"]
	if first < 0:
		problems.append("%s: layer '%s' without its tileset %s" % [symbol, layer["name"], tileset])
		return values
	# The tile index plus one, 0 for none: a system tag's first tile, "empty",
	# is a value of its own.
	for at in gids.size():
		var gid := gids[at] & 0x0FFFFFFF
		values[at] = gid - first + 1 if gid >= first else 0
	return values


## Paints the tile of `raw` (a gid, flips in its top nibble) on `cell`.
func _paint(
	node: TileMapLayer, cell: Vector2i, raw: int, firsts: Array[Dictionary], symbol: String
) -> void:
	var gid := raw & 0x0FFFFFFF
	var flips := (raw >> 28) & 15
	for entry in firsts:
		if gid < int(entry["first"]):
			continue
		var index := gid - int(entry["first"])
		var tsx: Dictionary = entry["tsx"]
		var animated: Array = tsx["animated"]
		var row := animated.bsearch(index)
		if entry.has("animated_source") and row < animated.size() and animated[row] == index:
			node.set_cell(
				cell,
				entry["animated_source"],
				_animated_tile(entry["animated_source"], row, tsx["animations"][index]),
				_alternative(flips)
			)
			return
		var source := _tile_set.get_source(entry["source"]) as TileSetAtlasSource
		var coords := Vector2i(index % int(entry["columns"]), index / int(entry["columns"]))
		if coords.x >= source.get_atlas_grid_size().x or coords.y >= source.get_atlas_grid_size().y:
			problems.append("%s: tile %d is outside %s" % [symbol, index, entry["name"]])
			return
		if not source.has_tile(coords):
			source.create_tile(coords)
		node.set_cell(cell, entry["source"], coords, _alternative(flips))
		return


## The pictures of the cracked floors of map `symbol` turn into their holes'
## (`cracks_to`), as the reference turns a cracked floor's tile into the
## next of the map's tiles (Studio's `tileMetadata`): each picture of a
## tile tagged cracked becomes the next tile's, which must be a hole's, of
## the same Tiled tileset.
func _crack_pictures(symbol: String, record: Dictionary, firsts: Array[Dictionary]) -> void:
	var meta: Variant = record.get("tileMetadata")
	var tiles: Variant = (meta as Dictionary).get("tileByTileId") if meta is Dictionary else null
	if not tiles is Array:
		return
	var listed: Array = tiles
	for index in listed.size():
		var cracks: Variant = CRACKS.get(_tag_of(listed[index]))
		if cracks == null:
			continue
		var next: Array = listed[index + 1] if index + 1 < listed.size() else []
		if _tag_of(next) != cracks:
			problems.append(
				(
					"%s: the cracked floor's tile %d is followed by no hole; drawn whole"
					% [symbol, index]
				)
			)
			continue
		var from := _pictures_of(listed[index])
		var to := _pictures_of(next)
		for at in mini(from.size(), to.size()):
			if from[at] != to[at]:
				_crack_picture(symbol, from[at], to[at], firsts)


## Gives the picture `from` (a gid) the offset to `to` as `cracks_to`.
func _crack_picture(symbol: String, from: int, to: int, firsts: Array[Dictionary]) -> void:
	for entry in firsts:
		var first := int(entry["first"])
		if from < first:
			continue
		var source := _tile_set.get_source(entry["source"]) as TileSetAtlasSource
		var grid := source.get_atlas_grid_size()
		if to < first or to - first >= grid.x * grid.y:
			var said := "%s: the cracked floor's picture %d and its hole's %d are in two tilesets"
			problems.append((said + "; drawn whole") % [symbol, from, to])
			return
		_tile(source, from - first).set_custom_data(
			"cracks_to", _coords(source, to - first) - _coords(source, from - first)
		)
		return


## The system tag of one of Studio's map tiles, 0 if none.
static func _tag_of(tile: Variant) -> int:
	for part: Variant in tile as Array if tile is Array else []:
		if part is Dictionary and (part as Dictionary).has("systemTag"):
			return int(part["systemTag"])
	return 0


## The pictures (gids) of one of Studio's map tiles, bottom first.
static func _pictures_of(tile: Variant) -> Array[int]:
	var found: Array[int] = []
	for part: Variant in tile as Array if tile is Array else []:
		if part is Dictionary and (part as Dictionary).has("globalId"):
			found.append(int(part["globalId"]))
	return found


## Tiled's flips as a Godot alternative tile.
static func _alternative(flips: int) -> int:
	var alternative := 0
	if flips & FLIP_H:
		alternative |= TileSetAtlasSource.TRANSFORM_FLIP_H
	if flips & FLIP_V:
		alternative |= TileSetAtlasSource.TRANSFORM_FLIP_V
	if flips & FLIP_D:
		alternative |= TileSetAtlasSource.TRANSFORM_TRANSPOSE
	return alternative


## The tile of the animated source `source_id` on `row`, made the first time
## with its `frames`: Godot plays it as Studio does, each frame for its
## steps, every tile of a same rhythm in step.
func _animated_tile(source_id: int, row: int, frames: Array) -> Vector2i:
	var source := _tile_set.get_source(source_id) as TileSetAtlasSource
	var coords := Vector2i(0, row)
	if not source.has_tile(coords):
		source.create_tile(coords)
		source.set_tile_animation_columns(coords, 0)
		source.set_tile_animation_frames_count(coords, frames.size())
		for index in frames.size():
			source.set_tile_animation_frame_duration(
				coords, index, tiled.frame_seconds(frames[index][1])
			)
	return coords


## Adds the atlas source of a Tiled tileset; the special ones get their
## tiles and data at once.
func _add_source(tile_set: TileSet, name: String, tsx: Dictionary) -> int:
	var source := TileSetAtlasSource.new()
	source.resource_name = name.get_basename()
	source.texture = texture_of.call(media.texture_path(tsx))
	source.texture_region_size = Vector2i(CELL, CELL)
	var id := tile_set.add_source(source)
	match name:
		"passages.tsx":
			_make_passages(source)
		"systemtags.tsx":
			_make_tags(source)
		"terrain_tag.tsx":
			for index in _tiles_in(source):
				var data := _tile(source, index)
				data.set_custom_data("terrain_tag", index)
				# A wild group's terrain tag is its table's area (feature 31).
				data.set_custom_data("encounter_area", index)
	return id


## Adds the source of a tileset's animated tiles: its strip of frames.
func _add_animated_source(tile_set: TileSet, name: String, tsx: Dictionary) -> int:
	var source := TileSetAtlasSource.new()
	source.resource_name = name.get_basename() + " animated"
	source.texture = texture_of.call(media.strip_path(tsx))
	source.texture_region_size = Vector2i(CELL, CELL)
	return tile_set.add_source(source)


func _tiles_in(source: TileSetAtlasSource) -> Array[int]:
	var count := source.get_atlas_grid_size().x * source.get_atlas_grid_size().y
	var indices: Array[int] = []
	for index in range(1, count):
		indices.append(index)
	return indices


func _tile(source: TileSetAtlasSource, index: int) -> TileData:
	var coords := _coords(source, index)
	if not source.has_tile(coords):
		source.create_tile(coords)
	return source.get_tile_data(coords, 0)


## The atlas coordinates of tile `index` of `source`, row by row.
static func _coords(source: TileSetAtlasSource, index: int) -> Vector2i:
	var columns := source.get_atlas_grid_size().x
	return Vector2i(index % columns, index / columns)


func _make_passages(source: TileSetAtlasSource) -> void:
	var half := CELL / 2.0
	for passage in _tiles_in(source):
		var data := _tile(source, passage)
		var sides := passage & 0x0F
		if sides == 0x0F:
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(
				0,
				0,
				PackedVector2Array(
					[
						Vector2(-half, -half),
						Vector2(half, -half),
						Vector2(half, half),
						Vector2(-half, half)
					]
				)
			)
		else:
			for bit: int in BLOCKS:
				if sides & bit == 0:
					continue
				var side := BLOCKS[bit]
				var strip := PackedVector2Array()
				match side:
					Vector2i.DOWN:
						strip = [
							Vector2(-half, half - EDGE),
							Vector2(half, half - EDGE),
							Vector2(half, half),
							Vector2(-half, half)
						]
					Vector2i.UP:
						strip = [
							Vector2(-half, -half),
							Vector2(half, -half),
							Vector2(half, -half + EDGE),
							Vector2(-half, -half + EDGE)
						]
					Vector2i.LEFT:
						strip = [
							Vector2(-half, -half),
							Vector2(-half + EDGE, -half),
							Vector2(-half + EDGE, half),
							Vector2(-half, half)
						]
					Vector2i.RIGHT:
						strip = [
							Vector2(half - EDGE, -half),
							Vector2(half, -half),
							Vector2(half, half),
							Vector2(half - EDGE, half)
						]
				var at := data.get_collision_polygons_count(1)
				data.add_collision_polygon(1)
				data.set_collision_polygon_points(1, at, strip)
		if passage & BUSH:
			data.set_custom_data("bush", true)
		if passage & COUNTER:
			data.set_custom_data("counter", true)


func _make_tags(source: TileSetAtlasSource) -> void:
	for index: int in [0] + _tiles_in(source):
		var tag := TAG_BASE + index
		var data := _tile(source, index)
		if tag == TAG_BASE:
			data.set_custom_data("covers", true)
		if TAG_NAMES.has(tag):
			data.set_custom_data("system_tag", TAG_NAMES[tag])
		# Every tag names its terrain: the topmost decides, as the reference's.
		data.set_custom_data("encounter", ENCOUNTERS.get(tag, String(WgEncounterTable.GROUND)))
		if tag == 385:
			data.set_custom_data("ice", true)
		if JUMPS.has(tag):
			data.set_custom_data("jump", JUMPS[tag])
		if tag in WATER:
			data.set_custom_data("water", true)
		if WATER_EVENTS.has(tag):
			data.set_custom_data("water_event", WATER_EVENTS[tag])
		if CURRENTS.has(tag):
			data.set_custom_data("current", CURRENTS[tag])
		if tag in NO_BIKE:
			data.set_custom_data("no_bike", true)
		if SLOPES.has(tag):
			data.set_custom_data("slope", SLOPES[tag])
		if CRACKS.has(tag):
			data.set_custom_data(
				"cracks_to", _coords(source, CRACKS[tag] - TAG_BASE) - _coords(source, index)
			)
		if tag == HOLE:
			data.set_custom_data("hole", true)
		# A bridge's deck is a floor above the ground; a height from 2 up is
		# the ramp to it: a walker steps onto the deck from there, and off it
		# back there, as in Studio.
		if tag in BRIDGES:
			data.set_custom_data("floor", DECK)
		if RAILS.has(tag):
			data.set_custom_data("floor", DECK)
			data.set_custom_data("rail", RAILS[tag])
		if tag == HOP:
			data.set_custom_data("hop", true)
		if tag >= HEIGHT_0 + 2 and tag <= HEIGHT_6:
			data.set_custom_data("floor", DECK)
			data.set_custom_data("ramp", true)


## A map's music and ambience, by the name of the file copied; with none,
## the one playing goes on, as Studio plays a map's sound only if it names
## one. A sound not found or not played by Godot: silence, as in Studio.
func _set_sounds(root: WgMap, symbol: String, record: Dictionary) -> void:
	for key: String in _StudioMapMedia.SOUNDS:
		var found := media.find_sound(key, record)
		var kind: String = _StudioMapMedia.SOUNDS[key][0]
		var sound_name := &""
		if found.has("problem"):
			problems.append("%s: %s" % [symbol, found["problem"]])
		elif found.has("source"):
			sound_name = StringName((found["source"] as String).get_file())
			var settings: Dictionary = record[key]
			if int(settings.get("volume", 100)) != 100 or int(settings.get("pitch", 100)) != 100:
				problems.append(
					(
						"%s: its %s '%s' at volume %d and pitch %d: played at 100"
						% [
							symbol,
							kind,
							found["name"],
							int(settings.get("volume", 100)),
							int(settings.get("pitch", 100))
						]
					)
				)
		root.set(kind, sound_name)
		root.set("keep_" + kind, found.is_empty())


func _events_reader() -> _StudioEvents:
	if _events == null:
		_events = _map_events.new_reader(texture_of, scripts_folder)
	return _events


## Every list of commands of the maps `symbols` and of the common events.
func _all_lists(symbols: Array[String]) -> Array:
	return _map_events.all_lists(_events_reader(), symbols)


static func _own(node: Node, owner: Node) -> void:
	for child in node.get_children():
		child.owner = owner
		_own(child, owner)
