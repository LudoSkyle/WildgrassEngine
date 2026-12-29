# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## What the game sounds like: music and ambience crossfaded, jingles that
## pause the music, effects over everything, cries, and the named sounds of
## the `audio` config. The engine ships no sound.
class_name WgAudioService
extends RefCounted

## A jingle ended, or was cut by another.
signal jingle_finished(sound_name: StringName)

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const _Channel := preload("res://addons/wildgrass/audio/channel.gd")
const _WavDecoder := preload("res://addons/wildgrass/audio/wav_decoder.gd")
const _LoopPoints := preload("res://addons/wildgrass/audio/loop_points.gd")

## The formats looked for, in order.
const FORMATS: Array[String] = ["ogg", "mp3", "wav"]
## Effects playing at once.
const VOICES := 4

@warning_ignore("shadowed_global_identifier") var log: _Log
## The music and the ambience: the music on the music's bus, the ambience on
## the effects'.
var music: _Channel
var ambience: _Channel
var jingle_player: AudioStreamPlayer
var cry_player: AudioStreamPlayer
var voices: Array[AudioStreamPlayer] = []

## The music battles play, as a list set it: `name`, `volume`, `pitch`;
## empty: the config's. Kept by the save.
var battle_music: Dictionary = {}
## The same for the music once a battle is won, over the `wild_victory` and
## `trainer_victory` roles; a trainer's own `won_music` comes first.
var battle_won_music: Dictionary = {}
## A role of the config's `sounds` whose music plays instead of each map's
## while it is set: the player's ride (`surf`, `bike`, `acro_bike`; feature
## 36), as it changes and on each arrival. A role with no sound the engine
## can play changes nothing. Empty: the map's again, or the music under the
## role on a map that keeps the music playing.
var map_role: StringName = &"":
	set(value):
		if value == map_role:
			return
		var was_playing := not _role_sound().is_empty()
		if not was_playing and _maps != null and _has_players():
			var now: Dictionary = (
				_pending_music
				if not _jingle.is_empty() and not _pending_music.is_empty()
				else music.playing()
			)
			_role_under = _sound_of(now)
		map_role = value
		if was_playing or not _role_sound().is_empty():
			_play_map_music(true)

var _paths: _Paths
var _config: _ConfigRegistry
var _species: _SpeciesData
var _host: Node
var _streams: Dictionary[String, AudioStream] = {}
var _warned: Dictionary[String, bool] = {}
## What `memorize()` kept: the music and the ambience, `{name, volume, pitch}`.
var _memorized := {}
## The music asked for during a jingle, and the jingle playing.
var _pending_music := {}
## The music `play_over()` played over, which `memorize()` keeps.
var _under := {}
var _jingle: StringName = &""
var _jingles := 0
var _maps: WgMapsService
var _dialogue: WgDialogueService
var _items: WgItemsService
var _traveller: WgWalker
var _bump_left := 0.0
## The action key just started something: its first message sounds `talk`.
var _talking := false
## The music playing when `map_role` was set, `{name, volume, pitch}`: back
## once it is cleared on a map that keeps the music playing.
var _role_under := {}


func _init(
	paths: _Paths, logger: _Log, config_registry: _ConfigRegistry, species: _SpeciesData, host: Node
) -> void:
	_paths = paths
	log = logger
	_config = config_registry
	_species = species
	_host = host


func config() -> WgAudioConfig:
	return _config.get_config(&"audio") as WgAudioConfig


## Adds the buses the game's layout lacks, then the players. Done once.
func setup() -> void:
	if music != null:
		return
	var buses := config().buses
	for kind: String in buses:
		var bus_name := buses[kind]
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	music = _Channel.new(_host, StringName(buses.get("music", "Master")))
	ambience = _Channel.new(_host, StringName(buses.get("effects", "Master")))
	jingle_player = _Channel.player_on(_host, StringName(buses.get("music", "Master")))
	cry_player = _Channel.player_on(_host, StringName(buses.get("cries", "Master")))
	for voice in VOICES:
		voices.append(_Channel.player_on(_host, StringName(buses.get("effects", "Master"))))


## False before `setup()`, and once the players are freed with the game's
## tree, the game quitting: what still asks for a sound then gets silence.
## The last player made is freed first (Godot frees the last child first).
func _has_players() -> bool:
	return not voices.is_empty() and is_instance_valid(voices.back())


## Plays each map's music and ambience once it shows: a warp, a reload,
## crossing into a linked map.
func follow(maps: WgMapsService) -> void:
	_maps = maps
	maps.map_changed.connect(_on_map_changed)


## Plays the engine's named sounds as the game goes: the screens' keys, the
## menu, the player bumping and jumping, doors, saving, items given; and the
## `[jingle=…]` and `[sound=…]` tags of messages.
func follow_game(
	screens: WgScreensService,
	dialogue: WgDialogueService,
	save: WgSaveService,
	bag: WgBagService,
	items: WgItemsService
) -> void:
	_dialogue = dialogue
	_items = items
	screens.input_taken.connect(_on_input_taken)
	screens.screen_opened.connect(_on_screen_opened)
	_dialogue.opened.connect(_on_message_opened)
	_maps.door_used.connect(_on_door_used)
	_maps.door_moved.connect(_on_door_moved)
	_maps.traveller_arrived.connect(_on_traveller_arrived)
	save.written.connect(_on_written)
	bag.given.connect(_on_given)
	dialogue.add_tag(&"jingle", _jingle_tag)
	dialogue.add_tag(&"sound", _sound_tag)
	dialogue.add_tag(&"cry", _cry_tag)


func _on_map_changed(map: WgMap) -> void:
	_watch_traveller()
	if map == null:
		return
	if not map.music.is_empty():
		_role_under = {"name": map.music, "volume": map.music_volume, "pitch": map.music_pitch}
	_play_map_music()
	if not (map.ambience.is_empty() and map.keep_ambience):
		play_ambience(map.ambience, map.ambience_volume, map.ambience_pitch)


## The map's sounds again, as on arrival: the music of `map_role` if the
## engine plays it, else the map's own, and its ambience; a map naming none
## leaves the one playing (the reference's `autoplay`, feature 36).
func play_map_sounds() -> void:
	var map := _maps.current if _maps != null else null
	if map == null:
		return
	if not _role_sound().is_empty() or not map.music.is_empty():
		_play_map_music()
	if not map.ambience.is_empty():
		play_ambience(map.ambience, map.ambience_volume, map.ambience_pitch)


## The music of `map_role` if it has one the engine plays, else the current
## map's; a map keeping the music playing keeps it, but the role just
## `cleared` gives back the one under it.
func _play_map_music(cleared := false) -> void:
	var map := _maps.current if _maps != null else null
	var sound := _role_sound()
	if not sound.is_empty():
		play_music(
			StringName(str(sound["name"])),
			float(sound.get("volume", 100)) / 100.0,
			float(sound.get("pitch", 100)) / 100.0
		)
		return
	if map == null:
		return
	if not map.music.is_empty() or not map.keep_music:
		play_music(map.music, map.music_volume, map.music_pitch)
	elif cleared:
		play_music(
			_role_under.get("name", &""),
			_role_under.get("volume", 1.0),
			_role_under.get("pitch", 1.0)
		)


## The sound of `map_role` the engine can play; {} none.
func _role_sound() -> Dictionary:
	if map_role.is_empty():
		return {}
	var sound: Dictionary = config().sounds.get(str(map_role), {})
	var sound_name := StringName(str(sound.get("name", "")))
	if sound_name.is_empty() or _stream(&"music", sound_name, true) == null:
		return {}
	return sound


func _on_traveller_arrived(_direction: Vector2i, _point: Node2D) -> void:
	_watch_traveller()


## Listens to the traveller's bumps and jumps.
func _watch_traveller() -> void:
	var walker := _maps.traveller as WgWalker if _maps != null else null
	if walker == _traveller or walker == null:
		return
	_traveller = walker
	walker.bumped.connect(_on_bumped)
	walker.step_started.connect(_on_step_started)
	walker.interacted.connect(_on_interacted)


func _on_interacted() -> void:
	_talking = true


## The first message the action key started opens: the `talk` sound.
func _on_message_opened() -> void:
	if _talking:
		_talking = false
		play(&"talk")


func _on_bumped(_direction: Vector2i) -> void:
	_talking = false
	play(&"bump")
	_bump_left = config().bump_seconds


func _on_step_started(_from: Vector2i, _to: Vector2i) -> void:
	_talking = false
	if _traveller.is_jumping:
		play(&"jump")


func _on_input_taken(event: InputEvent) -> void:
	if event.has_meta(&"quiet"):
		return
	if _dialogue.is_action(event, "confirm"):
		play(&"confirm")
	elif _dialogue.is_action(event, "cancel"):
		play(&"cancel")
	elif (
		_dialogue.is_action(event, "up")
		or _dialogue.is_action(event, "down")
		or _dialogue.is_action(event, "left")
		or _dialogue.is_action(event, "right")
	):
		play(&"cursor")


func _on_screen_opened(screen_name: StringName, _screen: WgScreen) -> void:
	if screen_name == &"menu":
		play(&"menu")


## A door drawn opening sounded as it opened.
func _on_door_used(door: WgDoor) -> void:
	if not door.opens():
		play(&"door")


func _on_door_moved(door: WgDoor, opening: bool) -> void:
	var sound := door.open_sound if opening else door.close_sound
	if not sound.is_empty():
		effect(sound)
	elif opening:
		play(&"door")


func _on_written(_slot: int) -> void:
	play(&"save")


## An item given plays its jingle (`_item_jingle()`); the message waits for it.
func _on_given(id: StringName, _count: int) -> void:
	_hold_for(_item_jingle(id))


## The role an item given plays, as the reference picks it: `key_item` for a
## pocket that reveals, `tm` for a TM, `berry` for a berry, else `item`;
## `item` too for a role the game names no sound for.
func _item_jingle(id: StringName) -> StringName:
	var item: WgItem = _items.item(id)
	var role := &"item"
	if _items.bag_config().pocket(item.pocket).get("reveal", false):
		role = &"key_item"
	elif item.kind == &"tech":
		role = &"tm"
	elif item.data.get("berry") is Dictionary:
		role = &"berry"
	var sound: Dictionary = config().sounds.get(str(role), {})
	return role if not str(sound.get("name", "")).is_empty() else &"item"


func _jingle_tag(value: String) -> void:
	jingle(StringName(value))
	if is_jingle_playing():
		_dialogue.hold_until(jingle_finished)


func _sound_tag(value: String) -> void:
	effect(StringName(value))


## `[cry=species]`, or `[cry=species:form]`: the cry, over any one playing.
func _cry_tag(value: String) -> void:
	var parts := value.split(":")
	cry(StringName(parts[0]), int(parts[1]) if parts.size() > 1 else 0, 1.0, true)


## Plays the named jingle `role`; a message shown waits for it.
func _hold_for(role: StringName) -> void:
	play(role)
	if is_jingle_playing():
		_dialogue.hold_until(jingle_finished)


## Moves the crossfades on: the engine calls it each frame.
func advance(delta: float) -> void:
	if not _has_players():
		return
	var seconds := config().fade_seconds
	music.advance(delta, seconds)
	ambience.advance(delta, seconds)
	if is_instance_valid(_traveller) and _traveller.is_pushing() and _bump_left > 0.0:
		_bump_left -= delta
		if _bump_left <= 0.0:
			_on_bumped(Vector2i.ZERO)


## Plays music `sound_name`, crossfaded; asked during a jingle, once it ends.
## Empty: the music fades out.
func play_music(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
	setup()
	if not _has_players():
		return
	_under = {}
	if not _jingle.is_empty():
		_pending_music = {"name": sound_name, "volume": volume, "pitch": pitch}
		return
	music.change(sound_name, _stream(&"music", sound_name, true), volume, pitch)


func stop_music() -> void:
	play_music(&"")


## Plays music `sound_name` at `volume` and `pitch`, else the sound of
## `role`, over the music playing (a trainer's eye music over the map's):
## `memorize()` keeps the one under, until another music is asked.
## Neither: nothing changes.
func play_over(role: StringName, sound_name := &"", volume := 1.0, pitch := 1.0) -> void:
	if sound_name.is_empty():
		var sound: Dictionary = config().sounds.get(str(role), {})
		sound_name = StringName(str(sound.get("name", "")))
		volume = float(sound.get("volume", 100)) / 100.0
		pitch = float(sound.get("pitch", 100)) / 100.0
	if sound_name.is_empty():
		return
	setup()
	if not _has_players():
		return
	var kept := _under if not _under.is_empty() else music.playing()
	play_music(sound_name, volume, pitch)
	_under = kept


## The music asked for.
func music_name() -> StringName:
	setup()
	return (
		_pending_music.get("name", music.name)
		if not _jingle.is_empty() and not _pending_music.is_empty()
		else music.name
	)


## Fades the music out over `seconds` (0: at once); nothing plays after.
func fade_music(seconds: float) -> void:
	setup()
	if not _has_players():
		return
	_pending_music = {}
	_under = {}
	music.fade_out(seconds)


func fade_ambience(seconds: float) -> void:
	setup()
	if not _has_players():
		return
	ambience.fade_out(seconds)


## Stops every effect playing.
func stop_effects() -> void:
	setup()
	if not _has_players():
		return
	for voice in voices:
		voice.stop()


## Keeps the music and ambience playing, for `restore()`.
func memorize() -> void:
	_memorized = _playing_now()


## The music and the ambience playing, `{name, volume, pitch}` each: the
## music asked during a jingle, else the one under a music played over,
## else the one playing.
func _playing_now() -> Dictionary:
	setup()
	if not _has_players():
		return {}
	var now := {"music": music.playing(), "ambience": ambience.playing()}
	if not _jingle.is_empty() and not _pending_music.is_empty():
		now["music"] = _pending_music.duplicate()
	if not _under.is_empty():
		now["music"] = _under.duplicate()
	return now


## Plays again the music and ambience `memorize()` kept; nothing kept:
## silence.
func restore() -> void:
	setup()
	var kept_music: Dictionary = _memorized.get("music", {"name": &""})
	var kept_ambience: Dictionary = _memorized.get("ambience", {"name": &""})
	play_music(
		StringName(kept_music["name"]), kept_music.get("volume", 1.0), kept_music.get("pitch", 1.0)
	)
	play_ambience(
		StringName(kept_ambience["name"]),
		kept_ambience.get("volume", 1.0),
		kept_ambience.get("pitch", 1.0)
	)


func play_ambience(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
	setup()
	if not _has_players():
		return
	ambience.change(sound_name, _stream(&"ambience", sound_name, true), volume, pitch)


func stop_ambience() -> void:
	play_ambience(&"")


## Plays jingle `sound_name`, the music paused (the one fading out stops),
## and returns once it ends; the music goes on where it was.
func jingle(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
	setup()
	if not _has_players():
		return
	var stream := _stream(&"jingles", sound_name, false)
	if stream == null:
		return
	if not _jingle.is_empty():
		jingle_finished.emit(_jingle)
	_jingles += 1
	var number := _jingles
	_jingle = sound_name
	music.cut_leaving()
	music.set_paused(true)
	jingle_player.stop()
	jingle_player.stream = stream
	jingle_player.volume_db = linear_to_db(maxf(volume, 0.0001))
	jingle_player.pitch_scale = pitch
	jingle_player.play()
	await jingle_player.finished
	if number != _jingles:
		return
	_jingle = &""
	music.set_paused(false)
	if not _pending_music.is_empty():
		var wanted := _pending_music
		_pending_music = {}
		play_music(wanted["name"], wanted["volume"], wanted["pitch"])
	jingle_finished.emit(sound_name)


## True while a jingle plays.
func is_jingle_playing() -> bool:
	return not _jingle.is_empty()


## The `audio` part of a saved game: the music and the ambience playing,
## as `memorize()` keeps them, what `memorize()` kept, the music under the
## ride's (`map_role`), and the battles' music.
func state() -> Dictionary:
	var saved := _saved_sounds(_playing_now())
	if not _memorized.is_empty():
		saved["memorized"] = _saved_sounds(_memorized)
	if not map_role.is_empty():
		saved["role_under"] = {
			"name": str(_role_under.get("name", "")),
			"volume": _role_under.get("volume", 1.0),
			"pitch": _role_under.get("pitch", 1.0)
		}
	var chosen := {"battle_music": battle_music, "battle_won_music": battle_won_music}
	for kind: String in chosen:
		var sound: Dictionary = chosen[kind]
		if not sound.is_empty():
			saved[kind] = {
				"name": str(sound.get("name", "")),
				"volume": sound.get("volume", 1.0),
				"pitch": sound.get("pitch", 1.0)
			}
	return saved


## `sounds`' music and ambience as a save writes them.
static func _saved_sounds(sounds: Dictionary) -> Dictionary:
	var saved := {}
	for kind: String in ["music", "ambience"]:
		var sound: Dictionary = sounds.get(kind, {"name": &""})
		saved[kind] = {
			"name": str(sound["name"]),
			"volume": sound.get("volume", 1.0),
			"pitch": sound.get("pitch", 1.0)
		}
	return saved


## Plays the music and the ambience a saved game kept, over its map's: the
## map part comes first. A save that kept none leaves the map's. What
## `memorize()` kept is the save's: none if it kept none.
func restore_state(saved: Dictionary) -> void:
	battle_music = _sound_of(saved.get("battle_music"))
	battle_won_music = _sound_of(saved.get("battle_won_music"))
	_memorized = {}
	var memorized: Variant = saved.get("memorized")
	if memorized is Dictionary:
		for kind: String in ["music", "ambience"]:
			var kept := _sound_of((memorized as Dictionary).get(kind))
			_memorized[kind] = kept if not kept.is_empty() else {"name": &""}
	if saved.has("music"):
		var kept := _sound_of(saved["music"])
		play_music(kept.get("name", &""), kept.get("volume", 1.0), kept.get("pitch", 1.0))
	if saved.has("ambience"):
		var kept := _sound_of(saved["ambience"])
		play_ambience(kept.get("name", &""), kept.get("volume", 1.0), kept.get("pitch", 1.0))
	if saved.has("role_under"):
		# A name alone: a save written before the volume and pitch were kept.
		var under: Variant = saved["role_under"]
		_role_under = _sound_of(under if under is Dictionary else {"name": str(under)})


## A sound a save kept, as `{name, volume, pitch}`; {} none.
static func _sound_of(found: Variant) -> Dictionary:
	if not found is Dictionary or (found as Dictionary).is_empty():
		return {}
	var sound: Dictionary = found
	return {
		"name": StringName(str(sound.get("name", ""))),
		"volume": float(sound.get("volume", 1.0)),
		"pitch": float(sound.get("pitch", 1.0))
	}


func reset_state() -> void:
	battle_music = {}
	battle_won_music = {}
	_memorized = {}


## Plays effect `sound_name` over everything, on a free voice, else the first.
func effect(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
	setup()
	if not _has_players():
		return
	var stream := _stream(&"effects", sound_name, false)
	if stream == null:
		return
	var voice: AudioStreamPlayer = voices[0]
	for candidate in voices:
		if not candidate.playing:
			voice = candidate
			break
	voice.stream = stream
	voice.volume_db = linear_to_db(maxf(volume, 0.0001))
	voice.pitch_scale = pitch
	voice.play()


## Plays the cry of form `form` of `species`, one at a time: false if one
## plays and `force` is false, or it has none.
func cry(species: StringName, form := 0, volume := 1.0, force := false) -> bool:
	setup()
	if not _has_players() or cry_player.playing and not force:
		return false
	var found := _species.form(species, form)
	var stream := found.cry() if found != null else null
	if stream == null:
		return false
	cry_player.stream = stream
	cry_player.volume_db = linear_to_db(maxf(volume, 0.0001))
	cry_player.play()
	return true


## Plays the named sound `role` of the config, as its kind does; awaited for a
## jingle. Silent if it has no name.
func play(role: StringName) -> void:
	var sound: Dictionary = config().sounds.get(str(role), {})
	var sound_name := StringName(str(sound.get("name", "")))
	if sound_name.is_empty():
		return
	var volume := float(sound.get("volume", 100)) / 100.0
	var pitch := float(sound.get("pitch", 100)) / 100.0
	match str(sound.get("kind", "effect")):
		"music":
			play_music(sound_name, volume, pitch)
		"ambience":
			play_ambience(sound_name, volume, pitch)
		"jingle":
			await jingle(sound_name, volume, pitch)
		_:
			effect(sound_name, volume, pitch)


## Reads the sound of `role` now (a screen's, as the game starts): playing
## it later reads nothing. Silent if it has no name; missing, reported.
func prepare(role: StringName) -> void:
	var sound: Dictionary = config().sounds.get(str(role), {})
	var sound_name := StringName(str(sound.get("name", "")))
	match str(sound.get("kind", "effect")):
		"music":
			_stream(&"music", sound_name, true)
		"ambience":
			_stream(&"ambience", sound_name, true)
		"jingle":
			_stream(&"jingles", sound_name, false)
		_:
			_stream(&"effects", sound_name, false)


## The file of `sound_name` in the folder of `kind`: its name without the
## extension, a path inside it, or a full path; "" if none.
func path_of(kind: StringName, sound_name: StringName) -> String:
	var text := str(sound_name)
	if text.begins_with("res://") or text.begins_with("user://") or text.is_absolute_path():
		return text
	var base := _paths.resolve(&"audio", config().folders.get(str(kind), str(kind)) + "/" + text)
	var given := text.get_extension()
	if not given.is_empty():
		if ResourceLoader.exists(base) or FileAccess.file_exists(base):
			return base
		# Named as another format than its file's (an import that named it by
		# its bytes): the file of the name in a format played.
		base = base.get_basename()
	for format in FORMATS:
		var path := base + "." + format
		if ResourceLoader.exists(path) or FileAccess.file_exists(path):
			return path
	return base + "." + (given if not given.is_empty() else FORMATS[0])


## The stream of a sound, loaded once; null, reported once, if missing.
func _stream(kind: StringName, sound_name: StringName, looping: bool) -> AudioStream:
	if sound_name.is_empty():
		return null
	var path := path_of(kind, sound_name)
	if not _streams.has(path):
		var loaded := load_stream(path)
		if loaded == null:
			if path.get_extension().to_lower() in ["mid", "midi"]:
				_warn_once("%s: Godot does not play MIDI" % path.get_file())
			else:
				_paths.report_missing(path, "audio")
		elif looping:
			# Its own loop points, else the whole file looped.
			var looped := _LoopPoints.looped(loaded)
			if looped != null:
				loaded = looped
			else:
				_set_loop(loaded)
		_streams[path] = loaded
	return _streams[path]


## A stream from a file, imported or plain; null if it cannot be read.
static func load_stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	if not FileAccess.file_exists(path):
		return null
	match format_of(path):
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"wav":
			return _WavDecoder.load_stream(path)
	return null


## The format of the sound file at `path`, read from its first bytes as a
## player reads it: "ogg", "wav", "mp3" (an ID3 tag or an MPEG audio frame,
## layer I to III), "flac", "mid"; its extension in lower case when they
## say none, or for a file that cannot be read.
static func format_of(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	var head := file.get_buffer(12) if file != null else PackedByteArray()
	var opens := func(magic: String, at := 0) -> bool:
		return head.slice(at, at + magic.length()).get_string_from_ascii() == magic
	if opens.call("OggS"):
		return "ogg"
	if opens.call("RIFF") and opens.call("WAVE", 8):
		return "wav"
	if opens.call("ID3"):
		return "mp3"
	# An MPEG frame's sync, its layer bits not 0 (ADTS, AAC's frames).
	if head.size() >= 2 and head[0] == 0xFF and head[1] & 0xE0 == 0xE0 and head[1] & 0x06 != 0:
		return "mp3"
	if opens.call("fLaC"):
		return "flac"
	if opens.call("MThd"):
		return "mid"
	return path.get_extension().to_lower()


static func _set_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			if wav.loop_end == 0:
				wav.loop_end = int(wav.get_length() * wav.mix_rate)
	elif "loop" in stream:
		stream.set(&"loop", true)


func _warn_once(message: String) -> void:
	if _warned.has(message):
		return
	_warned[message] = true
	log.warn(&"audio", message)
