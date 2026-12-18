extends GdUnitTestSuite

# The party screen (feature 25): Pokémon made by the tests' maker, keys
# simulated, the message box written at once.

const World := preload("res://tests/support/walking_world.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")
const MOVE_KEY := "test_party_move"
const ITEM_KEY := "test_party_move_item"

var _world: World
var _sheet: Texture2D
var _egg_icon: Texture2D
var _names := Translation.new()
## The keys taken with their own sound (not quietly), in order.
var _loud: Array[String] = []


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	(
		_world
		. sandbox
		. write_json(
			"config/bag.json",
			{
				"pockets":
				[
					{"id": "medicine", "name": "Medicine"},
					{"id": "key_items", "name": "Key Items"},
					{"id": "berries", "name": "Berries"},
				]
			}
		)
	)
	_world.sandbox.write_json(
		"config/party.json",
		{
			"actions": {"move": MOVE_KEY, "move_item": ITEM_KEY},
			"hold_pockets": ["berries", "medicine"]
		}
	)
	for action: String in [MOVE_KEY, ITEM_KEY]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_names.locale = "en"
	for id: String in ["pichu", "eevee", "ralts"]:
		_names.add_message("test.species.%s" % id, id.capitalize())
	TranslationServer.add_translation(_names)
	# Two drawings side by side, 16 pixels each.
	_sheet = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	_egg_icon = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	for id: StringName in [&"pichu", &"eevee", &"ralts"]:
		var species := WgSpecies.new()
		species.id = id
		# Its name a key, as an imported game's: shown in the language.
		species.name = "test.species.%s" % id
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
		form.pictures[&"icon"] = _sheet
		form.pictures[&"egg_icon"] = _egg_icon
		species.forms.append(form)
		_world.species.register(species)
	for move_id: StringName in [&"tackle", &"cut"]:
		var move := WgMove.new()
		move.id = move_id
		move.name = String(move_id).capitalize()
		move.pp = 30
		move.map_use = 7 if move_id == &"cut" else 0
		_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_item(&"potion", "Potion", &"medicine", true)
	_item(&"oran_berry", "Oran Berry", &"berries", true)
	_item(&"bell", "Bell", &"key_items", false).consumed = false
	_loud.clear()
	var loud := _loud
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void:
			if not event.has_meta(&"quiet") and event is InputEventAction:
				loud.append(str((event as InputEventAction).action))
	)


func after_test() -> void:
	TranslationServer.remove_translation(_names)
	for action: String in [MOVE_KEY, ITEM_KEY]:
		InputMap.erase_action(action)
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, item_name: String, pocket: StringName, holdable: bool) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.name = item_name
	item.pocket = pocket
	item.holdable = holdable
	_world.items.register(item)
	return item


## Pokémon of the party, in order: `[species, options]` each.
func _party(made: Array) -> void:
	for entry: Array in made:
		var options: Dictionary = entry[1] if entry.size() > 1 else {}
		var pokemon := _world.pokemon.make(
			entry[0], int(options.get("level", 10)), {"moves": options.get("moves", [&"tackle"])}
		)
		pokemon.gender = options.get("gender", WgPokemon.Gender.NONE)
		pokemon.held_item = options.get("held", &"")
		if options.has("hp"):
			pokemon.hp = options["hp"]
		pokemon.status = options.get("status", &"")
		pokemon.steps_left = options.get("egg", 0)
		_world.party.add(pokemon)


func _open(mode: StringName = &"menu") -> WgPartyScreen:
	return _world.screens.open(&"party", {"mode": mode}) as WgPartyScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Writes the message under way at once.
func _write() -> void:
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)


func _box_text() -> String:
	return _world.dialogue.box.shown_text()


## The choices shown, a disabled one in brackets.
func _choices() -> Array[String]:
	var shown: Array[String] = []
	for child: Node in _world.dialogue.box.get_node("Choices").get_children():
		var button := child as Button
		if button.visible:
			shown.append("[%s]" % button.text if button.disabled else button.text)
	return shown


## Asks what to do with the Pokémon under the cursor, then takes the choice
## `what`: its place (0 the first) or its words; lets what follows begin.
func _choose(what: Variant) -> void:
	_press("ui_accept")
	_write()
	var at: int = _choices().find(what) if what is String else int(what)
	(
		assert_int(at)
		. override_failure_message("no choice %s in %s" % [what, _choices()])
		. is_greater_equal(0)
	)
	for _down in at:
		_press("ui_down")
	_press("ui_accept")
	await _settle()


## A few frames: a box closes, the next one opens.
func _settle() -> void:
	for _frame in 3:
		await get_tree().process_frame


func _place(screen: WgPartyScreen, at: int) -> WgPartyPlace:
	return screen.get_node("Places").get_child(at) as WgPartyPlace


func _text(place: WgPartyPlace, node: String) -> String:
	return (place.get_node(node) as Label).text


func _prompt(screen: WgPartyScreen) -> String:
	var label := screen.get_node("Prompt") as Label
	return label.text if label.visible else ""


func test_each_place_shows_its_pokemon_the_right_column_lower() -> void:
	_party(
		[
			[&"pichu", {"gender": WgPokemon.Gender.MALE, "held": &"potion", "status": &"burn"}],
			[&"eevee", {"gender": WgPokemon.Gender.FEMALE, "hp": 0}],
			[&"ralts", {"egg": 100}]
		]
	)
	var screen := _open()
	var pichu := _place(screen, 0)
	var most := _world.party.at(0).max_hp()
	(
		assert_array(
			[
				_text(pichu, "Name"),
				_text(pichu, "Gender"),
				_text(pichu, "Level"),
				_text(pichu, "Hp"),
				_text(pichu, "Status")
			]
		)
		. is_equal(["Pichu", "♂", "Lv. 10", "%d/%d" % [most, most], "BRN"])
	)
	assert_bool((pichu.get_node("Held") as CanvasItem).visible).is_true()
	assert_float((pichu.get_node("Bar/Fill") as Control).size.x).is_equal(
		(pichu.get_node("Bar") as Control).size.x
	)
	var eevee := _place(screen, 1)
	assert_array([_text(eevee, "Gender"), _text(eevee, "Status")]).is_equal(["♀", ""])
	assert_bool((eevee.get_node("Held") as CanvasItem).visible).is_false()
	assert_float((eevee.get_node("Bar/Fill") as Control).size.x).is_equal(0.0)
	assert_that((eevee.get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color).is_equal(
		eevee.colors["fainted"]
	)
	var egg := _place(screen, 2)
	(
		assert_array(
			[_text(egg, "Name"), _text(egg, "Level"), _text(egg, "Hp"), _text(egg, "Gender")]
		)
		. is_equal(["Egg", "", "", ""])
	)
	assert_bool((egg.get_node("Bar") as CanvasItem).visible).is_false()
	# An egg's icon, not its species' (feature 30).
	assert_object((egg.get_node("Icon") as TextureRect).texture).is_same(_egg_icon)
	assert_that((egg.get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color).is_equal(
		egg.colors["egg"]
	)
	assert_array([pichu.position, eevee.position, egg.position]).is_equal(
		[Vector2(2, 4), Vector2(162, 28), Vector2(2, 68)]
	)
	assert_str(_prompt(screen)).is_empty()
	assert_str((screen.get_node("Keys") as Label).text).is_equal("Confirm: choose  Cancel: back")


func test_the_bar_s_three_states_and_the_icon_s_pace_as_the_reference() -> void:
	(
		assert_array(
			[
				WgPartyPlace.bar_state(0.1),
				WgPartyPlace.bar_state(0.34),
				WgPartyPlace.bar_state(0.66),
				WgPartyPlace.bar_state(0.67),
				WgPartyPlace.bar_state(1.0)
			]
		)
		. is_equal([0, 1, 1, 2, 2])
	)
	_party([[&"pichu"], [&"eevee", {"status": &"poison"}], [&"ralts", {"status": &"sleep"}]])
	var pichu := _world.party.at(0)
	assert_float(WgPartyPlace.icon_step(pichu)).is_equal_approx(10.0 / 60.0, 0.0001)
	pichu.hp = pichu.max_hp() / 2
	var lost := 1.0 - float(pichu.hp) / pichu.max_hp()
	assert_float(WgPartyPlace.icon_step(pichu)).is_equal_approx((10.0 + lost * 60.0) / 60.0, 0.0001)
	assert_float(WgPartyPlace.icon_step(_world.party.at(1))).is_equal_approx(20.0 / 60.0, 0.0001)
	assert_float(WgPartyPlace.icon_step(_world.party.at(2))).is_equal(0.0)
	pichu.hp = 0
	assert_float(WgPartyPlace.icon_step(pichu)).is_equal(0.0)


func test_the_icon_plays_its_drawings_one_after_the_other() -> void:
	_party([[&"pichu"]])
	var place := _place(_open(), 0)
	var icon := place.get_node("Icon") as TextureRect
	assert_that((icon.texture as AtlasTexture).region).is_equal(Rect2(0, 0, 16, 16))
	place._process(10.0 / 60.0 + 0.001)
	assert_that((icon.texture as AtlasTexture).region).is_equal(Rect2(16, 0, 16, 16))
	place._process(10.0 / 60.0)
	assert_that((icon.texture as AtlasTexture).region).is_equal(Rect2(0, 0, 16, 16))


func test_the_cursor_goes_a_column_and_a_place_round_the_party_as_the_reference() -> void:
	_party([[&"pichu"], [&"eevee"], [&"ralts"]])
	var screen := _open()
	var seen: Array[int] = []
	for action: String in [
		"ui_down", "ui_down", "ui_right", "ui_down", "ui_up", "ui_up", "ui_left", "ui_left"
	]:
		_press(action)
		seen.append(screen.index)
	assert_array(seen).is_equal([2, 0, 1, 1, 1, 1, 0, 2])
	for species: StringName in [&"pichu", &"eevee", &"ralts"]:
		_party([[species]])
	screen.close()
	await get_tree().process_frame
	screen = _open()
	seen.clear()
	for action: String in ["ui_up", "ui_up", "ui_right", "ui_down", "ui_left"]:
		_press(action)
		seen.append(screen.index)
	assert_array(seen).is_equal([4, 2, 3, 5, 4])
	assert_that((screen.get_node("Cursor") as Control).position).is_equal(
		_place(screen, 4).position - Vector2(1, 1)
	)


func test_confirm_asks_what_to_do_with_its_map_moves_and_hides_what_can_t_be_done() -> void:
	_party([[&"pichu", {"moves": [&"tackle", &"cut"], "held": &"potion"}]])
	_open()
	_press("ui_accept")
	_write()
	assert_str(_box_text()).is_equal("Do what with Pichu?")
	# Alone: no Move.
	assert_array(_choices()).is_equal(["Cut", "Give", "Take"])
	_press("ui_cancel")
	await _settle()
	_party([[&"eevee"], [&"ralts", {"egg": 100, "moves": [&"cut"]}]])
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Cut", "Move", "Give", "Take"])
	_press("ui_cancel")
	await _settle()
	_press("ui_right")
	_press("ui_accept")
	_write()
	# Nothing held: no Take.
	assert_array(_choices()).is_equal(["Move", "Give"])
	_press("ui_cancel")
	await _settle()
	_press("ui_right")
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Move"])


func test_without_a_cancel_choice_the_cancel_key_answers_and_nothing_to_offer_buzzes() -> void:
	_party([[&"pichu", {"held": &"potion"}], [&"ralts", {"egg": 100}]])
	var sounds := Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	var screen := _open()
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Move", "Give", "Take"])
	# The cancel key: the choices gone, nothing done, the screen open.
	_press("ui_cancel")
	await _settle()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_object(_world.screens.top()).is_same(screen)
	assert_array([_world.party.at(0).species, _world.party.at(0).held_item]).is_equal(
		[&"pichu", &"potion"]
	)
	assert_array(sounds.played).is_empty()
	# An egg alone, no summary screen: nothing to offer, the buzzer, nothing
	# asked.
	_world.party.remove(0)
	var logged: Array[String] = []
	_world.logger.logged.connect(
		func(_level: int, _channel: StringName, message: String) -> void: logged.append(message)
	)
	_loud.clear()
	_press("ui_accept")
	await _settle()
	assert_bool(_world.dialogue.is_open()).is_false()
	# The buzzer alone: the key taken quietly.
	assert_array([sounds.played, _loud]).is_equal([[&"buzzer"], []])
	assert_array(logged).is_empty()
	assert_object(_world.screens.top()).is_same(screen)


func test_the_summary_is_offered_once_a_summary_screen_is_there() -> void:
	_world.screens.register(&"summary", "res://addons/wildgrass/menu/menu_screen.tscn")
	_party([[&"pichu"]])
	_open()
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Summary", "Give"])


func test_the_summary_shows_the_pokemon_chosen_among_the_whole_party() -> void:
	_world.screens.register(&"summary", _world.sandbox.scene("summary.tscn", RecordingScreen))
	_party([[&"pichu"], [&"eevee"]])
	_open()
	_press("ui_right")
	await _choose("Summary")
	var summary := _world.screens.top() as RecordingScreen
	assert_object(summary.opened_with["pokemon"]).is_same(_world.party.at(1))
	assert_array(summary.opened_with["list"]).is_equal(_world.party.all())


func test_a_map_move_closes_the_screen_with_its_common_event_and_the_pokemon() -> void:
	_party([[&"pichu"], [&"eevee", {"moves": [&"cut"]}]])
	var screen := _open()
	var closed_with := []
	screen.closed.connect(
		func() -> void: closed_with.append_array([screen.used_move, screen.chosen])
	)
	_press("ui_right")
	await _choose(0)
	assert_array(closed_with).is_equal([7, 1])


func test_a_map_move_the_hook_refuses_has_no_effect_and_the_screen_stays() -> void:
	_party([[&"pichu"], [&"eevee", {"moves": [&"cut"]}]])
	var asked := []
	_world.hooks.add(
		&"map_move_usable",
		&"test_refuse",
		func(usable: bool, pokemon: WgPokemon, common_event: int) -> bool:
			# Names only: a Pokémon kept here would hold the services.
			asked.append_array([pokemon.species, common_event])
			return usable and common_event != 7
	)
	var screen := _open()
	_press("ui_right")
	await _choose(0)
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("It won't have any effect.")
	assert_array(asked).is_equal([&"eevee", 7])
	_press("ui_accept")
	await _settle()
	assert_bool(screen.is_closed()).is_false()
	assert_int(screen.used_move).is_equal(0)


func test_move_swaps_two_pokemon_cancel_lets_go_and_on_itself_nothing() -> void:
	_party([[&"pichu"], [&"eevee"], [&"ralts"]])
	var screen := _open()
	await _choose(0)
	assert_str(_prompt(screen)).is_equal("Move to where?")
	assert_bool(_place(screen, 0).picked).is_true()
	# On itself: the buzzer alone, the key taken quietly.
	_loud.clear()
	_press("ui_accept")
	assert_array(_loud).is_empty()
	assert_int(_world.party.size()).is_equal(3)
	assert_str(_world.party.at(0).species).is_equal("pichu")
	_press("ui_right")
	_press("ui_accept")
	(
		assert_array(
			_world.party.all().map(func(made: WgPokemon) -> StringName: return made.species)
		)
		. is_equal([&"eevee", &"pichu", &"ralts"])
	)
	assert_array([_text(_place(screen, 0), "Name"), _text(_place(screen, 1), "Name")]).is_equal(
		["Eevee", "Pichu"]
	)
	assert_bool(_place(screen, 0).picked).is_false()
	assert_str(_prompt(screen)).is_empty()
	# The move key, then cancel: nothing moved, the screen still open.
	_press(MOVE_KEY)
	assert_str(_prompt(screen)).is_equal("Move which Pokémon?")
	_press("ui_accept")
	assert_str(_prompt(screen)).is_equal("Move to where?")
	_press("ui_cancel")
	assert_bool(_place(screen, 1).picked).is_false()
	assert_bool(screen.is_closed()).is_false()
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_the_move_keys_wait_for_two_pokemon() -> void:
	_party([[&"pichu", {"held": &"potion"}]])
	var screen := _open()
	_press(MOVE_KEY)
	_press(ITEM_KEY)
	assert_int(screen.step).is_equal(WgPartyScreen.Step.NORMAL)
	assert_str(_prompt(screen)).is_empty()


func test_held_items_move_between_two_pokemon_one_holding_none_not_picked() -> void:
	_party([[&"pichu", {"held": &"potion"}], [&"eevee"], [&"ralts", {"held": &"oran_berry"}]])
	var screen := _open()
	_press(ITEM_KEY)
	assert_str(_prompt(screen)).is_equal("Move which item?")
	assert_bool((_place(screen, 0).get_node("Item") as CanvasItem).visible).is_true()
	assert_str(_text(_place(screen, 0), "Item")).is_equal("Potion")
	_press("ui_right")
	# Holding none: refused, the buzzer alone.
	_loud.clear()
	_press("ui_accept")
	assert_array(_loud).is_empty()
	assert_int(screen.step).is_equal(WgPartyScreen.Step.ITEM_WHICH)
	_press("ui_left")
	_press("ui_accept")
	assert_str(_prompt(screen)).is_equal("Move to where?")
	_press("ui_accept")
	assert_str(_world.party.at(0).held_item).is_equal("potion")
	_press("ui_down")
	_press("ui_accept")
	assert_array([_world.party.at(0).held_item, _world.party.at(2).held_item]).is_equal(
		[&"oran_berry", &"potion"]
	)
	assert_bool((_place(screen, 0).get_node("Item") as CanvasItem).visible).is_false()
	assert_int(screen.step).is_equal(WgPartyScreen.Step.NORMAL)


func test_give_chooses_in_the_bag_s_hold_pockets_and_the_one_held_comes_back() -> void:
	_world.bag.add(&"potion", 2)
	_world.bag.add(&"oran_berry")
	_world.bag.add(&"bell")
	_party([[&"pichu"]])
	_open()
	await _choose("Give")
	var bag := _world.screens.top() as WgBagScreen
	assert_str(bag.mode).is_equal("hold")
	assert_array(bag.pockets).is_equal([&"berries", &"medicine"])
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("Pichu is now holding the Oran Berry.")
	assert_array([_world.party.at(0).held_item, _world.bag.count(&"oran_berry")]).is_equal(
		[&"oran_berry", 0]
	)
	_press("ui_accept")
	await get_tree().process_frame
	await _choose("Give")
	_press("ui_right")
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("Took the Pokémon's Oran Berry and gave it the Potion.")
	(
		assert_array(
			[
				_world.party.at(0).held_item,
				_world.bag.count(&"oran_berry"),
				_world.bag.count(&"potion")
			]
		)
		. is_equal([&"potion", 1, 1])
	)


func test_give_the_same_item_or_none_does_nothing_and_an_egg_holds_nothing() -> void:
	_world.bag.add(&"potion")
	_party([[&"pichu", {"held": &"potion"}]])
	var screen := _open()
	await _choose("Give")
	(_world.screens.top() as WgBagScreen)._turn(1)
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array([_world.party.at(0).held_item, _world.bag.count(&"potion")]).is_equal(
		[&"potion", 1]
	)
	await _choose("Give")
	_press("ui_cancel")
	await _settle()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_object(_world.screens.top()).is_same(screen)
	# An egg is never offered Give; asked anyway, it answers.
	_party([[&"ralts", {"egg": 100}]])
	screen.index = 1
	screen._give()
	_write()
	assert_str(_box_text()).is_equal("An Egg cannot hold an item.")


func test_take_puts_the_item_back_in_the_bag() -> void:
	_party([[&"pichu", {"held": &"potion"}]])
	var screen := _open()
	await _choose("Take")
	_write()
	assert_str(_box_text()).is_equal("Received the Potion from Pichu.")
	assert_array([_world.party.at(0).held_item, _world.bag.count(&"potion")]).is_equal([&"", 1])
	assert_bool((_place(screen, 0).get_node("Held") as CanvasItem).visible).is_false()


func test_the_party_term_says_whether_it_has_a_pokemon_and_an_empty_party_shows_nothing() -> void:
	assert_bool(_world.story.check("party:any")).is_false()
	var screen := _open()
	assert_bool(screen.is_closed()).is_true()
	_party([[&"pichu"]])
	assert_bool(_world.story.check("party:any")).is_true()
	assert_bool(_world.story.check("!party:any")).is_false()


## `choose(options)` run aside: its answer lands in the array given.
func _choosing(options: Dictionary, answer: Array) -> void:
	answer.append(await _world.party.choose(options))


func _note(screen: WgPartyScreen, at: int) -> String:
	var label := _place(screen, at).get_node("Item") as Label
	return label.text if label.visible else ""


func test_choose_selects_a_pokemon_into_the_chosen_value_or_cancels_with_none() -> void:
	_party([[&"pichu", {"moves": [&"cut"]}], [&"eevee"]])
	var answer := []
	_choosing({}, answer)
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_str(screen.mode).is_equal("choose")
	assert_str(_prompt(screen)).is_equal("Choose a Pokémon.")
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Select", "Cancel"])
	_press("ui_down")
	_press("ui_accept")
	await _settle()
	assert_bool(screen.is_closed()).is_false()
	assert_str(_prompt(screen)).is_equal("Choose a Pokémon.")
	_press("ui_right")
	await _choose(0)
	assert_array(answer).is_equal([1])
	assert_int(_world.story.value(&"party_chosen")).is_equal(1)
	_choosing({}, answer)
	await _settle()
	_press("ui_cancel")
	await _settle()
	assert_array(answer).is_equal([1, -1])
	assert_int(_world.story.value(&"party_chosen")).is_equal(-1)


func test_choose_without_leave_keeps_cancel_from_closing() -> void:
	_party([[&"pichu"]])
	var answer := []
	_choosing({"leave": false}, answer)
	await _settle()
	_loud.clear()
	_press("ui_cancel")
	await _settle()
	# The buzzer alone, not the cancel sound with it.
	assert_array([answer, _loud]).is_equal([[], []])
	await _choose(0)
	assert_array(answer).is_equal([0])


func test_the_battle_mode_sends_one_refusing_an_egg_one_fainted_and_the_one_out() -> void:
	_party([[&"pichu"], [&"eevee", {"hp": 0}], [&"pichu", {"egg": 100}], [&"eevee"]])
	var screen: WgPartyScreen = _world.screens.open(
		&"party", {"mode": &"battle", "out": 0, "leave": false}
	)
	assert_str(_prompt(screen)).is_equal("Choose a Pokémon.")
	# It can't be left: no cancel among the keys.
	assert_str((screen.get_node("Keys") as Label).text).is_equal("Confirm: choose")
	var said: Array[String] = []
	for at in 3:
		_press("ui_accept")
		_write()
		assert_array(_choices()).is_equal(["Switch"])
		_press("ui_accept")
		await _settle()
		_write()
		said.append(_box_text())
		_press("ui_accept")
		await _settle()
		_press("ui_right")
	assert_array(said).is_equal(
		[
			"Pichu is already in battle!",
			"Eevee has no energy left to battle!",
			"An Egg can't battle!"
		]
	)
	# Cancel refused: its Pokémon fainted.
	_press("ui_cancel")
	await _settle()
	assert_bool(screen.is_closed()).is_false()
	# Not reordered in a battle.
	assert_int(screen.index).is_equal(3)
	var chosen := [-2]
	screen.closed.connect(func() -> void: chosen[0] = screen.chosen)
	await _choose("Switch")
	assert_int(chosen[0]).is_equal(3)


func test_the_battle_item_mode_notes_who_can_take_it_says_a_refusal_and_asks_the_move() -> void:
	_world.screens.register(&"summary", "res://addons/wildgrass/party/summary_screen.tscn")
	_party([[&"pichu", {"moves": [&"tackle", &"cut"]}], [&"eevee"]])
	var tackle := WgMoveSlot.new()
	tackle.move = &"tackle"
	tackle.pp = 30
	tackle.max_pp = 30
	var cut := WgMoveSlot.new()
	cut.move = &"cut"
	cut.pp = 4
	cut.max_pp = 30
	var refusal := func(index: int) -> String:
		return "{pokemon} can't use items anymore!" if index == 1 else ""
	var moves := func(_index: int) -> Array[WgMoveSlot]: return [tackle, cut] as Array[WgMoveSlot]
	var screen: WgPartyScreen = _world.screens.open(
		&"party",
		{
			"mode": &"battle_item",
			"item": &"potion",
			"refusal": refusal,
			"battle_moves": moves,
			"asks_move": true
		}
	)
	assert_str(_prompt(screen)).is_equal("Use on which Pokémon?")
	assert_array([_note(screen, 0), _note(screen, 1)]).is_equal(["ABLE!", "UNABLE!"])
	_press("ui_right")
	_press("ui_accept")
	await _settle()
	_write()
	# Said with the Pokémon's name (Embargo's words).
	assert_str(_box_text()).is_equal("Eevee can't use items anymore!")
	_press("ui_accept")
	await _settle()
	assert_bool(screen.is_closed()).is_false()
	_press("ui_left")
	_press("ui_accept")
	await _settle()
	# On its summary, in a battle, the battle's moves, the cursor on Cut: the
	# one it can help.
	var summary := _world.screens.top() as WgSummaryScreen
	assert_bool(summary.choosing_move).is_true()
	assert_bool(summary.battle).is_true()
	assert_str(summary.move_question).is_equal("wg.party.which_move_pp")
	assert_array([summary.pokemon.moves[0], summary.pokemon.moves[1]]).is_equal([tackle, cut])
	assert_int(summary.move_cursor).is_equal(1)
	_press("ui_left")
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("It won't have any effect.")
	_press("ui_accept")
	await _settle()
	# Cancelled: back to the party, nothing chosen.
	_press("ui_cancel")
	await _settle()
	assert_object(_world.screens.top()).is_same(screen)
	assert_bool(screen.is_closed()).is_false()
	_press("ui_accept")
	await _settle()
	var chosen := []
	screen.closed.connect(func() -> void: chosen.assign([screen.chosen, screen.chosen_move]))
	_press("ui_accept")
	await _settle()
	assert_array(chosen).is_equal([0, 1])
	# Nothing used here: the battle uses it.
	assert_int(_world.party.at(0).moves[1].pp).is_equal(_world.party.at(0).moves[1].max_pp)


func test_a_team_is_entered_in_order_withdrawn_banned_and_validated_at_its_count() -> void:
	_party([[&"pichu"], [&"eevee"], [&"ralts"]])
	var answer := []
	_choosing({"mode": &"team", "count": 2, "excluded": [&"eevee"]}, answer)
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_array([_note(screen, 0), _note(screen, 1), _note(screen, 2)]).is_equal(
		["Not entered", "Banned", "Not entered"]
	)
	_press("ui_right")
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Confirm", "Cancel"])
	_press("ui_cancel")
	await _settle()
	_press("ui_right")
	await _choose(0)
	assert_array([_note(screen, 0), _note(screen, 2)]).is_equal(["Not entered", "First"])
	assert_bool(_place(screen, 2).picked).is_true()
	# Validated short of its count: told, still open.
	_press(MOVE_KEY)
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("Two Pokémon are needed.")
	_press("ui_accept")
	await _settle()
	_press("ui_left")
	_press("ui_left")
	await _choose(0)
	assert_array([_note(screen, 0), _note(screen, 2)]).is_equal(["Second", "First"])
	_press("ui_right")
	_press("ui_right")
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Withdraw", "Confirm", "Cancel"])
	_press("ui_accept")
	await _settle()
	assert_array([_note(screen, 0), _note(screen, 2)]).is_equal(["First", "Not entered"])
	await _choose(0)
	await _choose(1)
	assert_array(answer).is_equal([-1])
	assert_array(_world.party.chosen_team()).is_equal([_world.party.at(0), _world.party.at(2)])
	assert_int(_world.story.value(&"party_chosen")).is_equal(-1)


func test_a_full_team_refuses_one_more_and_a_team_cancelled_is_none() -> void:
	_party([[&"pichu"], [&"eevee"]])
	var answer := []
	_choosing({"mode": &"team", "count": 1}, answer)
	await _settle()
	await _choose(0)
	_press("ui_right")
	await _choose(0)
	_write()
	assert_str(_box_text()).is_equal("No more than one Pokémon may enter.")
	_press("ui_accept")
	await _settle()
	assert_int((_world.screens.top() as WgPartyScreen).team.size()).is_equal(1)
	_press("ui_cancel")
	await _settle()
	assert_array(answer).is_equal([-1])
	assert_array(_world.party.chosen_team()).is_empty()


func test_a_team_of_no_pokemon_or_more_than_six_is_refused() -> void:
	_party([[&"pichu"]])
	var answer := []
	await _choosing({"mode": &"team", "count": 7}, answer)
	assert_array(answer).is_equal([-1])
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("a team of 7 Pokémon")
			)
		)
		. has_size(1)
	)


func _bag(mode: StringName = &"menu") -> WgBagScreen:
	return _world.screens.open(&"bag", {"mode": mode, "pocket": &"medicine"}) as WgBagScreen


## The bag's choices on the item under the cursor, then choice `at`.
func _bag_choose(at: int) -> void:
	_press("ui_accept")
	_write()
	for _down in at:
		_press("ui_down")
	_press("ui_accept")
	await _settle()


func test_the_bag_s_give_opens_the_party_to_choose_who_holds_the_item() -> void:
	_world.bag.add(&"potion", 2)
	_party([[&"pichu"], [&"eevee", {"held": &"oran_berry"}]])
	var bag := _bag()
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Give", "Toss", "Cancel"])
	_press("ui_accept")
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_str(screen.mode).is_equal("give")
	assert_str(_prompt(screen)).is_equal("Give to which Pokémon?")
	# The bag waits beneath, its details hidden.
	assert_bool((bag.get_node("Box/Details") as CanvasItem).visible).is_false()
	var chosen := [-1]
	screen.closed.connect(func() -> void: chosen[0] = screen.chosen)
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Give", "Cancel"])
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("Pichu is now holding the Potion.")
	_press("ui_accept")
	await _settle()
	assert_bool(is_instance_valid(screen)).is_false()
	assert_int(chosen[0]).is_equal(0)
	assert_object(_world.screens.top()).is_same(bag)
	assert_array([_world.party.at(0).held_item, _world.bag.count(&"potion")]).is_equal(
		[&"potion", 1]
	)
	assert_bool((bag.get_node("Box/Details") as CanvasItem).visible).is_true()
	# To one holding an item: it comes back to the bag.
	await _bag_choose(0)
	_press("ui_right")
	await _choose(0)
	_write()
	assert_str(_box_text()).is_equal("Took the Pokémon's Oran Berry and gave it the Potion.")
	(
		assert_array(
			[
				_world.party.at(1).held_item,
				_world.bag.count(&"potion"),
				_world.bag.count(&"oran_berry")
			]
		)
		. is_equal([&"potion", 0, 1])
	)


func test_the_bag_s_give_cancelled_gives_nothing_and_an_egg_lets_another_be_chosen() -> void:
	_world.bag.add(&"potion")
	_party([[&"ralts", {"egg": 100}], [&"pichu"]])
	var bag := _bag()
	await _bag_choose(0)
	var screen := _world.screens.top() as WgPartyScreen
	await _choose(0)
	_write()
	assert_str(_box_text()).is_equal("An Egg cannot hold an item.")
	_press("ui_accept")
	await _settle()
	assert_bool(screen.is_closed()).is_false()
	assert_str(_world.party.at(0).held_item).is_empty()
	_press("ui_cancel")
	await _settle()
	assert_bool(is_instance_valid(screen)).is_false()
	assert_object(_world.screens.top()).is_same(bag)
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	assert_str(_world.party.at(1).held_item).is_empty()


func test_give_is_offered_for_an_item_held_with_a_pokemon_not_an_egg_in_the_menu_mode_only(
) -> void:
	_world.bag.add(&"potion")
	_world.bag.add(&"bell")
	_party([[&"ralts", {"egg": 100}]])
	_bag()
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Toss", "Cancel"])
	_press("ui_cancel")
	await _settle()
	_party([[&"pichu"]])
	# A game without a party screen: no Give.
	_world.screens.register(&"party", "")
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Toss", "Cancel"])
	_press("ui_cancel")
	await _settle()
	_world.screens.register(&"party", "res://addons/wildgrass/party/party_screen.tscn")
	_press("ui_right")
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Cancel"])
	_press("ui_cancel")
	await _settle()
	_press("ui_cancel")
	await _settle()
	# The hold mode chooses an item: no choices at all.
	var hold := _bag(&"hold")
	_press("ui_accept")
	assert_bool(hold.is_closed()).is_true()
	assert_str(hold.result).is_equal("potion")


func test_a_game_s_choices_show_where_it_puts_them_on_the_pokemon_they_suit() -> void:
	_party([[&"pichu", {"held": &"potion"}], [&"ralts", {"egg": 100}]])
	var taken: Array[WgPokemon] = []
	_world.party.add_choice(
		&"follow",
		"Follow",
		func(pokemon: WgPokemon) -> void: taken.append(pokemon),
		"",
		&"give",
		func(pokemon: WgPokemon) -> bool: return not pokemon.is_egg()
	)
	_world.party.add_choice(&"last", "Last", func(_pokemon: WgPokemon) -> void: pass)
	_world.party.add_choice(
		&"flagged", "Flagged", func(_pokemon: WgPokemon) -> void: pass, "lets_go", &"move"
	)
	_open()
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Move", "Follow", "Give", "Take", "Last"])
	_press("ui_cancel")
	await _settle()
	_world.story.set_flag(&"lets_go")
	_press("ui_right")
	_press("ui_accept")
	_write()
	# An egg: the test refuses it, and no Give to come before.
	assert_array(_choices()).is_equal(["Flagged", "Move", "Last"])
	_press("ui_cancel")
	await _settle()
	_press("ui_left")
	await _choose("Follow")
	await _settle()
	assert_array(taken).is_equal([_world.party.at(0)])
	assert_bool(_world.party.remove_choice(&"follow")).is_true()
	assert_bool(_world.party.remove_choice(&"follow")).is_false()
	(
		assert_array(
			_world.party.choices(_world.party.at(0)).map(
				func(choice: Dictionary) -> StringName: return choice["id"]
			)
		)
		. is_equal([&"last", &"flagged"])
	)
