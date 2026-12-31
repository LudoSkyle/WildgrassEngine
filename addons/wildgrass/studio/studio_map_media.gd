## What Studio's maps and their events show and play, copied into the game
## by the map importer (feature 10 ter): the tilesets' textures, halved to
## 16 px; the maps' music and ambiences; the events' sounds, pictures and
## character sheets.
extends RefCounted

## A map's sounds in its Studio record: the engine's folder (the `audio`
## config's defaults) and Studio's, inside its `audio` folder.
const SOUNDS: Dictionary[String, Array] = {"bgm": ["music", "bgm"], "bgs": ["ambience", "bgs"]}
## Sound effects: the engine's folder, Studio's.
const EFFECTS: Array[String] = ["effects", "se"]
## The extensions Studio tries, in order, for a sound named without one.
const STUDIO_SOUND_FORMATS: Array[String] = [
	"ogg", "mp3", "wav", "mid", "aac", "wma", "it", "xm", "mod", "s3m", "midi", "flac"
]

const _LinePeople := preload("res://addons/wildgrass/studio/studio_line_people.gd")
const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _StudioTiled := preload("res://addons/wildgrass/studio/studio_tiled.gd")
const _StudioMapRecords := preload("res://addons/wildgrass/studio/studio_map_records.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _StudioExtras := preload("res://addons/wildgrass/studio/studio_extras.gd")
const _MarshalReader := preload("res://addons/wildgrass/studio/marshal_reader.gd")
## The engine's cell: a tile of a halved picture.
const CELL := _StudioTiled.CELL

## Problems met, each a line: the importer's list, appended to.
var problems: Array[String] = []
## The Studio project's `Data` folder.
var data_folder := ""
## Where maps go; the textures in `tiles/` beside them.
var target_folder := ""
## The game's own pictures, left as they are; none by default.
var extras: _StudioExtras

var _tiled: _StudioTiled
var _records: _StudioMapRecords
## The tilesets of `Tilesets.rxdata`, by their id; read once.
var _tilesets: Dictionary[int, Dictionary] = {}
var _tilesets_read := false


func _init(
	data: String,
	target: String,
	problems_list: Array[String],
	tiled: _StudioTiled,
	records: _StudioMapRecords
) -> void:
	data_folder = data
	target_folder = target
	problems = problems_list
	_tiled = tiled
	_records = records


## Writes the textures the maps `symbols` need: each art tileset's picture,
## its key colour made transparent, halved; their tilesets' panoramas and
## fogs as they are. Returns the pictures written.
func write_textures(symbols: Array[String]) -> Array[String]:
	var written: Array[String] = []
	var done: Dictionary[String, bool] = {}
	DirAccess.make_dir_recursive_absolute(_tiles_folder())
	for symbol in symbols:
		var record := _records.map_record(symbol)
		if record.is_empty():
			continue
		var id := int(record.get("id", 0))
		var panorama := panorama_source(id, map_file(id))
		if not panorama.is_empty():
			written.append_array(_write_copies([[panorama, panorama_path(panorama)]]))
		var fog := fog_source(id, map_file(id))
		if not fog.is_empty():
			written.append_array(_write_copies([[fog, fog_path(fog)]]))
		var map := _tiled.read_tmx(_records.tmx_path(record))
		for tileset: Dictionary in map.get("tilesets", []):
			var tsx_path: String = tileset["path"]
			if done.has(tsx_path):
				continue
			done[tsx_path] = true
			var tsx := _tiled.read_tsx(tsx_path)
			if tsx.is_empty():
				continue
			var png := texture_path(tsx)
			var strip := strip_path(tsx)
			var image_time := FileAccess.get_modified_time(tsx["image"])
			var base_stale := not is_fresh(png, image_time)
			var strip_stale := (
				not (tsx["animated"] as Array).is_empty()
				and not is_fresh(strip, maxi(image_time, FileAccess.get_modified_time(tsx_path)))
			)
			if not base_stale and not strip_stale:
				continue
			var picture := halved(tsx["image"], tsx["trans"])
			if picture == null:
				continue
			if base_stale and picture.save_png(png) == OK:
				_keep_alpha(png)
				written.append(png)
			if strip_stale and animated_strip(tsx, picture).save_png(strip) == OK:
				_keep_alpha(strip)
				written.append(strip)
	return written


## Copies the music and ambiences the maps `symbols` name into the game's
## `audio_folder`, once each. Returns the files written.
func write_sounds(symbols: Array[String], audio_folder: String) -> Array[String]:
	var written: Array[String] = []
	for symbol in symbols:
		var record := _records.map_record(symbol)
		for key: String in SOUNDS:
			var found := find_sound(key, record)
			var source: String = found.get("source", "")
			if source.is_empty() or not str(found.get("problem", "")).is_empty():
				continue
			var target := _sound_path(key, source, audio_folder)
			if _StudioSounds.write(source, target) == OK:
				written.append(target)
	return written


## The sound `key` ("bgm", "bgs") of a map record, found as Studio finds it
## in its folder: the name as given or in lower case, then with each of its
## extensions. {name, source, problem}: no name, no source.
func find_sound(key: String, record: Dictionary) -> Dictionary:
	var sound: Variant = record.get(key, {})
	var name := str((sound as Dictionary).get("name", "")) if sound is Dictionary else ""
	if name.is_empty():
		return {}
	var source := _StudioEvents.sound_file(data_folder, SOUNDS[key][1], name)
	if source.is_empty():
		return {
			"name": name,
			"problem":
			"its %s '%s' is in no file of audio/%s: silent" % [SOUNDS[key][0], name, SOUNDS[key][1]]
		}
	var found := source.get_file()
	if not _StudioSounds.is_played(source):
		var format := found.get_extension()
		var what := (
			"%s, which" % format.to_upper()
			if format.to_lower() not in _StudioSounds.PLAYED_FORMATS
			else "in a codec"
		)
		return {
			"name": name,
			"source": source,
			"problem":
			"its %s '%s' is %s Godot does not play: silent" % [SOUNDS[key][0], found, what]
		}
	return {"name": name, "source": source}


## Copies the sound effects the command `lists` play into the game's
## `audio_folder`, once each. Returns the files written.
func write_effects(lists: Array, audio_folder: String) -> Array[String]:
	var written: Array[String] = []
	for name in _StudioEvents.effects_of(lists):
		var source := _StudioEvents.sound_file(data_folder, EFFECTS[1], name)
		if source.is_empty() or not _StudioSounds.is_played(source):
			continue
		var target := _effect_path(source, audio_folder)
		if _StudioSounds.write(source, target) == OK:
			written.append(target)
	return written


## Copies what the command `lists` play and show into the game, once each:
## their music, ambiences, jingles and effects into `audio_folder`, their
## pictures, transition pictures, panoramas, fogs and battle backgrounds
## where `events` finds them (`picture_path`), the sheets and sounds of the
## animations they play. Returns
## the files written.
func write_media(lists: Array, events: _StudioEvents, audio_folder: String) -> Array[String]:
	var written: Array[String] = []
	var kinds := {}
	for code: int in _StudioEvents.EVENT_SOUNDS:
		kinds[_StudioEvents.EVENT_SOUNDS[code][2]] = _StudioEvents.EVENT_SOUNDS[code][1]
	for entry: Array in _StudioEvents.event_sounds_of(lists):
		var source := _StudioEvents.sound_file(data_folder, entry[0], entry[1])
		var target := audio_folder.path_join(kinds[entry[0]]).path_join(
			_StudioSounds.game_file(source)
		)
		if (
			not source.is_empty()
			and _StudioSounds.is_played(source)
			and _StudioSounds.write(source, target) == OK
		):
			written.append(target)
	var copies: Array[Array] = []
	for entry: Array in _StudioEvents.pictures_of(lists):
		var source := _picture_file(entry[0], entry[1], entry[0] == "pictures")
		if source.is_empty():
			problems.append("no picture graphics/%s/%s.png" % entry)
			continue
		copies.append(
			[source, events.picture_path(entry[0], entry[1], source.get_extension().to_lower())]
		)
	written.append_array(_write_copies(copies))
	# The sheets and sounds of the animations Show Animation (207) plays.
	var animations := events.studio_animations()
	animations.sounds_folder = audio_folder.path_join(EFFECTS[0])
	var shown := animations.shown(_StudioEvents.animations_of(lists))
	written.append_array(animations.write_media_of(shown))
	return written


## Copies the pictures messages show (`battlers/steven_sma`: Studio's
## graphics folder's path, without `.png`) to the same path in the game's
## graphics folder, where the box finds them. Returns the files written.
func write_message_pictures(pictures: Array) -> Array[String]:
	var copies: Array[Array] = []
	var paths := _Paths.new(false)
	for picture: String in pictures:
		var kind := picture.get_slice("/", 0)
		var source := _picture_file(kind, picture.substr(kind.length() + 1))
		if source.is_empty():
			problems.append("no picture graphics/%s.png" % picture)
			continue
		copies.append([source, paths.resolve(&"graphics", picture + ".png")])
	return _write_copies(copies)


## Copies the character sheets the command `lists` and the events of the
## maps `symbols` show into the game, once each, the project's actors'
## (`studio_line_people.gd`), and the characters' shadow and the mystery
## gifts' character (`SHADOW_SHEET`, `GIFT_SHEET`) if the project has them.
## Returns the files written.
func write_sheets(events: _StudioEvents, lists: Array, symbols: Array[String]) -> Array[String]:
	var written: Array[String] = []
	var names: Array[String] = []
	for name in events.sheets_of([], lists):
		names.append(name)
	var folder := data_folder.path_join("../graphics/characters").simplify_path()
	# The actors', who may follow the player.
	var actors := _LinePeople.sheets_in(data_folder)
	for number in actors:
		var name := actors[number]
		if not name in names and FileAccess.file_exists(folder.path_join(name + ".png")):
			names.append(name)
	for symbol in symbols:
		var record := _records.map_record(symbol)
		if not record.is_empty():
			for name in events.sheets_of(events.events_of(int(record.get("id", 0)))):
				if not name in names:
					names.append(name)
	# The characters' shadow (the movement config's) and the mystery gifts'
	# character, shown by no event: if the project has them.
	for own: String in [_StudioEvents.SHADOW_SHEET, _StudioEvents.GIFT_SHEET]:
		if not own in names and FileAccess.file_exists(folder.path_join(own + ".png")):
			names.append(own)
	for name in names:
		var source := folder.path_join(name + ".png")
		var target := events.sheet_path(name)
		if not FileAccess.file_exists(source):
			problems.append("no character sheet graphics/characters/%s.png" % name)
			continue
		if _is_kept(target) or is_fresh(target, FileAccess.get_modified_time(source)):
			continue
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		if DirAccess.copy_absolute(source, ProjectSettings.globalize_path(target)) == OK:
			written.append(target)
	return written


## The file of map `map_id` (`MapNNN.rxdata`); null with a problem if it
## cannot be read, null alone if there is none.
func map_file(map_id: int) -> Variant:
	var path := data_folder.path_join("Map%03d.rxdata" % map_id)
	if not FileAccess.file_exists(path):
		return null
	var reader := _MarshalReader.new()
	var read: Variant = reader.read_file(path)
	if read is Dictionary:
		return read
	problems.append("map %d: %s" % [map_id, reader.error])
	return null


## Studio's picture of the panorama of map `map_id`, whose `file` is read
## (`map_file()`): its tileset's (`Tilesets.rxdata`, by the file's
## `tileset_id`), as the reference draws it under the map's tiles; "" if
## none, with a problem (once) if its picture is missing.
func panorama_source(map_id: int, file: Variant) -> String:
	if not file is Dictionary:
		return ""
	var tileset: Dictionary = _tileset(int((file as Dictionary).get("tileset_id", 0)))
	var name := str(tileset.get("panorama_name", ""))
	if name.is_empty():
		return ""
	var source := _picture_file("panoramas", name)
	var missing := "map %d: no panorama graphics/panoramas/%s.png" % [map_id, name]
	if source.is_empty() and not problems.has(missing):
		problems.append(missing)
	return source


## Where the panorama copied from `source` goes: beside the tiles.
func panorama_path(source: String) -> String:
	return target_folder.path_join("panoramas").path_join(source.get_file().to_lower())


## Studio's picture of the fog of map `map_id`, whose `file` is read
## (`map_file()`): its tileset's, as the reference draws it over the map;
## "" if none, with a problem (once) if its picture is missing.
func fog_source(map_id: int, file: Variant) -> String:
	var name := str(fog_settings(file).get("fog_name", ""))
	if name.is_empty():
		return ""
	var source := _picture_file("fogs", name)
	var missing := "map %d: no fog graphics/fogs/%s.png" % [map_id, name]
	if source.is_empty() and not problems.has(missing):
		problems.append(missing)
	return source


## The fog's numbers of the tileset of a map's `file`: `fog_name`,
## `fog_opacity`, `fog_blend_type`, `fog_zoom`, `fog_sx`, `fog_sy`; empty
## for none.
func fog_settings(file: Variant) -> Dictionary:
	if not file is Dictionary:
		return {}
	return _tileset(int((file as Dictionary).get("tileset_id", 0)))


## Where the fog copied from `source` goes: beside the tiles.
func fog_path(source: String) -> String:
	return target_folder.path_join("fogs").path_join(source.get_file().to_lower())


## Where the texture of a tileset `tsx` goes.
func texture_path(tsx: Dictionary) -> String:
	return _tiles_folder().path_join((tsx["image"] as String).get_file().get_basename() + ".png")


## Where the strip of a tileset's animated tiles goes.
func strip_path(tsx: Dictionary) -> String:
	return _tiles_folder().path_join(
		(tsx["image"] as String).get_file().get_basename() + "-animated.png"
	)


## True if `path` exists and is no older than its source's `source_time`.
static func is_fresh(path: String, source_time: int) -> bool:
	return FileAccess.file_exists(path) and FileAccess.get_modified_time(path) >= source_time


## The frames of a tileset's animated tiles, from its `halved_picture`: a
## row each, in the order of `animated`, its frames side by side, as Godot
## plays a tile's animation along a row.
static func animated_strip(tsx: Dictionary, halved_picture: Image) -> Image:
	var animated: Array = tsx["animated"]
	var animations: Dictionary = tsx["animations"]
	var longest := 1
	for id: int in animated:
		longest = maxi(longest, (animations[id] as Array).size())
	var strip := Image.create(
		longest * CELL, maxi(1, animated.size()) * CELL, false, Image.FORMAT_RGBA8
	)
	var columns: int = tsx["columns"]
	for row in animated.size():
		var frames: Array = animations[animated[row]]
		for index in frames.size():
			var tile: int = frames[index][0]
			@warning_ignore("integer_division")
			var from := Rect2i(tile % columns * CELL, tile / columns * CELL, CELL, CELL)
			strip.blit_rect(halved_picture, from, Vector2i(index * CELL, row * CELL))
	return strip


## The picture at `path`, `key` (a colour, or null) made transparent, then
## halved, as Studio's doubled tiles are 16 px pictures.
static func halved(path: String, key: Variant) -> Image:
	var picture := Image.load_from_file(path)
	if picture == null:
		return null
	picture.convert(Image.FORMAT_RGBA8)
	picture.resize(
		maxi(1, picture.get_width() / 2),
		maxi(1, picture.get_height() / 2),
		Image.INTERPOLATE_NEAREST
	)
	if key is Color:
		var bytes := picture.get_data()
		var r := (key as Color).r8
		var g := (key as Color).g8
		var b := (key as Color).b8
		for at in range(0, bytes.size(), 4):
			if bytes[at] == r and bytes[at + 1] == g and bytes[at + 2] == b:
				bytes[at + 3] = 0
		picture.set_data(
			picture.get_width(), picture.get_height(), false, Image.FORMAT_RGBA8, bytes
		)
	return picture


## Tells Godot to import `png` as it is: its alpha border left alone, as
## the faint shadows of Studio's tiles are pixels of a colour all but clear.
static func _keep_alpha(png: String) -> void:
	var settings := ConfigFile.new()
	settings.load(png + ".import")
	if not settings.has_section_key("remap", "importer"):
		settings.set_value("remap", "importer", "texture")
		settings.set_value("remap", "type", "CompressedTexture2D")
	settings.set_value("params", "process/fix_alpha_border", false)
	settings.set_value("params", "compress/mode", 0)
	settings.set_value("params", "mipmaps/generate", false)
	settings.save(png + ".import")


## Whether the game keeps its own picture at `path` (`extras`).
func _is_kept(path: String) -> bool:
	return extras != null and extras.keeps_picture(path)


## Each `[source, target]` copied, unless the target is newer or the game's
## own. Returns the targets written.
func _write_copies(copies: Array[Array]) -> Array[String]:
	var written: Array[String] = []
	for copy: Array in copies:
		if _is_kept(copy[1]) or is_fresh(copy[1], FileAccess.get_modified_time(copy[0])):
			continue
		DirAccess.make_dir_recursive_absolute(
			ProjectSettings.globalize_path(str(copy[1]).get_base_dir())
		)
		if DirAccess.copy_absolute(copy[0], ProjectSettings.globalize_path(copy[1])) == OK:
			written.append(copy[1])
	return written


## Studio's picture `name` of `kind` (`pictures`, `transitions`) as Studio
## finds it (its name in any case): its GIF before its PNG if `gif_first`, a
## picture shown (step 4); "" if none.
func _picture_file(kind: String, name: String, gif_first := false) -> String:
	var folder := data_folder.path_join("../graphics").simplify_path().path_join(kind).path_join(
		name.get_base_dir()
	)
	var files := (
		DirAccess.get_files_at(folder)
		if DirAccess.dir_exists_absolute(folder)
		else PackedStringArray()
	)
	for extension: String in ["gif", "png"] if gif_first else ["png"]:
		var wanted := (name.get_file() + "." + extension).to_lower()
		for file in files:
			if file.to_lower() == wanted:
				return folder.path_join(file)
	return ""


## Where the sound `key` copied from `source` goes in the game.
func _sound_path(key: String, source: String, audio_folder: String) -> String:
	return audio_folder.path_join(SOUNDS[key][0]).path_join(_StudioSounds.game_file(source))


## Where the sound effect copied from `source` goes in the game.
func _effect_path(source: String, audio_folder: String) -> String:
	return audio_folder.path_join(EFFECTS[0]).path_join(_StudioSounds.game_file(source))


## The tileset `id` of `Tilesets.rxdata`; {} if none or unread.
func _tileset(id: int) -> Dictionary:
	if not _tilesets_read:
		_tilesets_read = true
		var path := data_folder.path_join("Tilesets.rxdata")
		var reader := _MarshalReader.new()
		var read: Variant = reader.read_file(path) if FileAccess.file_exists(path) else []
		if not read is Array:
			problems.append("%s: no panoramas" % reader.error)
			read = []
		for tileset: Variant in read:
			if tileset is Dictionary:
				_tilesets[int((tileset as Dictionary).get("id", 0))] = tileset
	return _tilesets.get(id, {})


func _tiles_folder() -> String:
	return target_folder.path_join("tiles")
