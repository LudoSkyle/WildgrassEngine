extends GdUnitTestSuite

# The bag screen (feature 8): what an item offers (use, register, toss),
# the favourites, and the hold and battle modes.

signal used_up

const SortTest := preload("res://tests/bag/bag_screen_sort_test.gd")
const World := preload("res://tests/support/bag_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_an_item_offers_use_with_a_use_toss_when_consumed_and_cancel() -> void:
	_world.items.add_use(&"potion", func(_id: StringName) -> bool: return true)
	_world.bag.add(&"potion", 3)
	_world.bag.add(&"bell")
	var screen := _world.open()
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("Potion is selected.")
	assert_array(_world.choices()).is_equal(["Use", "Register", "Toss", "Cancel"])
	var details := screen.get_node("Box/Details") as Control
	assert_bool(details.visible).is_false()
	_world.press("ui_accept")
	assert_array(_world.rows(screen)).is_equal([["Potion", "×2"]])
	assert_bool(details.visible).is_true()
	await get_tree().process_frame
	screen.close()
	screen = _world.open(&"key_items")
	assert_str(screen.selected()).is_equal("bell")
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Cancel"])


func test_toss_asks_how_many_unless_there_is_one_then_yes_or_no() -> void:
	# Not usable: nothing to register, Toss comes first.
	(_world.items.item(&"potion") as WgItem).usable = false
	_world.bag.add(&"potion", 3)
	_world.open()
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Toss", "Cancel"])
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("Toss how many Potions?")
	assert_str((_world.dialogue.box.get_node("Number/Value") as Label).text).is_equal("1")
	_world.press("ui_up")
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("Throw away 2 Potions?")
	_world.press("ui_accept")
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	await get_tree().process_frame
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("Throw away 1 Potion?")
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_toss_cancelled_at_how_many_takes_nothing_and_asks_nothing_more() -> void:
	# Not usable: nothing to register, Toss comes first.
	(_world.items.item(&"potion") as WgItem).usable = false
	_world.bag.add(&"potion", 3)
	_world.open()
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_cancel")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_int(_world.bag.count(&"potion")).is_equal(3)


func test_keys_wait_for_an_item_in_use_then_cancel_closes_and_lets_go_of_the_bag() -> void:
	var listeners := _world.bag.changed.get_connections().size()
	_world.items.add_use(&"potion", func(_id: StringName) -> void: await used_up)
	_world.bag.add(&"potion", 3)
	var screen := _world.open()
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_accept")
	await get_tree().process_frame
	assert_object(_world.screens.top()).is_same(screen)
	_world.press("ui_accept")
	_world.press("ui_cancel")
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_bool(screen.is_closed()).is_false()
	used_up.emit()
	assert_int(_world.bag.count(&"potion")).is_equal(2)
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	assert_int(_world.bag.changed.get_connections().size()).is_equal(listeners)


func test_the_hold_mode_shows_the_pockets_asked_and_closes_with_an_item_a_pokemon_can_hold(
) -> void:
	(_world.items.item(&"antidote") as WgItem).holdable = true
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	_world.bag.add(&"bell")
	var screen := (
		_world.screens.open(
			&"bag", {"mode": &"hold", "pockets": ["key_items", "medicine", "nowhere"]}
		)
		as WgBagScreen
	)
	assert_array(screen.pockets).is_equal([&"key_items", &"medicine"])
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("no pocket 'nowhere'")
			)
		)
		. has_size(1)
	)
	assert_str(_world.pocket_name(screen)).is_equal("Key Items")
	var sounds := SortTest.Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	screen.audio = sounds
	var loud := [0]
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: loud[0] += 0 if event.has_meta(&"quiet") else 1
	)
	# Not holdable: refused with the buzzer alone, nothing asked, still open.
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array([sounds.played, loud[0]]).is_equal([[&"buzzer"], 0])
	_world.press("ui_right")
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_str(screen.result).is_equal("antidote")
	assert_int(_world.bag.count(&"antidote")).is_equal(1)


func test_the_hold_mode_cancelled_closes_with_no_item() -> void:
	_world.bag.add(&"potion")
	var screen := _world.screens.open(&"bag", {"mode": &"hold"}) as WgBagScreen
	assert_int(screen.pockets.size()).is_equal(3)
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	assert_str(screen.result).is_empty()


func test_the_battle_mode_shows_its_pockets_the_items_for_battles_and_says_a_refusal() -> void:
	_world.bag.config().battle_pockets.assign(["berries", "medicine"])
	(_world.items.item(&"potion") as WgItem).battle_usable = true
	(_world.items.item(&"antidote") as WgItem).battle_usable = true
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	_world.trainer.name = "Red"
	var asked: Array[StringName] = []
	var refusal := func(id: StringName) -> String:
		asked.append(id)
		return "{player} can't use {item} now." if id == &"potion" else ""
	var screen := _world.open_in(&"battle", {"refusal": refusal})
	assert_array(screen.pockets).is_equal([&"berries", &"medicine"])
	assert_str(_world.pocket_name(screen)).is_equal("Berries")
	_world.press("ui_right")
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("Red can't use Potion now.")
	_world.press("ui_accept")
	await get_tree().process_frame
	assert_bool(screen.is_closed()).is_false()
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_array(asked).is_equal([&"potion", &"antidote"])
	assert_str(screen.result).is_equal("antidote")
	assert_int(_world.bag.count(&"antidote")).is_equal(1)


func test_the_battle_mode_leaves_out_the_items_not_for_battles_even_found() -> void:
	(_world.items.item(&"antidote") as WgItem).battle_usable = true
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	var screen := _world.open_in(&"battle")
	assert_array(screen.pockets).is_equal([&"medicine", &"key_items", &"berries"])
	assert_array(screen.shown()).is_equal([&"antidote"])
	# Searched: "o" finds the antidote only.
	screen._start_search()
	_world.type("o")
	assert_array(_world.names(screen)).is_equal(["Antidote"])


func test_register_asks_where_and_unregister_asks_nothing() -> void:
	_world.registering()
	var screen := _world.open()
	_world.press("ui_accept")
	_world.write()
	_world.pick(0)
	_world.write()
	assert_str(_world.box_text()).is_equal("Register Potion where?")
	assert_array(_world.choices()).is_equal(["↑", "←", "↓", "→", "Favourite"])
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_false()
	_world.pick(1)
	await get_tree().process_frame
	assert_str(_world.bag.on_key(&"left")).is_equal("potion")
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()
	# Registered, it offers to unregister; done at once.
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Deselect", "Toss", "Cancel"])
	_world.pick(0)
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_bool(_world.bag.is_registered(&"potion")).is_false()
	# As a favourite.
	_world.press("ui_down")
	_world.press("ui_accept")
	_world.write()
	_world.pick(0)
	_world.write()
	_world.pick(4)
	assert_array(_world.bag.registered()).is_equal([&"elixir"])


func test_register_cancelled_registers_nothing() -> void:
	_world.registering()
	_world.open()
	_world.press("ui_accept")
	_world.write()
	_world.pick(0)
	_world.write()
	_world.press("ui_cancel")
	await get_tree().process_frame
	assert_array(_world.bag.registered()).is_empty()
	assert_bool(_world.dialogue.is_open()).is_false()


func test_an_item_not_usable_or_a_bag_that_does_not_register_offers_no_register() -> void:
	_world.registering(
		[
			{"id": "medicine", "name": "Medicine"},
			{"id": "favourites", "name": "Favourites", "registered": true}
		],
		{"register": false}
	)
	var screen := _world.open()
	assert_array(screen.pockets).is_equal([&"medicine"])
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Toss", "Cancel"])
	_world.press("ui_cancel")
	await get_tree().process_frame
	# Not offered, but one registered by a script still offers Deselect.
	_world.bag.register(&"potion")
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Deselect", "Toss", "Cancel"])


func test_an_item_not_usable_offers_no_register() -> void:
	_world.registering()
	_world.open()
	_world.press("ui_down")
	_world.press("ui_down")
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Toss", "Cancel"])


func test_the_favourites_pocket_lists_the_registered_held_and_follows_them() -> void:
	_world.registering()
	_world.bag.register(&"antidote")
	_world.bag.register(&"elixir", &"down")
	_world.bag.register(&"bell")
	var screen := _world.open(&"favourites")
	assert_str(_world.pocket_name(screen)).is_equal("Favourites")
	(
		assert_array(_world.rows(screen).map(func(row: Array) -> String: return row[0]))
		. is_equal(["Elixir", "Antidote"])
	)
	_world.press("ui_down")
	_world.press("ui_accept")
	_world.write()
	_world.pick(0)
	await get_tree().process_frame
	(
		assert_array(_world.rows(screen).map(func(row: Array) -> String: return row[0]))
		. is_equal(["Elixir"])
	)
	assert_str(screen.selected()).is_empty()
	# A script's registration shows at once.
	_world.bag.register(&"potion")
	(
		assert_array(_world.rows(screen).map(func(row: Array) -> String: return row[0]))
		. is_equal(["Elixir", "Potion"])
	)
	var listeners := _world.bag.registered_changed.get_connections().size()
	_world.press("ui_cancel")
	assert_int(_world.bag.registered_changed.get_connections().size()).is_equal(listeners - 1)


func test_the_favourites_pocket_shows_in_the_menu_mode_only() -> void:
	_world.registering()
	assert_array(_world.open_in(&"hold").pockets).is_equal([&"medicine"])
	_world.press("ui_cancel")
	assert_array(_world.open_in(&"hold", {"pockets": ["favourites", "medicine"]}).pockets).is_equal(
		[&"medicine"]
	)
	_world.press("ui_cancel")
	assert_array(_world.open_in(&"menu").pockets).is_equal([&"medicine", &"favourites"])
