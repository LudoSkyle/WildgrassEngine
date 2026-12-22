extends GdUnitTestSuite

# Studio's look of the Hall of Fame (feature 49): the reference's pictures
# of `hall_of_fame/`, each type's by its number, the silhouette in the
# reference's colour, the words white with no shadow; the graveyard opened
# in it without its crossfade.

const World := preload("res://tests/support/battle_screen_world.gd")
const Screen := preload("res://addons/wildgrass/studio/look/studio_hall_of_fame_screen.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const SCENE := "res://addons/wildgrass/studio/look/studio_hall_of_fame_screen.tscn"
const GRAVEYARD := "res://addons/wildgrass/studio/look/studio_graveyard_screen.tscn"

var _world: World
var _fame: WgHallOfFameService


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	var interface := _world.sandbox.root + "graphics/interface/"
	DirAccess.make_dir_recursive_absolute(interface + "hall_of_fame")
	var sizes := {
		Screen.BACKGROUND: Vector2i(320, 240),
		Screen.TYPE_WINDOW: Vector2i(184, 532),
		Screen.CONGRATS_WINDOW: Vector2i(300, 28),
		Screen.TEXT_WINDOW: Vector2i(300, 27),
		Screen.STARS: Vector2i(66, 15),
		Screen.BALL: Vector2i(458, 456),
		Screen.MALE: Vector2i(96, 96),
		Screen.FEMALE: Vector2i(96, 94),
		"hall_of_fame/2": Vector2i(320, 240),
		"hall_of_fame/10": Vector2i(320, 239),
	}
	for picture: String in sizes:
		var size: Vector2i = sizes[picture]
		Image.create(size.x, size.y, false, Image.FORMAT_RGBA8).save_png(
			interface + picture + ".png"
		)
	_world.sandbox.write_json(
		"config/look.json", {"interface_folder": interface, "type_rows": {"fire": 2, "flying": 10}}
	)
	_world.screens.register(&"hall_of_fame", SCENE)
	_world.screens.register(&"graveyard", GRAVEYARD)
	_fame = _world.services.hall_of_fame
	_world.trainer.boy_id = 123_456_789
	var blaze := _world.make(&"flamon", [&"tackle"], 50)
	blaze.nickname = "Blaze"
	_world.add_party([blaze])


func after_test() -> void:
	StudioWords.remove()
	_world.root.free()
	_world.cleanup()


func _size(screen: WgHallOfFameScreen, path: NodePath) -> Vector2:
	var node := screen.get_node(path)
	var texture: Texture2D = null
	if node is TextureRect:
		texture = (node as TextureRect).texture
	elif node is Sprite2D:
		texture = (node as Sprite2D).texture
	return texture.get_size() if texture != null else Vector2.ZERO


func test_studio_s_hall_of_fame_draws_the_reference_s_pictures() -> void:
	_fame.register()
	var screen := _world.screens.open(&"hall_of_fame") as WgStudioHallOfFameScreen
	assert_object(screen).is_not_null()
	assert_vector(_size(screen, ^"Background")).is_equal(Vector2(320, 240))
	assert_vector(_size(screen, screen.type_front)).is_equal(Vector2(320, 240))
	assert_vector(_size(screen, screen.type_echo)).is_equal(Vector2(320, 240))
	assert_object((screen.get_node(screen.type_front) as TextureRect).self_modulate).is_equal(
		Color.WHITE
	)
	for box: NodePath in [screen.welcome_box, screen.name_box]:
		var window := (screen.get_node(box) as TextureRect).texture as AtlasTexture
		assert_object(window.region).is_equal(Rect2(0, 56, 184, 28))
	assert_bool((screen.get_node(screen.name_box) as TextureRect).flip_h).is_true()
	var fill := (screen.get_node(screen.silhouette) as Sprite2D).material as ShaderMaterial
	assert_object(fill.get_shader_parameter(&"fill")).is_equal(Color8(224, 56, 24))
	assert_vector(_size(screen, screen.champion_box)).is_equal(Vector2(300, 28))
	assert_vector(_size(screen, screen.info_box)).is_equal(Vector2(300, 27))
	assert_vector(_size(screen, screen.ball)).is_equal(Vector2(458, 456))
	assert_vector(_size(screen, screen.trainer)).is_equal(Vector2(96, 96))
	var star := screen.get_node(screen.stars).get_child(0) as Sprite2D
	assert_vector(star.texture.get_size()).is_equal(Vector2(66, 15))
	var words := screen.get_node(screen.info_id_label) as Label
	assert_str(words.text).is_equal("ID No.: 56789")
	assert_object(words.get_theme_color(&"font_color")).is_equal(Color.WHITE)
	assert_float(words.get_theme_color(&"font_shadow_color").a).is_equal(0.0)
	assert_float(screen.crossfade).is_greater(0.0)


func test_a_girl_shows_the_female_picture_and_a_flying_one_its_own_number() -> void:
	_world.trainer.girl = true
	_world.party.at(0).species = &"birdmon"
	_world.party.at(0).form = 0
	_fame.register()
	var screen := _world.screens.open(&"hall_of_fame") as WgStudioHallOfFameScreen
	assert_vector(_size(screen, screen.trainer)).is_equal(Vector2(96, 94))
	assert_vector(_size(screen, screen.type_front)).is_equal(Vector2(320, 239))
	var window := (screen.get_node(screen.welcome_box) as TextureRect).texture as AtlasTexture
	assert_object(window.region).is_equal(Rect2(0, 280, 184, 28))
	assert_int(screen.type_number(&"ghost")).is_equal(0)
	assert_object(screen._type_picture(&"ghost")).is_null()


func test_the_graveyard_opens_and_closes_in_it_without_a_crossfade() -> void:
	var nuzlocke := _world.services.nuzlocke
	nuzlocke.config().on_flag = "switch_16"
	_world.story.set_flag(&"switch_16")
	nuzlocke.graveyard.assign([_world.make(&"leafmon", [&"tackle"], 9)])
	_fame.register()
	var screen := _world.screens.open(&"hall_of_fame") as WgStudioHallOfFameScreen
	_world.screens.advance(1.0)
	screen.advance(screen.team_length())
	var graveyard := _world.screens.top() as WgGraveyardScreen
	assert_object(graveyard).is_not_null()
	assert_bool(_world.screens.is_crossfading()).is_false()
	graveyard.advance(graveyard.length())
	assert_bool(_world.screens.is_crossfading()).is_false()
	assert_bool(graveyard.is_closed()).is_true()
	assert_str(str(screen.phase)).is_equal("champion")
