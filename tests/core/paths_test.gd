extends GdUnitTestSuite

const Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")

var _sandbox: Sandbox


func before_test() -> void:
	_sandbox = Sandbox.new()


func after_test() -> void:
	_sandbox.cleanup()


func test_resolve_uses_the_engine_s_folders_by_default() -> void:
	var paths := Paths.new(false)
	assert_str(paths.resolve(&"graphics", "a.png")).is_equal("res://graphics/a.png")
	assert_str(paths.resolve(&"audio", "a.ogg")).is_equal("res://audio/a.ogg")
	assert_str(paths.resolve(&"maps", "town.tscn")).is_equal("res://maps/town.tscn")
	assert_str(paths.resolve(&"saves", "Saves/game.json")).is_equal("user://Saves/game.json")
	assert_str(paths.resolve(&"config", "save.json")).is_equal("res://config/save.json")
	assert_str(paths.resolve(&"items", "potion.tres")).is_equal("res://items/potion.tres")
	assert_str(paths.resolve(&"quests", "bell.tres")).is_equal("res://quests/bell.tres")
	assert_str(paths.resolve(&"pokemon", "eevee.tres")).is_equal("res://pokemon/eevee.tres")
	assert_str(paths.resolve(&"types", "fire.tres")).is_equal("res://types/fire.tres")
	assert_str(paths.resolve(&"dex", "kanto.tres")).is_equal("res://dex/kanto.tres")
	assert_str(paths.resolve(&"encounters", "route.tres")).is_equal("res://encounters/route.tres")
	assert_str(paths.resolve(&"weather", "rain.tres")).is_equal("res://weather/rain.tres")
	assert_str(paths.resolve(&"videos", "intro.ogv")).is_equal("res://videos/intro.ogv")


func test_resolve_follows_the_project_setting_with_or_without_trailing_slash() -> void:
	_sandbox.set_setting("wildgrass/paths/graphics", "res://art")
	assert_str(Paths.new(false).resolve(&"graphics", "a.png")).is_equal("res://art/a.png")
	_sandbox.set_setting("wildgrass/paths/graphics", "res://art/")
	assert_str(Paths.new(false).resolve(&"graphics", "a.png")).is_equal("res://art/a.png")


func test_a_module_adds_a_kind_of_folder_the_settings_move_and_cannot_take_an_engine_s() -> void:
	assert_str(Paths.new(false).resolve(&"module_files", "a.json")).is_empty()
	Paths.add_default(&"module_files", "res://module_files/")
	Paths.add_default(&"graphics", "res://elsewhere/")
	assert_str(Paths.new(false).resolve(&"module_files", "a.json")).is_equal(
		"res://module_files/a.json"
	)
	assert_str(Paths.new(false).resolve(&"graphics", "a.png")).is_equal("res://graphics/a.png")
	assert_str(Paths.defaults()[&"module_files"]).is_equal("res://module_files/")
	_sandbox.set_setting("wildgrass/paths/module_files", "res://moved")
	assert_str(Paths.new(false).resolve(&"module_files", "a.json")).is_equal("res://moved/a.json")


func test_resolve_ignores_a_leading_slash() -> void:
	assert_str(Paths.new(false).resolve(&"graphics", "/a.png")).is_equal("res://graphics/a.png")


func test_a_game_can_add_a_kind_of_folder_in_the_settings() -> void:
	_sandbox.set_setting("wildgrass/paths/cutscenes", "res://cutscenes/")
	assert_str(Paths.new(false).resolve(&"cutscenes", "intro.tscn")).is_equal(
		"res://cutscenes/intro.tscn"
	)


func test_an_unknown_kind_resolves_to_empty() -> void:
	assert_str(Paths.new(false).resolve(&"nope", "a.png")).is_empty()


func test_exists_finds_plain_files_only() -> void:
	var paths := Paths.new(false)
	var file := _sandbox.write("a.json", "{}")
	assert_bool(paths.exists(file)).is_true()
	assert_bool(paths.exists(_sandbox.root + "missing.json")).is_false()
	assert_bool(paths.exists("")).is_false()


func test_a_texture_is_an_imported_resource_else_read_from_its_file() -> void:
	var paths := Paths.new(false)
	var picture := _sandbox.root + "a.png"
	Image.create(8, 4, false, Image.FORMAT_RGBA8).save_png(picture)
	var saved := _sandbox.root + "b.res"
	ResourceSaver.save(
		ImageTexture.create_from_image(Image.create(2, 6, false, Image.FORMAT_RGBA8)), saved
	)
	var other := _sandbox.write("c.png", "no picture")
	assert_array([paths.texture(picture).get_size(), paths.texture(saved).get_size()]).is_equal(
		[Vector2(8, 4), Vector2(2, 6)]
	)
	# Not a picture, missing, none: null.
	for path: String in [other, _sandbox.root + "missing.png", ""]:
		assert_object(paths.texture(path)).is_null()
	# A missing file is no error: a game asks for pictures it may lack.
	var missing := _sandbox.root + "missing.png"
	await assert_error(func() -> void: paths.texture(missing)).is_success()


func test_a_missing_asset_is_reported_once_per_path() -> void:
	var paths := Paths.new(false)
	var reports: Array[String] = []
	paths.asset_missing.connect(
		func(path: String, requester: String) -> void: reports.append("%s|%s" % [path, requester])
	)
	assert_bool(paths.report_missing("res://a.png", "Bag")).is_true()
	assert_bool(paths.report_missing("res://a.png", "Menu")).is_false()
	assert_bool(paths.report_missing("res://b.png", "Bag")).is_true()
	assert_array(reports).is_equal(["res://a.png|Bag", "res://b.png|Bag"])


func test_player_files_are_redirected_in_test_mode() -> void:
	assert_str(Paths.new(false).user_file("save_1.json")).is_equal("user://save_1.json")
	assert_str(Paths.new(true).user_file("save_1.json")).is_equal("user://test_save_1.json")
