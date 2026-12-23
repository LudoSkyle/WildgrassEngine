extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const StudioTitle := preload("res://addons/wildgrass/studio/studio_title.gd")
const StudioExtras := preload("res://addons/wildgrass/studio/studio_extras.gd")

var _world: World
var _problems: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_problems = []
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/graphics/")
	_world.sandbox.set_setting("wildgrass/paths/audio", _world.sandbox.root + "game/audio/")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A WAV file holding no sound, `rate` samples a second.
static func _wav(rate: int) -> PackedByteArray:
	var bytes := "RIFF....WAVEfmt ".to_ascii_buffer()
	bytes.resize(44)
	bytes.encode_u32(16, 16)
	bytes.encode_u16(20, 1)
	bytes.encode_u16(22, 1)
	bytes.encode_u32(24, rate)
	bytes.encode_u32(28, rate * 2)
	bytes.encode_u16(32, 2)
	bytes.encode_u16(34, 16)
	bytes.encode_u32(36, 0x61746164)
	bytes.encode_u32(4, 36)
	return bytes


func _file(relative: String, bytes: PackedByteArray) -> String:
	var path := _world.sandbox.root + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
	return path


func _picture(relative: String) -> void:
	DirAccess.make_dir_recursive_absolute((_world.sandbox.root + relative).get_base_dir())
	Image.create(2, 2, false, Image.FORMAT_RGBA8).save_png(_world.sandbox.root + relative)


func _studio_project() -> void:
	_world.sandbox.write_json(
		"Studio/Data/configs/scene_title_config.json",
		{
			"klass": "Configs::Project::SceneTitle",
			"introMovieMapId": 1,
			"bgmName": "audio/bgm/Rosa_Title.wav",
			"bgmDuration": 16000,
			"isLanguageSelectionEnabled": false,
			"additionalSplashes": ["workshop", "gone"],
			"controlWaitTime": 0.5
		}
	)
	_world.sandbox.write_json(
		"Studio/Data/configs/infos_config.json", {"klass": "x", "gameTitle": "Sample"}
	)
	_world.sandbox.write_json(
		"Studio/Data/configs/credits_config.json",
		{
			"klass": "Configs::Project::Credits",
			"projectSplash": "title",
			"bgm": "ending",
			"lineHeight": 12,
			"leaders": [{"title": "Art", "name": "Ann"}],
			"gameCredits": "# Team\n"
		}
	)
	_world.sandbox.write_json("Studio/Data/Studio/maps/map001.json", {"klass": "Map", "id": 1})
	_world.sandbox.write_json("Studio/Data/Studio/maps/map002.json", {"klass": "Map", "id": 2})
	for name: String in ["workshop", "background", "title"]:
		_picture("Studio/graphics/titles/%s.png" % name)
	_file("Studio/audio/bgm/rosa_title.wav", _wav(8000))
	_file("Studio/audio/bgm/ending.wav", _wav(8000))


func test_the_import_writes_studio_s_title_and_credits_into_the_game_its_start_kept() -> void:
	_studio_project()
	_world.sandbox.write_json(
		"game/config/title.json",
		{"start_map": "map002", "controls_delay": 2.0, "start_cell": {"x": 16, "y": 17}}
	)
	var root := _world.sandbox.root
	var written := StudioTitle.write_title(root + "Studio/Data", root + "game/config", _problems)
	var titles := root + "game/graphics/titles/"
	(
		assert_array(written)
		. contains_exactly_in_any_order(
			[
				titles + "workshop.png",
				titles + "background.png",
				titles + "title.png",
				root + "game/audio/music/rosa_title.wav",
				root + "game/audio/music/ending.wav",
				root + "game/config/title.json",
				root + "game/config/credits.json",
			]
		)
	)
	# Each once: the credits' splash is the title's logo.
	assert_int(written.size()).is_equal(7)
	for path: String in written:
		assert_bool(FileAccess.file_exists(path)).is_true()
	var title := WgTitleConfig.new()
	(
		assert_array(
			Array(
				title.load_data(
					JSON.parse_string(
						FileAccess.get_file_as_string(root + "game/config/title.json")
					),
					"t"
				)
			)
		)
		. is_empty()
	)
	assert_str(title.start_map).is_equal("map002")
	# The fields kept stay as the game wrote them: whole numbers, not 16.0.
	assert_str(FileAccess.get_file_as_string(root + "game/config/title.json")).contains('"x": 16,')
	assert_float(title.controls_delay).is_equal(0.5)
	assert_array(title.splashes).is_equal([titles + "workshop.png"])
	assert_str(title.background).is_equal(titles + "background.png")
	assert_str(title.logo).is_equal(titles + "title.png")
	assert_str(title.name).is_equal("Sample")
	assert_bool(title.show_prompt).is_false()
	assert_str(String(title.music)).is_equal("rosa_title.wav")
	# 16 000 samples of a music of 8 000 a second.
	assert_float(title.restart_seconds).is_equal(2.0)
	assert_str(title.intro_map).is_equal("map001")
	var credits := WgCreditsConfig.new()
	(
		assert_array(
			Array(
				credits.load_data(
					JSON.parse_string(
						FileAccess.get_file_as_string(root + "game/config/credits.json")
					),
					"c"
				)
			)
		)
		. is_empty()
	)
	assert_str(credits.splash).is_equal(titles + "title.png")
	assert_str(String(credits.music)).is_equal("ending.wav")
	assert_int(credits.line_height).is_equal(12)
	assert_array(credits.leaders).is_equal([{"title": "Art", "name": "Ann"}])
	assert_str(credits.text).is_equal("# Team\n")
	assert_array(_problems).is_equal(["the title's picture 'gone' is not in graphics/titles"])


func test_a_project_without_them_writes_empty_configs_its_missing_music_said() -> void:
	_world.sandbox.write_json(
		"Studio/Data/configs/scene_title_config.json",
		{"bgmName": "audio/bgm/none.ogg", "introMovieMapId": 9, "bgmDuration": 100}
	)
	# A music Godot does not play, as none.
	_world.sandbox.write_json("Studio/Data/configs/credits_config.json", {"bgm": "theme"})
	_world.sandbox.write("Studio/audio/bgm/theme.mid", "MThd, not a sound Godot plays")
	var root := _world.sandbox.root
	var written := StudioTitle.write_title(root + "Studio/Data", root + "game/config", _problems)
	assert_array(written).is_equal(
		[root + "game/config/title.json", root + "game/config/credits.json"]
	)
	assert_dict(JSON.parse_string(FileAccess.get_file_as_string(written[0]))).is_equal(
		{"show_prompt": false}
	)
	assert_dict(JSON.parse_string(FileAccess.get_file_as_string(written[1]))).is_empty()
	(
		assert_array(_problems)
		. is_equal(
			[
				"the title's or credits' music 'audio/bgm/none.ogg' is not played: silent",
				"the title's or credits' music 'theme' is not played: silent",
			]
		)
	)
	assert_bool(FileAccess.file_exists(root + "game/audio/music/theme.mid")).is_false()


func test_a_broken_title_config_of_the_game_is_kept_and_said() -> void:
	_studio_project()
	var root := _world.sandbox.root
	_world.sandbox.write("game/config/title.json", "[1]")
	var written := StudioTitle.write_title(root + "Studio/Data", root + "game/config", _problems)
	assert_array(written).not_contains([root + "game/config/title.json"])
	assert_str(FileAccess.get_file_as_string(root + "game/config/title.json")).is_equal("[1]")
	assert_array(_problems).contains(
		[root + "game/config/title.json: not a JSON object, the title not written"]
	)


func test_a_music_s_rate_is_its_file_s_else_44100() -> void:
	assert_int(StudioTitle.rate_of(_file("a.wav", _wav(22050)))).is_equal(22050)
	assert_int(StudioTitle.rate_of(_world.sandbox.root + "none.ogg")).is_equal(44100)


func test_the_credits_music_named_without_its_folder_is_in_studio_s_bgm() -> void:
	_world.sandbox.set_setting("wildgrass/paths/studio", _world.sandbox.root)
	_world.sandbox.write_json("Data/configs/credits_config.json", {"bgm": "ending.ogg"})
	var credits := StudioTitle.credits_config(
		func(file_name: String) -> Dictionary:
			var path := _world.sandbox.root + "Data/configs/%s.json" % file_name
			return (
				JSON.parse_string(FileAccess.get_file_as_string(path))
				if FileAccess.file_exists(path)
				else {}
			),
		_world.paths
	)
	assert_str(str(credits["music"])).ends_with("audio/bgm/ending.ogg")


func test_a_studio_project_s_intro_map_is_its_map_of_that_number_none_if_it_has_none() -> void:
	var maps := _world.sandbox.root + "Data/Studio/maps"
	_world.sandbox.write_json("Data/Studio/maps/a_hall.json", {"id": 5})
	_world.sandbox.write_json("Data/Studio/maps/hall.json", {"id": 3})
	_world.sandbox.write_json("Data/Studio/maps/broken.json", [1])
	_world.sandbox.write("Data/Studio/maps/notes.txt", '{"id": 4}')
	assert_str(StudioTitle.map_symbol(maps, 3)).is_equal("hall")
	assert_str(StudioTitle.map_symbol(maps, 4)).is_empty()
	assert_str(StudioTitle.map_symbol(maps + "/gone", 3)).is_empty()


func test_the_game_s_own_credits_come_before_studio_s_each_import() -> void:
	_studio_project()
	var root := _world.sandbox.root
	_world.sandbox.write_json("extras.json", {"version": 1, "credits": "# Game\nAnn\n"})
	var extras := StudioExtras.new(root + "extras.json")
	for import in 2:
		StudioTitle.write_title(root + "Studio/Data", root + "game/config", _problems, extras)
		var credits: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(root + "game/config/credits.json")
		)
		assert_str(credits["text"]).is_equal("# Game\nAnn\n\n# Team\n")
