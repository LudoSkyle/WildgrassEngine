extends GdUnitTestSuite

# RPG Maker's commands of lot 13 (feature 21): items changed, encounters
# forbidden, a button awaited, the player made transparent, the menu and
# the save screen called. Lists built by the tests.

const World := preload("res://tests/support/walking_world.gd")
const Run := preload("res://addons/wildgrass/events/event_run.gd")

const STEP := 1.0 / 60.0

var _world: World
var _player: WgWalker
var _gifts: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(8, 8))
	_player = _world.walker(Vector2i(2, 2), WgPlayerInput.new())
	_world.maps.traveller = _player
	_gifts = []
	_world.bag.given.connect(
		func(id: StringName, count: int) -> void: _gifts.append("%s %d" % [id, count])
	)
	for entry: Array in [[&"potion", &"medicine", true], [&"bell", &"key_items", false]]:
		var item := WgItem.new()
		item.id = entry[0]
		item.pocket = entry[1]
		item.consumed = entry[2]
		_world.items.register(item)


func after_test() -> void:
	for action: String in ["ui_accept", "ui_cancel", "ui_up"]:
		Input.action_release(action)
	_world.root.free()
	_world.cleanup()


static func _items(item: StringName, amount: int, take := false) -> WgEventChangeItems:
	var made := WgEventChangeItems.new()
	made.item = item
	made.amount = amount
	made.take = take
	return made


static func _switch_on() -> WgEventSetSwitches:
	var made := WgEventSetSwitches.new()
	return made


## A list of `commands` started, then one frame run.
func _start(commands: Array[WgEventCommand]) -> Run:
	var run := Run.new(_world.events)
	run.setup(commands, null)
	run.advance(STEP)
	return run


func test_items_are_given_with_their_jingle_or_taken_all_at_most() -> void:
	var bag := _world.bag
	_start([_items(&"potion", 3)] as Array[WgEventCommand])
	assert_array([bag.count(&"potion"), _gifts]).is_equal([3, ["potion 3"]])
	_start([_items(&"potion", 5, true)] as Array[WgEventCommand])
	assert_int(bag.count(&"potion")).is_equal(0)
	# Nothing held, nothing to take.
	_start([_items(&"potion", 1, true)] as Array[WgEventCommand])
	assert_int(bag.count(&"potion")).is_equal(0)


func test_items_by_a_variable_a_value_below_nothing_going_the_other_way() -> void:
	var bag := _world.bag
	var by_variable := _items(&"potion", 0)
	by_variable.by_variable = true
	by_variable.variable = 4
	_world.story.set_value(&"variable_4", 6)
	_start([by_variable] as Array[WgEventCommand])
	assert_int(bag.count(&"potion")).is_equal(6)
	_world.story.set_value(&"variable_4", -2)
	_start([by_variable] as Array[WgEventCommand])
	assert_int(bag.count(&"potion")).is_equal(4)
	by_variable.take = true
	_start([by_variable] as Array[WgEventCommand])
	assert_array([bag.count(&"potion"), _gifts]).is_equal([6, ["potion 6", "potion 2"]])


func test_items_the_bag_cannot_hold_are_given_none() -> void:
	_start([_items(&"bell", 2), _items(&"nothing", 1)] as Array[WgEventCommand])
	assert_array([_world.bag.count(&"bell"), _gifts]).is_equal([0, []])
	_start([_items(&"bell", 1)] as Array[WgEventCommand])
	assert_array([_world.bag.count(&"bell"), _gifts]).is_equal([1, ["bell 1"]])


func test_encounters_are_forbidden_then_allowed_again() -> void:
	var forbid := WgEventEncounters.new()
	forbid.allowed = false
	_start([forbid] as Array[WgEventCommand])
	assert_bool(_world.encounters.disabled).is_true()
	_start([WgEventEncounters.new()] as Array[WgEventCommand])
	assert_bool(_world.encounters.disabled).is_false()


func test_the_player_made_transparent_is_not_drawn_and_the_save_keeps_it() -> void:
	var looks := _world.player_look
	var hide := WgEventPlayerTransparent.new()
	_start([hide] as Array[WgEventCommand])
	assert_bool(_player.visible).is_false()
	var saved: Variant = JSON.parse_string(JSON.stringify(looks.state()))
	looks.reset()
	assert_array([looks.transparent, _player.visible]).is_equal([false, true])
	looks.restore(saved)
	assert_array([looks.transparent, _player.visible]).is_equal([true, false])
	hide.on = false
	_start([hide] as Array[WgEventCommand])
	assert_bool(_player.visible).is_true()


func test_the_menu_called_opens_even_shut_and_the_list_waits_for_it() -> void:
	_world.story.set_flag(&"menu_disabled")
	var run := _start([WgEventOpenMenu.new(), _switch_on()] as Array[WgEventCommand])
	var menu := _world.screens.top() as WgMenuScreen
	assert_object(menu).is_not_null()
	run.advance(STEP)
	assert_bool(_world.story.has(&"switch_1")).is_false()
	menu.close()
	run.advance(STEP)
	assert_bool(_world.story.has(&"switch_1")).is_true()


func test_the_menu_called_over_an_open_screen_does_not_open_and_the_list_goes_on() -> void:
	var open := _world.menu.open()
	_start([WgEventOpenMenu.new(), _switch_on()] as Array[WgEventCommand])
	assert_array([_world.screens.stack().size(), _world.story.has(&"switch_1")]).is_equal([1, true])
	open.close()


func test_the_save_screen_called_opens_even_while_saving_is_shut_and_the_list_waits() -> void:
	_world.story.set_flag(&"save_disabled")
	var run := _start([WgEventOpenSave.new(), _switch_on()] as Array[WgEventCommand])
	var screen := _world.screens.top() as WgSaveScreen
	assert_object(screen).is_not_null()
	run.advance(STEP)
	assert_bool(_world.story.has(&"switch_1")).is_false()
	screen.close()
	run.advance(STEP)
	assert_bool(_world.story.has(&"switch_1")).is_true()


func test_a_button_pressed_after_the_command_sets_its_number_the_list_waiting_until() -> void:
	await get_tree().process_frame
	Input.action_press("ui_accept")
	var asked := WgEventButtonInput.new()
	asked.variable = 3
	var run := _start([asked, _switch_on()] as Array[WgEventCommand])
	run.advance(STEP)
	# The key pressed as the list started is not taken.
	assert_array([_world.story.value(&"variable_3"), _world.story.has(&"switch_1")]).is_equal(
		[0, false]
	)
	await get_tree().process_frame
	run.advance(STEP)
	assert_bool(_world.story.has(&"switch_1")).is_false()
	Input.action_release("ui_accept")
	await get_tree().process_frame
	Input.action_press("ui_up")
	Input.action_press("ui_cancel")
	run.advance(STEP)
	assert_array([_world.story.value(&"variable_3"), _world.story.has(&"switch_1")]).is_equal(
		[12, true]
	)


func test_a_button_input_listens_only_to_its_buttons_an_unknown_action_logged() -> void:
	await get_tree().process_frame
	var asked := WgEventButtonInput.new()
	asked.buttons = {&"ui_up": 8, &"no_such_action": 99}
	var run := _start([asked, _switch_on()] as Array[WgEventCommand])
	await get_tree().process_frame
	Input.action_press("ui_accept")
	run.advance(STEP)
	assert_bool(_world.story.has(&"switch_1")).is_false()
	await get_tree().process_frame
	Input.action_press("ui_up")
	run.advance(STEP)
	assert_array([_world.story.value(&"variable_1"), _world.story.has(&"switch_1")]).is_equal(
		[8, true]
	)
	assert_array(_world.logged).is_equal(["ERROR button input: no action 'no_such_action'"])
