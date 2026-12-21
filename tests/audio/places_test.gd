extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.write_json(
		"config/audio.json",
		{
			"sounds":
			{
				"surf": {"kind": "music", "name": "surfing"},
				"bike": {"kind": "music", "name": "gone"}
			}
		}
	)
	for sound: String in ["town", "house", "title", "wind", "surfing"]:
		var stream := AudioStreamWAV.new()
		stream.mix_rate = 8000
		stream.format = AudioStreamWAV.FORMAT_8_BITS
		var data := PackedByteArray()
		data.resize(400)
		stream.data = data
		var path := (
			_world.sandbox.root
			+ "audio/%s/%s.wav" % ["ambience" if sound == "wind" else "music", sound]
		)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		stream.save_to_wav(path)
	var build := MapBuilder.new(_world.sandbox)
	for spec: Array in [
		["town", &"town", &"wind"],
		["square", &"town", &""],
		["house", &"house", &""],
		["quiet", &"", &""],
		["porch", &"", &"", true, false],
		["hall", &"house", &"", false, true],
		["named", &"house", &"", true, false]
	]:
		var map := build.map(&"", Vector2i(4, 4))
		map.music = spec[1]
		map.ambience = spec[2]
		if spec.size() > 3:
			map.keep_music = spec[3]
			map.keep_ambience = spec[4]
		MapBuilder.spawn(map, "Spawn", Vector2(8, 8))
		build.save(spec[0], map)
	var loud := build.map(&"", Vector2i(4, 4))
	loud.music = &"town"
	loud.music_volume = 0.5
	loud.music_pitch = 1.5
	loud.ambience = &"wind"
	loud.ambience_volume = 0.25
	loud.ambience_pitch = 0.75
	MapBuilder.spawn(loud, "Spawn", Vector2(8, 8))
	build.save("loud", loud)
	var west := build.map(&"", Vector2i(4, 4))
	west.music = &"town"
	MapBuilder.spawn(west, "Spawn", Vector2(8, 8))
	MapBuilder.link(west, WgMapLink.Side.EAST, &"east")
	build.save("west", west)
	var east := build.map(&"", Vector2i(4, 4))
	east.music = &"house"
	MapBuilder.link(east, WgMapLink.Side.WEST, &"west")
	build.save("east", east)
	_world.maps.traveller = Node2D.new()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()
	# The audio server lets go of a freed player's stream a frame later: the
	# last test's must be gone before the run ends.
	await get_tree().process_frame
	await get_tree().process_frame


func test_each_map_plays_its_music_and_ambience_and_two_maps_keep_the_same_one() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"town", &"Spawn")
	assert_str(audio.music.name).is_equal("town")
	assert_str(audio.ambience.name).is_equal("wind")
	audio.advance(0.5)
	var player := audio.music.current
	await _world.maps.go_to(&"square", &"Spawn")
	assert_object(audio.music.current).is_same(player)
	assert_float(audio.music.level).is_equal(0.5)
	assert_str(audio.ambience.name).is_empty()
	await _world.maps.go_to(&"house", &"Spawn")
	assert_str(audio.music.name).is_equal("house")
	assert_str(audio.music.leaving_name).is_equal("town")
	await _world.maps.go_to(&"quiet", &"Spawn")
	assert_str(audio.music.name).is_empty()


func test_a_map_without_music_of_its_own_may_keep_the_one_playing() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"town", &"Spawn")
	audio.advance(0.5)
	var player := audio.music.current
	# No music of its own, kept: the town's goes on, not restarted; its
	# ambience, not kept, fades out.
	await _world.maps.go_to(&"porch", &"Spawn")
	assert_str(audio.music.name).is_equal("town")
	assert_object(audio.music.current).is_same(player)
	assert_float(audio.music.level).is_equal(0.5)
	assert_str(audio.ambience.name).is_empty()


func test_the_ambience_is_kept_apart_from_the_music() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"town", &"Spawn")
	await _world.maps.go_to(&"hall", &"Spawn")
	assert_str(audio.music.name).is_equal("house")
	assert_str(audio.ambience.name).is_equal("wind")


func test_a_map_s_own_music_wins_over_keeping_and_keeping_nothing_plays_nothing() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"porch", &"Spawn")
	assert_str(audio.music.name).is_empty()
	await _world.maps.go_to(&"named", &"Spawn")
	assert_str(audio.music.name).is_equal("house")


func test_the_title_plays_its_music_crossfaded_into_the_first_map_s() -> void:
	_world.screens.register(&"title", _world.sandbox.scene("title.tscn", RecordingScreen))
	_world.title.config().music = &"title"
	_world.title.show_title()
	assert_str(_world.audio.music.name).is_equal("title")
	await _world.maps.go_to(&"town", &"Spawn")
	assert_str(_world.audio.music.name).is_equal("town")
	assert_str(_world.audio.music.leaving_name).is_equal("title")


func test_a_map_plays_its_music_and_ambience_at_its_own_volume_and_pitch() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"loud", &"Spawn")
	assert_array(_sound(audio.music.playing())).is_equal([&"town", 0.5, 1.5])
	assert_array(_sound(audio.ambience.playing())).is_equal([&"wind", 0.25, 0.75])
	# The same music on the square goes on, at the file's own volume and pitch.
	await _world.maps.go_to(&"square", &"Spawn")
	assert_array(_sound(audio.music.playing())).is_equal([&"town", 1.0, 1.0])
	# Played again as on arrival.
	await _world.maps.go_to(&"loud", &"Spawn")
	audio.play_music(&"town")
	audio.play_ambience(&"wind")
	audio.play_map_sounds()
	assert_array(_sound(audio.music.playing())).is_equal([&"town", 0.5, 1.5])
	assert_array(_sound(audio.ambience.playing())).is_equal([&"wind", 0.25, 0.75])


func test_the_music_under_a_ride_comes_back_at_its_volume_and_pitch() -> void:
	var audio := _world.audio
	_player()
	await _world.maps.go_to(&"town", &"Spawn")
	audio.map_role = &"surf"
	# Under the ride, the music of the last map naming one.
	await _world.maps.go_to(&"loud", &"Spawn")
	await _world.maps.go_to(&"porch", &"Spawn")
	audio.map_role = &""
	assert_array(_sound(audio.music.playing())).is_equal([&"town", 0.5, 1.5])
	# Set on the porch, then saved and loaded.
	audio.play_music(&"house", 0.25, 0.75)
	audio.map_role = &"surf"
	_world.save.write(1)
	audio.map_role = &""
	audio.play_music(&"title")
	audio.map_role = &"surf"
	assert_bool(await _world.save.load_game(1)).is_true()
	audio.map_role = &""
	assert_array(_sound(audio.music.playing())).is_equal([&"house", 0.25, 0.75])
	# A save that kept its name alone: the file's own volume and pitch.
	audio.map_role = &"surf"
	audio.restore_state({"role_under": "town"})
	audio.map_role = &""
	assert_array(_sound(audio.music.playing())).is_equal([&"town", 1.0, 1.0])


func test_crossing_into_a_linked_map_plays_its_music() -> void:
	await _world.maps.go_to(&"west", &"Spawn")
	assert_str(_world.audio.music.name).is_equal("town")
	_world.maps.traveller.global_position = Vector2(72, 8)
	assert_bool(_world.maps.cross()).is_true()
	assert_str(_world.audio.music.name).is_equal("house")
	while _world.maps.is_loading_neighbours:
		await _world.maps.neighbours_loaded


func test_a_role_s_music_plays_instead_of_each_map_s_until_it_is_cleared() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"town", &"Spawn")
	audio.map_role = &"surf"
	assert_str(audio.music.name).is_equal("surfing")
	await _world.maps.go_to(&"house", &"Spawn")
	assert_str(audio.music.name).is_equal("surfing")
	audio.map_role = &""
	assert_str(audio.music.name).is_equal("house")


func test_a_role_with_no_music_the_engine_plays_leaves_the_map_s() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"town", &"Spawn")
	audio.map_role = &"bike"
	assert_str(audio.music.name).is_equal("town")
	await _world.maps.go_to(&"house", &"Spawn")
	assert_str(audio.music.name).is_equal("house")


func test_a_role_with_no_music_leaves_the_music_an_event_played() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"town", &"Spawn")
	audio.play_music(&"title")
	audio.map_role = &"bike"
	assert_str(audio.music.name).is_equal("title")
	audio.map_role = &""
	assert_str(audio.music.name).is_equal("title")
	# From a role with music to one with none: the map's, as cleared.
	audio.map_role = &"surf"
	assert_str(audio.music.name).is_equal("surfing")
	audio.map_role = &"bike"
	assert_str(audio.music.name).is_equal("town")


func test_a_role_cleared_on_a_map_keeping_the_music_gives_back_the_one_under() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"town", &"Spawn")
	audio.map_role = &"surf"
	await _world.maps.go_to(&"porch", &"Spawn")
	assert_str(audio.music.name).is_equal("surfing")
	audio.map_role = &""
	assert_str(audio.music.name).is_equal("town")
	# Under the role, the last map's own music.
	audio.map_role = &"surf"
	await _world.maps.go_to(&"house", &"Spawn")
	await _world.maps.go_to(&"porch", &"Spawn")
	audio.map_role = &""
	assert_str(audio.music.name).is_equal("house")
	# Kept with no role cleared: the music playing goes on.
	audio.play_music(&"title")
	await _world.maps.go_to(&"porch", &"Spawn")
	assert_str(audio.music.name).is_equal("title")


func test_the_map_s_sounds_play_again_its_role_s_music_and_a_map_naming_none_keeps_them() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"town", &"Spawn")
	audio.play_music(&"title")
	audio.play_ambience(&"")
	audio.play_map_sounds()
	assert_array([audio.music.name, audio.ambience.name]).is_equal([&"town", &"wind"])
	audio.map_role = &"surf"
	audio.play_music(&"title")
	audio.play_map_sounds()
	assert_str(audio.music.name).is_equal("surfing")
	audio.map_role = &""
	await _world.maps.go_to(&"porch", &"Spawn")
	audio.play_music(&"title")
	audio.play_ambience(&"wind")
	audio.play_map_sounds()
	assert_array([audio.music.name, audio.ambience.name]).is_equal([&"title", &"wind"])
	audio.map_role = &"surf"
	audio.play_music(&"title")
	audio.play_map_sounds()
	assert_str(audio.music.name).is_equal("surfing")
	audio.map_role = &""
	# Naming none and keeping none: the music playing goes on too.
	await _world.maps.go_to(&"quiet", &"Spawn")
	audio.play_music(&"title")
	audio.play_map_sounds()
	assert_str(audio.music.name).is_equal("title")
	# A role with no music the engine plays: the map's.
	await _world.maps.go_to(&"house", &"Spawn")
	audio.map_role = &"bike"
	audio.play_music(&"title")
	audio.play_map_sounds()
	assert_str(audio.music.name).is_equal("house")


## A player who can be saved where it stands.
func _player() -> void:
	_world.maps.traveller.free()
	var player := WgWalker.new()
	player.name = "Player"
	player.walkers = _world.walkers
	_world.maps.traveller = player


func test_a_game_loaded_plays_the_music_and_ambience_it_was_saved_with() -> void:
	var audio := _world.audio
	_player()
	await _world.maps.go_to(&"town", &"Spawn")
	await _world.maps.go_to(&"porch", &"Spawn")
	_world.save.write(1)
	audio.play_music(&"title")
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_str(audio.music_name()).is_equal("town")
	assert_str(audio.ambience.name).is_empty()
	# An event's music over the map's own, at its volume and pitch.
	await _world.maps.go_to(&"house", &"Spawn")
	audio.play_music(&"surfing", 0.5, 1.5)
	audio.play_ambience(&"wind", 0.25)
	_world.save.write(2)
	audio.play_music(&"title")
	audio.stop_ambience()
	assert_bool(await _world.save.load_game(2)).is_true()
	var music := audio.music.playing()
	assert_array([music["name"], music["volume"], music["pitch"]]).is_equal([&"surfing", 0.5, 1.5])
	var ambience := audio.ambience.playing()
	assert_array([ambience["name"], ambience["volume"]]).is_equal([&"wind", 0.25])
	# Saved silent, loaded silent.
	audio.stop_music()
	_world.save.write(3)
	audio.play_music(&"title")
	assert_bool(await _world.save.load_game(3)).is_true()
	assert_str(audio.music_name()).is_empty()


func test_a_save_that_kept_no_music_leaves_the_map_s() -> void:
	var audio := _world.audio
	await _world.maps.go_to(&"house", &"Spawn")
	audio.restore_state({"battle_music": {"name": "battle"}})
	assert_str(audio.music_name()).is_equal("house")
	assert_str(audio.battle_music["name"]).is_equal("battle")


func test_a_game_saved_on_a_ride_gives_back_the_music_under_it_once_loaded() -> void:
	var audio := _world.audio
	_player()
	await _world.maps.go_to(&"town", &"Spawn")
	audio.map_role = &"surf"
	await _world.maps.go_to(&"porch", &"Spawn")
	_world.save.write(1)
	audio.map_role = &""
	audio.play_music(&"title")
	# The ride set again as the game loads, the title's music still playing.
	audio.map_role = &"surf"
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_str(audio.music_name()).is_equal("surfing")
	audio.map_role = &""
	assert_str(audio.music_name()).is_equal("town")


func test_what_memorize_kept_is_saved_and_a_new_game_keeps_none() -> void:
	var audio := _world.audio
	_player()
	await _world.maps.go_to(&"house", &"Spawn")
	audio.play_music(&"surfing", 0.5, 1.5)
	audio.play_ambience(&"wind", 0.25)
	audio.memorize()
	audio.play_music(&"town")
	audio.stop_ambience()
	_world.save.write(1)
	# Another memorized meanwhile: the save's comes back.
	audio.play_music(&"title")
	audio.memorize()
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_str(audio.music_name()).is_equal("town")
	audio.restore()
	var music := audio.music.playing()
	assert_array([music["name"], music["volume"], music["pitch"]]).is_equal([&"surfing", 0.5, 1.5])
	var ambience := audio.ambience.playing()
	assert_array([ambience["name"], ambience["volume"]]).is_equal([&"wind", 0.25])
	# A save that memorized nothing, then a new game: nothing kept, silence.
	audio.play_music(&"title")
	audio.memorize()
	audio.restore_state({"music": {"name": "town"}})
	audio.restore()
	assert_str(audio.music_name()).is_empty()
	audio.play_music(&"title")
	audio.memorize()
	audio.reset_state()
	audio.restore()
	assert_str(audio.music_name()).is_empty()


static func _sound(playing: Dictionary) -> Array:
	return [playing["name"], playing["volume"], playing["pitch"]]
