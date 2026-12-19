extends GdUnitTestSuite

# The Nuzlocke mode's graveyard (feature 33): the reference's parade of the
# buried, opened by a script's `show_graveyard()`.

const World := preload("res://tests/support/battle_screen_world.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World
var _nuzlocke: WgNuzlockeService


func before_test() -> void:
	_world = World.new(self)
	_world.screens.register(&"graveyard", "res://addons/wildgrass/battle/graveyard_screen.tscn")
	_nuzlocke = _world.services.nuzlocke
	_nuzlocke.config().on_flag = "switch_16"
	_world.story.set_flag(&"switch_16")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Buries a Flamon called Blaze, then an Aquamon.
func _bury_two() -> Array[WgPokemon]:
	var first := _world.make(&"flamon", [&"tackle"], 5)
	first.nickname = "Blaze"
	var second := _world.make(&"aquamon", [&"tackle"], 5)
	_nuzlocke.graveyard.assign([first, second])
	return [first, second]


func _open() -> WgGraveyardScreen:
	return _world.screens.open(&"graveyard") as WgGraveyardScreen


func test_a_buried_one_s_species_is_named_in_the_language_read() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("species.aquamon.name", "Aquamèche")
	TranslationServer.add_translation(french)
	TranslationServer.set_locale("fr")
	_world.species.find(&"aquamon").name = "species.aquamon.name"
	_bury_two()
	var screen := _open()
	var words := [screen.words_of(0), screen.words_of(1)]
	TranslationServer.set_locale("en")
	TranslationServer.remove_translation(french)
	assert_array(words).is_equal(["In memory of: Blaze", "In memory of: Aquamèche"])


func test_the_graveyard_parades_the_first_buried_first_in_grey_under_its_words() -> void:
	var buried := _bury_two()
	var screen := _open()
	assert_array(screen.buried).is_equal(buried)
	assert_str(screen.words_of(0)).is_equal("In memory of: Blaze")
	assert_str(screen.words_of(1)).is_equal("In memory of: Aquamon")
	var pictures := screen.get_node(screen.parade).get_children().filter(
		func(each: Node) -> bool: return each is TextureRect
	)
	assert_int(pictures.size()).is_equal(2)
	var grey := (pictures[0] as TextureRect).material as ShaderMaterial
	assert_object(grey.get_shader_parameter(&"tone")).is_equal(Vector4(0, 0, 0, 255))
	assert_object((pictures[0] as TextureRect).texture).is_same(buried[0].picture(&"front"))
	var template := screen.get_node(screen.window_template) as Control
	assert_bool(template.visible).is_false()


func test_each_slides_in_one_second_stays_two_and_the_last_leaves_one_second_before_the_end(
) -> void:
	_bury_two()
	var screen := _open()
	assert_float(screen.length()).is_equal(8.0)
	var pictures: Array[TextureRect] = []
	var windows: Array[Control] = []
	for each in screen.get_node(screen.parade).get_children():
		if each is TextureRect:
			pictures.append(each)
		else:
			windows.append(each as Control)
	# At the right, both.
	assert_vector(pictures[0].position).is_equal(Vector2(422, 100))
	assert_vector(windows[0].position).is_equal(Vector2(320, 80))
	assert_vector(pictures[1].position).is_equal(Vector2(422, 100))
	# Half way in: the picture smooth, the window a whole number.
	screen.advance(0.5)
	assert_vector(pictures[0].position).is_equal(Vector2(267, 100))
	assert_vector(windows[0].position).is_equal(Vector2(165, 80))
	screen.advance(0.25)
	assert_float(pictures[0].position.x).is_equal_approx(189.5, 0.0001)
	assert_vector(windows[0].position).is_equal(Vector2(87, 80))
	screen.advance(2.25)
	assert_vector(pictures[0].position).is_equal(Vector2(112, 100))
	assert_vector(windows[0].position).is_equal(Vector2(10, 80))
	# The second comes as the first leaves; the window's x is cut toward 0.
	screen.advance(0.75)
	assert_float(pictures[0].position.x).is_equal_approx(-120.5, 0.0001)
	assert_vector(windows[0].position).is_equal(Vector2(-222, 80))
	assert_float(pictures[1].position.x).is_equal_approx(189.5, 0.0001)
	screen.advance(0.25)
	assert_vector(pictures[0].position).is_equal(Vector2(-198, 100))
	assert_vector(windows[1].position).is_equal(Vector2(10, 80))
	# The last leaves, then a second, then it closes; keys wait meanwhile.
	assert_bool(screen._on_input(InputEventAction.new())).is_true()
	screen.advance(3.0)
	assert_vector(pictures[1].position).is_equal(Vector2(-198, 100))
	assert_bool(screen.is_closed()).is_false()
	screen.advance(0.5)
	assert_bool(screen.is_closed()).is_false()
	screen.advance(0.5)
	assert_bool(screen.is_closed()).is_true()


func test_with_the_mode_off_or_nobody_buried_it_closes_at_once() -> void:
	assert_bool(_open().is_closed()).is_true()
	_bury_two()
	_world.story.clear_flag(&"switch_16")
	assert_bool(_open().is_closed()).is_true()


func test_show_graveyard_shows_it_and_the_list_waits_until_it_closes() -> void:
	_bury_two()
	var ended := []
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	var running := func() -> void:
		await run.run_script("await show_graveyard()")
		ended.append(true)
	running.call()
	await get_tree().process_frame
	var screen := _world.screens.top() as WgGraveyardScreen
	assert_object(screen).is_not_null()
	assert_array(ended).is_empty()
	screen.advance(screen.length())
	for _frame in 3:
		await get_tree().process_frame
	assert_array(ended).is_equal([true])
