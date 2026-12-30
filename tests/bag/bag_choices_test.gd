extends GdUnitTestSuite

# The choices a game adds to an item's in the bag (`bag.add_choice()`): where
# and when they show, and what the screen does once one ran.

signal gone_on

const World := preload("res://tests/support/bag_screen_world.gd")
const Menu := preload("res://addons/wildgrass/bag/bag_screen_menu.gd")
const ExaminingBag := preload("res://tests/support/examining_bag_screen.gd")

var _world: World
var _taken: Array[WgItem] = []


func before_test() -> void:
	_world = World.new(self)
	_taken = []


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _take(item: WgItem) -> void:
	_taken.append(item)


## Confirms the item under the cursor, its choices then shown.
func _confirm() -> Array[String]:
	_world.press("ui_accept")
	_world.write()
	return _world.choices()


## Every choice of the item under the cursor: the message box shows five.
func _offered() -> Array:
	var screen := _world.screens.top() as WgBagScreen
	var offered: Array = Menu.choices_of(screen, screen.selected())["choices"]
	return offered.map(func(text: String) -> String: return _world.texts.label(text).strip_edges())


## Takes choice `text` among those shown.
func _choose(text: String) -> void:
	_world.pick(_world.choices().find(text))
	await get_tree().process_frame


func _errors() -> Array:
	return _world.logged.filter(func(line: String) -> bool: return line.begins_with("ERROR"))


func test_a_game_s_choices_show_where_it_puts_them_on_the_items_they_suit() -> void:
	_world.items.add_use(&"potion", func(_id: StringName) -> bool: return true)
	_world.bag.add(&"potion", 2)
	_world.bag.add(&"antidote")
	var is_potion := func(item: WgItem) -> bool: return item.id == &"potion"
	_world.bag.add_choice(&"first", "First", _take, "", &"use")
	_world.bag.add_choice(&"look", "Look", _take, "", &"toss", is_potion)
	_world.bag.add_choice(&"last", "Last", _take)
	_world.bag.add_choice(&"before_last", "Before last", _take, "", &"last")
	_world.bag.add_choice(&"flagged", "Flagged", _take, "met_ghost", &"nowhere")
	_world.open()
	assert_array(_offered()).is_equal(
		["First", "Use", "Register", "Look", "Toss", "Before last", "Last", "Cancel"]
	)
	_confirm()
	await _choose("Look")
	assert_array(_taken).is_equal([_world.items.item(&"potion")])
	_world.story.set_flag(&"met_ghost")
	_world.press("ui_down")
	# No Use to come before: after the engine's.
	assert_array(_offered()).is_equal(["Toss", "First", "Before last", "Last", "Flagged", "Cancel"])
	_world.bag.add_choice(&"last", "Replaced", _take)
	assert_bool(_world.bag.remove_choice(&"flagged")).is_true()
	assert_bool(_world.bag.remove_choice(&"flagged")).is_false()
	assert_array(_offered()).is_equal(["Toss", "First", "Before last", "Replaced", "Cancel"])


func test_register_and_unregister_are_one_place() -> void:
	_world.bag.add(&"potion")
	_world.bag.add_choice(&"a", "A", _take, "", &"register")
	_world.bag.add_choice(&"b", "B", _take, "", &"unregister")
	_world.open()
	assert_array(_offered()).is_equal(["A", "B", "Register", "Toss", "Cancel"])
	_world.bag.register(&"potion", &"up")
	assert_array(_offered()).is_equal(["A", "B", "Deselect", "Toss", "Cancel"])


func test_a_choice_goes_before_give() -> void:
	(_world.items.item(&"antidote") as WgItem).holdable = true
	var species := WgSpecies.new()
	species.id = &"pichu"
	species.forms.append(WgSpeciesForm.new())
	_world.species.register(species)
	_world.party.add(_world.pokemon.make(&"pichu", 5))
	_world.bag.add(&"antidote")
	_world.bag.add_choice(&"look", "Look", _take, "", &"give")
	_world.open()
	assert_array(_offered()).is_equal(["Look", "Give", "Toss", "Cancel"])


func test_an_item_the_engine_offers_nothing_for_gets_the_game_s_choice() -> void:
	_world.bag.add(&"bell")
	var screen := _world.open(&"key_items")
	assert_array(_confirm()).is_equal(["Cancel"])
	_world.press("ui_accept")
	await get_tree().process_frame
	_world.bag.add_choice(&"ring", "Ring", _take)
	assert_array(_confirm()).is_equal(["Ring", "Cancel"])
	await _choose("Ring")
	assert_array(_taken).is_equal([_world.items.item(&"bell")])
	assert_bool(screen.is_closed()).is_false()
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()


func test_no_other_mode_offers_them() -> void:
	(_world.items.item(&"potion") as WgItem).holdable = true
	_world.bag.add(&"potion")
	_world.bag.add_choice(&"look", "Look", _take)
	var screen := _world.open_in(&"hold")
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_str(screen.result).is_equal("potion")
	assert_bool(_world.dialogue.is_open()).is_false()


func test_a_choice_that_takes_the_item_away_leaves_the_cursor_on_the_next() -> void:
	_world.three_medicines()
	_world.bag.add_choice(&"eat", "Eat", func(item: WgItem) -> void: _world.bag.remove(item.id))
	var screen := _world.open()
	_world.press("ui_down")
	for left: Array in [
		[["Potion", "Antidote"], "Antidote"], [["Potion"], "Cancel"], [[], "Cancel"]
	]:
		_confirm()
		await _choose("Eat")
		assert_array(_world.names(screen)).is_equal(left[0])
		assert_str(_world.selected_row(screen)).is_equal(left[1])
		if left[0] == ["Potion"]:
			_world.press("ui_up")
	assert_str(screen.selected()).is_empty()
	# The keys are taken again.
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()


func test_the_bag_waits_for_the_choice_then_takes_keys_again() -> void:
	_world.bag.add(&"potion")
	_world.bag.add_choice(&"wait", "Wait", func(_item: WgItem) -> void: await gone_on)
	var screen := _world.open()
	_confirm()
	await _choose("Wait")
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()
	gone_on.emit()
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_the_bag_closed_or_freed_while_the_choice_runs_goes_no_further() -> void:
	_world.bag.add(&"potion")
	_world.bag.add_choice(&"wait", "Wait", func(_item: WgItem) -> void: await gone_on)
	for freed: String in ["closed", "freed at the frame's end", "freed at once"]:
		var screen := _world.open()
		_confirm()
		await _choose("Wait")
		if freed == "freed at once":
			screen.free()
		else:
			screen.close()
		if freed == "freed at the frame's end":
			await get_tree().process_frame
			await get_tree().process_frame
			assert_bool(is_instance_valid(screen)).is_false()
		# A common event started meanwhile is not the closed bag's to leave for.
		_world.events.start_common(1)
		gone_on.emit()
		if is_instance_valid(screen):
			assert_bool(screen.left_for_map).is_false()
			assert_bool((screen.get_node("Box/Details") as Control).visible).is_false()
		await get_tree().process_frame
		assert_object(_world.screens.top()).is_null()
	assert_array(_errors()).is_empty()


func test_a_choice_that_starts_a_common_event_leaves_the_bag_for_the_map() -> void:
	_world.bag.add(&"potion")
	_world.bag.add_choice(
		&"call",
		"Call",
		func(_item: WgItem) -> void: _world.events.commons.start_call(func() -> void: pass)
	)
	var screen := _world.open()
	var left: Array[bool] = []
	screen.closed.connect(func() -> void: left.append(screen.left_for_map))
	_confirm()
	await _choose("Call")
	assert_array(left).is_equal([true])
	assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()
	assert_bool(_world.events.commons.is_common_wanted()).is_true()


func test_a_game_s_screen_that_asks_its_own_way_goes_on_working() -> void:
	_world.screens.set_scene(&"bag", _world.sandbox.scene("my_bag.tscn", ExaminingBag))
	_world.bag.add(&"potion")
	_world.bag.add_choice(&"look", "Look", _take)
	var screen := _world.open() as ExaminingBag
	assert_array(_confirm()).is_equal(["Register", "Toss", "Look", "Examine", "Cancel"])
	await _choose("Examine")
	assert_array(screen.examined).is_equal([&"potion"])
	assert_array(_taken).is_empty()
	_confirm()
	await _choose("Look")
	assert_array(_taken).has_size(1)
	assert_int(screen.confirms).is_equal(2)
