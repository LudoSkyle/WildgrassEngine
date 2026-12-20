extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")
const _Centred := preload("res://tests/support/centred_pokedex_screen.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.screens.register(&"pokedex", "res://addons/wildgrass/pokedex/pokedex_screen.tscn")
	_world.screens.register(
		&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn"
	)
	var names: Array[String] = [
		"Bulbasaur",
		"Ivysaur",
		"Venusaur",
		"Charmander",
		"Charmeleon",
		"Charizard",
		"Squirtle",
		"Wartortle",
		"Blastoise",
		"Caterpie",
		"Metapod",
		"Butterfree",
		"Weedle",
		"Kakuna",
		"Beedrill"
	]
	for index in names.size():
		var species := WgSpecies.new()
		species.id = StringName(names[index].to_lower())
		species.number = index + 1
		species.name = names[index]
		species.genus = "Genus %d" % (index + 1)
		species.description = "About %s." % names[index]
		var form := WgSpeciesForm.new()
		form.types.assign([&"grass", &"poison"] if index < 3 else [&"bug"])
		form.height = 0.7
		form.weight = 6.9
		form.pictures = {
			&"front": ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
		}
		species.forms.append(form)
		_world.species.register(species)
	for id: StringName in [&"grass", &"poison"]:
		var type := WgType.new()
		type.id = id
		type.name = String(id).capitalize()
		_world.types.register(type)


func after_test() -> void:
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _open() -> WgPokedexScreen:
	return _world.screens.open(&"pokedex") as WgPokedexScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The cards in view, the one under the cursor in brackets.
func _rows(screen: WgPokedexScreen) -> Array[String]:
	var shown: Array[String] = []
	for card: Button in screen.get_node("List/Rows").get_children():
		if card.visible:
			shown.append(("[%s]" if card.button_pressed else "%s") % card.text)
	return shown


func _entry() -> WgPokedexEntryScreen:
	return _world.screens.top() as WgPokedexEntryScreen


func _label(screen: Node, path: String) -> String:
	return (screen.get_node(path) as Label).text


func test_the_list_stops_at_the_last_species_seen_dashes_for_the_others() -> void:
	_world.pokedex.catch(&"bulbasaur")
	_world.pokedex.see(&"venusaur")
	var screen := _open()
	assert_array(_rows(screen)).is_equal(["[● 001  Bulbasaur]", "   002  -----", "○ 003  Venusaur"])
	assert_str(_label(screen, "Header")).is_equal("National Pokédex   Seen 2   Caught 1")
	assert_str(_label(screen, "Side/Name")).is_equal("Bulbasaur")
	assert_object((screen.get_node("Side/Picture") as TextureRect).texture).is_not_null()
	screen.hide_after_last_seen = false
	screen.refresh()
	assert_int(screen.rows().size()).is_equal(15)


func test_nothing_seen_shows_every_row_in_dashes() -> void:
	var screen := _open()
	assert_int(screen.rows().size()).is_equal(15)
	assert_str(_rows(screen)[0]).is_equal("[   001  -----]")
	assert_str(_label(screen, "Side/Name")).is_empty()
	assert_object((screen.get_node("Side/Picture") as TextureRect).texture).is_null()


func test_up_and_down_go_round_left_and_right_go_ten() -> void:
	_world.pokedex.see(&"beedrill")
	var screen := _open()
	_press("ui_up")
	assert_int(screen.cursor).is_equal(14)
	_press("ui_down")
	assert_int(screen.cursor).is_equal(0)
	_press("ui_right")
	assert_int(screen.cursor).is_equal(10)
	_press("ui_right")
	assert_int(screen.cursor).is_equal(14)
	_press("ui_left")
	assert_int(screen.cursor).is_equal(4)
	_press("ui_left")
	assert_int(screen.cursor).is_equal(0)
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_a_long_list_makes_its_cards_once_and_fills_those_in_view_as_the_cursor_moves() -> void:
	_world.pokedex.see(&"beedrill")
	var screen := _open()
	var cards := screen.get_node("List/Rows").get_children()
	# Six cards for fifteen rows, whatever the moves.
	assert_int(cards.size()).is_equal(6)
	assert_array(_rows(screen)).is_equal(
		[
			"[   001  -----]",
			"   002  -----",
			"   003  -----",
			"   004  -----",
			"   005  -----",
			"   006  -----"
		]
	)
	var bar := screen.get_node("List/Bar") as ScrollBar
	assert_array([bar.visible, bar.max_value, bar.page, bar.value]).is_equal([true, 15.0, 6.0, 0.0])
	# The view moves as little as it can to keep the cursor in it.
	for _step in 7:
		_press("ui_down")
	assert_array(_rows(screen)).is_equal(
		[
			"   003  -----",
			"   004  -----",
			"   005  -----",
			"   006  -----",
			"   007  -----",
			"[   008  -----]"
		]
	)
	assert_float(bar.value).is_equal(2.0)
	_press("ui_up")
	_press("ui_up")
	assert_array(_rows(screen)).is_equal(
		[
			"   003  -----",
			"   004  -----",
			"   005  -----",
			"[   006  -----]",
			"   007  -----",
			"   008  -----"
		]
	)
	# Up past the top of the view: it follows.
	for _step in 4:
		_press("ui_up")
	assert_array(_rows(screen)).is_equal(
		[
			"[   002  -----]",
			"   003  -----",
			"   004  -----",
			"   005  -----",
			"   006  -----",
			"   007  -----"
		]
	)
	# Going round to the end: the last rows, the species seen named.
	for _step in 2:
		_press("ui_up")
	assert_array(_rows(screen)).is_equal(
		[
			"   010  -----",
			"   011  -----",
			"   012  -----",
			"   013  -----",
			"   014  -----",
			"[○ 015  Beedrill]"
		]
	)
	(
		assert_array(screen.shown().map(func(row: Dictionary) -> StringName: return row["species"]))
		. is_equal([&"caterpie", &"metapod", &"butterfree", &"weedle", &"kakuna", &"beedrill"])
	)
	assert_array(screen.get_node("List/Rows").get_children()).is_equal(cards)


func test_a_short_list_hides_the_cards_past_its_end_and_the_bar() -> void:
	_world.pokedex.see(&"ivysaur")
	var screen := _open()
	assert_array(_rows(screen)).is_equal(["[   001  -----]", "○ 002  Ivysaur"])
	assert_bool((screen.get_node("List/Bar") as ScrollBar).visible).is_false()
	_press("ui_up")
	assert_array(_rows(screen)).is_equal(["   001  -----", "[○ 002  Ivysaur]"])


func test_the_cards_in_view_fit_the_list() -> void:
	var screen := _open()
	await get_tree().process_frame
	var rows := screen.get_node("List/Rows") as Control
	assert_float(rows.get_combined_minimum_size().y).is_less_equal(
		(screen.get_node("List") as Control).size.y
	)


func test_the_entry_of_a_species_seen_shows_what_is_known_once_caught() -> void:
	_world.pokedex.see(&"bulbasaur")
	_world.pokedex.catch(&"venusaur")
	var screen := _open()
	_press("ui_down")
	_press("ui_accept")
	assert_object(_world.screens.top()).is_same(screen)
	_press("ui_up")
	_press("ui_accept")
	var entry := _entry()
	assert_str(_label(entry, "Title")).is_equal("001  Bulbasaur")
	(
		assert_array(
			[
				_label(entry, "Details/Genus"),
				_label(entry, "Details/Types"),
				_label(entry, "Details/Weight"),
				_label(entry, "Details/Height"),
				_label(entry, "Description")
			]
		)
		. is_equal(["Genus 1", "?????", "?????", "?????", ""])
	)
	_press("ui_down")
	assert_str(_label(entry, "Title")).is_equal("003  Venusaur")
	(
		assert_array(
			[
				_label(entry, "Details/Genus"),
				_label(entry, "Details/Types"),
				_label(entry, "Details/Weight"),
				_label(entry, "Details/Height"),
				_label(entry, "Description")
			]
		)
		. is_equal(
			["Genus 3", "Grass / Poison", "Weight: 6.9 kg", "Height: 0.7 m", "About Venusaur."]
		)
	)
	_press("ui_down")
	assert_str(_label(entry, "Title")).is_equal("003  Venusaur")
	_press("ui_cancel")
	await get_tree().process_frame
	assert_object(_world.screens.top()).is_same(screen)
	assert_int(screen.cursor).is_equal(2)


func test_the_entry_cries_as_it_shows() -> void:
	# Long enough to still be playing when checked.
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 8000
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	var data := PackedByteArray()
	data.resize(4000)
	stream.data = data
	_world.species.find(&"bulbasaur").forms[0].pictures[&"cry"] = stream
	_world.pokedex.see(&"bulbasaur")
	_open()
	_press("ui_accept")
	var player := _entry().get_node("Cry") as AudioStreamPlayer
	assert_object(player.stream).is_same(stream)
	assert_bool(player.playing).is_true()


func test_the_switch_action_shows_the_next_pokedex() -> void:
	InputMap.add_action(&"test_switch")
	_world.sandbox.write_json(
		"config/pokedex.json", {"dexes": ["kanto", "national"], "switch": "test_switch"}
	)
	var kanto := WgDex.new()
	kanto.id = &"kanto"
	kanto.name = "Kanto"
	kanto.creatures.assign([{"species": &"caterpie", "form": 0}])
	_world.pokedex.register(kanto)
	var screen := _open()
	assert_array(_rows(screen)).is_equal(["[   001  -----]"])
	var cards := screen.get_node("List/Rows").get_children()
	var event := InputEventAction.new()
	event.action = &"test_switch"
	event.pressed = true
	_world.screens.handle_input(event)
	assert_str(_world.pokedex.dex).is_equal("national")
	assert_int(screen.rows().size()).is_equal(15)
	assert_str(_rows(screen)[0]).is_equal("[   001  -----]")
	# The same cards, filled again.
	assert_array(screen.get_node("List/Rows").get_children()).is_equal(cards)
	_world.pokedex.reset()
	_world.config.get_config(&"pokedex").load_data({"dexes": ["national"]}, "test")
	screen.refresh()
	_press("ui_down")
	_world.screens.handle_input(event)
	assert_int(screen.cursor).is_equal(1)
	InputMap.erase_action(&"test_switch")


func test_the_rows_say_their_words_in_the_language() -> void:
	var translation := Translation.new()
	translation.locale = "fr"
	translation.add_message("wg.pokedex.header", "{dex}   Vus {seen}   Pris {caught}")
	translation.add_message("wg.pokedex.national", "Pokédex national")
	TranslationServer.add_translation(translation)
	_world.texts.language = "fr"
	var screen := _open()
	assert_str(_label(screen, "Header")).is_equal("Pokédex national   Vus 0   Pris 0")
	TranslationServer.remove_translation(translation)


func test_opened_by_the_pause_menu_from_the_engine() -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	assert_array(engine.menu.entries().slice(0, 2)).is_equal([&"pokedex", &"pokemon"])
	assert_str(engine.screens.scene_path(&"pokedex")).is_equal(
		"res://addons/wildgrass/pokedex/pokedex_screen.tscn"
	)
	assert_str(engine.screens.scene_path(&"pokedex_entry")).is_equal(
		"res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn"
	)
	var screen := engine.screens.open(&"pokedex") as WgPokedexScreen
	assert_object(screen.pokedex).is_same(engine.pokedex)
	screen.close()


func _seen_only() -> void:
	_world.config.get_config(&"pokedex").load_data({"seen_only": true}, "test")


func _sounds() -> Sounds:
	var sounds := Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	return sounds


func test_the_seen_only_list_its_key_turning_to_every_species_on_the_same_one() -> void:
	_seen_only()
	_world.pokedex.catch(&"bulbasaur")
	_world.pokedex.see(&"venusaur")
	_world.pokedex.see(&"beedrill")
	var screen := _open()
	assert_array(_rows(screen)).is_equal(
		["[● 001  Bulbasaur]", "○ 003  Venusaur", "○ 015  Beedrill"]
	)
	_press("ui_down")
	_press("ui_focus_prev")
	assert_bool(screen.seen_only).is_false()
	assert_int(screen.rows().size()).is_equal(15)
	assert_dict(screen.selected()).contains_key_value("species", &"venusaur")
	# A species the seen list lacks: the cursor kept as near as it can.
	_press("ui_up")
	_press("ui_focus_prev")
	assert_bool(screen.seen_only).is_true()
	assert_dict(screen.selected()).contains_key_value("species", &"venusaur")
	screen.close()
	assert_bool(_open().seen_only).is_true()


func test_the_list_key_does_nothing_without_an_action() -> void:
	_world.config.get_config(&"pokedex").load_data({"actions": {"list": ""}}, "test")
	_world.pokedex.see(&"ivysaur")
	var screen := _open()
	_press("ui_focus_prev")
	assert_bool(screen.seen_only).is_false()
	assert_int(screen.rows().size()).is_equal(2)


func test_confirm_on_a_species_not_seen_or_on_no_species_buzzes() -> void:
	var sounds := _sounds()
	_world.pokedex.see(&"ivysaur")
	var screen := _open()
	_press("ui_accept")
	assert_object(_world.screens.top()).is_same(screen)
	assert_array(sounds.played).is_equal([&"buzzer"])
	screen.close()
	_world.pokedex.forget(&"ivysaur")
	_seen_only()
	screen = _open()
	assert_array(screen.rows()).is_empty()
	_press("ui_accept")
	_press("ui_down")
	assert_object(_world.screens.top()).is_same(screen)
	assert_array(sounds.played).is_equal([&"buzzer", &"buzzer"])


func test_quiet_moves_take_the_keys_without_the_cursor_sound() -> void:
	var quiet: Array[bool] = []
	var record := func(event: InputEvent) -> void: quiet.append(event.has_meta(&"quiet"))
	_world.screens.input_taken.connect(record)
	_world.pokedex.see(&"bulbasaur")
	_world.pokedex.see(&"charmander")
	var screen := _open()
	_press("ui_down")
	screen.quiet_moves = true
	_press("ui_down")
	_press("ui_right")
	_press("ui_accept")
	var entry := _entry()
	_press("ui_down")
	entry.quiet_moves = true
	_press("ui_down")
	# The forms key plays its own sound; a species not seen, the buzzer.
	_press("ui_focus_next")
	_press("ui_cancel")
	_press("ui_up")
	_press("ui_accept")
	assert_array(quiet).is_equal([false, true, true, false, false, true, true, false, true, true])
	_world.screens.input_taken.disconnect(record)


func _two_forms() -> void:
	var bulbasaur := _world.species.find(&"bulbasaur")
	var plain := bulbasaur.forms[0]
	plain.female_rate = 50.0
	plain.pictures[&"front_female"] = (ImageTexture.create_from_image(
		Image.create(3, 3, false, Image.FORMAT_RGBA8)
	))
	var second := WgSpeciesForm.new()
	second.form = 1
	second.name = "Bulbasaur One"
	second.types.assign([&"bug"])
	second.weight = 12.5
	second.height = 1.25
	second.pictures = {
		&"front": ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	}
	var unseen := second.duplicate() as WgSpeciesForm
	unseen.form = 2
	var mega := second.duplicate() as WgSpeciesForm
	mega.form = 30
	bulbasaur.forms.append_array([second, unseen, mega])


func test_the_forms_key_goes_through_the_forms_seen_and_a_female_picture() -> void:
	_two_forms()
	var sounds := _sounds()
	_world.pokedex.catch(&"bulbasaur")
	_world.pokedex.see(&"bulbasaur", 1)
	_world.pokedex.see(&"bulbasaur", 30)
	_open()
	_press("ui_accept")
	var entry := _entry()
	var form := _world.species.find(&"bulbasaur").forms[0]
	assert_array(entry.forms).is_equal(
		[{"form": 0, "female": false}, {"form": 0, "female": true}, {"form": 1, "female": false}]
	)
	var shown := entry.get_node("Picture") as TextureRect
	assert_object(shown.texture).is_same(form.pictures[&"front"])
	_press("ui_focus_next")
	assert_object(shown.texture).is_same(form.pictures[&"front_female"])
	_press("ui_focus_next")
	assert_str(_label(entry, "Title")).is_equal("001  Bulbasaur One")
	assert_str(_label(entry, "Details/Types")).is_equal("bug")
	assert_str(_label(entry, "Details/Weight")).is_equal("Weight: 12.5 kg")
	assert_dict(entry.shown_row()).contains_key_value("form", 1)
	_press("ui_focus_next")
	assert_str(_label(entry, "Title")).is_equal("001  Bulbasaur")
	assert_array(sounds.played).is_equal([&"confirm", &"confirm", &"confirm"])


func test_the_forms_key_buzzes_with_a_single_form_and_a_one_gender_species() -> void:
	_two_forms()
	_world.species.find(&"bulbasaur").forms[0].female_rate = 100.0
	var sounds := _sounds()
	_world.pokedex.see(&"bulbasaur")
	_open()
	_press("ui_accept")
	assert_array(_entry().forms).is_equal([{"form": 0, "female": false}])
	_press("ui_focus_next")
	assert_array(sounds.played).is_equal([&"buzzer"])
	_press("ui_cancel")
	_world.species.find(&"bulbasaur").forms[0].female_rate = 0.0
	_press("ui_accept")
	assert_array(_entry().forms).is_equal([{"form": 0, "female": false}])


func test_the_entry_starts_on_the_form_seen_when_the_listed_one_was_not() -> void:
	_two_forms()
	_world.pokedex.see(&"bulbasaur", 1)
	_open()
	_press("ui_accept")
	assert_str(_label(_entry(), "Title")).is_equal("001  Bulbasaur One")


func test_the_entry_opened_on_a_form_starts_on_it() -> void:
	_two_forms()
	_world.pokedex.catch(&"bulbasaur")
	_world.pokedex.catch(&"bulbasaur", 1)
	var row := {"species": &"bulbasaur", "form": 1, "number": 1, "seen": true, "caught": true}
	_world.screens.open(&"pokedex_entry", {"rows": [row], "index": 0})
	assert_int(_entry().form_shown).is_equal(2)
	assert_str(_label(_entry(), "Title")).is_equal("001  Bulbasaur One")


func test_the_cry_key_cries_the_form_shown_and_the_entry_may_not_cry_as_it_shows() -> void:
	_two_forms()
	var cries: Array[AudioStreamWAV] = []
	for form: WgSpeciesForm in _world.species.find(&"bulbasaur").forms.slice(0, 2):
		var stream := AudioStreamWAV.new()
		stream.mix_rate = 8000
		var data := PackedByteArray()
		data.resize(4000)
		stream.data = data
		form.pictures[&"cry"] = stream
		cries.append(stream)
	_world.pokedex.see(&"bulbasaur")
	_world.pokedex.see(&"bulbasaur", 1)
	_world.pokedex.see(&"ivysaur")
	_open()
	_press("ui_down")
	_press("ui_accept")
	var entry := _entry()
	var player := entry.get_node("Cry") as AudioStreamPlayer
	entry.cry_on_open = false
	player.stop()
	_press("ui_up")
	assert_bool(player.playing).is_false()
	_press("ui_focus_prev")
	assert_object(player.stream).is_same(cries[0])
	assert_bool(player.playing).is_true()
	_press("ui_focus_next")
	_press("ui_focus_next")
	_press("ui_focus_prev")
	assert_object(player.stream).is_same(cries[1])


func test_the_weight_and_the_height_take_the_language_s_decimal_point() -> void:
	var translation := Translation.new()
	translation.locale = "fr"
	translation.add_message("wg.pokedex.weight", "Poids : {weight} kg")
	translation.add_message("wg.pokedex.height", "Taille : {height} m")
	translation.add_message("wg.decimal_point", ",")
	TranslationServer.add_translation(translation)
	_world.texts.language = "fr"
	_world.pokedex.catch(&"bulbasaur")
	_open()
	_press("ui_accept")
	var entry := _entry()
	assert_str(_label(entry, "Details/Weight")).is_equal("Poids : 6,9 kg")
	assert_str(_label(entry, "Details/Height")).is_equal("Taille : 0,7 m")
	assert_str(entry.number_text(0.7, 2)).is_equal("0,70")
	assert_str(entry.number_text(12.0, 0)).is_equal("12")
	TranslationServer.remove_translation(translation)


func test_a_language_may_write_the_weight_in_pounds_and_the_height_in_feet_and_inches() -> void:
	var translation := Translation.new()
	translation.locale = "en_US"
	translation.add_message("wg.pokedex.weight", "Weight: {pounds} lbs.")
	translation.add_message("wg.pokedex.height", "Height: {feet}'{inches}\"")
	TranslationServer.add_translation(translation)
	_world.texts.language = "en_US"
	_world.pokedex.catch(&"bulbasaur")
	_open()
	_press("ui_accept")
	var entry := _entry()
	# 6.9 kg, 15.211878 lb rounded up, with one figure; 0.7 m, 27.56 inches cut down.
	assert_str(_label(entry, "Details/Weight")).is_equal("Weight: 15.2 lbs.")
	assert_str(_label(entry, "Details/Height")).is_equal("Height: 2'03\"")
	entry.size_decimals = 2
	var form := WgSpeciesForm.new()
	form.weight = 6.9
	form.height = 2.0
	assert_str(entry.weight_words(form)).is_equal("Weight: 15.22 lbs.")
	assert_str(entry.height_words(form)).is_equal("Height: 6'06\"")
	form.weight = 10.0
	form.height = 0.3
	assert_str(entry.weight_words(form)).is_equal("Weight: 22.05 lbs.")
	assert_str(entry.height_words(form)).is_equal("Height: 0'11\"")
	form.weight = 100.0
	form.height = 2.54
	assert_str(entry.weight_words(form)).is_equal("Weight: 220.47 lbs.")
	assert_str(entry.height_words(form)).is_equal("Height: 8'04\"")
	# A whole hundredth stays.
	form.weight = 500.0
	assert_str(entry.weight_words(form)).is_equal("Weight: 1102.31 lbs.")
	TranslationServer.remove_translation(translation)


func test_up_and_down_may_go_round_the_species_seen() -> void:
	_world.pokedex.see(&"ivysaur")
	_world.pokedex.see(&"charmander")
	_world.pokedex.see(&"beedrill")
	var screen := _open()
	_press("ui_down")
	_press("ui_accept")
	var entry := _entry()
	entry.wraps = true
	_press("ui_up")
	assert_str(_label(entry, "Title")).is_equal("015  Beedrill")
	_press("ui_down")
	assert_str(_label(entry, "Title")).is_equal("002  Ivysaur")
	_press("ui_down")
	assert_str(_label(entry, "Title")).is_equal("004  Charmander")
	assert_object(screen).is_not_null()


func test_a_lone_species_seen_stays_when_going_round() -> void:
	_two_forms()
	_world.pokedex.see(&"bulbasaur")
	_world.pokedex.see(&"bulbasaur", 1)
	_open()
	_press("ui_accept")
	var entry := _entry()
	entry.wraps = true
	_press("ui_focus_next")
	_press("ui_down")
	_press("ui_up")
	assert_array([entry.index, entry.form_shown]).is_equal([0, 1])


func test_a_game_may_place_the_view_its_own_way_the_first_cards_empty() -> void:
	_world.screens.register(&"pokedex", "res://tests/support/centred_pokedex_screen.tscn")
	_world.pokedex.see(&"beedrill")
	var screen := _open() as _Centred
	assert_array(_rows(screen)).is_equal(
		["[   001  -----]", "   002  -----", "   003  -----", "   004  -----", "   005  -----"]
	)
	assert_bool((screen.get_node("List/Rows").get_child(0) as Control).visible).is_false()
	assert_int(screen.shown().size()).is_equal(5)
	assert_float((screen.get_node("List/Bar") as ScrollBar).value).is_equal(0.0)
	var filled := screen.filled
	# The view stays: the cards are not filled again.
	_press("ui_down")
	assert_int(screen.filled).is_equal(filled)
	_press("ui_down")
	assert_array(_rows(screen)).is_equal(
		[
			"   001  -----",
			"   002  -----",
			"[   003  -----]",
			"   004  -----",
			"   005  -----",
			"   006  -----"
		]
	)
	assert_int(screen.filled).is_equal(filled + 6)


func test_the_entry_s_habitat_key_buzzes_with_no_world_map() -> void:
	var sounds := _sounds()
	_world.pokedex.see(&"bulbasaur")
	var row := {"species": &"bulbasaur", "form": 0, "number": 1, "seen": true}
	var entry := _world.screens.open(&"pokedex_entry", {"rows": [row], "index": 0})
	sounds.played.clear()
	_press("ui_accept")
	assert_object(_world.screens.top()).is_same(entry)
	assert_array(sounds.played).is_equal([&"buzzer"])


func _alone(args: Dictionary) -> WgPokedexEntryScreen:
	return _world.screens.open(&"pokedex_entry", args) as WgPokedexEntryScreen


func test_a_species_shown_alone_is_one_page_its_form_and_gender_as_given() -> void:
	_two_forms()
	_world.pokedex.catch(&"bulbasaur")
	_world.pokedex.see(&"bulbasaur", 1)
	var entry := _alone({"species": &"bulbasaur", "form": 0, "female": true})
	assert_bool(entry.alone).is_true()
	assert_array(entry.rows).is_equal(
		[
			{
				"species": &"bulbasaur",
				"form": 0,
				"female": true,
				"number": 1,
				"seen": true,
				"caught": true
			}
		]
	)
	# Only the form given, even with another seen.
	assert_array(entry.forms).is_equal([{"form": 0, "female": true}])
	var form := _world.species.find(&"bulbasaur").forms[0]
	assert_object((entry.get_node("Picture") as TextureRect).texture).is_same(
		form.pictures[&"front_female"]
	)
	assert_str(_label(entry, "Title")).is_equal("001  Bulbasaur")
	entry.close()
	# A list's index given with it is not read.
	entry = _alone({"species": &"bulbasaur", "form": 1, "index": 3})
	assert_dict(entry.shown_row()).contains_key_value("form", 1)
	assert_str(_label(entry, "Title")).is_equal("001  Bulbasaur One")


func test_a_species_not_seen_shows_alone_as_not_caught_and_an_unknown_one_opens_nothing() -> void:
	var entry := _alone({"species": &"ivysaur"})
	assert_array([entry.row()["seen"], entry.row()["caught"]]).is_equal([false, false])
	assert_str(_label(entry, "Title")).is_equal("002  Ivysaur")
	assert_str(_label(entry, "Details/Types")).is_equal("?????")
	entry.close()
	var unknown := _alone({"species": &"mew"})
	assert_bool(unknown.is_closed()).is_true()


func test_alone_cancel_closes_cry_cries_a_species_seen_forms_and_habitat_buzz() -> void:
	var sounds := _sounds()
	var cry := AudioStreamWAV.new()
	cry.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(4000)
	cry.data = data
	for id: StringName in [&"bulbasaur", &"ivysaur"]:
		_world.species.find(id).forms[0].pictures[&"cry"] = cry
	_world.pokedex.see(&"bulbasaur")
	_world.pokedex.see(&"charmander")
	var entry := _alone({"species": &"bulbasaur"})
	entry.cry_on_open = false
	var player := entry.get_node("Cry") as AudioStreamPlayer
	player.stop()
	# Up and down are not the page's.
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	# Not taken: left to what lies under it.
	assert_bool(_world.screens.handle_input(down)).is_false()
	assert_str(entry.row()["species"]).is_equal("bulbasaur")
	_press("ui_focus_prev")
	assert_bool(player.playing).is_true()
	_press("ui_focus_next")
	_press("ui_accept")
	assert_object(_world.screens.top()).is_same(entry)
	assert_array(sounds.played).is_equal([&"buzzer", &"buzzer"])
	_press("ui_cancel")
	assert_bool(entry.is_closed()).is_true()
	# Not seen: it cries neither as it opens nor at the cry key.
	entry = _alone({"species": &"ivysaur"})
	player = entry.get_node("Cry") as AudioStreamPlayer
	assert_bool(player.playing).is_false()
	_press("ui_focus_prev")
	assert_bool(player.playing).is_false()


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func test_the_pointer_moves_the_cursor_a_click_opens_the_right_button_and_wheel_are_keys() -> void:
	var sounds := _sounds()
	_world.pokedex.see(&"ivysaur")
	_world.pokedex.see(&"beedrill")
	var screen := _open()
	var actions := _world.dialogue.config().actions
	var cards := screen.get_node("List/Rows").get_children()
	assert_int((cards[0] as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	var moved := InputEventMouseMotion.new()
	moved.relative = Vector2(0, 2)
	(cards[2] as Control).gui_input.emit(moved)
	screen.point_at(2)
	assert_int(screen.cursor).is_equal(2)
	assert_array(sounds.played).is_equal([&"cursor"])
	# The card at a slot shows the row the view puts there.
	for _step in 7:
		_press("ui_down")
	screen.point_at(0)
	assert_int(screen.cursor).is_equal(4)
	# The wheel moves the cursor as up and down do.
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	assert_bool(_world.screens.handle_pointer_key(wheel, actions)).is_true()
	assert_int(screen.cursor).is_equal(5)
	# A click on a species not seen buzzes; on one seen, opens its entry.
	sounds.played.clear()
	screen.click_on(1)
	assert_object(_world.screens.top()).is_same(screen)
	assert_array(sounds.played).is_equal([&"buzzer"])
	while screen.cursor > 0:
		_press("ui_up")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	(cards[1] as Control).gui_input.emit(click)
	assert_str(String(_entry().row()["species"])).is_equal("ivysaur")
	# Nothing points while the entry is open; its right button closes it.
	screen.point_at(3)
	assert_int(screen.cursor).is_equal(1)
	# In the entry, the wheel goes to the next species seen and back.
	assert_bool(_world.screens.handle_pointer_key(wheel, actions)).is_true()
	assert_str(String(_entry().row()["species"])).is_equal("beedrill")
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	_world.screens.handle_pointer_key(wheel, actions)
	assert_str(String(_entry().row()["species"])).is_equal("ivysaur")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	assert_bool(_world.screens.handle_pointer_key(right, actions)).is_true()
	await get_tree().process_frame
	assert_object(_world.screens.top()).is_same(screen)
	# Past the list's end, no row.
	screen.close()
	_world.pokedex.forget(&"beedrill")
	screen = _open()
	screen.point_at(5)
	screen.click_on(5)
	assert_int(screen.cursor).is_equal(0)
	assert_object(_world.screens.top()).is_same(screen)
