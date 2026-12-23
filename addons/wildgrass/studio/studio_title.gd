## Studio's title and credits as the engine's `title` and `credits`
## configs: read from Studio's config files at their first use in a Studio
## project, written into the game by the data importer in a game made of
## one. One conversion for both; only where the files are differs.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _StudioExtras := preload("res://addons/wildgrass/studio/studio_extras.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")

## The title's images, inside the graphics folder.
const TITLES := "titles/"
## Where Studio keeps a music named without its folder.
const MUSIC_FOLDER := "audio/bgm/"
## The samples a second of a music whose file says none.
const DEFAULT_RATE := 44100


## Studio's splashes, its language at first launch, its controls' delay, its
## game's name, its title images when they exist, its music and the time
## after which the title starts over, its introduction map; no prompt.
## `read` gives a Studio config file by its name.
static func title_config(read: Callable, paths: _Paths) -> Dictionary:
	return title_fields(read, _picture_at.bind(paths), _music_at.bind(paths), _map_at.bind(paths))


## Studio's credits (its `credits_config`): its splash among the titles'
## images, its music, its chief and leaders, its text, its line height,
## scroll speed and leaders' spacing.
static func credits_config(read: Callable, paths: _Paths) -> Dictionary:
	return credits_fields(read, _picture_at.bind(paths), _music_at.bind(paths))


## The `title` config of Studio's files. `picture(name, required)` gives the
## path of a title image (one not `required` only if it is there, else "");
## `music(name)` gives `{name, file}` of Studio's music (the config's name,
## the file read for its rate), {} if none; `map(number)` the engine's id of
## Studio's map, "" if none.
static func title_fields(
	read: Callable, picture: Callable, music: Callable, map: Callable
) -> Dictionary:
	var scene: Dictionary = read.call("scene_title_config")
	var given := _fields(
		scene,
		{"isLanguageSelectionEnabled": "choose_language", "controlWaitTime": "controls_delay"}
	)
	var splashes: Variant = scene.get("additionalSplashes")
	if splashes is Array:
		var shown: Array[String] = []
		for splash: Variant in splashes:
			var path: String = picture.call(str(splash), true)
			if not path.is_empty():
				shown.append(path)
		given["splashes"] = shown
	given.merge(_fields(read.call("infos_config"), {"gameTitle": "name"}))
	given["show_prompt"] = false
	var played: Dictionary = music.call(str(scene.get("bgmName", "")))
	if not played.is_empty():
		given["music"] = played["name"]
		var samples := int(scene.get("bgmDuration", 0))
		if samples > 0:
			given["restart_seconds"] = samples / float(rate_of(played["file"]))
	for field: String in ["background", "logo"]:
		var path: String = picture.call("title" if field == "logo" else field, false)
		if not path.is_empty():
			given[field] = path
	var intro := int(scene.get("introMovieMapId", 0))
	if intro > 0:
		var map_id: String = map.call(intro)
		if not map_id.is_empty():
			given["intro_map"] = map_id
	return given


## The `credits` config of Studio's files; `picture` and `music` as for
## `title_fields()`.
static func credits_fields(read: Callable, picture: Callable, music: Callable) -> Dictionary:
	var credits: Dictionary = read.call("credits_config")
	var given := _fields(
		credits,
		{
			"gameCredits": "text",
			"lineHeight": "line_height",
			"scrollSpeed": "speed",
			"leaderSpacing": "leader_spacing",
			"chiefProjectTitle": "chief_title",
			"chiefProjectName": "chief_name",
		}
	)
	var splash := str(credits.get("projectSplash", ""))
	if not splash.is_empty():
		var path: String = picture.call(splash, true)
		if not path.is_empty():
			given["splash"] = path
	var played: Dictionary = music.call(str(credits.get("bgm", "")))
	if not played.is_empty():
		given["music"] = played["name"]
	if credits.get("leaders") is Array:
		var leaders := []
		for leader: Variant in credits["leaders"]:
			if leader is Dictionary:
				var named: Dictionary = leader
				leaders.append(
					{"title": str(named.get("title", "")), "name": str(named.get("name", ""))}
				)
		given["leaders"] = leaders
	return given


## Writes the title and the credits of the Studio project whose `Data`
## folder is `data_folder` into the game: the `title` config into
## `config_folder`'s `title.json`, its other fields kept (the start the map
## importer writes), the `credits` config as `credits.json`; their images
## copied into the game's `graphics/titles/`, their musics into its music
## folder. The game's own credits (`extras`, the import's) come before
## Studio's. Returns the files written; what is missing goes to `problems`.
static func write_title(
	data_folder: String,
	config_folder: String,
	problems: Array[String],
	extras: _StudioExtras = null
) -> Array[String]:
	var written: Array[String] = []
	var read := _read_config.bind(data_folder, problems)
	var picture := _copy_picture.bind(data_folder, written, problems)
	var music := _copy_music.bind(data_folder, written, problems)
	var map := func(number: int) -> String:
		return map_symbol(data_folder.path_join("Studio/maps"), number)
	var title := title_fields(read, picture, music, map)
	var title_path := config_folder.path_join("title.json")
	var kept: Variant = (
		JSON.parse_string(FileAccess.get_file_as_string(title_path))
		if FileAccess.file_exists(title_path)
		else {}
	)
	if not kept is Dictionary:
		problems.append("%s: not a JSON object, the title not written" % title_path)
	else:
		kept = _whole_numbers(kept)
		(kept as Dictionary).merge(title, true)
		if _write_json(title_path, kept, problems):
			written.append(title_path)
	var credits_path := config_folder.path_join("credits.json")
	var credits := credits_fields(read, picture, music)
	if extras != null:
		var text := extras.credits_before(str(credits.get("text", "")))
		if not text.is_empty():
			credits["text"] = text
	if _write_json(credits_path, credits, problems):
		written.append(credits_path)
	return written


## The id (dbSymbol) of Studio's map `number` among the files of
## `maps_folder`; "" if none has it.
static func map_symbol(maps_folder: String, number: int) -> String:
	if not DirAccess.dir_exists_absolute(maps_folder):
		return ""
	for file in DirAccess.get_files_at(maps_folder):
		if file.get_extension() != "json":
			continue
		var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string(maps_folder.path_join(file))
		)
		if parsed is Dictionary and int((parsed as Dictionary).get("id", -1)) == number:
			return file.get_basename()
	return ""


## The samples a second of the music at `path`: its file's rate, else
## `DEFAULT_RATE` (Studio counts the title's music in samples).
static func rate_of(path: String) -> int:
	var stream := WgAudioService.load_stream(path)
	var rate := 0
	if stream is AudioStreamOggVorbis:
		var sequence := (stream as AudioStreamOggVorbis).packet_sequence
		rate = int(sequence.sampling_rate) if sequence != null else 0
	elif stream is AudioStreamWAV:
		rate = (stream as AudioStreamWAV).mix_rate
	return rate if rate > 0 else DEFAULT_RATE


## The fields of `data` the engine has a use for, renamed.
static func _fields(data: Dictionary, names: Dictionary) -> Dictionary:
	var given := {}
	for key: String in names:
		if data.has(key):
			given[names[key]] = data[key]
	return given


## Where Studio's music `name` is in its project: a name without its folder
## is in `audio/bgm` (the reference looks for it at the project's root, and
## plays nothing).
static func _music_path(name: String) -> String:
	return name if name.contains("/") else MUSIC_FOLDER + name


## A title image in a Studio project.
static func _picture_at(name: String, required: bool, paths: _Paths) -> String:
	var path := paths.resolve(&"graphics", TITLES + "%s.png" % name)
	return path if required or paths.exists(path) else ""


## A music in a Studio project: played from where it is.
static func _music_at(name: String, paths: _Paths) -> Dictionary:
	if name.is_empty():
		return {}
	var path := paths.resolve(&"studio", _music_path(name))
	return {"name": path, "file": path}


## A map of a Studio project, by its number.
static func _map_at(number: int, paths: _Paths) -> String:
	return map_symbol(paths.resolve(&"data", "Studio/maps"), number)


## Studio's config file `file_name` in `data_folder`; {} if missing.
static func _read_config(
	file_name: String, data_folder: String, problems: Array[String]
) -> Dictionary:
	var path := data_folder.path_join("configs/%s.json" % file_name)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		problems.append("%s: not a JSON object" % path.get_file())
		return {}
	return parsed


## Copies Studio's title image `name` into the game's; its path there, or
## "" if Studio has none.
static func _copy_picture(
	name: String,
	required: bool,
	data_folder: String,
	written: Array[String],
	problems: Array[String]
) -> String:
	var source := data_folder.path_join("../graphics").simplify_path().path_join(
		TITLES + name + ".png"
	)
	if not FileAccess.file_exists(source):
		if required:
			problems.append("the title's picture '%s' is not in graphics/titles" % name)
		return ""
	var target := _Paths.new(false).resolve(&"graphics", TITLES + name + ".png")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
	if (
		not written.has(target)
		and DirAccess.copy_absolute(source, ProjectSettings.globalize_path(target)) == OK
	):
		written.append(target)
	return target


## Copies Studio's music `name` into the game's music folder; its name there
## and Studio's file, or {} if none is played.
static func _copy_music(
	name: String, data_folder: String, written: Array[String], problems: Array[String]
) -> Dictionary:
	if name.is_empty():
		return {}
	var path := _music_path(name)
	var source := _StudioSounds.sound_file(
		data_folder, path.get_base_dir().trim_prefix("audio/"), path.get_file()
	)
	if source.is_empty() or not _StudioSounds.is_played(source):
		problems.append("the title's or credits' music '%s' is not played: silent" % name)
		return {}
	var game_name := _StudioSounds.game_file(source)
	var target := _Paths.new(false).resolve(&"audio", "music/" + game_name)
	if _StudioSounds.write(source, target) == OK:
		written.append(target)
	return {"name": game_name, "file": source}


## `value` with its whole floats as ints, in its dictionaries too: the
## fields kept from `title.json` as written there (`16`, not `16.0`).
static func _whole_numbers(value: Variant) -> Variant:
	if value is float and is_equal_approx(value, roundf(value)) and absf(value) < 1e15:
		return int(value)
	if value is Dictionary:
		var whole := {}
		for key: Variant in value:
			whole[key] = _whole_numbers((value as Dictionary)[key])
		return whole
	return value


static func _write_json(path: String, data: Dictionary, problems: Array[String]) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		problems.append("%s: cannot be written" % path)
		return false
	file.store_string(JSON.stringify(data, "\t") + "\n")
	return true
