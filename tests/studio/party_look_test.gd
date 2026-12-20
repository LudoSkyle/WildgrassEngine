extends GdUnitTestSuite

# Studio's party screen (feature 27): the engine's party screen drawn as the
# reference draws it; pictures made by the test, their sizes Studio's.

const World := preload("res://tests/support/walking_world.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _folder := ""
var _names := Translation.new()


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["team/win_txt", 241, 23],
		["team/select_button", 122, 22],
		["team/but_partyen", 131, 336],
		["team/but_party", 130, 336],
		["team/frameen", 320, 28],
		["team/cursors", 132, 117],
		["team/hpbars", 53, 16],
		["team/item", 8, 10],
		["team/but_object", 120, 34],
		["statutsen", 25, 100],
		["battlebar_gender", 21, 10],
		["team/dark1", 320, 240],
		["team/dark2", 322, 240],
		["team/dark3", 320, 240],
	]:
		var path := _folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	Image.create(16, 16, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "skins/cursor.png"
	)
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(_world.sandbox.root + "skins/_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": _folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	_world.screens.set_scene(
		&"party", "res://addons/wildgrass/studio/look/studio_party_screen.tscn"
	)
	_names.locale = "en"
	_names.add_message("test.species.pichu", "Pichu")
	TranslationServer.add_translation(_names)
	var species := WgSpecies.new()
	species.id = &"pichu"
	species.name = "test.species.pichu"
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
	form.abilities.assign([&"static"])
	form.female_rate = -1.0
	form.pictures[&"icon"] = ImageTexture.create_from_image(
		Image.create(64, 32, false, Image.FORMAT_RGBA8)
	)
	species.forms.append(form)
	_world.species.register(species)
	var tackle := WgMove.new()
	tackle.id = &"tackle"
	tackle.name = "Tackle"
	tackle.pp = 35
	_world.moves.register(tackle)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.name = "Potion"
	potion.pocket = &"medicine"
	_world.items.register(potion)


func after_test() -> void:
	StudioWords.remove()
	TranslationServer.remove_translation(_names)
	_world.root.free()
	_world.cleanup()


func _party(count: int) -> void:
	for at in count:
		_world.party.add(_world.pokemon.make(&"pichu", 12, {"moves": [&"tackle"]}))


func _open(mode: StringName = &"menu", more := {}) -> WgStudioPartyScreen:
	var args := {"mode": mode}
	args.merge(more, true)
	return _world.screens.open(&"party", args) as WgStudioPartyScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	# Any crossfade over: the key reaches the screen, one it starts ends.
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)
	_world.screens.advance(1.0)


## The choices' first wait gone by, as the reference waits before taking a
## key; `rest`: the rest after a move instead.
func _waited(screen: Node, rest := false) -> void:
	var frame := screen.get("_frame") as _Frame
	frame.advance(_Frame.CHOICE_REST if rest else _Frame.CHOICE_WAIT)


func _place(screen: WgStudioPartyScreen, at: int) -> WgStudioPartyPlace:
	return screen.get_node("Places").get_child(at) as WgStudioPartyPlace


func _fill(written: Node) -> Color:
	return (written as Label).get_theme_color(&"font_color")


func _region(node: Node) -> Rect2:
	return ((node as TextureRect).texture as AtlasTexture).region


func test_six_places_in_two_columns_the_right_one_lower() -> void:
	_party(6)
	var screen := _open()
	var places := screen.get_node("Places").get_children().map(
		func(place: Control) -> Vector2: return place.position
	)
	assert_array(places).is_equal(
		[
			Vector2(15, 7),
			Vector2(175, 31),
			Vector2(15, 71),
			Vector2(175, 95),
			Vector2(15, 135),
			Vector2(175, 159)
		]
	)
	assert_object(_place(screen, 0)).is_instanceof(WgStudioPartyPlace)
	assert_that(_place(screen, 0).size).is_equal(Vector2(131, 52))
	# The header above the places, the key bar at the bottom.
	var order := screen.get_children().map(func(child: Node) -> String: return child.name)
	assert_int(order.find("Header")).is_greater(order.find("Places"))
	assert_that((screen.get_node("Keys") as Control).position).is_equal(Vector2(0, 214))


func test_a_place_shows_its_pokemon_as_the_reference() -> void:
	_party(1)
	var pichu := _world.party.at(0)
	pichu.gender = WgPokemon.Gender.FEMALE
	pichu.status = &"burn"
	pichu.held_item = &"potion"
	pichu.hp = pichu.max_hp() / 2
	var place := _place(_open(), 0)
	place.refresh()
	assert_that(_region(place.get_node("Background"))).is_equal(Rect2(0, 0, 131, 56))
	assert_str((place.get_node("Name") as Label).text).is_equal("Pichu")
	# Its box at (35, 10), 16 high (no font here: its ascent taken as its size).
	assert_that((place.get_node("Name") as Control).position).is_equal(Vector2(35, 9))
	assert_that((place.get_node("Held") as Control).position).is_equal(Vector2(108, 24))
	assert_that(_region(place.get_node("Gender"))).is_equal(Rect2(14, 0, 7, 10))
	assert_bool((place.get_node("Held") as CanvasItem).visible).is_true()
	# The level in the font's own figures, the "Lv" the background's.
	assert_str((place.get_node("Level") as Label).text).is_equal("┤╡")
	assert_that(_region(place.get_node("Status"))).is_equal(Rect2(0, 30, 25, 10))
	assert_str((place.get_node("Hp") as Label).text).is_equal(
		"%d / %d" % [pichu.hp, pichu.max_hp()]
	)
	# Half: the yellow row, half the bar.
	var width := ceilf(53 * float(pichu.hp) / pichu.max_hp())
	assert_that(_region(place.get_node("Bar/Fill"))).is_equal(Rect2(0, 8, width, 4))
	assert_float((place.get_node("Bar/Fill") as Control).size.x).is_equal(width)
	assert_that((place.get_node("Bar") as Control).position).is_equal(Vector2(49, 27))


func test_a_fainted_one_and_an_egg_have_their_own_backgrounds() -> void:
	_party(2)
	_world.party.at(0).hp = 0
	_world.party.at(1).steps_left = 100
	_world.party.at(1).status = &"burn"
	var screen := _open()
	assert_that(_region(_place(screen, 0).get_node("Background"))).is_equal(Rect2(0, 112, 131, 56))
	var egg := _place(screen, 1)
	assert_that(_region(egg.get_node("Background"))).is_equal(Rect2(0, 224, 131, 56))
	for hidden: String in ["Gender", "Level", "Status", "Bar", "Hp"]:
		(
			assert_bool((egg.get_node(hidden) as CanvasItem).visible)
			. override_failure_message(hidden)
			. is_false()
		)


func test_the_cursor_marks_the_place_its_two_drawings_a_second_each() -> void:
	_party(3)
	var screen := _open()
	var mark := screen.get_node("Mark") as TextureRect
	assert_that(mark.position).is_equal(Vector2(18, 10))
	_press("ui_right")
	assert_that(mark.position).is_equal(Vector2(178, 34))
	assert_that(_region(mark)).is_equal(Rect2(0, 0, 132, 52))
	screen._process(1.0)
	assert_that(_region(mark)).is_equal(Rect2(0, 64, 132, 52))


func test_asking_darkens_all_but_the_place_its_choices_by_the_place() -> void:
	_party(2)
	var screen := _open()
	_press("ui_accept")
	var dark := screen.get_node("Dark") as TextureRect
	# The first place's: team/dark1.
	assert_that(_region(dark)).is_equal(Rect2(0, 0, 320, 214))
	for frame in 8:
		screen._process(1.0 / 60.0)
	assert_float(screen.dark).is_equal(1.0)
	assert_str((screen.get_node("Line/Text") as Label).text).is_equal("Do what with Pichu?")
	var choices := screen.get_node("Choices") as Control
	# By the place, at +53, +32.
	assert_that(choices.position).is_equal(Vector2(15 + 53, 7 + 32))
	_waited(screen)
	_press("ui_cancel")
	await get_tree().process_frame
	assert_int(screen.choice).is_equal(-1)
	for frame in 8:
		screen._process(1.0 / 60.0)
	assert_bool(dark.visible).is_false()
	# The second's: team/dark2 (wider in this test).
	_press("ui_right")
	_press("ui_accept")
	assert_float(_region(dark).size.x).is_equal(322.0)


func test_the_mouse_reaches_a_place_through_its_pictures_and_its_mark_a_click_asks() -> void:
	_party(3)
	var screen := _open()
	_world.screens.advance(1.0)
	Mouse.move_onto(_place(screen, 2))
	assert_int(screen.index).is_equal(2)
	assert_that((screen.get_node("Mark") as Control).position).is_equal(
		_place(screen, 2).position + WgStudioPartyScreen.CURSOR_AT
	)
	# Under the mark, the place still takes the click.
	Mouse.press_on(_place(screen, 2))
	assert_int(screen.index).is_equal(2)
	assert_str((screen.get_node("Line/Text") as Label).text).is_equal("Do what with Pichu?")


func test_the_right_column_s_choices_stay_on_the_screen_and_above_the_bar() -> void:
	_party(6)
	var screen := _open()
	_press("ui_left")
	_press("ui_accept")
	var choices := screen.get_node("Choices") as Control
	assert_float(choices.position.x + choices.size.x).is_less_equal(320.0)
	assert_float(choices.position.y + choices.size.y).is_less_equal(214.0)
	# The last place's four rows: up three rows, as the reference; a wide
	# window kept within the screen, where the reference lets it go past.
	_waited(screen)
	_press("ui_cancel")
	await get_tree().process_frame
	assert_int(screen.index).is_equal(5)
	assert_that(screen._choices_place(Vector2(120, 4 * 16 + 6))).is_equal(
		Vector2(200, 159 + 32 - 3 * 16)
	)
	# Six rows: up five; fourteen: stopped at the top of the screen.
	assert_that(screen._choices_place(Vector2(40, 6 * 16 + 6))).is_equal(
		Vector2(175 + 53, 159 + 32 - 5 * 16)
	)
	assert_that(screen._choices_place(Vector2(40, 14 * 16 + 6))).is_equal(Vector2(175 + 53, 0))
	# Room enough: right by the place.
	_press("ui_right")
	assert_int(screen.index).is_equal(0)
	assert_that(screen._choices_place(Vector2(40, 2 * 16 + 6))).is_equal(Vector2(15 + 53, 7 + 32))


func test_a_mode_s_question_on_the_bottom_line_and_the_key_words() -> void:
	_party(2)
	var words := func(screen: WgStudioPartyScreen) -> Array:
		return range(4).map(
			func(at: int) -> String:
				return (screen.get_node("Keys/Key%d" % at).get_child(1) as Label).text
		)
	var screen := _open()
	assert_bool((screen.get_node("Line") as CanvasItem).visible).is_false()
	assert_array(words.call(screen)).is_equal([": infos", ": sw. Pkmn", ": sw. item", ": cancel"])
	_press("ui_cancel")
	var team := _open(&"team", {"count": 1})
	assert_str((team.get_node("Line/Text") as Label).text).is_equal("Choose a Pokémon.")
	assert_array(words.call(team)).is_equal([": infos", ": sw. Pkmn", ": sw. item", ": confirm"])
	assert_bool((team.get_node("Keys/Key0") as CanvasItem).visible).is_false()


func test_notes_in_the_item_frame_in_their_colors() -> void:
	_party(2)
	var screen := _open()
	var place := _place(screen, 0)
	place.show_note("ABLE!", &"able")
	assert_bool((place.get_node("ItemFrame") as CanvasItem).visible).is_true()
	assert_that(_region(place.get_node("ItemFrame"))).is_equal(Rect2(0, 0, 120, 17))
	var note := place.get_node("Item") as Label
	assert_str(note.text).is_equal("ABLE!")
	place.picked = true
	assert_that(_region(place.get_node("ItemFrame"))).is_equal(Rect2(0, 17, 120, 17))
	assert_that(_region(place.get_node("Background"))).is_equal(Rect2(0, 56, 131, 56))
	place.show_item(false)
	assert_bool((place.get_node("ItemFrame") as CanvasItem).visible).is_false()


## The shadow's colours of `written`: its own, then each copy's.
func _shadows(written: Node) -> Array[Color]:
	var shadows: Array[Color] = [(written as Label).get_theme_color(&"font_shadow_color")]
	for copy: Node in written.get_children():
		var material := (copy as CanvasItem).material as ShaderMaterial
		if material != null:
			shadows.append(material.get_shader_parameter(&"shadow"))
	return shadows


func test_a_note_s_color_by_its_kind_and_the_item_s_after_it() -> void:
	_party(1)
	var screen := _open()
	var place := _place(screen, 0)
	var note := place.get_node("Item")
	# Each kind its colour; a TM's move known, 3, as the reference's.
	for kind: Array in [
		["ABLE!", &"able", 1],
		["NOT ABLE!", &"unable", 2],
		["BANNED", &"banned", 2],
		["1st", &"rank", 1],
		["LEARNED", &"learned", 3],
	]:
		place.show_note(kind[0], kind[1])
		var pair := screen._frame.color_pair(kind[2])
		assert_that(_fill(note)).is_equal(pair[0])
		assert_array(_shadows(note)).is_equal([pair[1], pair[1], pair[1]])
	# The held item's name: color 0 again.
	place.show_item(true)
	var plain := screen._frame.color_pair(0)
	assert_that(_fill(note)).is_equal(plain[0])
	assert_array(_shadows(note)).is_equal([plain[1], plain[1], plain[1]])


func test_pictures_are_found_as_the_reference_finds_them_in_the_game_s_language() -> void:
	_party(1)
	var locale := TranslationServer.get_locale()
	TranslationServer.set_locale("fr")
	# No but_partyfr: but_partyen (131 wide), never but_party (130 wide).
	var screen := _open()
	assert_that(_region(_place(screen, 0).get_node("Background"))).is_equal(Rect2(0, 0, 131, 56))
	_press("ui_cancel")
	# A French one first (129 wide); the look's pictures forgotten, since
	# each is read once.
	Image.create(129, 336, false, Image.FORMAT_RGBA8).save_png(_folder + "team/but_partyfr.png")
	(_world.config.get_config(&"look") as WgStudioLookConfig).built.clear()
	screen = _open()
	TranslationServer.set_locale(locale)
	assert_that(_region(_place(screen, 0).get_node("Background"))).is_equal(Rect2(0, 0, 129, 56))
	# Without any language's: the plain one.
	assert_object(screen._frame.picture("team/fond")).is_not_null()
	assert_object(screen._frame.picture("team/nothing")).is_null()


func test_the_choices_wait_a_quarter_second_then_rest_after_each_move() -> void:
	_party(2)
	var screen := _open()
	var answers: Array[int] = []
	screen._frame.chosen.connect(func(picked: int) -> void: answers.append(picked))
	_press("ui_accept")
	# The first quarter second: no key taken, the cursor kept.
	_press("ui_down")
	_press("ui_accept")
	_press("ui_cancel")
	assert_int(screen.choice).is_equal(0)
	assert_array(answers).is_empty()
	screen._frame.advance(0.24)
	_press("ui_down")
	assert_int(screen.choice).is_equal(0)
	screen._frame.advance(0.02)
	_press("ui_down")
	assert_int(screen.choice).is_equal(1)
	# A move rests up and down 0.15 s; confirm still taken.
	_press("ui_down")
	assert_int(screen.choice).is_equal(1)
	screen._frame.advance(0.14)
	_press("ui_up")
	assert_int(screen.choice).is_equal(1)
	screen._frame.advance(0.02)
	_press("ui_up")
	assert_int(screen.choice).is_equal(0)
	_press("ui_accept")
	assert_array(answers).is_equal([0])
	await get_tree().process_frame
	# Asked again: the wait again, the rest gone.
	_press("ui_cancel")
	await get_tree().process_frame
	_press("ui_accept")
	_press("ui_down")
	assert_int(screen.choice).is_equal(0)
	screen._frame.advance(0.25)
	_press("ui_down")
	assert_int(screen.choice).is_equal(1)


func test_cancel_answers_the_last_choice_and_the_mode_s_question_comes_back() -> void:
	_party(2)
	var screen := _open(&"team", {"count": 1})
	var answers: Array[int] = []
	screen._frame.chosen.connect(func(picked: int) -> void: answers.append(picked))
	_press("ui_accept")
	var shown := (
		(screen.get_node("Choices") as Node)
		. get_children()
		. filter(func(child: Node) -> bool: return child is Label)
		. size()
	)
	assert_int(shown).is_greater(1)
	_waited(screen)
	_press("ui_cancel")
	await get_tree().process_frame
	assert_array(answers).is_equal([shown - 1])
	assert_str((screen.get_node("Line/Text") as Label).text).is_equal("Choose a Pokémon.")
	assert_bool((screen.get_node("Line") as CanvasItem).visible).is_true()


func test_on_the_menu_and_in_a_battle_no_cancel_choice_the_key_answers_none() -> void:
	_party(2)
	for mode: StringName in [&"menu", &"battle"]:
		var screen := _open(mode)
		var answers: Array[int] = []
		screen._frame.chosen.connect(func(picked: int) -> void: answers.append(picked))
		_press("ui_accept")
		var shown: Array[String] = []
		for child: Node in screen.get_node("Choices").get_children():
			if child is Label:
				shown.append((child as Label).text)
		assert_bool(shown.has("Cancel")).is_false()
		_waited(screen)
		_press("ui_cancel")
		await get_tree().process_frame
		# One past the last: none taken.
		assert_array(answers).is_equal([shown.size()])
		assert_bool(screen.is_closed()).is_false()
		screen.close()


func test_cancel_s_key_is_hidden_when_the_screen_can_t_be_left() -> void:
	_party(2)
	var forced := _open(&"battle", {"out": 0, "leave": false})
	assert_bool((forced.get_node("Keys/Key3") as CanvasItem).visible).is_false()
	forced.close()
	var free := _open(&"battle", {"out": 0})
	assert_bool((free.get_node("Keys/Key3") as CanvasItem).visible).is_true()
	assert_str((free.get_node("Keys/Key3").get_child(1) as Label).text).is_equal(": cancel")


func test_a_text_stands_in_its_box_as_the_reference_writes_it() -> void:
	# Measured on Studio's own pictures: font 0 (13, ascent 10) in boxes of
	# 16 and 23, font 20 (11, ascent 9) in a box of 13.
	assert_float(_Frame.text_top(17, 16, 13, 10)).is_equal(19.0)
	assert_float(_Frame.text_top(0, 23, 13, 10)).is_equal(6.0)
	assert_float(_Frame.text_top(39, 13, 11, 9)).is_equal(40.0)
	assert_float(_Frame.text_top(4, 13, 13, 10)).is_equal(5.0)
	# A long text: a line every 16 for font 0's 13.
	assert_int(_Look.line_gap(16, 10.0, 3.0)).is_equal(3)


func test_each_place_s_text_stands_in_its_box_and_pictures_are_found_once() -> void:
	_party(1)
	_world.party.at(0).held_item = &"potion"
	var screen := _open()
	var place := _place(screen, 0)
	place.show_item(true)
	# No font here: a text's top 2 above its box, and half what its box has
	# more than the font's 13; the HP centred by its ink in 56 from 47 (no
	# ink without its font: half the box).
	var places := {"Level": Vector2(23, 30), "Hp": Vector2(75, 30), "Item": Vector2(12, 32)}
	for path: String in places:
		(
			assert_that((place.get_node(path) as Control).position)
			. override_failure_message(path)
			. is_equal(places[path])
		)
	assert_object(screen._frame.picture("team/fond")).is_same(screen._frame.picture("team/fond"))


func test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing() -> void:
	_party(6)
	_world.party.at(0).status = &"burn"
	_world.party.at(1).held_item = &"potion"
	var services := _world.services
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	look.fonts = {
		"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16},
		"20": {"file": "Small.ttf", "size": 11, "line": 13}
	}
	TranslationServer.set_locale("fr")
	WgStudioPartyScreen._prepare(services)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	# Opened, a place asked about, the cursor on the last.
	var screen := _open()
	_press("ui_left")
	_press("ui_accept")
	assert_dict(look.built).is_equal(built)
	TranslationServer.set_locale("en")


## A click on key button `at` of `screen`, any crossfade over first.
func _click_key(screen: Node, at: int) -> void:
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Keys/Key%d" % at) as Control)


func test_a_click_on_cancel_s_key_button_leaves_the_party() -> void:
	_party(2)
	var screen := _open()
	_click_key(screen, 3)
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()
