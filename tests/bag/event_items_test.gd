extends GdUnitTestSuite

# Items that start a common event (feature 32), as a Godot game makes them:
# a WgItem of kind `event` and a common event resource.

const World := preload("res://tests/support/walking_world.gd")

const STEP := 1.0 / 60.0

var _world: World
var _player: WgWalker


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 5), WgPlayerInput.new())
	_world.maps.traveller = _player
	_world.trainer.name = "Ash"
	# The engine's screens find its events; the test's are given, and taken
	# back after (the menu would keep them alive).
	_world.menu.services["events"] = _world.events
	_world.sandbox.write_json("config/bag.json", {"pockets": [{"id": "key_items", "name": "Key Items"}, {"id": "items", "name": "Items"}]})
	_world.sandbox.set_setting("wildgrass/paths/common_events", _world.sandbox.root + "common_events/")
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "common_events")
	var fishing := WgCommonEvent.new()
	var hooked := WgEventSetSwitches.new()
	hooked.first = 2
	hooked.last = 2
	hooked.on = true
	fishing.commands = [hooked]
	ResourceSaver.save(fishing, _world.sandbox.root + "common_events/7.tres")
	var rod := _item(&"rod", "Old Rod", &"key_items", {"common_event": 7, "condition": "by_water"})
	rod.consumed = false
	_item(&"rope", "Escape Rope", &"items", {"common_event": 7})
	_item(&"map", "Town Map", &"items", {"common_event": 77})


func after_test() -> void:
	_world.menu.services.erase("events")
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, item_name: String, pocket: StringName, data: Dictionary) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.name = item_name
	item.kind = &"event"
	item.pocket = pocket
	item.usable = true
	item.data = data
	_world.items.register(item)
	_world.bag.add(id)
	return item


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Writes the message under way at once.
func _write() -> void:
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)


## The bag's Use on the item under the cursor, then what it says, written.
func _use_in_bag() -> void:
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await get_tree().process_frame
	_write()


func _advance(frames := 1) -> void:
	for _frame in frames:
		_world.events.advance(STEP)


## True once the common event ran.
func _ran() -> bool:
	return _world.story.has(&"switch_2")


func _bag(pocket: StringName) -> WgBagScreen:
	return _world.screens.open(&"bag", {"pocket": pocket, "bag": _world.bag, "dialogue": _world.dialogue, "texts": _world.texts, "events": _world.events}) as WgBagScreen


func _stack() -> Array[StringName]:
	var names: Array[StringName] = []
	for screen: WgScreen in _world.screens.stack():
		names.append(screen.screen_name)
	return names


func test_used_from_the_bag_of_the_menu_it_says_so_then_closes_both_and_its_event_runs_on_the_map() -> void:
	_world.story.set_flag(&"by_water")
	var menu := _world.menu.open() as WgMenuScreen
	_press("ui_accept")
	await _use_in_bag()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Ash used the Old Rod.")
	_advance(3)
	assert_bool(_ran()).override_failure_message("ran under the bag").is_false()
	_press("ui_accept")
	await get_tree().process_frame
	assert_array(_stack()).is_empty()
	assert_bool(not is_instance_valid(menu) or menu.is_closed()).is_true()
	assert_bool(_world.events.is_common_wanted()).is_true()
	assert_int(_world.bag.count(&"rod")).is_equal(1)
	_advance()
	assert_bool(_ran()).is_true()
	assert_bool(_world.events.is_common_wanted()).is_false()


func test_its_condition_failing_it_says_not_now_and_nothing_is_used_or_closed() -> void:
	var bag := _bag(&"key_items")
	await _use_in_bag()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Ash! This isn't the time for that!")
	_press("ui_accept")
	await get_tree().process_frame
	assert_array(_stack()).is_equal([&"bag"])
	assert_bool(bag.is_closed()).is_false()
	assert_bool(_world.events.is_common_wanted()).is_false()
	_advance(2)
	assert_bool(_ran()).is_false()


func test_one_used_up_leaves_the_bag_before_its_event_one_kept_stays() -> void:
	_bag(&"items")
	await _use_in_bag()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Ash used the Escape Rope.")
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.bag.has(&"rope")).is_false()
	assert_bool(_ran()).is_false()
	_advance()
	assert_bool(_ran()).is_true()


func test_a_common_event_that_does_not_exist_is_logged_and_nothing_is_used_said_or_closed() -> void:
	var bag := _bag(&"items")
	_press("ui_down")
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_bool(bag.is_closed()).is_false()
	assert_bool(_world.bag.has(&"map")).is_true()
	assert_bool(_world.events.is_common_wanted()).is_false()
	assert_array(_world.logged.filter(func(line: String) -> bool: return line.begins_with("ERROR"))).is_equal(["ERROR map: no common event 77 to start"])


func test_from_the_bag_opened_by_its_key_the_bag_closes() -> void:
	_world.story.set_flag(&"by_water")
	assert_bool(_world.menu.open_entry(&"bag")).is_true()
	assert_array(_stack()).is_equal([&"bag"])
	await _use_in_bag()
	_press("ui_accept")
	await get_tree().process_frame
	assert_array(_stack()).is_empty()
	_advance()
	assert_bool(_ran()).is_true()


func test_from_the_shortcuts_the_screen_closes_and_the_event_runs_refused_it_stays() -> void:
	_world.bag.register(&"rod", &"up")
	var shortcuts := _world.menu.open_shortcuts()
	_press("ui_up")
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Ash! This isn't the time for that!")
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(shortcuts.is_closed()).is_false()
	_world.story.set_flag(&"by_water")
	_press("ui_up")
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Ash used the Old Rod.")
	_press("ui_accept")
	await get_tree().process_frame
	assert_array(_stack()).is_empty()
	_advance()
	assert_bool(_ran()).is_true()


func test_a_common_event_wanted_waits_while_a_screen_is_open_and_goes_first() -> void:
	var bag := _bag(&"items")
	_world.events.start_common(7)
	var by_itself := WgCommonEvent.new()
	by_itself.trigger = WgCommonEvent.Trigger.AUTORUN
	by_itself.switch = &"switch_8"
	var off := WgEventSetSwitches.new()
	off.first = 8
	off.last = 8
	off.on = false
	by_itself.commands = [off]
	ResourceSaver.save(by_itself, _world.sandbox.root + "common_events/9.tres")
	_world.story.set_flag(&"switch_8")
	_advance(3)
	assert_bool(_ran()).is_false()
	assert_bool(_world.story.has(&"switch_8")).override_failure_message("another list ran first").is_true()
	bag.close()
	_advance()
	assert_bool(_ran()).is_true()
	assert_bool(_world.story.has(&"switch_8")).is_true()
