## Studio's Tiled files, read for the map importer (feature 10 ter): a
## map's `.tmx` and its tilesets' `.tsx`, each tileset read once, and how
## long Studio shows a frame of an animated tile.
extends RefCounted

## The engine's cell, and Studio's tiles: 16 px pictures drawn doubled.
const CELL := 16
const STUDIO_CELL := 32
## The special layers and their tileset; never drawn.
const SPECIAL: Dictionary[String, String] = {
	"passages": "passages.tsx",
	"systemtags": "systemtags.tsx",
	"systemtags_bridge1": "systemtags.tsx",
	"systemtags_bridge2": "systemtags.tsx",
	"terrain_tag": "terrain_tag.tsx",
}
## Studio counts an animated tile's frames in steps of this many game
## frames (at 60 a second), unless its display config says otherwise.
const IDLE_FRAMES := 6

## Problems met, each a line: the importer's list, appended to.
var problems: Array[String] = []
## The Studio project's `Data` folder.
var data_folder := ""

## Each `.tsx` read, by its path.
var _tilesets: Dictionary[String, Dictionary] = {}
var _idle_frames := 0


func _init(data: String, problems_list: Array[String]) -> void:
	data_folder = data
	problems = problems_list


## A `.tmx`: `width`, `height`, `tilesets` (`first`, `path`) and its layers
## read (`name`, `z`, `gids`), in document order. {} with a problem if it
## cannot be read.
func read_tmx(path: String) -> Dictionary:
	var parser := XMLParser.new()
	if not FileAccess.file_exists(path) or parser.open(path) != OK:
		problems.append("%s: no such map" % path.get_file())
		return {}
	var map := {"width": 0, "height": 0, "tilesets": [], "layers": []}
	# The level of each group entered, and whether it is read.
	var groups: Array[Dictionary] = [{"z": 0, "read": true}]
	var layer := {}
	var in_data := false
	var encoding := ""
	var compression := ""
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				var tag := parser.get_node_name()
				match tag:
					"map":
						if parser.get_named_attribute_value_safe("infinite") == "1":
							problems.append("%s: an infinite map is not read" % path.get_file())
							return {}
						map["width"] = parser.get_named_attribute_value_safe("width").to_int()
						map["height"] = parser.get_named_attribute_value_safe("height").to_int()
					"tileset":
						var source := parser.get_named_attribute_value_safe("source")
						if source.is_empty():
							problems.append(
								"%s: a tileset inside the map is not read" % path.get_file()
							)
							continue
						(map["tilesets"] as Array).append(
							{
								"first": parser.get_named_attribute_value_safe("firstgid").to_int(),
								"path": path.get_base_dir().path_join(source).simplify_path()
							}
						)
					"group":
						var name := parser.get_named_attribute_value_safe("name")
						var parent: Dictionary = groups.back()
						var z: int = parent["z"]
						if name.begins_with("z="):
							z = name.split("=")[1].to_int() - 1
						var read: bool = (
							parent["read"]
							and (
								parser.get_named_attribute_value_safe("visible") != "0"
								or name.begins_with("system")
							)
						)
						groups.append({"z": z, "read": read})
						if parser.is_empty():
							groups.pop_back()
					"layer":
						var name := parser.get_named_attribute_value_safe("name")
						var parent: Dictionary = groups.back()
						var read: bool = (
							parent["read"]
							and (
								parser.get_named_attribute_value_safe("visible") != "0"
								or SPECIAL.has(name)
							)
						)
						layer = (
							{
								"name": name,
								"z": level_of(name, parent["z"]),
								"read": read,
								"gids": PackedInt64Array()
							}
							if read
							else {}
						)
					"data":
						in_data = not layer.is_empty()
						encoding = parser.get_named_attribute_value_safe("encoding")
						compression = parser.get_named_attribute_value_safe("compression")
			XMLParser.NODE_TEXT:
				if in_data:
					layer["gids"] = _decode(parser.get_node_data(), encoding, compression, path)
			XMLParser.NODE_ELEMENT_END:
				match parser.get_node_name():
					"data":
						in_data = false
					"layer":
						if (
							not layer.is_empty()
							and (
								(layer["gids"] as PackedInt64Array).size()
								== int(map["width"]) * int(map["height"])
							)
						):
							(map["layers"] as Array).append(layer)
						elif not layer.is_empty():
							problems.append(
								(
									"%s: layer '%s' has not one tile per cell, left out"
									% [path.get_file(), layer["name"]]
								)
							)
						layer = {}
					"group":
						if groups.size() > 1:
							groups.pop_back()
	return map


## The level of a layer named `name` in a group of level `inherited`: its
## last character, a digit from 1 to 6, minus one; else the group's.
static func level_of(name: String, inherited: int) -> int:
	var last := name.right(1)
	return last.to_int() - 1 if last in ["1", "2", "3", "4", "5", "6"] else inherited


## A `.tsx`: its `image` (a path), `trans` (a Color or null), `columns` of
## 32 px tiles, its `animations` (a tile's frames, each [tile, ms]) and the
## `animated` tiles, sorted. {} with a problem if it cannot be read.
func read_tsx(path: String) -> Dictionary:
	if _tilesets.has(path):
		return _tilesets[path]
	var parser := XMLParser.new()
	if not FileAccess.file_exists(path) or parser.open(path) != OK:
		problems.append("%s: no such tileset" % path.get_file())
		return {}
	var tsx := {}
	var size := Vector2i.ZERO
	var animations: Dictionary[int, Array] = {}
	var tile := -1
	while parser.read() == OK:
		if parser.get_node_type() != XMLParser.NODE_ELEMENT:
			continue
		match parser.get_node_name():
			"image":
				if not tsx.is_empty():
					continue
				var trans := parser.get_named_attribute_value_safe("trans")
				size = Vector2i(
					parser.get_named_attribute_value_safe("width").to_int(),
					parser.get_named_attribute_value_safe("height").to_int()
				)
				var image := (
					path
					. get_base_dir()
					. path_join(parser.get_named_attribute_value_safe("source"))
					. simplify_path()
				)
				if size.x <= 0 or size.y <= 0:
					var picture := Image.load_from_file(image)
					size = picture.get_size() if picture != null else Vector2i.ZERO
				tsx = {
					"image": image,
					"trans": Color.html(trans) if trans.is_valid_html_color() else null,
					"columns": maxi(1, size.x / STUDIO_CELL)
				}
			"tile":
				tile = parser.get_named_attribute_value_safe("id").to_int()
			"frame":
				if not animations.has(tile):
					animations[tile] = []
				animations[tile].append(
					[
						parser.get_named_attribute_value_safe("tileid").to_int(),
						parser.get_named_attribute_value_safe("duration").to_int()
					]
				)
	if tsx.is_empty():
		problems.append("%s: a tileset with no picture" % path.get_file())
		return {}
	@warning_ignore("integer_division")
	var count: int = tsx["columns"] * maxi(1, size.y / STUDIO_CELL)
	var animated: Array[int] = []
	for id: int in animations.keys():
		var outside: Array = animations[id].filter(
			func(frame: Array) -> bool: return frame[0] < 0 or frame[0] >= count
		)
		if id < 0 or id >= count or not outside.is_empty():
			problems.append(
				(
					"%s: tile %d's animation shows a tile outside the picture, left still"
					% [path.get_file(), id]
				)
			)
			animations.erase(id)
		else:
			animated.append(id)
	animated.sort()
	tsx["animations"] = animations
	tsx["animated"] = animated
	_tilesets[path] = tsx
	return tsx


## How long Studio shows a frame of `ms`: whole steps of its idle frames, at
## least one, the rest dropped.
func frame_seconds(ms: int) -> float:
	var idle := idle_frames()
	@warning_ignore("integer_division")
	var step := maxi(1, idle * 1000 / 60)
	@warning_ignore("integer_division")
	return maxi(1, ms / step) * idle / 60.0


## The game frames of a step of animated tiles: the display config's, else 6.
func idle_frames() -> int:
	if _idle_frames > 0:
		return _idle_frames
	_idle_frames = IDLE_FRAMES
	var path := data_folder.path_join("configs/display_config.json")
	var parsed: Variant = (
		JSON.parse_string(FileAccess.get_file_as_string(path))
		if FileAccess.file_exists(path)
		else null
	)
	var config: Dictionary = parsed if parsed is Dictionary else {}
	if config.get("tilemapSettings") is Dictionary:
		var settings: Dictionary = config["tilemapSettings"]
		var given: Variant = settings.get("autotileIdleFrameCount")
		if (given is float or given is int) and int(given) >= 1:
			_idle_frames = int(given)
	return _idle_frames


static func _decode(
	text: String, encoding: String, compression: String, path: String
) -> PackedInt64Array:
	var gids := PackedInt64Array()
	if encoding == "csv":
		for value in text.strip_edges().replace("\n", "").replace("\r", "").split(",", false):
			gids.append(value.strip_edges().to_int())
		return gids
	var bytes := Marshalls.base64_to_raw(text.strip_edges())
	if compression == "gzip":
		bytes = bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	elif compression == "zlib":
		bytes = bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
	elif not compression.is_empty():
		push_error("%s: layers compressed with %s are not read" % [path.get_file(), compression])
		return gids
	for at in range(0, bytes.size() - 3, 4):
		gids.append(bytes.decode_u32(at))
	return gids
