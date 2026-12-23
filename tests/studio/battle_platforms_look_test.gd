extends GdUnitTestSuite

# The platforms under a battle's Pokémon in Studio's look (feature 33):
# pictures of their own over the background, named after it, each side's
# moved as the game asks, sliding in with the opening's pictures.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Platforms := preload("res://addons/wildgrass/studio/look/studio_battle_platforms.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const Intro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")

const FOE := Vector2i(128, 64)
const PLAYER := Vector2i(256, 32)

var _world: World
var _look: WgStudioLookConfig


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)
	_look = Look.config_of(_world.config)
	_look.battle_platforms = true
	_world.services.daytime.forced_hour = 12.0
	_world.map().outside = true


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _files(names: Array) -> void:
	var folder := _world.sandbox.root + "graphics/battlebacks/"
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in names:
		var size := Vector2i(32, 24)
		if name.begins_with("ground_"):
			size = PLAYER if name.ends_with("_back") else FOE
		Image.create(size.x, size.y, false, Image.FORMAT_RGBA8).save_png(folder + name + ".png")


func _file(name: String) -> Texture2D:
	var folder := _look.interface_folder.path_join("../battlebacks").simplify_path()
	return Look.picture(_look, folder, name)


func _chosen(name: String) -> Texture2D:
	var texture := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	texture.resource_path = "res://graphics/battlebacks/%s.png" % name
	return texture


## A wild battle's screen, `places` a side, `given` the event's background.
func _screen(places := 1, given: Texture2D = null) -> WgStudioBattleScreen:
	var own: Array[WgPokemon] = []
	var foes: Array[WgPokemon] = []
	for _place in places:
		own.append(_world.make(&"plainmon", [&"tackle"], 30))
		foes.append(_world.make(&"flamon", [&"tackle"], 5))
	_world.add_party(own)
	var battle := _world.battle(own, foes)
	battle.setup.double = places == 2
	return (
		_world.screens.open(&"battle", {"battle": battle, "background": given})
		as WgStudioBattleScreen
	)


func _platforms(screen: WgStudioBattleScreen) -> Platforms:
	return screen.get_node_or_null(^"Platforms") as Platforms


func test_each_side_has_the_picture_named_after_the_background_just_over_it() -> void:
	_files(["back_grass", "ground_grass", "ground_grass_back"])
	var screen := _screen()
	var shown := _platforms(screen)
	assert_object(shown.sides[0].texture).is_same(_file("ground_grass_back"))
	assert_object(shown.sides[1].texture).is_same(_file("ground_grass"))
	assert_int(shown.get_index()).is_equal(screen.get_node(screen.background).get_index() + 1)
	assert_int(shown.get_index()).is_less(screen._picture(0).get_index())
	assert_int(shown.get_index()).is_less(screen._picture(1).get_index())


func test_none_unless_the_look_asks_nor_with_no_picture_nor_no_background() -> void:
	_files(["back_grass"])
	var bare := _platforms(_screen())
	assert_array(bare.sides).is_equal([null, null])
	_files(["ground_forest"])
	# The event's background, not the tag's: its foe's platform alone.
	_files(["back_forest", "ground_grass", "ground_grass_back"])
	var one := _platforms(_screen(1, _chosen("back_forest")))
	assert_object(one.sides[0]).is_null()
	assert_object(one.sides[1].texture).is_same(_file("ground_forest"))
	_look.battle_platforms = false
	assert_object(_platforms(_screen())).is_null()


func test_with_no_background_the_engine_s_own_platforms_stay_alone() -> void:
	_files(["ground_grass", "ground_grass_back"])
	assert_object(_platforms(_screen())).is_null()


func test_its_moment_s_form_first_else_its_own() -> void:
	_files(["back_grass_night", "ground_grass", "ground_grass_night", "ground_grass_back"])
	_world.services.daytime.forced_hour = 0.0
	var shown := _platforms(_screen())
	assert_object(shown.sides[1].texture).is_same(_file("ground_grass_night"))
	assert_object(shown.sides[0].texture).is_same(_file("ground_grass_back"))


func test_they_stand_under_the_pokemon_moved_by_the_look_s_shifts() -> void:
	_files(["back_grass", "ground_grass", "ground_grass_back"])
	var screen := _screen()
	# The player's top 28 over its feet (78, 184), the foe's middle 7 over
	# its own (242, 138).
	assert_vector(Platforms.place(screen, 0, PLAYER)).is_equal(Vector2(-50, 156))
	assert_vector(Platforms.place(screen, 1, FOE)).is_equal(Vector2(178, 99))
	_look.player_platform_shift = Vector2(1, 5)
	_look.foe_platform_shift = Vector2(-2, -4)
	assert_vector(Platforms.place(screen, 0, PLAYER)).is_equal(Vector2(-49, 161))
	assert_vector(Platforms.place(screen, 1, FOE)).is_equal(Vector2(176, 95))


func test_a_double_s_stand_in_the_middle_of_its_two_places() -> void:
	_files(["back_grass", "ground_grass", "ground_grass_back"])
	var screen := _screen(2)
	assert_vector(Platforms.place(screen, 0, PLAYER)).is_equal(Vector2(-40, 156))
	assert_vector(Platforms.place(screen, 1, FOE)).is_equal(Vector2(168, 99))


func test_they_slide_in_with_the_opening_s_pictures_then_stay() -> void:
	_files(["back_grass", "ground_grass", "ground_grass_back"])
	var screen := _screen()
	var shown := _platforms(screen)
	assert_vector(shown.sides[1].position).is_equal(Vector2(178 - Intro.SLIDE_X, 99))
	assert_vector(shown.sides[0].position).is_equal(Vector2(-50 + Intro.SLIDE_X, 156))
	var foe := screen._picture(1)
	var sprites: Array[Sprite2D] = [foe]
	var places: Array[Vector2] = [screen._anchor(1)]
	Intro.slide_sides(screen, sprites, places)
	screen.advance(Intro.SLIDE / 2.0)
	assert_float(shown.sides[1].position.x - 178.0).is_equal_approx(
		foe.position.x - screen._anchor(1).x, 0.01
	)
	assert_float(shown.sides[1].position.x).is_less(178.0)
	screen.advance(Intro.SLIDE)
	assert_vector(shown.sides[1].position).is_equal(Vector2(178, 99))
	assert_vector(shown.sides[0].position).is_equal(Vector2(-50, 156))


func test_on_a_trainer_s_vs_they_are_in_place_from_the_start() -> void:
	_files(["back_grass", "ground_grass", "ground_grass_back"])
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	battle.setup.trainers.assign([WgTrainer.new()])
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgStudioBattleScreen
	assert_vector(_platforms(screen).sides[1].position).is_equal(Vector2(178, 99))
