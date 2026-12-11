extends GdUnitTestSuite

# The bag screen (feature 8): sorting a pocket and searching the bag.

const World := preload("res://tests/support/bag_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_sort_key_asks_how_sorts_the_pocket_and_says_so() -> void:
	_world.three_medicines()
	var screen := _world.open()
	_world.press("ui_down")
	_press_sort()
	_world.write()
	assert_str(_world.box_text()).is_equal("How do you want to sort your items?")
	assert_array(_world.choices()).is_equal(
		["By Name", "By Number", "Favourites first", "Search", "Cancel"]
	)
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_false()
	_world.press("ui_accept")
	(
		assert_array(_world.rows(screen).map(func(row: Array) -> String: return row[0]))
		. is_equal(["Antidote", "Elixir", "Potion"])
	)
	assert_str(screen.selected()).is_equal("elixir")
	_world.write()
	assert_str(_world.box_text()).is_equal("Sorted items by name!")
	# Keys wait while it says so.
	_world.press("ui_down")
	assert_str(screen.selected()).is_equal("elixir")
	_world.press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()
	_press_sort()
	_world.write()
	_world.press("ui_down")
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("Sorted items by number!")


func test_a_sort_cancelled_sorts_nothing_and_says_nothing() -> void:
	_world.three_medicines()
	var screen := _world.open()
	_press_sort()
	_world.write()
	_world.press("ui_cancel")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	(
		assert_array(_world.rows(screen).map(func(row: Array) -> String: return row[0]))
		. is_equal(["Potion", "Elixir", "Antidote"])
	)
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()
	_world.press("ui_down")
	assert_str(screen.selected()).is_equal("elixir")


func test_one_item_offers_the_search_only_and_nothing_at_all_the_buzzer() -> void:
	var sounds := Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	# The keys taken with their own sound, which the sounds replaced miss.
	var loud: Array[String] = []
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void:
			if not event.has_meta(&"quiet"):
				loud.append(str((event as InputEventAction).action))
	)
	_world.screens.open(&"bag")
	_press_sort()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array([sounds.played, loud]).is_equal([[&"buzzer"], []])
	_world.bag.add(&"potion")
	_press_sort()
	_world.write()
	assert_array(_world.choices()).is_equal(["Search", "Cancel"])
	assert_array(sounds.played).has_size(1)


func test_a_sort_by_a_script_shows_at_once() -> void:
	_world.three_medicines()
	var screen := _world.open()
	_world.bag.sort(&"medicine", &"name")
	(
		assert_array(_world.rows(screen).map(func(row: Array) -> String: return row[0]))
		. is_equal(["Antidote", "Elixir", "Potion"])
	)
	var listeners := _world.bag.sorted.get_connections().size()
	_world.press("ui_cancel")
	assert_int(_world.bag.sorted.get_connections().size()).is_equal(listeners - 1)


func test_a_sort_key_left_empty_does_nothing() -> void:
	_world.sandbox.write_json(
		"config/bag.json",
		{"actions": {"sort": ""}, "pockets": [{"id": "medicine", "name": "Medicine"}]}
	)
	_world.three_medicines()
	_world.open()
	_press_sort()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(_world.logged).is_empty()


func test_a_sort_key_godot_lacks_is_logged_once() -> void:
	_world.sandbox.write_json(
		"config/bag.json",
		{"actions": {"sort": "no_such_action"}, "pockets": [{"id": "medicine", "name": "Medicine"}]}
	)
	_world.open()
	_press_sort()
	_press_sort()
	assert_bool(_world.dialogue.is_open()).is_false()
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("no input action 'no_such_action'")
			)
		)
		. has_size(1)
	)


func test_favourites_first_sorts_and_says_nothing_and_is_not_offered_in_the_favourites() -> void:
	_world.registering()
	_world.bag.register(&"antidote")
	_world.bag.register(&"elixir")
	var screen := _world.open()
	_press_sort()
	_world.write()
	_world.pick(2)
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	(
		assert_array(_world.rows(screen).map(func(row: Array) -> String: return row[0]))
		. is_equal(["Antidote", "Elixir", "Potion"])
	)
	_world.press("ui_right")
	_press_sort()
	_world.write()
	assert_array(_world.choices()).is_equal(["By Name", "By Number", "Search", "Cancel"])
	_world.pick(0)
	(
		assert_array(_world.rows(screen).map(func(row: Array) -> String: return row[0]))
		. is_equal(["Antidote", "Elixir"])
	)
	_world.write()
	assert_str(_world.box_text()).is_equal("Sorted items by name!")


func test_a_bag_that_does_not_register_does_not_offer_favourites_first() -> void:
	_world.registering([{"id": "medicine", "name": "Medicine"}], {"register": false})
	_world.open()
	_press_sort()
	_world.write()
	assert_array(_world.choices()).is_equal(["By Name", "By Number", "Search", "Cancel"])


func test_search_lists_what_the_letters_typed_find() -> void:
	var screen := await _searching_bag()
	assert_bool(screen.is_searching()).is_true()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(_world.names(screen)).is_empty()
	assert_str(_world.pocket_name(screen)).is_equal("Searching...")
	var typed := screen.get_node("Box/Search") as Label
	assert_bool(typed.visible).is_true()
	_world.type("pot")
	assert_str(typed.text).is_equal("pot")
	assert_array(_world.names(screen)).is_equal(["Potion", "Super Potion"])
	# Backspace goes on while held.
	_key(KEY_BACKSPACE)
	_key(KEY_BACKSPACE, true)
	assert_str(typed.text).is_equal("p")
	_key(KEY_BACKSPACE)
	_key(KEY_BACKSPACE)
	assert_str(typed.text).is_empty()
	assert_array(_world.names(screen)).is_empty()
	# A space types; case aside.
	_world.type("R P")
	assert_array(_world.names(screen)).is_equal(["Super Potion"])
	for step in 3:
		_key(KEY_BACKSPACE)
	# Accents aside.
	_world.type("eli")
	assert_array(_world.names(screen)).is_equal(["Élixir"])


func test_a_letter_that_finds_nothing_stands_for_any_and_a_key_held_types_once() -> void:
	var screen := await _searching_bag()
	_world.type("pxt")
	assert_str((screen.get_node("Box/Search") as Label).text).is_equal("pxt")
	assert_array(_world.names(screen)).is_equal(["Potion", "Super Potion"])
	var held := InputEventKey.new()
	held.keycode = KEY_I
	held.unicode = "i".unicode_at(0)
	held.pressed = true
	held.echo = true
	_world.screens.handle_input(held)
	assert_str((screen.get_node("Box/Search") as Label).text).is_equal("pxt")
	_world.type("abcdefghijklmnopqrstuvwxyz")
	assert_int((screen.get_node("Box/Search") as Label).text.length()).is_equal(25)


func test_a_modifier_alone_neither_types_nor_cancels_shift_types_an_upper_case_letter() -> void:
	var screen := await _searching_bag()
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	shift.physical_keycode = KEY_SHIFT
	shift.location = KEY_LOCATION_LEFT
	shift.pressed = true
	InputMap.action_add_event("ui_cancel", shift)
	_world.screens.handle_input(shift)
	_world.type("P")
	InputMap.action_erase_event("ui_cancel", shift)
	assert_bool(screen.is_searching()).is_true()
	assert_str((screen.get_node("Box/Search") as Label).text).is_equal("P")
	# Any modifier alone, even one that cancels: nothing typed, still searching.
	for keycode: Key in [KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]:
		var modifier := InputEventKey.new()
		modifier.keycode = keycode
		modifier.physical_keycode = keycode
		modifier.pressed = true
		InputMap.action_add_event("ui_cancel", modifier)
		_world.screens.handle_input(modifier)
		InputMap.action_erase_event("ui_cancel", modifier)
		assert_bool(screen.is_searching()).is_true()
		assert_str((screen.get_node("Box/Search") as Label).text).is_equal("P")


func test_enter_goes_to_the_item_in_its_pocket_and_keys_do_nothing_meanwhile() -> void:
	var screen := await _searching_bag(&"key_items")
	_world.type("o")
	assert_array(_world.names(screen)).is_equal(["Potion", "Antidote", "Super Potion"])
	_world.press("ui_down")
	# A letter typed puts the cursor back on the first found.
	_world.type("t")
	assert_str(screen.selected()).is_equal("potion")
	_key(KEY_BACKSPACE)
	_world.press("ui_down")
	_world.press("ui_down")
	_world.press("ui_left")
	_world.press("ui_right")
	_press_sort()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_str(screen.selected()).is_equal("super_potion")
	# Enter held from before does nothing.
	_key(KEY_ENTER, true)
	assert_bool(screen.is_searching()).is_true()
	_key(KEY_ENTER)
	assert_bool(screen.is_searching()).is_false()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_str(screen.pocket).is_equal("medicine")
	assert_str(_world.pocket_name(screen)).is_equal("Medicine")
	assert_bool((screen.get_node("Box/Search") as Label).visible).is_false()
	assert_str(screen.selected()).is_equal("super_potion")


func test_cancel_or_enter_with_nothing_found_leaves_where_it_was() -> void:
	var screen := await _searching_bag()
	_world.press("ui_down")
	_world.type("e")
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()
	assert_bool(screen.is_searching()).is_false()
	assert_str(screen.pocket).is_equal("medicine")
	assert_str(screen.selected()).is_equal("potion")
	_press_sort()
	_world.write()
	_world.pick(_world.choices().find("Search"))
	await get_tree().process_frame
	_key(KEY_ENTER)
	assert_bool(screen.is_searching()).is_false()
	assert_str(screen.selected()).is_equal("potion")


func test_the_gamepad_s_confirm_goes_to_the_item_too() -> void:
	var screen := await _searching_bag()
	_world.type("bel")
	_world.press("ui_accept")
	assert_str(screen.pocket).is_equal("key_items")
	assert_str(screen.selected()).is_equal("bell")
	assert_bool(_world.dialogue.is_open()).is_false()


func test_the_bag_changing_or_closing_meanwhile() -> void:
	var screen := await _searching_bag()
	_world.press("ui_down")
	_world.type("o")
	_world.bag.remove(&"potion")
	assert_array(_world.names(screen)).is_equal(["Antidote", "Super Potion"])
	screen.close()
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 0})


func test_search_in_the_hold_mode_finds_in_its_pockets_only() -> void:
	(_world.items.item(&"antidote") as WgItem).holdable = true
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	_world.bag.add(&"bell")
	var screen := (
		_world.screens.open(&"bag", {"mode": &"hold", "pockets": ["medicine"]}) as WgBagScreen
	)
	_press_sort()
	_world.write()
	_world.pick(_world.choices().find("Search"))
	await get_tree().process_frame
	_world.type("e")
	assert_array(_world.names(screen)).is_equal(["Antidote"])
	_key(KEY_ENTER)
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_str(screen.result).is_equal("antidote")


func test_in_a_search_the_cancel_line_ends_what_is_found_and_leaves_as_it_was() -> void:
	var screen := await _searching_bag()
	_world.type("pot")
	_world.press("ui_up")
	assert_str(_world.selected_row(screen)).is_equal("Cancel")
	# The bag changing keeps it there.
	_world.bag.add(&"potion")
	assert_str(_world.selected_row(screen)).is_equal("Cancel")
	_world.press("ui_accept")
	assert_bool(screen.is_searching()).is_false()
	assert_bool(screen.is_closed()).is_false()
	assert_str(screen.selected()).is_equal("potion")


func _press_sort() -> void:
	var event := InputEventAction.new()
	event.action = "ui_focus_prev"
	event.pressed = true
	_world.screens.handle_input(event)


func _key(keycode: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	event.echo = echo
	_world.screens.handle_input(event)


func _searching_bag(pocket: StringName = &"medicine") -> WgBagScreen:
	_world.item(&"super_potion", "Super Potion", &"medicine", "Heals 60 HP.")
	_world.item(&"elixir", "Élixir", &"medicine", "Restores PP.")
	for id: StringName in [&"potion", &"antidote", &"super_potion", &"elixir", &"bell"]:
		_world.bag.add(id)
	var screen := _world.open(pocket)
	_press_sort()
	_world.write()
	_world.pick(_world.choices().find("Search"))
	await get_tree().process_frame
	return screen


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)
