extends GdUnitTestSuite

# What the PC asks as it opens: the boxes, the items, a game's lines, to log
# off; its sounds, once; what ends it from outside; the boxes alone with
# nothing to ask.

const Events := preload("res://tests/events/events_test.gd")
const World := preload("res://tests/support/pc_world.gd")

const WHAT := "What would you like to open?"
const ITEMS_WHAT := "What would you like to do with your items?"
const ALL := ["Pokémon Boxes", "Items", "Log off"]
const ITEM_ALL := ["Store", "Take out", "Toss", "Back"]

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _names() -> Array:
	return _world.screens.stack().map(
		func(screen: WgScreen) -> StringName: return screen.screen_name
	)


func test_off_it_opens_the_boxes_at_once_with_their_own_sounds() -> void:
	_world.pc.config().item_storage = false
	_world.turn_on()
	assert_array(_names()).is_equal([&"boxes"])
	assert_array(_world.pc_sounds()).is_equal([&"pc_on"])
	assert_bool(_world.is_left).is_false()
	_world.press("ui_cancel")
	assert_bool(_world.is_left).is_true()
	assert_array(_names()).is_empty()
	assert_array(_world.pc_sounds()).is_equal([&"pc_on", &"pc_off"])


func test_on_it_asks_what_to_open_and_cancel_or_log_off_leaves() -> void:
	for leaving: String in ["cancel", "log off"]:
		_world.turn_on()
		assert_array(_names()).is_equal([&"message_box"])
		assert_array(_world.asked()).is_equal([WHAT, ALL])
		if leaving == "cancel":
			_world.press("ui_cancel")
		else:
			_world.take("Log off")
		assert_bool(_world.is_left).is_true()
		await get_tree().process_frame
		assert_array(_names()).is_empty()
	assert_array(_world.pc_sounds()).is_equal([&"pc_on", &"pc_off", &"pc_on", &"pc_off"])


func test_the_sounds_play_once_through_the_boxes_and_back() -> void:
	_world.turn_on()
	_world.take("Pokémon Boxes")
	assert_object(_world.screens.top()).is_instanceof(WgBoxesScreen)
	assert_array(_world.pc_sounds()).is_equal([&"pc_on"])
	_world.press("ui_cancel")
	assert_array(_world.pc_sounds()).is_equal([&"pc_on"])
	assert_array(_world.asked()).is_equal([WHAT, ALL])
	assert_bool(_world.is_left).is_false()
	_world.press("ui_cancel")
	assert_bool(_world.is_left).is_true()
	assert_array(_world.pc_sounds()).is_equal([&"pc_on", &"pc_off"])


func test_the_items_are_asked_what_to_do_with_cancel_going_back_a_step() -> void:
	_world.turn_on()
	_world.take("Items")
	assert_array(_world.asked()).is_equal([ITEMS_WHAT, ITEM_ALL])
	_world.press("ui_cancel")
	assert_array(_world.asked()).is_equal([WHAT, ALL])
	# The cursor on the line taken.
	assert_int(_world.dialogue.box._selected).is_equal(1)
	_world.press("ui_accept")
	_world.take("Back")
	assert_array(_world.asked()).is_equal([WHAT, ALL])
	assert_bool(_world.is_left).is_false()


func test_each_choice_opens_the_bag_in_its_mode_then_asks_again() -> void:
	_world.bag.add(&"potion", 2)
	_world.pc.add(&"antidote")
	_world.turn_on()
	_world.take("Items")
	for choice: Array in [
		["Store", &"deposit"], ["Take out", &"withdraw"], ["Toss", &"toss_stored"]
	]:
		_world.take(choice[0])
		assert_str(_world.bag_screen().mode).is_equal(choice[1])
		_world.press("ui_cancel")
		assert_array(_world.asked()).is_equal([ITEMS_WHAT, ITEM_ALL])


func test_with_nothing_to_list_it_says_so_and_asks_again() -> void:
	# A key item is not stored; one stored is not tossed.
	_world.bag.add(&"bell")
	_world.turn_on()
	_world.take("Items")
	for choice: Array in [
		["Store", "You have nothing to store."],
		["Take out", "No item is stored."],
		["Toss", "No item stored can be tossed."],
	]:
		_world.take(choice[0])
		_world.write()
		assert_str(_world.box_text()).is_equal(choice[1])
		_world.press("ui_accept")
		assert_array(_world.asked()).is_equal([ITEMS_WHAT, ITEM_ALL])


func test_a_locked_bag_hides_the_items() -> void:
	_world.story.set_flag(&"bag_locked")
	_world.turn_on()
	assert_array(_world.asked()).is_equal([WHAT, ["Pokémon Boxes", "Log off"]])


func test_a_game_s_line_shows_where_it_puts_it_even_with_the_storage_off() -> void:
	_world.pc.config().item_storage = false
	var calls: Array[String] = []
	_world.pc.add_choice(
		&"mail", "Mail", func() -> void: calls.append("mail"), "has_mail", &"pokemon"
	)
	assert_array(_world.pc.choices()).is_equal([&"mail", &"pokemon", &"items"])
	# Its condition does not hold: nothing to ask, the boxes at once.
	_world.turn_on()
	assert_array(_names()).is_equal([&"boxes"])
	_world.press("ui_cancel")
	_world.story.set_flag(&"has_mail")
	_world.turn_on()
	assert_array(_world.asked()).is_equal([WHAT, ["Mail", "Pokémon Boxes", "Log off"]])
	_world.take("Mail")
	assert_array(calls).is_equal(["mail"])
	assert_array(_world.asked()).is_equal([WHAT, ["Mail", "Pokémon Boxes", "Log off"]])
	_world.press("ui_cancel")
	assert_bool(_world.pc.remove_choice(&"mail")).is_true()
	assert_bool(_world.pc.remove_choice(&"mail")).is_false()
	await get_tree().process_frame
	_world.turn_on()
	assert_array(_names()).is_equal([&"boxes"])


func test_a_line_is_waited_for_and_leaves_the_pc_if_it_answers_true() -> void:
	var box := {"answer": false}
	var act := func() -> bool:
		await get_tree().process_frame
		return box["answer"]
	_world.pc.add_choice(&"mail", "Mail", act)
	_world.turn_on()
	assert_array(_world.asked()).is_equal([WHAT, ["Pokémon Boxes", "Items", "Mail", "Log off"]])
	for answer: bool in [false, true]:
		box["answer"] = answer
		_world.take("Mail")
		assert_bool(_world.is_left).is_false()
		await _world.settle()
		assert_bool(_world.is_left).is_equal(answer)
	assert_array(_world.pc_sounds()).is_equal([&"pc_on", &"pc_off"])


func test_a_line_of_the_engine_s_id_replaces_it() -> void:
	_world.pc.config().item_storage = false
	var calls: Array[String] = []
	_world.pc.add_choice(&"pokemon", "My boxes", func() -> void: calls.append("mine"))
	_world.turn_on()
	assert_array(_world.asked()).is_equal([WHAT, ["My boxes", "Log off"]])
	_world.take("My boxes")
	assert_array(calls).is_equal(["mine"])


func test_opened_again_meanwhile_it_does_nothing() -> void:
	_world.turn_on()
	await _world.pc.open()
	assert_array(_names()).is_equal([&"message_box"])
	assert_array(_world.pc_sounds()).is_equal([&"pc_on"])
	_world.cancel()
	assert_bool(_world.is_left).is_true()


func test_the_map_changing_ends_it_wherever_the_player_is(
	step: String, _test_parameters := [["asked"], ["items"], ["nothing"], ["bag"], ["boxes"]]
) -> void:
	_world.turn_on()
	match step:
		"items":
			_world.take("Items")
		"nothing":
			_world.take("Items")
			_world.take("Take out")
		"bag":
			_world.bag.add(&"potion")
			_world.take("Items")
			_world.take("Store")
		"boxes":
			_world.take("Pokémon Boxes")
	_world.maps.covered.emit()
	# The PC ends at once; a screen opened from it stays until it is left.
	assert_bool(_world.is_left).is_true()
	if step in ["bag", "boxes"]:
		assert_array(_names()).is_equal([StringName(step)])
		_world.press("ui_cancel")
	await _world.settle()
	assert_array(_names()).is_empty()
	assert_array(_world.pc_sounds()).is_equal([&"pc_on", &"pc_off"])


func test_every_map_dropped_for_the_title_ends_it_wherever_the_player_is(
	step: String, _test_parameters := [["bag"], ["boxes"]]
) -> void:
	_world.turn_on()
	if step == "bag":
		_world.bag.add(&"potion")
		_world.take("Items")
		_world.take("Store")
	else:
		_world.take("Pokémon Boxes")
	_world.maps.clear()
	assert_bool(_world.is_left).is_true()
	_world.press("ui_cancel")
	await _world.settle()
	assert_array(_names()).is_empty()
	assert_array(_world.pc_sounds()).is_equal([&"pc_on", &"pc_off"])


func test_a_question_left_over_once_it_ended_opens_nothing() -> void:
	_world.turn_on()
	# The maps dropped alone leave the box: only the way to the title closes it.
	_world.maps.clear()
	assert_bool(_world.is_left).is_true()
	_world.take("Pokémon Boxes")
	await _world.settle()
	assert_array(_names()).is_empty()


func test_the_map_changing_with_no_pc_on_plays_nothing_of_it() -> void:
	_world.maps.covered.emit()
	_world.maps.clear()
	assert_array(_world.pc_sounds()).is_empty()


## A line of a game's on a node of the map, that waits.
class MapLine:
	extends Node
	signal answered
	var dialogue: WgDialogueService

	func speak() -> void:
		await dialogue.say("Hello")

	func wait() -> bool:
		await answered
		return true


func _line() -> MapLine:
	var line := MapLine.new()
	line.dialogue = _world.dialogue
	_world.root.add_child(line)
	return line


func test_a_line_whose_node_is_freed_as_it_waits_holds_the_pc_no_longer(
	first: String, _test_parameters := [["freed"], ["covered"]]
) -> void:
	var line := _line()
	_world.pc.add_choice(&"mail", "Mail", line.speak)
	_world.turn_on()
	_world.take("Mail")
	if first == "freed":
		line.free()
		_world.maps.covered.emit()
	else:
		_world.maps.covered.emit()
		line.free()
	assert_bool(_world.is_left).is_true()
	assert_array(_world.pc_sounds()).is_equal([&"pc_on", &"pc_off"])
	await _world.settle()
	_world.pc.remove_choice(&"mail")
	_world.turn_on()
	assert_array(_world.asked()).is_equal([WHAT, ALL])
	_world.cancel()
	assert_bool(_world.is_left).is_true()
	assert_array(_world.pc_sounds()).is_equal([&"pc_on", &"pc_off", &"pc_on", &"pc_off"])


func test_a_line_of_an_ended_opening_changes_nothing_of_the_next() -> void:
	var line := _line()
	_world.pc.add_choice(&"mail", "Mail", line.wait)
	_world.turn_on()
	_world.take("Mail")
	_world.maps.covered.emit()
	assert_bool(_world.is_left).is_true()
	await _world.settle()
	_world.pc.remove_choice(&"mail")
	_world.turn_on()
	# It answers true, which leaves the PC, but the one it was opened from.
	line.answered.emit()
	assert_bool(_world.is_left).is_false()
	assert_array(_world.asked()).is_equal([WHAT, ALL])
	_world.cancel()
	assert_bool(_world.is_left).is_true()
	await _world.settle()
	assert_array(_names()).is_empty()
	assert_array(_world.pc_sounds()).is_equal([&"pc_on", &"pc_off", &"pc_on", &"pc_off"])


func test_the_box_closed_under_it_ends_it(
	step: String, _test_parameters := [["asked"], ["items"], ["nothing"]]
) -> void:
	_world.turn_on()
	if step != "asked":
		_world.take("Items")
	if step == "nothing":
		_world.take("Take out")
	_world.dialogue.close()
	assert_bool(_world.is_left).is_true()
	await _world.settle()
	assert_array(_names()).is_empty()
	# Opened again, it asks as before.
	_world.turn_on()
	assert_array(_world.asked()).is_equal([WHAT, ALL])


func test_back_to_the_title_from_it_leaves_nothing_of_it() -> void:
	_world.bag.add(&"potion")
	_world.turn_on()
	_world.take("Items")
	_world.take("Store")
	assert_bool(_world.title.back()).is_true()
	await _world.settle()
	assert_bool(_world.is_left).is_true()
	assert_array(_names()).not_contains([&"bag", &"message_box"])


func _event_opening() -> WgEvent:
	_world.map({}, Vector2i(8, 8))
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.pages = [
		Events.page(
			[WgEventBoxes.new(), Events.switch_on(9)] as Array[WgEventCommand],
			{"trigger": WgEventPage.Trigger.AUTORUN}
		)
	]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(1.0 / 60.0)
	return event


func test_an_event_s_list_waits_until_the_player_logs_off() -> void:
	_event_opening()
	assert_array(_world.asked()).is_equal([WHAT, ALL])
	_world.take("Pokémon Boxes")
	_world.press("ui_cancel")
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_world.cancel()
	await _world.settle()
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_true()


func test_an_event_s_list_goes_on_once_the_box_is_closed_under_the_pc() -> void:
	_event_opening()
	_world.take("Items")
	_world.dialogue.close()
	await _world.settle()
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_true()
