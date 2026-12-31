## Studio's sounds: its files found as Studio finds them, and its sound
## design as the engine's named sounds. Shared by the Studio layer, which
## plays the project's files where they are, and the import, which copies
## them into the game.
extends RefCounted

const _WavDecoder := preload("res://addons/wildgrass/audio/wav_decoder.gd")

## The extensions Studio tries, in order, for a sound named without one.
const STUDIO_FORMATS: Array[String] = [
	"ogg", "mp3", "wav", "mid", "aac", "wma", "it", "xm", "mod", "s3m", "midi", "flac"
]
## The formats Godot plays.
const PLAYED_FORMATS: Array[String] = ["ogg", "mp3", "wav"]
## Studio's names of the engine's sound roles.
const ROLES: Dictionary[String, String] = {
	"decision": "confirm",
	"receiveItem": "item",
	"receiveKeyItem": "key_item",
	"receiveBerry": "berry",
	"baseWildBattle": "wild_battle",
	"baseWildDefeat": "wild_victory",
	"baseTrainerBattle": "trainer_battle",
	"baseTrainerDefeatBattle": "trainer_victory",
	"defaultEye": "trainer_eye",
	"defaultExclamation": "exclamation",
	"sendingBall": "send_out",
	"openingBall": "ball_open",
	"backBall": "recall",
	"statRiseUp": "stat_rise",
	"statFallDown": "stat_fall",
	"catchCreature": "caught",
	"machBike": "bike",
	"pcStart": "pc_on",
	"pcShutdown": "pc_off",
}
## The sound a Pokémon fainting makes: not in the sound design, the
## reference plays this one.
const FAINT_SOUND := "audio/se/Down"
## The jingle of a TM received: not in the sound design, the reference
## plays this file.
const TM_SOUND := "audio/me/rosa_tmobtained.ogg"
## Sounds not in the sound design, the reference playing these files: a
## ball thrown's (feature 33), a knocked away ball bouncing; the dowsing
## machine's, an item found (`gp.search_item`); poison hurting on the map;
## the mining game's, its music; the Hall of Fame's music and sound (feature
## 49); the picture puzzle's; Voltorb Flip's
## (`kind`: an effect unless said; `volume`: 100 unless said).
const FILE_SOUNDS: Dictionary[String, Dictionary] = {
	"ball_bounce": {"name": "audio/se/pokerebond", "pitch": 100.0},
	"ball_shake": {"name": "audio/se/pokemove", "pitch": 100.0},
	"ball_caught": {"name": "audio/se/pokeopenbreak", "pitch": 180.0},
	"ball_break": {"name": "audio/se/pokeopenbreak", "pitch": 100.0},
	"ball_deflect": {"name": "audio/se/pokerebond", "pitch": 100.0},
	"dowsing": {"name": "audio/se/nintendo", "pitch": 100.0},
	"radar_grass": {"name": "audio/se/se_step_grass", "pitch": 100.0},
	"radar_shiny": {"name": "audio/se/se_shiny", "pitch": 100.0},
	"poison": {"name": "audio/se/psn", "pitch": 100.0},
	"mining": {"name": "audio/bgm/mining_game", "pitch": 100.0, "kind": "music"},
	"hall_of_fame": {"name": "audio/bgm/Hall-of-Fame", "pitch": 100.0, "kind": "music"},
	"hall_of_fame_sound": {"name": "audio/se/hall_of_fame_sound", "pitch": 100.0},
	"mining_ping": {"name": "audio/se/mining_game/ping", "pitch": 100.0},
	"mining_pickaxe": {"name": "audio/se/mining_game/pickaxe", "pitch": 100.0},
	"mining_mace": {"name": "audio/se/mining_game/mace", "pitch": 100.0},
	"mining_dynamite": {"name": "audio/se/mining_game/dynamite", "pitch": 100.0},
	"mining_iron": {"name": "audio/se/mining_game/iron", "pitch": 100.0},
	"mining_reveal": {"name": "audio/se/mining_game/reveal", "pitch": 100.0},
	"mining_dug": {"name": "audio/se/mining_game/fully_reveal", "pitch": 100.0},
	"mining_win": {"name": "audio/se/mining_game/win", "pitch": 100.0},
	"mining_fall": {"name": "audio/se/mining_game/collapse", "pitch": 100.0},
	"mining_tool": {"name": "audio/se/choose", "pitch": 100.0},
	"puzzle_step": {"name": "audio/se/psn", "pitch": 100.0, "volume": 80.0},
	"puzzle_carry": {"name": "audio/se/hitlow", "pitch": 100.0, "volume": 80.0},
	"puzzle_lay": {"name": "audio/se/hitlow", "pitch": 100.0},
	"puzzle_won": {"name": "audio/me/rosa_yourpokemonevolved", "pitch": 100.0, "kind": "jingle"},
	"voltorb_points":
	{"name": "audio/se/voltorbflip/volt_card_play", "pitch": 100.0, "volume": 120.0},
	"voltorb_blast": {"name": "audio/se/voltorbflip/volt_boom", "pitch": 100.0, "volume": 120.0},
	"voltorb_lost": {"name": "audio/se/voltorbflip/volt_fail", "pitch": 100.0, "volume": 120.0},
	"voltorb_suspense": {"name": "audio/se/voltorbflip/volt_suspense", "pitch": 100.0},
	"voltorb_won": {"name": "audio/se/voltorbflip/volt_extra_pay", "pitch": 100.0},
}
## The parts of Studio's sound design, as the engine's kinds of sound.
const KINDS: Dictionary[String, String] = {
	"soundEffects": "effect",
	"musicEffects": "jingle",
	"backgroundMusic": "music",
	"backgroundSound": "ambience",
}


## The file of Studio's sound `name` in its `audio/<folder>`, found as Studio
## finds it: the name as given or in lower case, then with each extension it
## knows. "" if none.
static func sound_file(data: String, folder: String, name: String) -> String:
	var path := data.path_join("../audio").simplify_path().path_join(folder)
	var files: Dictionary[String, String] = {}
	for file in (
		DirAccess.get_files_at(path) if DirAccess.dir_exists_absolute(path) else PackedStringArray()
	):
		files[file.to_lower()] = file
	for candidate: String in (
		[name] + STUDIO_FORMATS.map(func(format: String) -> String: return name + "." + format)
	):
		if files.has(candidate.to_lower()):
			return path.path_join(files[candidate.to_lower()])
	return ""


## The file of a sound the design names by its path in the project
## (`audio/se/Choose.wav`, `audio/se/moves/stat_rise_up.mp3`), found as
## Studio finds it; "" if none.
static func design_file(data: String, design_name: String) -> String:
	return sound_file(
		data, design_name.get_base_dir().trim_prefix("audio/"), design_name.get_file()
	)


## The name of Studio's sound `source` in the game: its file's, its
## extension its bytes' format (`WgAudioService.format_of`) where they say
## another (the reference plays a file by what it holds: an MP3 named
## `.ogg`).
static func game_file(source: String) -> String:
	var format := WgAudioService.format_of(source)
	if format == source.get_extension().to_lower():
		return source.get_file()
	return source.get_file().get_basename() + "." + format


## Removes from beside `target` the copy of `source` an earlier import left
## under the source's own name, when `target` is named otherwise
## (`game_file`): only a file of the same bytes, never one of the game's.
static func drop_stale_copy(source: String, target: String) -> void:
	if (
		target.get_file() == source.get_file()
		or target.get_file().get_basename() != source.get_file().get_basename()
	):
		return
	var stale := ProjectSettings.globalize_path(target.get_base_dir().path_join(source.get_file()))
	if not FileAccess.file_exists(stale) or FileAccess.get_md5(stale) != FileAccess.get_md5(source):
		return
	DirAccess.remove_absolute(stale)
	if FileAccess.file_exists(stale + ".import"):
		DirAccess.remove_absolute(stale + ".import")


## Whether the game plays Studio's sound `source` once written into it: an
## Ogg, an MP3 or a WAV by its bytes, unless that WAV's codec is one Godot
## does not read and the import does not decode. An extensible header is
## played when it holds PCM or float.
static func is_played(source: String) -> bool:
	var format := WgAudioService.format_of(source)
	if format != "wav":
		return format in PLAYED_FORMATS
	var codec := _WavDecoder.codec_of(source)
	if codec == _WavDecoder.EXTENSIBLE:
		return _WavDecoder.codec_of(source, true) in [_WavDecoder.PCM, _WavDecoder.FLOAT]
	return codec == -1 or codec in _WavDecoder.PLAYED


## Whether Studio's sound `source` is a WAV Godot cannot read, which the
## import writes again: decoded (Microsoft ADPCM), or its header written
## plain (an extensible one holding PCM or float).
static func is_decoded(source: String) -> bool:
	if WgAudioService.format_of(source) != "wav":
		return false
	var codec := _WavDecoder.codec_of(source)
	return codec == _WavDecoder.MS_ADPCM or (codec == _WavDecoder.EXTENSIBLE and is_played(source))


## Writes Studio's sound `source` into the game at `target` as Godot plays
## it: copied, decoded to 16-bit PCM or its header written plain
## (`is_decoded`). Unless it is there already: newer than `source`, and not
## a copy an older import left as it was. An earlier copy under the source's
## own name, `target` named by its bytes, removed (`drop_stale_copy`). OK if
## written, ERR_ALREADY_EXISTS if there already.
static func write(source: String, target: String) -> Error:
	drop_stale_copy(source, target)
	var path := ProjectSettings.globalize_path(target)
	var decoded := is_decoded(source)
	if (
		FileAccess.file_exists(path)
		and FileAccess.get_modified_time(path) >= FileAccess.get_modified_time(source)
		and not (decoded and _WavDecoder.codec_of(path) == _WavDecoder.codec_of(source))
	):
		return ERR_ALREADY_EXISTS
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if not decoded:
		return DirAccess.copy_absolute(source, path)
	var bytes := FileAccess.get_file_as_bytes(source)
	var pcm := _WavDecoder.to_pcm(bytes)
	if pcm.is_empty():
		pcm = _WavDecoder.to_plain(bytes)
	if pcm.is_empty():
		return ERR_FILE_CORRUPT
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	return OK if file.store_buffer(pcm) else ERR_FILE_CANT_WRITE


## Studio's sound design (`sound_design_config`) as the `audio` config's
## `sounds`: its names of the engine's roles mapped, the others kept in snake
## case. `played.call(kind, design_name)` gives what the engine plays for
## it, "" to leave it out; one without a file name is left out. The menu
## opens with the decision sound, unless the project names a `menu` sound.
static func named_sounds(design: Dictionary, played: Callable) -> Dictionary:
	var sounds := {}
	for part: String in KINDS:
		var entries: Variant = design.get(part, {})
		for key: Variant in entries if entries is Dictionary else {}:
			var sound: Dictionary = entries[key] if entries[key] is Dictionary else {}
			if str(sound.get("name", "")).is_empty():
				continue
			var name: String = played.call(KINDS[part], str(sound["name"]))
			if name.is_empty():
				continue
			var role: String = ROLES.get(str(key), str(key).to_snake_case())
			sounds[role] = {
				"kind": KINDS[part],
				"name": name,
				"volume": float(sound.get("volume", 100)),
				"pitch": float(sound.get("pitch", 100))
			}
	if sounds.has("confirm") and not sounds.has("menu"):
		sounds["menu"] = (sounds["confirm"] as Dictionary).duplicate()
	if sounds.has("confirm") and not sounds.has("talk"):
		sounds["talk"] = (sounds["confirm"] as Dictionary).duplicate()
	if not sounds.has("faint"):
		var faint: String = played.call("effect", FAINT_SOUND)
		if not faint.is_empty():
			sounds["faint"] = {"kind": "effect", "name": faint, "volume": 100.0, "pitch": 100.0}
	if not sounds.has("tm"):
		var tm: String = played.call("jingle", TM_SOUND)
		if not tm.is_empty():
			sounds["tm"] = {"kind": "jingle", "name": tm, "volume": 100.0, "pitch": 100.0}
	for role: String in FILE_SOUNDS:
		if sounds.has(role):
			continue
		var kind := str(FILE_SOUNDS[role].get("kind", "effect"))
		var found: String = played.call(kind, str(FILE_SOUNDS[role]["name"]))
		if not found.is_empty():
			sounds[role] = {
				"kind": kind,
				"name": found,
				"volume": float(FILE_SOUNDS[role].get("volume", 100.0)),
				"pitch": float(FILE_SOUNDS[role]["pitch"])
			}
	return sounds
