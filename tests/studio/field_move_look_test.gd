extends GdUnitTestSuite

# Studio's look of the field move bar (feature 36): its bands fading in one
# after the other, the player handing its Pokémon over, the strobes, the
# front picture crossing where the reference moves it, and the fading out.

const World := preload("res://tests/support/walking_world.gd")
const Screen := preload("res://addons/wildgrass/studio/look/studio_field_move_screen.gd")
const StudioMapConfigs := preload("res://addons/wildgrass/studio/studio_map_configs.gd")
const StudioLook := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const SCENE := "res://addons/wildgrass/studio/look/studio_field_move_screen.tscn"

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(8, 8))
	_world.trainer.reset()
	_world.pokemon.reset()
	var interface := _world.sandbox.root + "graphics/interface/"
	DirAccess.make_dir_recursive_absolute(interface + "transitions")
	for picture: String in Screen.BANDS:
		Image.create(320, 240, false, Image.FORMAT_RGBA8).save_png(interface + picture + ".png")
	Image.create(640, 240, false, Image.FORMAT_RGBA8).save_png(interface + Screen.STROBES + ".png")
	_world.sandbox.write_json("config/look.json", {"interface_folder": interface})
	var species := WgSpecies.new()
	species.id = &"seel"
	species.name = "Seel"
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 40,
			&"attack": 40,
			&"defense": 40,
			&"speed": 40,
			&"special_attack": 40,
			&"special_defense": 40
		}
	)
	form.abilities.assign([&"thick_fat"])
	form.female_rate = -1.0
	form.front_offset_y = 4
	form.pictures[&"front"] = ImageTexture.create_from_image(
		Image.create(80, 60, false, Image.FORMAT_RGBA8)
	)
	species.forms.append(form)
	_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.party.add(_world.pokemon.make(&"seel", 20, {"nature": &"hardy"}))
	_world.screens.register(&"field_move", SCENE)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Sheets of 4 × 4 cells of 32 × 48, each cell its own colour, the boy's
## red, the girl's blue.
func _look() -> WgPlayerLook:
	var look := WgPlayerLook.new()
	for who: Array in [["boy", Color.RED], ["girl", Color.BLUE]]:
		var image := Image.create(128, 192, false, Image.FORMAT_RGBA8)
		image.fill_rect(Rect2i(96, 96, 32, 48), who[1])
		var sheets: Dictionary[StringName, Texture2D] = {
			&"pokecenter": ImageTexture.create_from_image(image)
		}
		look.set(who[0], sheets)
	return look


func _open() -> Screen:
	var screen := _world.screens.open(&"field_move", {"pokemon": _world.party.at(0)}) as Screen
	screen.set_process(false)
	return screen


func _alpha(screen: Screen, node: String) -> float:
	return (screen.get_node(node) as CanvasItem).modulate.a


func test_the_bands_fade_in_one_after_the_other_then_the_player_then_the_strobes() -> void:
	var screen := _open()
	assert_float(screen.length()).is_equal_approx(2.84, 0.0001)
	screen.draw_at(0.005)
	assert_float(_alpha(screen, "Band1")).is_equal(0.0)
	screen.draw_at(0.035)
	(
		assert_array(
			[
				_alpha(screen, "Band1"),
				_alpha(screen, "Band2"),
				_alpha(screen, "Band4"),
				_alpha(screen, "Character")
			]
		)
		. is_equal([1.0, 1.0, 0.0, 0.0])
	)
	assert_float(_alpha(screen, "Band3")).is_equal_approx(0.5, 0.0001)
	screen.draw_at(0.08)
	assert_float(_alpha(screen, "Band5")).is_equal(1.0)
	assert_float(_alpha(screen, "Character")).is_equal_approx(0.5, 0.0001)
	assert_float(_alpha(screen, "Strobes")).is_equal(0.0)
	assert_bool((screen.get_node("Picture") as Control).visible).is_false()
	screen.draw_at(0.1)
	assert_array([_alpha(screen, "Character"), _alpha(screen, "Strobes")]).is_equal([1.0, 1.0])
	# The strobes scroll from -320 to 0 each half second.
	var strobes := screen.get_node("Strobes") as Control
	assert_float(strobes.position.x).is_equal_approx(-320.0, 0.001)
	screen.draw_at(0.35)
	assert_float(strobes.position.x).is_equal_approx(-160.0, 0.001)
	screen.draw_at(0.6)
	assert_float(strobes.position.x).is_equal_approx(-320.0, 0.001)


func test_the_picture_s_foot_crosses_from_416_to_160_then_minus_96_at_168() -> void:
	var screen := _open()
	var shown := screen.get_node("Picture") as Control
	assert_that(shown.size).is_equal(Vector2(80, 60))
	screen.draw_at(0.1)
	# Its foot's middle; the picture over it, lifted by its front offset.
	assert_that(shown.position).is_equal(Vector2(416 - 40, 168 - 60 - 4))
	assert_bool(shown.visible).is_true()
	assert_that(screen.foot_at(0.6)).is_equal(
		Vector2(416, 168).lerp(Vector2(160, 168), Screen.smooth(0.5))
	)
	screen.draw_at(1.1)
	assert_that(shown.position).is_equal(Vector2(160 - 40, 104))
	screen.draw_at(1.61)
	assert_that(shown.position).is_equal(Vector2(120, 104))
	screen.draw_at(2.61 - 0.0001)
	assert_float(shown.position.x).is_equal_approx(-96.0 - 40.0, 0.01)
	screen.draw_at(2.62)
	assert_bool(shown.visible).is_false()
	# Opened again for a smaller picture: its size.
	screen.close()
	_world.party.at(0).form_data().pictures[&"front"] = ImageTexture.create_from_image(
		Image.create(40, 40, false, Image.FORMAT_RGBA8)
	)
	shown = _open().get_node("Picture") as Control
	assert_that(shown.size).is_equal(Vector2(40, 40))
	# The reference's easing: slow out, slow in.
	assert_array([Screen.smooth(0.0), Screen.smooth(1.0), Screen.smooth(2.0)]).is_equal(
		[0.0, 1.0, 1.0]
	)
	assert_float(Screen.smooth(0.5)).is_equal_approx(
		1.0 - pow(cos(PI / 2.0 * pow(0.5, 1.5)), 5.0), 0.0001
	)


func test_it_fades_out_the_strobes_the_player_then_the_bands_last_to_first() -> void:
	var screen := _open()
	screen.draw_at(2.625)
	assert_float(_alpha(screen, "Strobes")).is_equal_approx(0.5, 0.0001)
	assert_float(_alpha(screen, "Character")).is_equal(1.0)
	screen.draw_at(2.635)
	assert_float(_alpha(screen, "Strobes")).is_equal(0.0)
	assert_float(_alpha(screen, "Character")).is_equal_approx(0.5, 0.0001)
	screen.draw_at(2.66)
	assert_float(_alpha(screen, "Band5")).is_equal_approx(0.5, 0.0001)
	assert_float(_alpha(screen, "Band4")).is_equal(1.0)
	screen.draw_at(2.82)
	assert_array([_alpha(screen, "Band5"), _alpha(screen, "Band2")]).is_equal([0.0, 0.0])
	assert_float(_alpha(screen, "Band1")).is_equal_approx(0.5, 0.0001)
	screen.advance(3.0)
	assert_bool(screen.is_closed()).is_true()


func test_the_player_hands_its_pokemon_over_from_its_look_s_pokecenter_sheet() -> void:
	var looks := _world.services.player_look
	var screen := _open()
	assert_object((screen.get_node("Character") as TextureRect).texture).is_null()
	screen.close()
	# A look without its pokecenter sheet: none either.
	var walking := WgPlayerLook.new()
	walking.boy[&"walk"] = ImageTexture.create_from_image(
		Image.create(128, 192, false, Image.FORMAT_RGBA8)
	)
	looks.set_look(walking)
	screen = _open()
	assert_object((screen.get_node("Character") as TextureRect).texture).is_null()
	screen.close()
	looks.set_look(_look())
	for girl: bool in [false, true]:
		_world.trainer.girl = girl
		screen = _open()
		var character := screen.get_node("Character") as TextureRect
		assert_that(character.position).is_equal(Vector2(145, 102))
		assert_that(character.size).is_equal(Vector2(32, 48))
		var cell := character.texture.get_image()
		assert_that(cell.get_pixel(0, 0)).is_equal(Color.BLUE if girl else Color.RED)
		screen.close()


func test_the_pictures_are_the_look_s_read_as_the_game_starts_and_the_import_copies_them() -> void:
	Screen._prepare(_world.services)
	var built := StudioLook.config_of(_world.config).built
	(
		assert_int(
			(
				built
				. keys()
				. filter(func(key: String) -> bool: return key.contains("hidden_move"))
				. size()
			)
		)
		. is_equal(6)
	)
	var screen := _open()
	for at in 5:
		var band := screen.get_node("Band%d" % (at + 1)) as TextureRect
		assert_that(band.texture.get_size()).is_equal(Vector2(320, 240))
	var strobes := screen.get_node("Strobes") as TextureRect
	assert_that(strobes.texture.get_size()).is_equal(Vector2(640, 240))
	for picture: String in Screen.BANDS + [Screen.STROBES]:
		assert_str(StudioMapConfigs.INTERFACE_PICTURES.get(picture, "")).is_equal(picture)
