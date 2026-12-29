extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Bytes := preload("res://tests/support/sound_bytes.gd")

var _world: World
var _missing: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_missing = []
	_world.paths.asset_missing.connect(
		func(path: String, _by: String) -> void: _missing.append(path.get_file())
	)
	for kind: String in ["music", "jingles", "effects", "ambience"]:
		for sound: String in ["a", "b", "c"]:
			_wav("audio/%s/%s.wav" % [kind, sound], 0.5 if kind == "effects" else 0.05)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A silent WAV of `seconds` at 8 kHz.
func _wav(relative: String, seconds: float) -> String:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 8000
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	var data := PackedByteArray()
	data.resize(int(8000 * seconds))
	stream.data = data
	var path := _world.sandbox.root + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	stream.save_to_wav(path)
	return path


func _levels() -> String:
	var music := _world.audio.music
	return "%s %.2f / %s %.2f" % [music.name, music.level, music.leaving_name, music.leaving_level]


func test_it_adds_the_buses_a_game_lacks_and_plays_on_them() -> void:
	_world.audio.setup()
	for bus: StringName in [&"Music", &"Effects", &"Cries"]:
		var index := AudioServer.get_bus_index(bus)
		assert_int(index).is_greater(0)
		assert_str(AudioServer.get_bus_send(index)).is_equal("Master")
	var audio := _world.audio
	assert_str(audio.music.current.bus).is_equal("Music")
	assert_str(audio.music.leaving.bus).is_equal("Music")
	assert_str(audio.jingle_player.bus).is_equal("Music")
	assert_str(audio.ambience.current.bus).is_equal("Effects")
	assert_str(audio.ambience.leaving.bus).is_equal("Effects")
	var buses := audio.voices.map(func(voice: AudioStreamPlayer) -> String: return voice.bus)
	assert_array(buses).is_equal(["Effects", "Effects", "Effects", "Effects"])
	assert_str(audio.cry_player.bus).is_equal("Cries")


func test_music_crossfades_comes_back_where_it_was_and_a_third_cuts_the_leaving() -> void:
	var audio := _world.audio
	audio.play_music(&"a")
	assert_str(_levels()).is_equal("a 0.00 /  0.00")
	assert_bool(audio.music.current.playing).is_true()
	audio.advance(0.5)
	audio.play_music(&"a")
	assert_str(_levels()).is_equal("a 0.50 /  0.00")
	audio.play_music(&"b")
	audio.advance(0.25)
	assert_str(_levels()).is_equal("b 0.25 / a 0.25")
	audio.play_music(&"a")
	assert_str(_levels()).is_equal("a 0.25 / b 0.25")
	audio.play_music(&"c")
	assert_str(_levels()).is_equal("c 0.00 / a 0.25")
	(
		assert_int(
			(
				[audio.music.current, audio.music.leaving]
				. filter(func(p: AudioStreamPlayer) -> bool: return p.playing)
				. size()
			)
		)
		. is_equal(2)
	)
	audio.advance(1.0)
	assert_str(_levels()).is_equal("c 1.00 /  0.00")
	assert_bool(audio.music.leaving.playing).is_false()
	audio.stop_music()
	audio.advance(0.5)
	assert_str(_levels()).is_equal(" 0.00 / c 0.50")
	(
		assert_bool(
			(audio.music.leaving.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
		)
		. is_true()
	)


func test_a_music_asked_again_goes_on_at_the_volume_and_pitch_asked() -> void:
	var audio := _world.audio
	audio.play_music(&"a")
	audio.advance(0.5)
	var player := audio.music.current
	audio.play_music(&"a", 0.5, 1.5)
	assert_object(audio.music.current).is_same(player)
	assert_float(audio.music.level).is_equal(0.5)
	assert_dict(audio.music.playing()).is_equal({"name": &"a", "volume": 0.5, "pitch": 1.5})
	# The one leaving, asked back.
	audio.play_music(&"b")
	audio.play_music(&"a", 0.25, 0.5)
	assert_object(audio.music.current).is_same(player)
	assert_dict(audio.music.playing()).is_equal({"name": &"a", "volume": 0.25, "pitch": 0.5})
	assert_float(player.volume_db).is_equal_approx(linear_to_db(0.5 * 0.25), 0.001)
	audio.play_ambience(&"c")
	audio.play_ambience(&"c", 0.5)
	assert_float(audio.ambience.playing()["volume"]).is_equal(0.5)


func test_ambience_crossfades_apart_from_the_music() -> void:
	_world.audio.play_music(&"a")
	_world.audio.play_ambience(&"b")
	_world.audio.advance(1.0)
	assert_str(_world.audio.ambience.name).is_equal("b")
	assert_float(_world.audio.ambience.level).is_equal(1.0)
	assert_str(_world.audio.music.name).is_equal("a")
	(
		assert_bool(
			(
				(_world.audio.ambience.current.stream as AudioStreamWAV).loop_mode
				!= AudioStreamWAV.LOOP_DISABLED
			)
		)
		. is_true()
	)


func test_a_sound_is_its_file_s_name_a_path_inside_its_folder_or_a_full_path() -> void:
	var audio := _world.audio
	var root := _world.sandbox.root + "audio/"
	assert_str(audio.path_of(&"effects", &"a")).is_equal(root + "effects/a.wav")
	assert_str(audio.path_of(&"effects", &"sub/b.wav")).is_equal(root + "effects/sub/b.wav")
	assert_str(audio.path_of(&"effects", &"res://sounds/x.ogg")).is_equal("res://sounds/x.ogg")
	audio.config().folders["effects"] = "se"
	assert_str(audio.path_of(&"effects", &"a")).is_equal(root + "se/a.ogg")


func test_a_sound_s_file_is_looked_for_as_ogg_then_mp3_then_wav() -> void:
	var root := _world.sandbox.root + "audio/effects/"
	for file: String in ["x.ogg", "x.wav", "y.wav", "y.mp3"]:
		_world.sandbox.write("audio/effects/" + file, "x")
	assert_str(_world.audio.path_of(&"effects", &"x")).is_equal(root + "x.ogg")
	assert_str(_world.audio.path_of(&"effects", &"y")).is_equal(root + "y.mp3")


func test_a_sound_named_in_another_format_than_its_file_s_is_found_by_its_name() -> void:
	var root := _world.sandbox.root + "audio/effects/"
	for file: String in ["pickaxe.mp3", "both.ogg", "both.wav"]:
		_world.sandbox.write("audio/effects/" + file, "x")
	assert_str(_world.audio.path_of(&"effects", &"pickaxe.ogg")).is_equal(root + "pickaxe.mp3")
	assert_str(_world.audio.path_of(&"effects", &"both.wav")).is_equal(root + "both.wav")
	assert_str(_world.audio.path_of(&"effects", &"gone.mp3")).is_equal(root + "gone.mp3")
	assert_str(_world.audio.path_of(&"effects", &"sub/gone.ogg")).is_equal(root + "sub/gone.ogg")


func test_a_file_s_format_is_what_its_bytes_hold_else_its_extension() -> void:
	var root := _world.sandbox.root + "bytes/"
	var riff := "RIFF....AVI ".to_ascii_buffer()
	var files := {
		"ogg.mp3": Bytes.ogg(),
		"riff.ogg": riff,
		"wave.ogg": FileAccess.get_file_as_bytes(_world.sandbox.root + "audio/effects/a.wav"),
		"id3.ogg": Bytes.tagged_mp3(),
		"frame.wav": Bytes.mp3(1),
		"layer1.ogg": PackedByteArray([0xFF, 0xFF, 0x90, 0x64]),
		"aac.OGG": PackedByteArray([0xFF, 0xF1, 0x50, 0x80]),
		"sync.ogg": PackedByteArray([0xFF, 0xDB]),
		"fe.ogg": PackedByteArray([0xFE, 0xFB]),
		"flac.ogg": "fLaC".to_ascii_buffer(),
		"midi.ogg": "MThd".to_ascii_buffer(),
		"short.ogg": PackedByteArray([0xFF]),
		"empty.wav": PackedByteArray(),
	}
	var formats := {}
	for file: String in files:
		formats[file] = WgAudioService.format_of(Bytes.write(root + file, files[file]))
	formats["gone.Mp3"] = WgAudioService.format_of(root + "gone.Mp3")
	(
		assert_dict(formats)
		. is_equal(
			{
				"ogg.mp3": "ogg",
				"riff.ogg": "ogg",
				"wave.ogg": "wav",
				"id3.ogg": "mp3",
				"frame.wav": "mp3",
				"layer1.ogg": "mp3",
				"aac.OGG": "ogg",
				"sync.ogg": "ogg",
				"fe.ogg": "ogg",
				"flac.ogg": "flac",
				"midi.ogg": "mid",
				"short.ogg": "ogg",
				"empty.wav": "wav",
				"gone.Mp3": "mp3",
			}
		)
	)


func test_a_file_not_imported_is_read_by_what_its_bytes_hold() -> void:
	var root := _world.sandbox.root + "bytes/"
	var wave := FileAccess.get_file_as_bytes(_world.sandbox.root + "audio/effects/a.wav")
	assert_object(WgAudioService.load_stream(Bytes.write(root + "wave.ogg", wave))).is_instanceof(
		AudioStreamWAV
	)
	var mp3 := WgAudioService.load_stream(Bytes.write(root + "pickaxe.ogg", Bytes.mp3()))
	assert_object(mp3).is_instanceof(AudioStreamMP3)
	(
		assert_object(
			WgAudioService.load_stream(Bytes.write(root + "song.mp3", "MThd".to_ascii_buffer()))
		)
		. is_null()
	)


func test_a_missing_sound_is_reported_once_and_midi_is_not_played() -> void:
	Bytes.write(_world.sandbox.root + "audio/music/old.mid", "MThd".to_ascii_buffer())
	_world.audio.effect(&"gone")
	_world.audio.effect(&"gone")
	_world.audio.play_music(&"old.mid")
	_world.audio.play_music(&"a")
	_world.audio.play_music(&"old.mid")
	assert_array(_missing).is_equal(["gone.ogg"])
	assert_array(_world.logged).is_equal(["WARN old.mid: Godot does not play MIDI"])


func test_a_jingle_pauses_the_music_which_goes_on_after_it_and_the_music_asked_meanwhile_starts(
) -> void:
	var audio := _world.audio
	var ended: Array[String] = []
	audio.jingle_finished.connect(func(sound: StringName) -> void: ended.append(String(sound)))
	audio.play_music(&"a")
	var playing := [true]
	var waiting := func() -> void:
		await audio.jingle(&"a")
		playing[0] = false
	waiting.call()
	assert_bool(audio.is_jingle_playing()).is_true()
	assert_bool(audio.music.current.stream_paused).is_true()
	audio.play_music(&"b")
	assert_str(audio.music_name()).is_equal("b")
	assert_str(audio.music.name).is_equal("a")
	for frame in 120:
		if not playing[0]:
			break
		await get_tree().process_frame
	assert_bool(playing[0]).is_false()
	assert_array(ended).is_equal(["a"])
	assert_bool(audio.music.leaving.stream_paused).is_false()
	assert_str(audio.music.name).is_equal("b")


func test_a_jingle_with_no_music_asked_lets_the_same_music_go_on_where_it_was() -> void:
	var audio := _world.audio
	audio.play_music(&"a")
	audio.advance(1.0)
	var player := audio.music.current
	var playing := [true]
	var waiting := func() -> void:
		await audio.jingle(&"b")
		playing[0] = false
	waiting.call()
	assert_bool(player.stream_paused).is_true()
	for frame in 120:
		if not playing[0]:
			break
		await get_tree().process_frame
	assert_bool(playing[0]).is_false()
	assert_object(audio.music.current).is_same(player)
	assert_bool(player.playing).is_true()
	assert_bool(player.stream_paused).is_false()
	assert_str(audio.music.name).is_equal("a")
	assert_float(audio.music.level).is_equal(1.0)


func test_a_jingle_cuts_a_crossfade_short_the_music_leaving_stops() -> void:
	var audio := _world.audio
	audio.play_music(&"a")
	audio.play_music(&"b")
	audio.advance(0.3)
	audio.jingle(&"c")
	assert_bool(audio.music.leaving.playing).is_false()
	assert_str(_levels()).is_equal("b 0.30 /  0.00")
	assert_bool(audio.music.current.stream_paused).is_true()


func test_a_jingle_cut_by_another_says_so() -> void:
	var audio := _world.audio
	var ended: Array[String] = []
	audio.jingle_finished.connect(func(sound: StringName) -> void: ended.append(String(sound)))
	audio.jingle(&"a")
	audio.jingle(&"b")
	assert_array(ended).is_equal(["a"])
	assert_bool(audio.is_jingle_playing()).is_true()


func test_effects_take_a_free_voice_else_the_first() -> void:
	var audio := _world.audio
	for count in 4:
		audio.effect(&"a")
	(
		assert_int(audio.voices.filter(func(v: AudioStreamPlayer) -> bool: return v.playing).size())
		. is_equal(4)
	)
	audio.effect(&"b", 0.5, 1.5)
	assert_object(audio.voices[0].stream).is_not_same(audio.voices[1].stream)
	assert_float(audio.voices[0].pitch_scale).is_equal(1.5)
	assert_float(audio.voices[0].volume_db).is_equal_approx(linear_to_db(0.5), 0.01)


func test_a_cry_is_its_form_s_one_at_a_time_unless_forced() -> void:
	_wav("cries/pikachu.wav", 0.5)
	var pikachu := WgSpecies.new()
	pikachu.id = &"pikachu"
	pikachu.forms.append(WgSpeciesForm.new())
	pikachu.forms[0].pictures[&"cry"] = _world.sandbox.root + "cries/pikachu.wav"
	_world.species.register(pikachu)
	var mute := WgSpecies.new()
	mute.id = &"mute"
	mute.forms.append(WgSpeciesForm.new())
	_world.species.register(mute)
	assert_bool(_world.audio.cry(&"pikachu")).is_true()
	assert_bool(_world.audio.cry(&"pikachu")).is_false()
	assert_bool(_world.audio.cry(&"pikachu", 0, 1.0, true)).is_true()
	_world.audio.cry_player.stop()
	assert_bool(_world.audio.cry(&"mute")).is_false()


func test_a_named_sound_plays_as_its_kind_with_its_volume_and_pitch() -> void:
	var audio := _world.audio
	audio.config().load_data(
		{
			"sounds":
			{
				"bump": {"kind": "effect", "name": "a", "volume": 50, "pitch": 120},
				"theme": {"kind": "music", "name": "b"}
			}
		},
		"test"
	)
	audio.play(&"bump")
	assert_bool(audio.voices[0].playing).is_true()
	assert_float(audio.voices[0].pitch_scale).is_equal_approx(1.2, 0.001)
	audio.play(&"theme")
	assert_str(audio.music.name).is_equal("b")
	audio.play(&"confirm")
	audio.play(&"nothing")
	(
		assert_int(audio.voices.filter(func(v: AudioStreamPlayer) -> bool: return v.playing).size())
		. is_equal(1)
	)
	assert_array(_missing).is_empty()


func test_the_config_keeps_the_engine_s_roles_and_refuses_a_wrong_kind() -> void:
	var settings := WgAudioConfig.new()
	var problems := settings.load_data(
		{
			"fade_seconds": -1,
			"sounds":
			{"odd": {"kind": "noise", "name": "x"}, "door": {"kind": "effect", "name": "door"}}
		},
		"audio.json"
	)
	assert_array(Array(problems)).is_equal(
		[
			"audio.json: fade_seconds cannot be negative, got -1.0; using 0",
			"audio.json: sounds.odd: kind must be music, ambience, jingle or effect; left out"
		]
	)
	assert_bool(settings.sounds.has("odd")).is_false()
	assert_str(settings.sounds["door"]["name"]).is_equal("door")
	assert_that(settings.sounds["save"]).is_equal({"kind": "jingle", "name": ""})


func test_three_volumes_each_their_bus_s_and_the_default_order() -> void:
	_world.audio.setup()
	var options := _world.options
	options.add_volume_options(_world.audio.config().buses)
	options.set_value(&"music_volume", 50)
	options.set_value(&"cries_volume", 0)
	(
		assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")))
		. is_equal_approx(linear_to_db(0.5), 0.01)
	)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Cries"))).is_true()
	(
		assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Effects")))
		. is_equal_approx(0.0, 0.01)
	)
	assert_array(options.config().order).is_equal(
		[
			"message_speed",
			"message_frame",
			"battle_style",
			"menu_style",
			"music_volume",
			"effects_volume",
			"cries_volume",
			"language",
			"autosave",
			"controls"
		]
	)
	options.set_value(&"music_volume", 100)
	options.set_value(&"cries_volume", 100)


func test_a_message_s_cry_tag_plays_the_cry() -> void:
	_wav("cries/wingull.wav", 0.5)
	var wingull := WgSpecies.new()
	wingull.id = &"wingull"
	wingull.forms.append(WgSpeciesForm.new())
	wingull.forms[0].pictures[&"cry"] = _world.sandbox.root + "cries/wingull.wav"
	_world.species.register(wingull)
	_wav("cries/pikachu.wav", 0.5)
	var pikachu := WgSpecies.new()
	pikachu.id = &"pikachu"
	pikachu.forms.append(WgSpeciesForm.new())
	pikachu.forms[0].pictures[&"cry"] = _world.sandbox.root + "cries/pikachu.wav"
	_world.species.register(pikachu)
	# Over a cry already playing.
	assert_bool(_world.audio.cry(&"pikachu")).is_true()
	var pikachu_cry := _world.audio.cry_player.stream
	_world.dialogue.say("Goélise ![cry=wingull]")
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	assert_bool(_world.audio.cry_player.playing).is_true()
	assert_object(_world.audio.cry_player.stream).is_not_same(pikachu_cry)
	_world.audio.cry_player.stop()
	_world.dialogue.close()


func test_music_and_ambience_fade_out_over_their_own_time_or_at_once() -> void:
	var audio := _world.audio
	audio.play_music(&"a")
	audio.advance(1.0)
	audio.fade_music(4.0)
	audio.advance(1.0)
	assert_str(_levels()).is_equal(" 0.00 / a 0.75")
	audio.advance(3.0)
	assert_str(_levels()).is_equal(" 0.00 /  0.00")
	assert_bool(audio.music.leaving.playing).is_false()
	audio.play_music(&"b")
	audio.advance(0.5)
	audio.play_music(&"c")
	audio.advance(0.25)
	assert_str(_levels()).is_equal("c 0.25 / b 0.25")
	audio.play_ambience(&"a")
	audio.fade_ambience(0.0)
	audio.fade_music(0.0)
	assert_str(_levels()).is_equal(" 0.00 /  0.00")
	(
		assert_bool(
			(
				audio.music.current.playing
				or audio.music.leaving.playing
				or audio.ambience.current.playing
			)
		)
		. is_false()
	)


func test_the_music_and_ambience_memorized_come_back_and_effects_stop() -> void:
	var audio := _world.audio
	audio.play_music(&"a", 0.5, 1.5)
	audio.play_ambience(&"b")
	audio.memorize()
	audio.play_music(&"c")
	audio.fade_ambience(0.0)
	audio.restore()
	(
		assert_array(
			[
				audio.music.name,
				audio.ambience.name,
				audio.music.playing()["volume"],
				audio.music.current.pitch_scale
			]
		)
		. is_equal([&"a", &"b", 0.5, 1.5])
	)
	audio.effect(&"a")
	audio.effect(&"b")
	(
		assert_int(
			audio.voices.filter(func(voice: AudioStreamPlayer) -> bool: return voice.playing).size()
		)
		. is_equal(2)
	)
	audio.stop_effects()
	(
		assert_int(
			audio.voices.filter(func(voice: AudioStreamPlayer) -> bool: return voice.playing).size()
		)
		. is_equal(0)
	)
	var fresh := World.Audio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	fresh.play_music(&"a")
	fresh.restore()
	assert_str(String(fresh.music.name)).is_empty()


func test_a_music_over_another_lets_it_come_back_after_until_another_is_asked() -> void:
	var audio := _world.audio
	audio.play_music(&"map", 0.5)
	audio.play_over(&"trainer_eye", &"eye")
	assert_str(audio.music.name).is_equal("eye")
	audio.memorize()
	audio.play_music(&"battle")
	audio.restore()
	assert_array([audio.music.name, audio.music.playing()["volume"]]).is_equal([&"map", 0.5])
	# Over twice: the first one under stays.
	audio.play_over(&"", &"eye")
	audio.play_over(&"", &"eye_again")
	audio.memorize()
	audio.restore()
	assert_str(audio.music.name).is_equal("map")
	# Another music asked, or the music faded: none under any more.
	audio.play_over(&"", &"eye")
	audio.play_music(&"town")
	audio.memorize()
	audio.restore()
	assert_str(audio.music.name).is_equal("town")
	audio.play_over(&"", &"eye")
	audio.fade_music(0.0)
	audio.memorize()
	audio.restore()
	assert_str(audio.music.name).is_not_equal("town")
	# The role's sound, its volume and pitch; neither: nothing changes.
	audio.config().sounds["trainer_eye"] = {"name": "eye_role", "volume": 80, "pitch": 90}
	audio.play_over(&"trainer_eye")
	assert_array([audio.music.name, audio.music.playing()["volume"]]).is_equal([&"eye_role", 0.8])
	assert_float(audio.music.playing()["pitch"]).is_equal_approx(0.9, 0.001)
	audio.config().sounds.erase("trainer_eye")
	audio.play_over(&"trainer_eye")
	assert_str(audio.music.name).is_equal("eye_role")


func test_a_sound_asked_once_the_players_are_freed_is_silent() -> void:
	_wav("cries/pikachu.wav", 0.5)
	var pikachu := WgSpecies.new()
	pikachu.id = &"pikachu"
	pikachu.forms.append(WgSpeciesForm.new())
	pikachu.forms[0].pictures[&"cry"] = _world.sandbox.root + "cries/pikachu.wav"
	_world.species.register(pikachu)
	var audio := _world.audio
	audio.play_music(&"a")
	audio.play_ambience(&"a")
	audio.effect(&"a")
	assert_bool(audio.cry(&"pikachu")).is_true()
	# The game quits: its tree is freed, the service still held.
	_world.root.free()
	assert_bool(audio.cry(&"pikachu")).is_false()
	assert_bool(audio.cry(&"pikachu", 0, 1.0, true)).is_false()
	audio.effect(&"b")
	audio.stop_effects()
	audio.play_music(&"b")
	audio.play_ambience(&"b")
	audio.play_over(&"", &"b")
	audio.fade_music(1.0)
	audio.fade_ambience(1.0)
	audio.jingle(&"a")
	assert_bool(audio.is_jingle_playing()).is_false()
	audio.memorize()
	audio.restore()
	audio.map_role = &"surf"
	audio.advance(0.1)
	assert_str(audio.music_name()).is_equal("a")
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)
