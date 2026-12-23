extends GdUnitTestSuite

# Studio's battle background (feature 33, step 9), picked as the
# reference's: the event's, then the system tag's under the player, each
# first in its moment's and its foe trainers' forms; the first the game has,
# its GIF played if it has one.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Background := preload("res://addons/wildgrass/studio/look/studio_battle_background.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const Writer := preload("res://tests/support/gif_writer.gd")

var _world: World
## The trainers' pictures, one each: a path is a picture's only.
var _pictures: Dictionary[String, Texture2D] = {}


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)
	# Noon: no day and night flag, the hour gives the forms.
	_world.services.daytime.forced_hour = 12.0


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The game's battle backgrounds `names`, each its own picture.
func _backs(names: Array) -> void:
	var folder := _world.sandbox.root + "graphics/battlebacks/"
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in names:
		Image.create(32, 24, false, Image.FORMAT_RGBA8).save_png(folder + name + ".png")


## The game's battle background `name` as a GIF: a red frame shown 0.1 s,
## a green one 0.2 s.
func _gif(name: String) -> void:
	var folder := _world.sandbox.root + "graphics/battlebacks/"
	DirAccess.make_dir_recursive_absolute(folder)
	var whole := Rect2i(0, 0, 4, 2)
	var bytes := (
		Writer
		. gif(
			Vector2i(4, 2),
			[Color.RED, Color(0, 1, 0)],
			[
				{"rect": whole, "indices": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0]), "delay": 10},
				{"rect": whole, "indices": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1]), "delay": 20},
			]
		)
	)
	var file := FileAccess.open(folder + name + ".gif", FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


## The player on a map outside or not, on a cell of system tag `tag`.
func _stand(tag: String, outside: bool) -> void:
	var map := _world.map()
	map.outside = outside
	var player := _world.walker(Vector2i(2, 2))
	_world.maps.traveller = player
	var tiles := FakeTiles.new(_world.logger, _world.config, _world.hooks, _world.maps)
	tiles.tags[player.cell] = tag
	_world.walkers.tiles = tiles


## A picture as an event chose it: a file of the game's battle backgrounds.
func _chosen(name: String) -> Texture2D:
	var texture := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	texture.resource_path = "res://graphics/battlebacks/%s.png" % name
	return texture


## The background a wild battle opens on, `given` the event's or the map's.
func _shown(given: Texture2D = null) -> Texture2D:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "background": given})
		as WgStudioBattleScreen
	)
	return (screen.get_node(screen.background) as TextureRect).texture


## The game's picture `name`, as the screen reads it.
func _back(name: String) -> Texture2D:
	var look := Background._Look.config_of(_world.config)
	return Background._Look.picture(
		look, look.interface_folder.path_join("../battlebacks").simplify_path(), name
	)


func _trainer(picture: String) -> WgTrainer:
	var trainer := WgTrainer.new()
	if not picture.is_empty():
		if not _pictures.has(picture):
			_pictures[picture] = ImageTexture.create_from_image(
				Image.create(8, 8, false, Image.FORMAT_RGBA8)
			)
			_pictures[picture].resource_path = "res://graphics/battlers/%s.png" % picture
		trainer.picture = _pictures[picture]
	return trainer


func test_each_name_first_in_its_moment_s_forms_each_in_the_trainers_then_in_theirs() -> void:
	var bases: Array[String] = ["back_forest", "back_grass"]
	var trainers: Array[String] = ["youngster", "lass"]
	(
		assert_array(Background.names(bases, ["morning", "day"], trainers))
		. is_equal(
			[
				"back_forest_morning_youngster",
				"back_forest_morning_lass",
				"back_forest_day_youngster",
				"back_forest_day_lass",
				"back_forest_morning",
				"back_forest_day",
				"back_forest_youngster",
				"back_forest_lass",
				"back_forest",
				"back_grass_morning_youngster",
				"back_grass_morning_lass",
				"back_grass_day_youngster",
				"back_grass_day_lass",
				"back_grass_morning",
				"back_grass_day",
				"back_grass_youngster",
				"back_grass_lass",
				"back_grass",
			]
		)
	)
	# The event's the tag's too: each once.
	var same: Array[String] = ["back_grass", "back_grass"]
	var none: Array[String] = []
	assert_array(Background.names(same, [], none)).is_equal(["back_grass"])


func test_the_moment_s_forms_by_the_reference_s_switches_outside_with_the_day_and_night_on(
) -> void:
	var story := _world.story
	assert_array(Background.moment_forms(story, true)).is_empty()
	story.set_flag(&"switch_10")
	assert_array(Background.moment_forms(story, true)).is_empty()
	for moment: Array in [
		[&"switch_12", ["night"]],
		[&"switch_14", ["sunset", "night"]],
		[&"switch_11", ["day"]],
		[&"switch_13", ["morning", "day"]],
	]:
		story.set_flag(moment[0])
		assert_array(Background.moment_forms(story, true)).is_equal(moment[1])
	# Inside, none; the day and night off, none.
	assert_array(Background.moment_forms(story, false)).is_empty()
	story.clear_flag(&"switch_10")
	assert_array(Background.moment_forms(story, true)).is_empty()
	assert_array(Background.moment_forms(null, true)).is_empty()


func test_with_no_flag_turning_the_day_and_night_on_the_hour_s_moment_gives_the_forms() -> void:
	var daytime: WgDaytimeService = _world.services.daytime
	var story := _world.story
	for hour: Array in [
		[0.0, ["night"]], [6.5, ["morning", "day"]], [12.0, ["day"]], [19.0, ["sunset", "night"]]
	]:
		daytime.forced_hour = hour[0]
		assert_array(Background.moment_forms(story, true, daytime)).is_equal(hour[1])
	assert_array(Background.moment_forms(story, false, daytime)).is_empty()
	# The reference's switches first.
	story.set_flag(&"switch_10")
	story.set_flag(&"switch_12")
	daytime.forced_hour = 12.0
	assert_array(Background.moment_forms(story, true, daytime)).is_equal(["night"])
	# A flag of the game's, off: none.
	story.clear_flag(&"switch_10")
	daytime.config().on_flag = "switch_10"
	assert_array(Background.moment_forms(story, true, daytime)).is_empty()


func test_at_night_by_the_hour_the_night_s_background() -> void:
	_backs(["back_grass", "back_grass_night"])
	_world.services.daytime.forced_hour = 0.0
	_stand("", true)
	assert_object(_shown()).is_same(_back("back_grass_night"))


func test_the_foe_trainers_forms_their_pictures_names_each_once() -> void:
	var battle := _world.battle([_world.make(&"plainmon", [&"tackle"], 30)], [])
	assert_array(Background.trainer_forms(battle)).is_empty()
	battle.setup.trainers.assign(
		[_trainer("youngster"), _trainer(""), _trainer("lass"), _trainer("youngster")]
	)
	assert_array(Background.trainer_forms(battle)).is_equal(["youngster", "lass"])
	assert_array(Background.trainer_forms(null)).is_empty()


func test_the_tag_s_background_under_the_player_grass_outside_a_building_inside() -> void:
	_backs(["back_cave", "back_grass", "back_building"])
	_stand("cave", true)
	assert_object(_shown()).is_same(_back("back_cave"))
	_world.root.free()
	_world.cleanup()
	before_test()
	_backs(["back_cave", "back_grass", "back_building"])
	_stand("", true)
	assert_object(_shown()).is_same(_back("back_grass"))


func test_inside_with_no_tag_a_building() -> void:
	_backs(["back_grass", "back_building"])
	_stand("", false)
	assert_object(_shown()).is_same(_back("back_building"))


func test_the_event_s_background_first_then_the_tag_s() -> void:
	_backs(["back_forest", "back_grass"])
	_stand("", true)
	assert_object(_shown(_chosen("back_forest"))).is_same(_back("back_forest"))


func test_an_event_s_background_the_game_does_not_have_the_tag_s() -> void:
	_backs(["back_grass"])
	_stand("", true)
	assert_object(_shown(_chosen("back_forest"))).is_same(_back("back_grass"))


func test_the_moment_s_form_first_outside_the_name_itself_inside() -> void:
	_backs(["back_grass", "back_grass_night", "back_building", "back_building_night"])
	_world.story.set_flag(&"switch_10")
	_world.story.set_flag(&"switch_14")
	_stand("", true)
	# The evening: its own form, else the night's.
	assert_object(_shown()).is_same(_back("back_grass_night"))
	_world.root.free()
	_world.cleanup()
	before_test()
	_backs(["back_grass", "back_grass_night", "back_building", "back_building_night"])
	_world.story.set_flag(&"switch_10")
	_world.story.set_flag(&"switch_14")
	_stand("", false)
	assert_object(_shown()).is_same(_back("back_building"))


func test_a_trainer_s_form_first_its_moment_s_before() -> void:
	_backs(["back_grass", "back_grass_youngster", "back_grass_night", "back_grass_night_youngster"])
	_stand("", true)
	var battle := _world.battle([_world.make(&"plainmon", [&"tackle"], 30)], [])
	battle.setup.trainers.assign([_trainer("youngster")])
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var wild := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	var screen := _world.screens.open(&"battle", {"battle": wild}) as WgStudioBattleScreen
	assert_object(Background.picture(screen, battle, null)).is_same(_back("back_grass_youngster"))
	_world.story.set_flag(&"switch_10")
	_world.story.set_flag(&"switch_12")
	assert_object(Background.picture(screen, battle, null)).is_same(
		_back("back_grass_night_youngster")
	)


func test_none_the_game_has_the_background_given_stays_none_the_engine_s() -> void:
	_stand("cave", true)
	var given := _chosen("back_forest")
	assert_object(_shown(given)).is_same(given)
	assert_object(_shown()).is_null()


func test_a_gif_plays_in_the_picture_s_place_each_frame_its_time_round_and_round() -> void:
	_backs(["back_grass"])
	_gif("back_grass")
	_stand("", true)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgStudioBattleScreen
	var shown := (screen.get_node(screen.background) as TextureRect).texture
	assert_object(shown).is_instanceof(Background.Played)
	var played := shown as Background.Played
	assert_object(played.canvas.get_pixel(3, 1)).is_equal(Color.RED)
	var seen: Array[int] = [played.frame]
	# 0.1 s each tick: red for one, green for two, then red again.
	for _tick in 4:
		screen.advance(0.1)
		seen.append(played.frame)
	assert_array(seen).is_equal([0, 1, 1, 0, 1])
	# One frame a tick at most, the time left kept.
	screen.advance(1.0)
	assert_int(played.frame).is_equal(0)
	screen.advance(0.0)
	assert_int(played.frame).is_equal(1)
	# The frame shown is on the picture: green.
	assert_object(played.canvas.get_pixel(3, 1)).is_equal(Color(0, 1, 0))


func test_a_gif_alone_names_a_background_the_one_before_first() -> void:
	_backs(["back_grass"])
	_gif("back_forest")
	_stand("", true)
	var shown := _shown(_chosen("back_forest"))
	assert_object(shown).is_instanceof(Background.Played)
	assert_int((shown as Background.Played).frame).is_equal(0)
	_world.root.free()
	_world.cleanup()
	before_test()
	# The event's picture before the tag's GIF.
	_backs(["back_forest"])
	_gif("back_grass")
	_stand("", true)
	assert_object(_shown(_chosen("back_forest"))).is_same(_back("back_forest"))


func test_the_look_s_import_copies_every_battle_background_its_forms_too() -> void:
	_backs(["back_grass", "back_forest_night"])
	_gif("back_cave")
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	(
		assert_array(Array(DirAccess.get_files_at(_world.sandbox.root + "game/battlebacks/")))
		. contains_exactly_in_any_order(
			["back_grass.png", "back_forest_night.png", "back_cave.gif"]
		)
	)


class FakeTiles:
	extends WgTilesService
	var tags := {}

	func data(cell: Vector2i, _data_name: StringName) -> Variant:
		return tags.get(cell)
