extends GdUnitTestSuite

# The PC's box screen (feature 37), its details panel: the Pokémon under the
# cursor in the box, shown and hidden by its key, followed as the cursor
# moves; keys simulated.

const World := preload("res://tests/support/boxes_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _panel(screen: WgBoxesScreen) -> WgBoxDetails:
	return screen.get_node("Details") as WgBoxDetails


## What the panel's labels say, by name.
func _shown(screen: WgBoxesScreen) -> Dictionary:
	var said := {}
	for node: String in [
		"Number",
		"Species",
		"Name",
		"Gender",
		"Level",
		"Types",
		"Marks",
		"Nature",
		"Ability",
		"Item"
	]:
		said[node] = _world.label(screen, "Details/" + node)
	return said


func _picture(screen: WgBoxesScreen) -> Texture2D:
	return (screen.get_node("Details/Picture") as TextureRect).texture


func test_the_details_key_shows_the_pokemon_under_the_cursor_and_hides_it() -> void:
	_world.fill_party([&"eevee"])
	var pichu := _world.stored(0, 0, &"pichu", {"held": &"potion"})
	pichu.gender = WgPokemon.Gender.MALE
	pichu.ability = &"static"
	var screen := _world.open()
	assert_bool(_panel(screen).visible).is_false()
	_world.press(World.DETAILS_KEY)
	assert_bool(screen.details_shown).is_true()
	assert_bool(_panel(screen).visible).is_true()
	(
		assert_dict(_shown(screen))
		. is_equal(
			{
				"Number": "Dex No. 172",
				"Species": "Pichu",
				"Name": "Pichu",
				"Gender": "♂",
				"Level": "Lv. 10",
				"Types": "Electric",
				"Marks": "",
				"Nature": "Hardy",
				"Ability": "Static",
				"Item": "Potion",
			}
		)
	)
	assert_object(_picture(screen)).is_same(_world.front)
	_world.press(World.DETAILS_KEY)
	assert_bool(screen.details_shown).is_false()
	assert_bool(_panel(screen).visible).is_false()


func test_the_panel_follows_the_cursor_an_empty_place_showing_nothing() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu")
	var ralts := _world.stored(0, 1, &"ralts")
	ralts.nickname = "Kirlia"
	var screen := _world.open()
	_world.press(World.DETAILS_KEY)
	_world.press("ui_right")
	assert_str(_world.label(screen, "Details/Species")).is_equal("Ralts")
	assert_str(_world.label(screen, "Details/Name")).is_equal("Kirlia")
	assert_str(_world.label(screen, "Details/Types")).is_equal("Psychic / Fairy")
	assert_str(_world.label(screen, "Details/Number")).is_equal("Dex No. 028")
	_world.press("ui_right")
	assert_bool(_panel(screen).visible).is_true()
	assert_object(_picture(screen)).is_null()
	for said: String in _shown(screen).values():
		assert_str(said).is_empty()


func test_leaving_the_box_hides_the_panel_and_coming_back_does_not_show_it() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu")
	var screen := _world.open()
	_world.press(World.DETAILS_KEY)
	_world.press("ui_up")
	assert_str(_world.where(screen)).is_equal("name")
	assert_bool(_panel(screen).visible).is_false()
	_world.press("ui_down")
	assert_str(_world.where(screen)).is_equal("box 0")
	assert_bool(screen.details_shown).is_false()
	assert_bool(_panel(screen).visible).is_false()
	_world.press(World.DETAILS_KEY)
	screen.index = 5
	_world.press("ui_right")
	assert_str(_world.where(screen)).is_equal("party 0")
	assert_bool(_panel(screen).visible).is_false()


func test_the_key_buzzes_outside_the_box() -> void:
	_world.fill_party([&"eevee"])
	_world.boxes.config().battle_boxes = 2
	var sounds := _world.sounds()
	var screen := _world.open()
	for zone: WgBoxesScreen.Zone in [WgBoxesScreen.Zone.NAME, WgBoxesScreen.Zone.PARTY]:
		screen.zone = zone
		_world.press(World.DETAILS_KEY)
		assert_bool(screen.details_shown).is_false()
	_world.press(World.VIEW_KEY, 2)
	screen.zone = WgBoxesScreen.Zone.BATTLE
	_world.press(World.DETAILS_KEY)
	assert_bool(screen.details_shown).is_false()
	assert_bool(_panel(screen).visible).is_false()
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer", &"buzzer", &"buzzer"])
	assert_array(_world.loud).is_equal([World.VIEW_KEY, World.VIEW_KEY])


func test_the_screen_opens_with_the_panel_hidden_each_time() -> void:
	_world.fill_party([&"eevee"])
	var screen := _world.open()
	# Hidden, it does nothing each frame.
	assert_bool(_panel(screen).is_processing()).is_false()
	screen.keep_on_close = true
	_world.press(World.DETAILS_KEY)
	assert_bool(_panel(screen).visible).is_true()
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	assert_object(_world.screens.reopen(screen)).is_same(screen)
	assert_bool(screen.details_shown).is_false()
	assert_bool(_panel(screen).visible).is_false()


func test_an_egg_shows_its_picture_and_name_only() -> void:
	_world.fill_party([&"eevee"])
	var egg := _world.stored(0, 0, &"pichu", {"held": &"potion", "egg": 100})
	egg.gender = WgPokemon.Gender.FEMALE
	egg.set_shiny(true)
	egg.ability = &"static"
	egg.pokerus = 0x13
	var screen := _world.open()
	_world.press(World.DETAILS_KEY)
	var said := _shown(screen)
	assert_str(said["Species"]).is_equal("Egg")
	assert_str(said["Name"]).is_equal("Egg")
	said.erase("Species")
	said.erase("Name")
	for empty: String in said.values():
		assert_str(empty).is_empty()
	assert_object(_picture(screen)).is_same(_world.egg_front)


func test_its_marks_say_shiny_pokerus_or_cured() -> void:
	_world.fill_party([&"eevee"])
	var pichu := _world.stored(0, 0, &"pichu")
	pichu.set_shiny(true)
	pichu.pokerus = 0x13
	var cured := _world.stored(0, 1, &"eevee")
	cured.pokerus = 0x10
	var screen := _world.open()
	_world.press(World.DETAILS_KEY)
	assert_str(_world.label(screen, "Details/Marks")).is_equal("★  PKRS")
	_world.press("ui_right")
	assert_str(_world.label(screen, "Details/Marks")).is_equal("PKRS ✓")


func test_a_species_whose_name_says_its_gender_shows_no_sign() -> void:
	_world.sandbox.write_json("config/summary.json", {"gender_in_name": ["pichu"]})
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu").gender = WgPokemon.Gender.FEMALE
	_world.stored(0, 1, &"eevee").gender = WgPokemon.Gender.FEMALE
	var screen := _world.open()
	_world.press(World.DETAILS_KEY)
	assert_str(_world.label(screen, "Details/Gender")).is_empty()
	_world.press("ui_right")
	assert_str(_world.label(screen, "Details/Gender")).is_equal("♀")


func test_the_panel_shows_a_change_under_the_cursor() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu")
	var screen := _world.open()
	_world.press(World.DETAILS_KEY)
	_world.boxes.take(0, 0)
	assert_str(_world.label(screen, "Details/Species")).is_empty()
	_world.stored(0, 0, &"ralts")
	assert_str(_world.label(screen, "Details/Species")).is_equal("Ralts")


func test_without_its_key_the_panel_stays_hidden() -> void:
	_world.boxes.config().actions["details"] = ""
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu")
	var screen := _world.open()
	_world.press(World.DETAILS_KEY)
	assert_bool(screen.details_shown).is_false()
	assert_bool(_panel(screen).visible).is_false()


func test_names_missing_from_the_services_are_left_out_or_shown_as_ids() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu", {"held": &"potion"}).ability = &"static"
	_world.services.types = null
	_world.services.abilities = null
	_world.services.items = null
	var screen := _world.open()
	_world.press(World.DETAILS_KEY)
	assert_str(_world.label(screen, "Details/Types")).is_equal("electric")
	assert_str(_world.label(screen, "Details/Ability")).is_empty()
	assert_str(_world.label(screen, "Details/Item")).is_empty()
	assert_str(_world.label(screen, "Details/Species")).is_equal("Pichu")


func test_a_front_not_read_yet_is_asked_of_godot_s_threads_and_shown_once_read() -> void:
	var asked: Array = []
	_world.boxes.fetch = func(path: String, done: Callable) -> bool:
		asked.append([path, done])
		return true
	_world.species.form(&"pichu").pictures[&"front"] = "pichu_front.png"
	_world.species.form(&"ralts").pictures[&"egg_front"] = "ralts_egg.png"
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu")
	_world.stored(0, 1, &"ralts", {"egg": 100})
	var screen := _world.open()
	_world.press(World.DETAILS_KEY)
	var panel := _panel(screen)
	(
		assert_array(asked.map(func(entry: Array) -> String: return entry[0]))
		. is_equal(["pichu_front.png"])
	)
	assert_object(_picture(screen)).is_null()
	assert_bool(panel.is_processing()).is_true()
	# Asked once, however many frames it waits.
	await get_tree().process_frame
	assert_int(asked.size()).is_equal(1)
	(asked[0][1] as Callable).call(_world.front)
	await get_tree().process_frame
	assert_object(_picture(screen)).is_same(_world.front)
	assert_bool(panel.is_processing()).is_false()
	# An egg's own front; one that cannot be read is left to the form,
	# which reports it.
	_world.press("ui_right")
	assert_str(asked[1][0]).is_equal("ralts_egg.png")
	assert_bool(panel.is_processing()).is_true()
	(asked[1][1] as Callable).call(null)
	await get_tree().process_frame
	assert_bool(panel.is_processing()).is_false()
	assert_object(_picture(screen)).is_null()
