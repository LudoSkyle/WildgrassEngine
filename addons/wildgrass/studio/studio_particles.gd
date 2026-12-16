## Studio's particles (`Data/Animations/Particles.dat`) as the engine's
## (feature 22, step 6): each particle of terrain 0 named by a symbol (the
## emotions, the dust, the sand…) written as `res://particles/<name>.tres`,
## one of terrain N as `res://particles/terrain_N/<name>.tres` (the set the
## ground of that terrain tag names, `studio_tile_data.gd`), its pictures
## copied to `res://graphics/particles/`, its sounds to the effects
## (`audio/effects/particles/`). The grass's numbered ones take the names
## its tags show them by (1 `grass`, 2 `tall_grass`); another numbered one,
## an action the engine has not: reported and left.
extends RefCounted

const _Reader := preload("res://addons/wildgrass/studio/marshal_reader.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _StudioSave := preload("res://addons/wildgrass/studio/studio_save.gd")
const _StudioTileData := preload("res://addons/wildgrass/studio/studio_tile_data.gd")

## Studio's places, as the engine names them.
const PLACES: Dictionary[StringName, StringName] = {
	&"center_pos": &"center", &"grass_pos": &"grass", &"character_pos": &"character"
}
## Studio's action keys the engine reads as they are, by its names.
const KEYS: Dictionary[StringName, String] = {
	&"state": "state",
	&"zoom": "zoom",
	&"angle": "angle",
	&"oy_offset": "offset_y",
	&"ox_offset": "offset_x",
	&"opacity": "opacity",
	&"wait": "wait",
	&"chara": "chara",
}
## The formats of the sounds the engine takes.
const SOUND_FORMATS: Array[String] = ["ogg", "wav", "mp3"]

## What was met and left, for the report.
var problems: Array[String] = []
var particles_folder := "res://particles"
var pictures_folder := "res://graphics/particles"
var sounds_folder := "res://audio/effects/particles"

## Studio's project root (the folder holding `Data`).
var _root := ""
var _data_folder := ""
var _data: Array = []
## Studio's screen units a game pixel is: its characters' tile zoom.
var _zoom := 0.5


## `data_folder`: Studio's `Data` folder.
func _init(data_folder: String) -> void:
	_root = data_folder.get_base_dir()
	_data_folder = data_folder
	var read: Variant = _Reader.new().read_file(data_folder.path_join("Animations/Particles.dat"))
	if read is Array:
		_data = read
	elif FileAccess.file_exists(data_folder.path_join("Animations/Particles.dat")):
		problems.append("Animations/Particles.dat could not be read")
	var display := data_folder.path_join("configs/display_config.json")
	if FileAccess.file_exists(display):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(display))
		var settings: Variant = (
			(parsed as Dictionary).get("tilemapSettings") if parsed is Dictionary else null
		)
		if settings is Dictionary:
			_zoom = float((settings as Dictionary).get("characterTileZoom", _zoom))


## The particles the engine takes: their path from the particles' folder
## (`<name>`, or `terrain_N/<name>`) -> Studio's Hash of states.
func named() -> Dictionary:
	var found := {}
	for terrain in _data.size():
		if not _data[terrain] is Dictionary:
			continue
		var table: Dictionary = _data[terrain]
		for key: Variant in table:
			var name := _name_of(key)
			if not name.is_empty():
				var folder := "" if terrain == 0 else (_StudioTileData.TERRAIN_SET % terrain) + "/"
				found[folder + name] = table[key]
	return found


## Copies the pictures and sounds the particles taken use; the paths written.
func write_media() -> Array[String]:
	var written: Array[String] = []
	var copies := {}
	var sounds := {}
	var taken := named()
	for name: String in taken:
		for action in _actions(taken[name]):
			if action.get(&"file") != null:
				var source := _root.path_join("graphics/particles/%s.png" % action[&"file"])
				if FileAccess.file_exists(source):
					copies[source] = pictures_folder.path_join("%s.png" % action[&"file"])
			for key: StringName in [&"se_play", &"se_player_play"]:
				if action.get(key) != null:
					var source := _sound_file(action[key])
					if not source.is_empty() and _StudioSounds.is_played(source):
						sounds[source] = sounds_folder.path_join(_StudioSounds.game_file(source))
	for source: String in sounds:
		if _StudioSounds.write(source, sounds[source]) == OK:
			written.append(sounds[source])
	for source: String in copies:
		var target: String = copies[source]
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
		if (
			FileAccess.file_exists(target)
			and (
				FileAccess.get_modified_time(ProjectSettings.globalize_path(target))
				>= FileAccess.get_modified_time(source)
			)
		):
			continue
		if DirAccess.copy_absolute(source, ProjectSettings.globalize_path(target)) == OK:
			written.append(target)
	return written


## Writes each particle taken; how many. The pictures must be imported.
func write_particles() -> int:
	for terrain in _data.size():
		for key: Variant in _data[terrain] if _data[terrain] is Dictionary else {}:
			if _name_of(key).is_empty():
				problems.append("particle %s of terrain %d left: numbered" % [key, terrain])
	var count := 0
	var taken := named()
	for name: String in taken:
		var made := particle(StringName(name), taken[name])
		var path := particles_folder.path_join("%s.tres" % name)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		if _StudioSave.save(made, path) == OK:
			count += 1
	return count


## Studio's particle `name` (its Hash of states) as the engine's.
func particle(name: StringName, states: Dictionary) -> WgParticle:
	var made := WgParticle.new()
	for state_name: StringName in [&"enter", &"stay", &"leave"]:
		var found: Variant = states.get(state_name)
		if not found is Dictionary:
			continue
		var state: Dictionary = found
		var built := WgParticleState.new()
		built.ticks = int(state.get(&"max_counter", 1))
		built.loop = bool(state.get(&"loop", false))
		var actions: Array = []
		for action: Variant in state.get(&"data", []):
			actions.append(_action(name, action) if action is Dictionary else null)
		built.actions = actions
		made.set(state_name, built)
	return made


## Studio's action as the engine's.
func _action(name: StringName, action: Dictionary) -> Dictionary:
	var made := {}
	for key: Variant in action:
		var value: Variant = action[key]
		if KEYS.has(key):
			made[KEYS[key]] = value
		elif key == &"file":
			var texture := _texture(pictures_folder.path_join("%s.png" % value))
			if texture != null:
				made["texture"] = texture
			else:
				problems.append("particle %s: no picture graphics/particles/%s.png" % [name, value])
		elif key == &"position":
			made["place"] = PLACES.get(value, &"center")
		elif key == &"add_z":
			made["z"] = float(value) * _zoom
		elif key == &"set_z":
			# The reference's ground tiles are at 0, Studio's imported at -1.
			made["z_index"] = int(value) - 1
		elif key == &"rect" and value is Array and (value as Array).size() == 4:
			made["rect"] = Rect2i(int(value[0]), int(value[1]), int(value[2]), int(value[3]))
		elif key in [&"se_play", &"se_player_play"]:
			var sound: Variant = _sound(value)
			# A name, or [name, volume, pitch]; [] when its file is missing.
			if sound is Array and (sound as Array).is_empty():
				problems.append(
					"particle %s: no sound %s" % [name, value[0] if value is Array else value]
				)
			else:
				made["sound" if key == &"se_play" else "player_sound"] = sound
		else:
			problems.append("particle %s: its %s left" % [name, key])
	return made


## Studio's sound (a path, or [path, volume, pitch]) as an effect's name,
## or [name, volume, pitch]; empty if its file is missing.
func _sound(value: Variant) -> Variant:
	var file := _sound_file(value)
	if file.is_empty():
		return []
	var sound_name := "particles/" + file.get_file().get_basename()
	if value is Array and (value as Array).size() > 1:
		var listed: Array = [sound_name]
		listed.append_array((value as Array).slice(1))
		return listed
	return sound_name


## The file of Studio's sound `value` (`audio/particles/step_Puddle`), found
## as Studio finds it, its name in any case; "" if none or in a format the
## engine does not take.
func _sound_file(value: Variant) -> String:
	var file := _StudioSounds.design_file(_data_folder, str(value[0] if value is Array else value))
	return file if WgAudioService.format_of(file) in SOUND_FORMATS else ""


## The picture at `path`: imported, else read from its file; null if none.
static func _texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	return ImageTexture.create_from_image(image) if image != null else null


## Every action of a particle's states.
static func _actions(states: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for state: Variant in states.values():
		var actions: Variant = (state as Dictionary).get(&"data", []) if state is Dictionary else []
		for action: Variant in actions:
			if action is Dictionary:
				found.append(action)
	return found


## The name a particle of Studio's is taken by: its symbol, or its number's
## name; empty if none.
static func _name_of(key: Variant) -> String:
	if key is StringName:
		return String(key)
	return _StudioTileData.NUMBERED.get(key, "") if key is int else ""
