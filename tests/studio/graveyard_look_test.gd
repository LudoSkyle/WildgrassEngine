extends GdUnitTestSuite

# Studio's look of the Nuzlocke mode's graveyard (feature 33): the Hall of
# Fame's black background and text window, the words white with no shadow.

const World := preload("res://tests/support/battle_screen_world.gd")
const Screen := preload("res://addons/wildgrass/studio/look/studio_graveyard_screen.gd")
const SCENE := "res://addons/wildgrass/studio/look/studio_graveyard_screen.tscn"

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var interface := _world.sandbox.root + "graphics/interface/"
	DirAccess.make_dir_recursive_absolute(interface + "hall_of_fame")
	var black := Image.create(320, 240, false, Image.FORMAT_RGBA8)
	black.save_png(interface + Screen.BACKGROUND + ".png")
	Image.create(300, 28, false, Image.FORMAT_RGBA8).save_png(interface + Screen.WINDOW + ".png")
	_world.sandbox.write_json("config/look.json", {"interface_folder": interface})
	_world.screens.register(&"graveyard", SCENE)
	_world.services.nuzlocke.config().on_flag = "switch_16"
	_world.story.set_flag(&"switch_16")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_studio_s_graveyard_draws_the_hall_of_fame_s_background_and_windows() -> void:
	_world.services.nuzlocke.graveyard.assign([_world.make(&"flamon", [&"tackle"], 5)])
	var screen := _world.screens.open(&"graveyard") as WgStudioGraveyardScreen
	assert_object(screen).is_not_null()
	var background := screen.get_node(^"Background") as TextureRect
	assert_vector(background.texture.get_size()).is_equal(Vector2(320, 240))
	var windows := screen.get_node(screen.parade).get_children().filter(
		func(each: Node) -> bool: return each.get_child_count() > 0
	)
	assert_int(windows.size()).is_equal(1)
	var window := windows[0] as TextureRect
	assert_vector(window.texture.get_size()).is_equal(Vector2(300, 28))
	var words := window.get_node(screen.text_label) as Label
	assert_str(words.text).is_equal("In memory of: Flamon")
	assert_object(words.get_theme_color(&"font_color")).is_equal(Color.WHITE)
	assert_float(words.get_theme_color(&"font_shadow_color").a).is_equal(0.0)
	assert_vector(window.position).is_equal(Vector2(320, 80))
	assert_float(screen.crossfade).is_greater(0.0)
