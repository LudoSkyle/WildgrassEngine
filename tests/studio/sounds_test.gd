extends GdUnitTestSuite

# Studio's sounds written into the game as Godot plays them: a WAV in
# Microsoft ADPCM decoded wherever the import copies a sound.

const World := preload("res://tests/support/walking_world.gd")
const Wavs := preload("res://tests/support/adpcm_wavs.gd")
const Bytes := preload("res://tests/support/sound_bytes.gd")
const Events := preload("res://tests/studio/events_test.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")
const WavDecoder := preload("res://addons/wildgrass/audio/wav_decoder.gd")
const StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const StudioData := preload("res://addons/wildgrass/studio/studio_data.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const StudioParticles := preload("res://addons/wildgrass/studio/studio_particles.gd")
## A codec Godot does not read and the import does not decode: IMA ADPCM.
const IMA_ADPCM := 0x11

var _world: World
var _root := ""


func before_test() -> void:
	_world = World.new(self)
	_root = _world.sandbox.root


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _file(relative: String, bytes: PackedByteArray) -> String:
	var path := _root + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
	return path


## A WAV file of codec `codec`, holding no sound.
static func _wav_of(codec: int) -> PackedByteArray:
	var bytes := "RIFF....WAVEfmt ".to_ascii_buffer()
	bytes.resize(44)
	bytes.encode_u32(16, 16)
	bytes.encode_u16(20, codec)
	bytes.encode_u16(22, 1)
	bytes.encode_u32(24, 8000)
	bytes.encode_u16(34, 16)
	bytes.encode_u32(36, 0x61746164)
	bytes.encode_u32(4, 36)
	return bytes


## A WAV file whose extensible header holds `codec`, its samples `samples`,
## a `fact` chunk between its header and its samples.
static func _extensible(codec: int, samples: PackedByteArray) -> PackedByteArray:
	var bytes := "RIFF....WAVEfmt ".to_ascii_buffer()
	bytes.resize(20 + 40)
	bytes.encode_u32(16, 40)
	bytes.encode_u16(20, WavDecoder.EXTENSIBLE)
	bytes.encode_u16(22, 1)
	bytes.encode_u32(24, 8000)
	bytes.encode_u32(28, 16000)
	bytes.encode_u16(32, 2)
	bytes.encode_u16(34, 16)
	bytes.encode_u16(36, 22)
	bytes.encode_u16(38, 16)
	bytes.encode_u16(44, codec)
	bytes.append_array("fact".to_ascii_buffer())
	bytes.append_array(PackedByteArray([4, 0, 0, 0, 2, 0, 0, 0]))
	bytes.append_array("data".to_ascii_buffer())
	var size := PackedByteArray([0, 0, 0, 0])
	size.encode_u32(0, samples.size())
	bytes.append_array(size)
	bytes.append_array(samples)
	bytes.encode_u32(4, bytes.size() - 8)
	return bytes


## The mono sound's PCM, as the game has it.
static func _decoded() -> PackedByteArray:
	return Wavs.bytes(Wavs.MONO_PCM).slice(0, Wavs.MONO_FRAMES * 2)


## Whether the game's file at `path` is the mono sound decoded.
static func _is_decoded(path: String) -> bool:
	var bytes := FileAccess.get_file_as_bytes(path)
	return WavDecoder.codec_of(path) == WavDecoder.PCM and bytes.slice(44) == _decoded()


func test_godot_plays_oggs_mp3s_and_the_wavs_it_reads_or_the_import_decodes() -> void:
	var files := {
		"a.ogg": "x".to_ascii_buffer(),
		"a.mp3": "x".to_ascii_buffer(),
		"a.mid": "x".to_ascii_buffer(),
		"pcm.wav": _wav_of(WavDecoder.PCM),
		"float.wav": _wav_of(WavDecoder.FLOAT),
		"adpcm.wav": Wavs.bytes(Wavs.MONO),
		"ima.wav": _wav_of(IMA_ADPCM),
		"mulaw.wav": _wav_of(7),
		"alaw.wav": _wav_of(6),
		"extensible.wav": _wav_of(0xFFFE),
		"ext_pcm.wav": _extensible(WavDecoder.PCM, PackedByteArray([1, 2])),
		"ext_float.wav": _extensible(WavDecoder.FLOAT, PackedByteArray([1, 2, 3, 4])),
		"ext_mulaw.wav": _extensible(7, PackedByteArray([1])),
		"unread.wav": "x".to_ascii_buffer(),
	}
	var played := []
	for file: String in files:
		if StudioSounds.is_played(_file("audio/se/" + file, files[file])):
			played.append(file)
	assert_array(played).is_equal(
		[
			"a.ogg",
			"a.mp3",
			"pcm.wav",
			"float.wav",
			"adpcm.wav",
			"ext_pcm.wav",
			"ext_float.wav",
			"unread.wav"
		]
	)
	var decoded := []
	for file: String in files:
		if StudioSounds.is_decoded(_root + "audio/se/" + file):
			decoded.append(file)
	assert_array(decoded).is_equal(["adpcm.wav", "ext_pcm.wav", "ext_float.wav"])


func test_a_sound_is_named_and_played_by_what_its_bytes_hold() -> void:
	var files := {
		"pickaxe.ogg": Bytes.mp3(),
		"music.ogg": Bytes.tagged_mp3(),
		"dynamite.ogg": Bytes.ogg(),
		"held.wav": Bytes.ogg(),
		"adpcm.mp3": Wavs.bytes(Wavs.MONO),
		"song.mid": Bytes.mp3(),
		"real.mid": "MThd".to_ascii_buffer(),
		"Plain.OGG": "x".to_ascii_buffer(),
	}
	var seen := {}
	for file: String in files:
		var source := _file("audio/se/" + file, files[file])
		seen[file] = [
			StudioSounds.game_file(source),
			StudioSounds.is_played(source),
			StudioSounds.is_decoded(source)
		]
	(
		assert_dict(seen)
		. is_equal(
			{
				"pickaxe.ogg": ["pickaxe.mp3", true, false],
				"music.ogg": ["music.mp3", true, false],
				"dynamite.ogg": ["dynamite.ogg", true, false],
				"held.wav": ["held.ogg", true, false],
				"adpcm.mp3": ["adpcm.wav", true, true],
				"song.mid": ["song.mp3", true, false],
				"real.mid": ["real.mid", false, false],
				"Plain.OGG": ["Plain.OGG", true, false],
			}
		)
	)


func test_an_mp3_named_ogg_is_written_mp3_an_earlier_copy_of_it_removed_not_another() -> void:
	var source := _file("audio/se/pickaxe.ogg", Bytes.mp3())
	var effects := _root + "game/audio/effects/"
	var stale := Bytes.write(effects + "pickaxe.ogg", Bytes.mp3())
	_world.sandbox.write("game/audio/effects/pickaxe.ogg.import", "[remap]")
	assert_int(StudioSounds.write(source, effects + "pickaxe.mp3")).is_equal(OK)
	(
		assert_array(
			[
				FileAccess.get_file_as_bytes(effects + "pickaxe.mp3") == Bytes.mp3(),
				FileAccess.file_exists(stale),
				FileAccess.file_exists(stale + ".import")
			]
		)
		. is_equal([true, false, false])
	)
	# The game's own file of that name, other bytes: kept; another name: kept.
	var own := Bytes.write(effects + "ping.ogg", Bytes.ogg())
	var other := Bytes.write(effects + "ring.ogg", Bytes.mp3())
	var ping := _file("audio/se/ping.ogg", Bytes.mp3())
	assert_int(StudioSounds.write(ping, effects + "ping.mp3")).is_equal(OK)
	var bell := _file("audio/se/bell.ogg", Bytes.mp3())
	var copy := Bytes.write(effects + "bell.ogg", Bytes.mp3())
	StudioSounds.drop_stale_copy(bell, effects + "ring.mp3")
	(
		assert_array(
			[
				FileAccess.file_exists(own),
				FileAccess.file_exists(other),
				FileAccess.file_exists(copy)
			]
		)
		. is_equal([true, true, true])
	)


func test_the_sound_design_s_mp3_named_ogg_is_written_mp3_and_a_game_imported_before_renamed(
) -> void:
	var importer := StudioData.new(_root + "Data")
	_world.sandbox.set_setting("wildgrass/paths/audio", _root + "game/audio/")
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"soundEffects":
			{
				"decision": {"name": "audio/se/pickaxe.ogg", "pitch": 100, "volume": 90},
				"buzzer": {"name": "audio/se/ping", "pitch": 100, "volume": 100},
				"cancel": {"name": "audio/se/dynamite", "pitch": 100, "volume": 100}
			}
		}
	)
	_file("audio/se/pickaxe.ogg", Bytes.mp3())
	_file("audio/se/dynamite.ogg", Bytes.ogg())
	_file("audio/se/ping.ogg", Bytes.mp3())
	importer.write_audio_config()
	var config := _root + "game/audio/"
	var effects := config + "effects/"
	var written: Dictionary = (
		JSON.parse_string(FileAccess.get_file_as_string(_root + "config/audio.json"))["sounds"]
	)
	(
		assert_array(
			[written["confirm"]["name"], written["buzzer"]["name"], written["cancel"]["name"]]
		)
		. is_equal(["pickaxe.mp3", "ping.mp3", "dynamite.ogg"])
	)
	assert_bool(FileAccess.get_file_as_bytes(effects + "pickaxe.mp3") == Bytes.mp3()).is_true()
	assert_bool(FileAccess.file_exists(effects + "pickaxe.ogg")).is_false()
	# A game an import named as Studio's file: named by its bytes, its volume
	# kept, the copy left removed; a name of its own kept, one its bytes' kept
	# as it is, its file not written again.
	DirAccess.remove_absolute(effects + "pickaxe.mp3")
	DirAccess.remove_absolute(effects + "dynamite.ogg")
	Bytes.write(effects + "pickaxe.ogg", Bytes.mp3())
	_world.sandbox.write_json(
		"config/audio.json",
		{
			"sounds":
			{
				"confirm": {"kind": "effect", "name": "pickaxe.ogg", "volume": 40.0},
				"buzzer": {"kind": "effect", "name": "mine.ogg"},
				"cancel": {"kind": "effect", "name": "dynamite.ogg"}
			}
		}
	)
	importer.write_audio_config()
	written = (
		JSON.parse_string(FileAccess.get_file_as_string(_root + "config/audio.json"))["sounds"]
	)
	assert_array([written["confirm"], written["buzzer"], written["cancel"]]).is_equal(
		[
			{"kind": "effect", "name": "pickaxe.mp3", "volume": 40.0},
			{"kind": "effect", "name": "mine.ogg"},
			{"kind": "effect", "name": "dynamite.ogg"}
		]
	)
	assert_bool(FileAccess.file_exists(effects + "dynamite.ogg")).is_false()
	(
		assert_array(
			[
				FileAccess.file_exists(effects + "pickaxe.mp3"),
				FileAccess.file_exists(effects + "pickaxe.ogg")
			]
		)
		. is_equal([true, false])
	)
	assert_str(_world.audio.path_of(&"effects", &"pickaxe.ogg")).is_equal(effects + "pickaxe.mp3")


func test_an_event_s_sound_music_and_route_s_sound_named_by_their_bytes() -> void:
	var events := StudioEvents.new(_root + "Data")
	_file("audio/se/door.ogg", Bytes.mp3())
	_file("audio/bgm/fight.ogg", Bytes.tagged_mp3())
	_file("audio/se/step.ogg", Bytes.mp3())
	var route := Events.move_route(
		[[44, {"class": "RPG::AudioFile", "name": "step", "volume": 100, "pitch": 100}]]
	)
	var built := events.build_commands(
		[
			Events.command(250, [{"name": "door"}]),
			Events.command(132, [{"name": "fight"}]),
			Events.command(209, [-1, route]),
			Events.command(133, [{"name": "fight", "volume": 80}])
		]
	)
	(
		assert_array(
			[
				(built[0] as WgEventSound).sound,
				(built[1] as WgEventBattleMusic).music,
				(built[2] as WgEventMoveRoute).route.steps[0].sound,
				(built[1] as WgEventBattleMusic).won,
				(built[3] as WgEventBattleMusic).music,
				(built[3] as WgEventBattleMusic).won
			]
		)
		. is_equal([&"door.mp3", &"fight.mp3", &"step.mp3", false, &"fight.mp3", true])
	)


func test_a_map_s_events_sounds_and_a_cry_and_a_particle_s_are_written_by_their_bytes() -> void:
	var data := _root + "Data/"
	var importer := StudioMaps.new(data, _root + "maps")
	importer.audio_folder = _root + "game/audio"
	_world.sandbox.write_json(
		"Data/Studio/maps/map001.json",
		{
			"klass": "Map",
			"id": 1,
			"dbSymbol": "map001",
			"tiledFilename": "001 Test",
			"bgm": {"name": "town", "volume": 100, "pitch": 100}
		}
	)
	_file("audio/bgm/town.ogg", Bytes.tagged_mp3())
	_file("audio/se/door.ogg", Bytes.mp3())
	_file("audio/se/step.ogg", Bytes.mp3())
	var route := Events.move_route(
		[[44, {"class": "RPG::AudioFile", "name": "step", "volume": 100, "pitch": 100}]]
	)
	var plays := Events.event(
		[Events.page([Events.command(250, [{"name": "door"}]), Events.command(209, [-1, route])])]
	)
	var file := FileAccess.open(data + "Map001.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of({"class": "RPG::Map", "events": {1: plays}}))
	file.close()
	var game := _root + "game/audio/"
	assert_array(importer.write_sounds(["map001"])).is_equal([game + "music/town.mp3"])
	assert_array(importer.write_media(["map001"])).is_equal([game + "effects/door.mp3"])
	assert_array(importer.write_effects(["map001"])).is_equal([game + "effects/step.mp3"])
	# A cry.
	var species := StudioData.new(_root + "Data")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _root + "game/graphics/")
	_world.sandbox.set_setting("wildgrass/paths/audio", game)
	_world.sandbox.write_json(
		"Data/Studio/pokemon/pichu.json",
		{
			"klass": "Specie",
			"id": 172,
			"dbSymbol": "pichu",
			"forms":
			[
				{
					"form": 0,
					"formTextId": {"name": 0, "description": 0},
					"type1": "electric",
					"type2": "__undef__",
					"resources": {"cry": "0172.ogg"}
				}
			]
		}
	)
	_file("audio/se/cries/0172.ogg", Bytes.mp3())
	assert_int(species.write_species()).is_equal(1)
	assert_bool(FileAccess.file_exists(game + "cries/0172.mp3")).is_true()
	assert_bool(FileAccess.file_exists(game + "cries/0172.ogg")).is_false()


func test_a_particle_s_sound_is_taken_and_written_by_its_bytes() -> void:
	var leave := {&"max_counter": 1, &"data": [], &"loop": false}
	var beep := {
		&"enter":
		{
			&"max_counter": 1,
			&"loop": false,
			&"data": [{&"se_play": "audio/particles/beep"}, {&"se_play": "audio/particles/odd"}]
		},
		&"stay": leave,
		&"leave": leave
	}
	var file := FileAccess.open(
		_world.sandbox.write("Data/Animations/Particles.dat", ""), FileAccess.WRITE
	)
	file.store_buffer(Writer.bytes_of([{&"beep": beep}]))
	file.close()
	_file("audio/particles/beep.ogg", Bytes.mp3())
	# Named as MIDI, an MP3: taken.
	_file("audio/particles/odd.mid", Bytes.mp3())
	var importer := StudioParticles.new(_root + "Data")
	importer.sounds_folder = _root + "game/audio/effects/particles"
	importer.pictures_folder = _root + "game/graphics/particles"
	var folder := _root + "game/audio/effects/particles/"
	assert_array(importer.write_media()).is_equal([folder + "beep.mp3", folder + "odd.mp3"])


func test_a_wav_with_an_extensible_header_is_written_plain_once_and_a_copy_left_written_again(
) -> void:
	var samples := PackedByteArray([1, 0, 255, 127, 0, 128])
	var source := _file("audio/se/hum.wav", _extensible(WavDecoder.PCM, samples))
	var target := _root + "game/audio/effects/hum.wav"
	assert_int(StudioSounds.write(source, target)).is_equal(OK)
	var bytes := FileAccess.get_file_as_bytes(target)
	(
		assert_array(
			[
				WavDecoder.codec_of(target),
				bytes.decode_u32(4),
				bytes.decode_u32(16),
				bytes.decode_u32(24),
				bytes.decode_u16(34),
				bytes.decode_u32(40),
				bytes.slice(44)
			]
		)
		. is_equal([WavDecoder.PCM, 36 + 6, 16, 8000, 16, 6, samples])
	)
	assert_object(AudioStreamWAV.load_from_buffer(bytes)).is_not_null()
	assert_int(StudioSounds.write(source, target)).is_equal(ERR_ALREADY_EXISTS)
	# An older import copied it as it was, after the source was made.
	_file("game/audio/effects/hum.wav", _extensible(WavDecoder.PCM, samples))
	assert_int(StudioSounds.write(source, target)).is_equal(OK)
	assert_int(WavDecoder.codec_of(target)).is_equal(WavDecoder.PCM)
	# Float stays float.
	var floats := _file("audio/se/air.wav", _extensible(WavDecoder.FLOAT, samples.slice(0, 4)))
	assert_int(StudioSounds.write(floats, _root + "game/air.wav")).is_equal(OK)
	assert_int(WavDecoder.codec_of(_root + "game/air.wav")).is_equal(WavDecoder.FLOAT)
	# Another chunk's header: nothing to write plain.
	assert_bool(WavDecoder.to_plain(Wavs.bytes(Wavs.MONO)).is_empty()).is_true()


func test_a_wav_in_ms_adpcm_is_written_decoded_once_and_a_copy_left_undecoded_written_again(
) -> void:
	var source := _file("audio/se/beep.wav", Wavs.bytes(Wavs.MONO))
	var target := _root + "game/audio/effects/beep.wav"
	assert_int(StudioSounds.write(source, target)).is_equal(OK)
	assert_bool(_is_decoded(target)).is_true()
	assert_int(StudioSounds.write(source, target)).is_equal(ERR_ALREADY_EXISTS)
	# An older import copied it as it was, after the source was made.
	_file("game/audio/effects/beep.wav", Wavs.bytes(Wavs.MONO))
	assert_int(StudioSounds.write(source, target)).is_equal(OK)
	assert_bool(_is_decoded(target)).is_true()


func test_another_sound_is_copied_as_it_is_once() -> void:
	var source := _world.sandbox.write("audio/se/door.ogg", "door")
	var target := _root + "game/audio/effects/door.ogg"
	assert_int(StudioSounds.write(source, target)).is_equal(OK)
	assert_str(FileAccess.get_file_as_string(target)).is_equal("door")
	assert_int(StudioSounds.write(source, target)).is_equal(ERR_ALREADY_EXISTS)


func test_a_broken_wav_in_ms_adpcm_is_not_written() -> void:
	var broken := Wavs.bytes(Wavs.MONO)
	broken.encode_u16(12 + 8 + 20, 8)
	var source := _file("audio/se/broken.wav", broken)
	assert_int(StudioSounds.write(source, _root + "game/broken.wav")).is_equal(ERR_FILE_CORRUPT)
	assert_bool(FileAccess.file_exists(_root + "game/broken.wav")).is_false()


func test_the_sound_design_and_cries_are_written_decoded_and_decoded_again_on_a_new_import(
) -> void:
	var importer := StudioData.new(_root + "Data")
	_world.sandbox.set_setting("wildgrass/paths/audio", _root + "game/audio/")
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"soundEffects":
			{
				"cursor": {"name": "audio/se/computer_on.wav", "pitch": 100, "volume": 100},
				"decision": {"name": "audio/se/bip.wav", "pitch": 100, "volume": 100},
				"buzzer": {"name": "audio/se/ima.wav", "pitch": 100, "volume": 100}
			}
		}
	)
	_file("audio/se/computer_on.wav", Wavs.bytes(Wavs.MONO))
	_file("audio/se/bip.wav", Wavs.bytes(Wavs.MONO))
	_file("audio/se/ima.wav", _wav_of(IMA_ADPCM))
	importer.write_audio_config()
	var effects := _root + "game/audio/effects/"
	(
		assert_array(
			[
				_is_decoded(effects + "computer_on.wav"),
				_is_decoded(effects + "bip.wav"),
				FileAccess.file_exists(effects + "ima.wav")
			]
		)
		. is_equal([true, true, false])
	)
	(
		assert_bool(
			importer.problems.has("sound audio/se/ima.wav: Godot does not play it, left out")
		)
		. is_true()
	)
	var copied := importer.copied
	importer.write_audio_config()
	assert_int(importer.copied).is_equal(copied)
	# A game imported before: its config kept, the files it has decoded again,
	# the roles it lacks added (feature 33), a file it has kept as it is.
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"soundEffects":
			{
				"cursor": {"name": "audio/se/computer_on.wav", "pitch": 100, "volume": 100},
				"decision": {"name": "audio/se/bip.wav", "pitch": 100, "volume": 100},
				"buzzer": {"name": "audio/se/ima.wav", "pitch": 100, "volume": 100},
				"cancel": {"name": "audio/se/back.ogg", "pitch": 100, "volume": 100}
			}
		}
	)
	_world.sandbox.write("audio/se/back.ogg", "Studio's")
	_world.sandbox.write("game/audio/effects/back.ogg", "the game's own")
	_file("game/audio/effects/computer_on.wav", Wavs.bytes(Wavs.MONO))
	DirAccess.remove_absolute(effects + "bip.wav")
	var path := importer.write_audio_config()
	var sounds: Dictionary = (
		(JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary)["sounds"]
		if not path.is_empty()
		else {}
	)
	(
		assert_array(
			[
				sounds.keys().has("cancel"),
				str((sounds.get("cancel", {}) as Dictionary).get("name", "")),
				sounds.keys().has("buzzer")
			]
		)
		. is_equal([true, "back.ogg", false])
	)
	(
		assert_array(
			[_is_decoded(effects + "computer_on.wav"), FileAccess.file_exists(effects + "bip.wav")]
		)
		. is_equal([true, false])
	)
	assert_str(FileAccess.get_file_as_string(effects + "back.ogg")).is_equal("the game's own")
	assert_int(importer.copied).is_equal(copied + 1)
	# Said the first time only: a game's own config says nothing.
	(
		assert_int(
			importer.problems.count("sound audio/se/ima.wav: Godot does not play it, left out")
		)
		. is_equal(1)
	)


func test_the_mega_evolution_s_sound_is_the_mega_evolve_role() -> void:
	var importer := StudioData.new(_root + "Data")
	_world.sandbox.set_setting("wildgrass/paths/audio", _root + "game/audio/")
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"soundEffects":
			{"megaEvolve": {"name": "audio/se/mega-evolution.ogg", "pitch": 100, "volume": 100}}
		}
	)
	_world.sandbox.write("audio/se/mega-evolution.ogg", "Studio's")
	var path := importer.write_audio_config()
	var written := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	var sounds: Dictionary = written["sounds"]
	assert_str(str((sounds.get("mega_evolve", {}) as Dictionary).get("name", ""))).is_equal(
		"mega-evolution.ogg"
	)


func test_a_cry_in_ms_adpcm_is_written_decoded() -> void:
	var importer := StudioData.new(_root + "Data")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _root + "game/graphics/")
	_world.sandbox.set_setting("wildgrass/paths/audio", _root + "game/audio/")
	_world.sandbox.write_json(
		"Data/Studio/pokemon/pichu.json",
		{
			"klass": "Specie",
			"id": 172,
			"dbSymbol": "pichu",
			"forms":
			[
				{
					"form": 0,
					"formTextId": {"name": 0, "description": 0},
					"type1": "electric",
					"type2": "__undef__",
					"resources": {"cry": "0172.wav"}
				}
			]
		}
	)
	_file("audio/se/cries/0172.wav", Wavs.bytes(Wavs.MONO))
	assert_int(importer.write_species()).is_equal(1)
	assert_bool(_is_decoded(_root + "game/audio/cries/0172.wav")).is_true()


func test_the_maps_music_and_their_events_sounds_are_written_decoded() -> void:
	var data := _root + "Data/"
	var importer := StudioMaps.new(data, _root + "maps")
	importer.audio_folder = _root + "game/audio"
	_world.sandbox.write_json(
		"Data/Studio/maps/map001.json",
		{
			"klass": "Map",
			"id": 1,
			"dbSymbol": "map001",
			"tiledFilename": "001 Test",
			"bgm": {"name": "town", "volume": 100, "pitch": 100},
			"bgs": {"name": "storm", "volume": 100, "pitch": 100}
		}
	)
	_file("audio/bgm/town.wav", Wavs.bytes(Wavs.MONO))
	_file("audio/bgs/storm.wav", _wav_of(IMA_ADPCM))
	_file("audio/se/door.wav", Wavs.bytes(Wavs.MONO))
	_file("audio/me/fanfare.wav", Wavs.bytes(Wavs.MONO))
	_file("audio/se/step.wav", Wavs.bytes(Wavs.MONO))
	_file("audio/se/ima.wav", _wav_of(IMA_ADPCM))
	var route := Events.move_route(
		[[44, {"class": "RPG::AudioFile", "name": "step", "volume": 100, "pitch": 100}]]
	)
	var plays := Events.event(
		[
			Events.page(
				[
					Events.command(250, [{"name": "door"}]),
					Events.command(249, [{"name": "fanfare"}]),
					Events.command(250, [{"name": "ima"}]),
					Events.command(209, [-1, route])
				]
			)
		]
	)
	var file := FileAccess.open(data + "Map001.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of({"class": "RPG::Map", "events": {1: plays}}))
	file.close()
	assert_array(importer.write_sounds(["map001"])).is_equal([_root + "game/audio/music/town.wav"])
	assert_array(importer.write_media(["map001"])).is_equal(
		[_root + "game/audio/effects/door.wav", _root + "game/audio/jingles/fanfare.wav"]
	)
	assert_array(importer.write_effects(["map001"])).is_equal(
		[_root + "game/audio/effects/step.wav"]
	)
	for written: String in [
		"music/town.wav", "effects/door.wav", "jingles/fanfare.wav", "effects/step.wav"
	]:
		(
			assert_bool(_is_decoded(_root + "game/audio/" + written))
			. override_failure_message(written)
			. is_true()
		)
	(
		assert_array(
			[
				FileAccess.file_exists(_root + "game/audio/ambience/storm.wav"),
				FileAccess.file_exists(_root + "game/audio/effects/ima.wav")
			]
		)
		. is_equal([false, false])
	)
	assert_dict(importer.media.find_sound("bgs", importer.records.map_record("map001"))).is_equal(
		{
			"name": "storm",
			"source": _root + "audio/bgs/storm.wav",
			"problem": "its ambience 'storm.wav' is in a codec Godot does not play: silent"
		}
	)


func test_an_event_s_sound_in_a_codec_godot_does_not_play_is_left_raw() -> void:
	var events := StudioEvents.new(_root + "Data")
	_file("audio/se/ima.wav", _wav_of(IMA_ADPCM))
	_file("audio/bgm/ima.wav", _wav_of(IMA_ADPCM))
	_file("audio/se/beep.wav", Wavs.bytes(Wavs.MONO))
	var route := Events.move_route(
		[[44, {"class": "RPG::AudioFile", "name": "ima", "volume": 100, "pitch": 100}]]
	)
	var built := events.build_commands(
		[
			Events.command(250, [{"name": "ima"}]),
			Events.command(132, [{"name": "ima"}]),
			Events.command(250, [{"name": "beep"}]),
			Events.command(209, [-1, route])
		]
	)
	(
		assert_array(
			built.slice(0, 2).map(func(made: WgEventCommand) -> bool: return made is WgEventRaw)
		)
		. is_equal([true, true])
	)
	assert_that((built[2] as WgEventSound).sound).is_equal(&"beep.wav")
	assert_str(String((built[3] as WgEventMoveRoute).route.steps[0].sound)).is_empty()
	(
		assert_array(
			[
				events.raw_counts.get("Play SE: a sound with no file Godot plays", 0),
				events.raw_counts.get("route: a sound with no file Godot plays", 0)
			]
		)
		. is_equal([1, 1])
	)
	(
		assert_int(
			events.raw_counts.get(
				"%s: a sound with no file Godot plays" % StudioEvents.COMMANDS[132], 0
			)
		)
		. is_equal(1)
	)


func test_a_particle_s_sound_in_ms_adpcm_is_written_decoded() -> void:
	var leave := {&"max_counter": 1, &"data": [], &"loop": false}
	var beep := {
		&"enter":
		{
			&"max_counter": 1,
			&"loop": false,
			&"data": [{&"se_play": "audio/particles/beep"}, {&"se_play": "audio/particles/ima"}]
		},
		&"stay": leave,
		&"leave": leave
	}
	var file := FileAccess.open(
		_world.sandbox.write("Data/Animations/Particles.dat", ""), FileAccess.WRITE
	)
	file.store_buffer(Writer.bytes_of([{&"beep": beep}]))
	file.close()
	_file("audio/particles/beep.wav", Wavs.bytes(Wavs.MONO))
	_file("audio/particles/ima.wav", _wav_of(IMA_ADPCM))
	var importer := StudioParticles.new(_root + "Data")
	importer.sounds_folder = _root + "game/audio/effects/particles"
	importer.pictures_folder = _root + "game/graphics/particles"
	assert_array(importer.write_media()).is_equal([_root + "game/audio/effects/particles/beep.wav"])
	assert_bool(_is_decoded(_root + "game/audio/effects/particles/beep.wav")).is_true()


func test_a_berry_s_jingle_is_receive_berry_s_and_a_tm_s_the_reference_s_own_file() -> void:
	var design := {
		"musicEffects":
		{"receiveBerry": {"name": "audio/me/Obtained a Berry!", "volume": 90, "pitch": 100}}
	}
	var asked: Array = []
	var played := func(kind: String, design_name: String) -> String:
		asked.append([kind, design_name])
		return design_name
	var sounds := StudioSounds.named_sounds(design, played)
	assert_that(sounds["berry"]).is_equal(
		{"kind": "jingle", "name": "audio/me/Obtained a Berry!", "volume": 90.0, "pitch": 100.0}
	)
	assert_that(sounds["tm"]).is_equal(
		{"kind": "jingle", "name": "audio/me/rosa_tmobtained.ogg", "volume": 100.0, "pitch": 100.0}
	)
	assert_array(asked).contains([["jingle", "audio/me/rosa_tmobtained.ogg"]])
	# Left out when the reader finds nothing to play.
	var none := func(_kind: String, design_name: String) -> String:
		return "" if design_name.ends_with("rosa_tmobtained.ogg") else design_name
	assert_bool(StudioSounds.named_sounds(design, none).has("tm")).is_false()


func test_the_dowsing_machine_s_sound_is_the_reference_s_own_file() -> void:
	var played := func(_kind: String, design_name: String) -> String: return design_name
	assert_that(StudioSounds.named_sounds({}, played)["dowsing"]).is_equal(
		{"kind": "effect", "name": "audio/se/nintendo", "volume": 100.0, "pitch": 100.0}
	)
	var none := func(_kind: String, design_name: String) -> String:
		return "" if design_name.ends_with("nintendo") else design_name
	assert_bool(StudioSounds.named_sounds({}, none).has("dowsing")).is_false()


func test_the_poke_radar_s_sounds_are_the_reference_s_own_files() -> void:
	var played := func(_kind: String, design_name: String) -> String: return design_name
	var sounds := StudioSounds.named_sounds({}, played)
	assert_that([sounds["radar_grass"]["name"], sounds["radar_shiny"]["name"]]).is_equal(
		["audio/se/se_step_grass", "audio/se/se_shiny"]
	)
	var none := func(_kind: String, design_name: String) -> String:
		return "" if design_name.contains("/se_") else design_name
	assert_bool(StudioSounds.named_sounds({}, none).has("radar_grass")).is_false()


func test_the_mining_game_s_music_and_sounds_are_the_reference_s_own_files() -> void:
	var asked: Array = []
	var played := func(kind: String, design_name: String) -> String:
		asked.append([kind, design_name])
		return design_name
	var sounds := StudioSounds.named_sounds({}, played)
	assert_that(sounds["mining"]).is_equal(
		{"kind": "music", "name": "audio/bgm/mining_game", "volume": 100.0, "pitch": 100.0}
	)
	assert_that(sounds["mining_dug"]).is_equal(
		{
			"kind": "effect",
			"name": "audio/se/mining_game/fully_reveal",
			"volume": 100.0,
			"pitch": 100.0
		}
	)
	assert_array(asked).contains([["music", "audio/bgm/mining_game"]])
