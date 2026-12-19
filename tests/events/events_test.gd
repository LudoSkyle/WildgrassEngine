extends GdUnitTestSuite

# Events (feature 21): pages, how they start, and the lists they run. Maps,
# events and common events are built by the tests.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const STEP := 1.0 / 60.0

var _world: World
var _player: WgWalker
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 5), WgPlayerInput.new())
	_player.facing = Vector2i.UP
	_world.maps.traveller = _player
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func after_test() -> void:
	for action: String in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept"]:
		Input.action_release(action)
	_world.root.free()
	_world.cleanup()


static func page(commands: Array[WgEventCommand] = [], options := {}) -> WgEventPage:
	var made := WgEventPage.new()
	made.commands = commands
	made.condition = options.get("condition", "")
	made.trigger = options.get("trigger", WgEventPage.Trigger.ACTION)
	made.through = options.get("through", false)
	made.direction = options.get("direction", Vector2i.DOWN)
	return made


static func switch_on(number := 1, on := true) -> WgEventSetSwitches:
	var command := WgEventSetSwitches.new()
	command.first = number
	command.last = number
	command.on = on
	return command


static func variable(
	number: int, operation: WgEventSetVariables.Operation, amount: int, indent := 0
) -> WgEventSetVariables:
	var command := WgEventSetVariables.new()
	command.first = number
	command.last = number
	command.operation = operation
	command.value = amount
	command.indent = indent
	return command


static func at(command: WgEventCommand, indent: int) -> WgEventCommand:
	command.indent = indent
	return command


## An event numbered `number` on `cell` of the map shown, `shown` giving it a
## sheet on each page.
func _event(
	cell: Vector2i, pages: Array[WgEventPage], shown := true, number := 1, blocker := false
) -> WgEvent:
	var event := WgEvent.new()
	event.invisible_blocker = blocker
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	for each in pages:
		each.sheet = _sheet if shown else null
	event.pages = pages
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


func _advance(frames := 1) -> void:
	for _frame in frames:
		_world.events.advance(STEP)


func _flag(number := 1) -> bool:
	return _world.story.has(StringName("switch_%d" % number))


func _value(number: int) -> int:
	return int(_world.story.value(StringName("variable_%d" % number)))


func test_an_event_shows_its_last_page_whose_condition_holds_chosen_again_as_the_story_changes(
) -> void:
	var first := page()
	var second := page([], {"condition": "switch_2"})
	var third := page([], {"condition": "switch_3"})
	var event := _event(Vector2i(5, 3), [first, second, third])
	assert_object(event.page).is_same(first)
	_world.story.set_flag(&"switch_3")
	assert_object(event.page).is_same(first)
	_advance()
	assert_object(event.page).is_same(third)
	_world.story.set_flag(&"switch_2")
	_advance()
	assert_object(event.page).is_same(third)


func test_a_new_page_turns_its_event_only_when_its_direction_differs_from_the_one_before() -> void:
	var event := _event(
		Vector2i(2, 2),
		[
			page([], {"direction": Vector2i.LEFT}),
			page([], {"direction": Vector2i.LEFT, "condition": "switch_2"}),
			page([], {"direction": Vector2i.UP, "condition": "switch_3"}),
		]
	)
	assert_that(event.facing).is_equal(Vector2i.LEFT)
	event.facing = Vector2i.RIGHT
	_world.story.set_flag(&"switch_2")
	_advance()
	assert_object(event.page).is_same(event.pages[1])
	assert_that(event.facing).is_equal(Vector2i.RIGHT)
	_world.story.set_flag(&"switch_3")
	_advance()
	assert_object(event.page).is_same(event.pages[2])
	assert_that(event.facing).is_equal(Vector2i.UP)


func test_no_page_hides_it_it_neither_blocks_nor_starts_but_stays() -> void:
	var event := _event(Vector2i(5, 4), [page([switch_on()], {"condition": "switch_9"})])
	assert_object(event.page).is_null()
	assert_bool((event.get_node("Sprite") as CanvasItem).visible).is_false()
	assert_object(_world.walkers.at(Vector2i(5, 4))).is_null()
	_world.walkers.interact(_player)
	_advance(3)
	assert_bool(_flag()).is_false()
	assert_bool(is_instance_valid(event)).is_true()


func test_it_blocks_when_it_shows_and_is_not_through() -> void:
	_event(Vector2i(5, 4), [page()], true, 1)
	_event(Vector2i(6, 4), [page([], {"through": true})], true, 2)
	var bare := _event(Vector2i(7, 4), [page()], false, 3)
	# An invisible blocker blocks with nothing shown, faced, not stepped on.
	var blocker := _event(Vector2i(8, 4), [page()], false, 4, true)
	assert_object(_world.walkers.at(Vector2i(5, 4))).is_not_null()
	assert_object(_world.walkers.at(Vector2i(6, 4))).is_null()
	assert_object(_world.walkers.at(Vector2i(7, 4))).is_null()
	assert_object(_world.walkers.at(Vector2i(8, 4))).is_same(blocker)
	assert_array([bare.is_stepped_on(), blocker.is_stepped_on()]).is_equal([true, false])


func test_the_action_key_starts_the_event_faced_which_turns_to_the_player_then_back() -> void:
	var event := _event(Vector2i(5, 4), [page([switch_on()], {"direction": Vector2i.LEFT})])
	assert_that(event.facing).is_equal(Vector2i.LEFT)
	_world.walkers.interact(_player)
	assert_bool(_world.walkers.is_busy(_player)).is_true()
	_advance()
	assert_bool(_flag()).is_true()
	assert_that(event.facing).is_equal(Vector2i.LEFT)
	assert_bool(_world.walkers.is_busy(_player)).is_false()


func test_while_a_list_runs_the_event_faces_the_player_and_the_player_is_held() -> void:
	var wait := WgEventWait.new()
	wait.seconds = 0.5
	var event := _event(Vector2i(5, 4), [page([wait, switch_on()], {"direction": Vector2i.LEFT})])
	_world.walkers.interact(_player)
	_advance()
	assert_that(event.facing).is_equal(Vector2i.DOWN)
	assert_bool(_world.walkers.is_busy(_player)).is_true()
	_advance(40)
	assert_bool(_flag()).is_true()
	assert_that(event.facing).is_equal(Vector2i.LEFT)
	assert_bool(_world.walkers.is_busy(_player)).is_false()


func test_a_touch_event_starts_stepped_on_or_bumped_into() -> void:
	var under := _event(
		Vector2i(5, 4), [page([switch_on(1)], {"trigger": WgEventPage.Trigger.TOUCH})], false, 1
	)
	assert_bool(under.is_stepped_on()).is_true()
	_player.step(Vector2i.UP)
	_player.advance(1.0)
	assert_that(_player.cell).is_equal(Vector2i(5, 4))
	_advance()
	assert_bool(_flag(1)).is_true()
	var wall := _event(
		Vector2i(5, 3), [page([switch_on(2)], {"trigger": WgEventPage.Trigger.TOUCH})], true, 2
	)
	assert_bool(wall.is_stepped_on()).is_false()
	assert_bool(_player.step(Vector2i.UP)).is_false()
	_advance()
	assert_bool(_flag(2)).is_true()
	assert_that(_player.cell).is_equal(Vector2i(5, 4))


func test_an_action_event_under_the_player_starts_only_from_its_cell() -> void:
	_event(Vector2i(5, 5), [page([switch_on()])], false)
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_true()


func test_the_action_key_starts_a_touch_event_faced_that_blocks_as_bumping_into_it() -> void:
	_event(Vector2i(5, 4), [page([switch_on()], {"trigger": WgEventPage.Trigger.TOUCH})])
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_true()


func test_the_action_key_starts_an_event_touch_event_faced_that_blocks() -> void:
	_event(Vector2i(5, 4), [page([switch_on()], {"trigger": WgEventPage.Trigger.EVENT_TOUCH})])
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_true()


func test_the_action_key_reaches_an_event_past_a_counter_unless_one_is_on_it() -> void:
	(_world.maps.current.get_child(1) as TileMapLayer).set_cell(Vector2i(5, 4), 0, T.COUNTER)
	_world.tiles.forget_layers()
	_event(Vector2i(5, 3), [page([switch_on(1)])], true, 1)
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag(1)).is_true()
	_event(Vector2i(5, 4), [page([switch_on(2)])], false, 2)
	_world.story.clear_flag(&"switch_1")
	_world.walkers.interact(_player)
	_advance()
	assert_array([_flag(1), _flag(2)]).is_equal([false, true])


func test_an_event_on_another_level_starts_neither_by_the_action_key_nor_by_touch() -> void:
	var touch := {"trigger": WgEventPage.Trigger.TOUCH}
	var faced := _event(Vector2i(5, 4), [page([switch_on(1)])], true, 1)
	var under := _event(Vector2i(5, 5), [page([switch_on(2)])], false, 2)
	var bumped := _event(Vector2i(6, 5), [page([switch_on(3)], touch)], true, 3)
	var stepped := _event(Vector2i(4, 5), [page([switch_on(4)], touch)], false, 4)
	for event: WgEvent in [faced, under, bumped, stepped]:
		event.level = 1
	_world.walkers.interact(_player)
	_advance()
	_player.facing = Vector2i.RIGHT
	_world.events.triggers.touch_there(_player, Vector2i.RIGHT)
	_advance()
	_player.place_at(Vector2i(4, 5))
	_world.events.triggers.touch_here(_player)
	_advance()
	assert_array([_flag(1), _flag(2), _flag(3), _flag(4)]).is_equal([false, false, false, false])
	for event: WgEvent in [faced, under, bumped, stepped]:
		event.level = 0
	_player.place_at(Vector2i(5, 5))
	_player.facing = Vector2i.UP
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag(1)).is_true()


func test_the_action_key_never_starts_a_parallel_event_faced() -> void:
	var wait := WgEventWait.new()
	wait.seconds = 0.5
	_event(Vector2i(5, 4), [page([wait], {"trigger": WgEventPage.Trigger.PARALLEL})])
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_world.events.main.is_running()).is_false()


func test_the_action_key_never_starts_a_touch_event_faced_that_is_stepped_on() -> void:
	_event(
		Vector2i(5, 4),
		[page([switch_on()], {"trigger": WgEventPage.Trigger.TOUCH, "through": true})]
	)
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_false()


func test_the_action_key_never_starts_a_touch_event_under_the_player() -> void:
	_event(Vector2i(5, 5), [page([switch_on()], {"trigger": WgEventPage.Trigger.TOUCH})], false)
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_false()


func test_the_action_key_never_starts_an_event_stepping_away_from_the_cell_faced() -> void:
	var away := _event(Vector2i(5, 4), [page([switch_on()])])
	assert_bool(away.step(Vector2i.LEFT)).is_true()
	for seconds: float in [0.0, 0.05]:
		away.advance(seconds)
		assert_bool(away.is_moving).is_true()
		_world.walkers.interact(_player)
		_advance()
		assert_bool(_flag()).is_false()
	away.advance(1.0)
	assert_that(away.cell).is_equal(Vector2i(4, 4))
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_false()


func test_the_action_key_never_starts_an_event_under_the_player_stepping_away() -> void:
	var away := _event(Vector2i(5, 5), [page([switch_on()])], false)
	assert_bool(away.step(Vector2i.LEFT)).is_true()
	away.advance(0.05)
	assert_bool(away.is_moving).is_true()
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_false()


func test_the_action_key_starts_an_event_stepping_into_the_cell_faced_facing_the_player_once_in(
) -> void:
	var wait := WgEventWait.new()
	wait.seconds = 0.5
	var coming := _event(Vector2i(4, 4), [page([wait, switch_on()])])
	assert_bool(coming.step(Vector2i.RIGHT)).is_true()
	coming.advance(0.05)
	assert_bool(coming.is_moving).is_true()
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_world.walkers.is_busy(_player)).is_true()
	assert_that(coming.facing).is_equal(Vector2i.RIGHT)
	coming.advance(1.0)
	assert_that(coming.cell).is_equal(Vector2i(5, 4))
	assert_that(coming.facing).is_equal(Vector2i.DOWN)
	assert_bool(coming.step(Vector2i.RIGHT)).is_true()
	coming.advance(1.0)
	assert_that(coming.facing).is_equal(Vector2i.RIGHT)
	_advance(40)
	assert_bool(_flag()).is_true()
	assert_that(coming.facing).is_equal(Vector2i.RIGHT)


func test_an_event_started_mid_step_and_done_before_it_ends_does_not_turn_to_the_player() -> void:
	var coming := _event(Vector2i(4, 4), [page([switch_on()])])
	assert_bool(coming.step(Vector2i.RIGHT)).is_true()
	coming.advance(0.05)
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_true()
	coming.advance(1.0)
	assert_that(coming.facing).is_equal(Vector2i.RIGHT)


func test_a_touch_event_stepping_into_the_cell_the_player_bumps_into_starts() -> void:
	var coming := _event(
		Vector2i(4, 4), [page([switch_on()], {"trigger": WgEventPage.Trigger.TOUCH})]
	)
	assert_bool(coming.step(Vector2i.RIGHT)).is_true()
	coming.advance(0.05)
	assert_bool(_player.step(Vector2i.UP)).is_false()
	_advance()
	assert_bool(_flag()).is_true()


func test_an_event_jumping_into_the_cell_faced_is_talked_to_only_once_landed() -> void:
	var jumping := _event(Vector2i(5, 2), [page([switch_on()])])
	assert_bool(jumping.jump_by(Vector2i(0, 2), 1.0)).is_true()
	jumping.advance(0.5)
	assert_bool(jumping.is_jumping).is_true()
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_false()
	jumping.advance(1.0)
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_true()


func test_a_touch_event_jumping_into_the_cell_bumped_into_starts_only_once_landed() -> void:
	var jumping := _event(
		Vector2i(5, 2), [page([switch_on()], {"trigger": WgEventPage.Trigger.TOUCH})]
	)
	assert_bool(jumping.jump_by(Vector2i(0, 2), 1.0)).is_true()
	jumping.advance(0.5)
	assert_bool(jumping.is_jumping).is_true()
	assert_bool(_player.step(Vector2i.UP)).is_false()
	_advance()
	assert_bool(_flag()).is_false()
	jumping.advance(1.0)
	assert_bool(_player.step(Vector2i.UP)).is_false()
	_advance()
	assert_bool(_flag()).is_true()


func test_an_autorun_runs_again_until_its_page_changes_holding_the_player() -> void:
	var set_local := WgEventSetLocalSwitch.new()
	var wait := WgEventWait.new()
	wait.seconds = 0.1
	var event := _event(
		Vector2i(2, 2),
		[
			page(
				(
					[variable(1, WgEventSetVariables.Operation.ADD, 1), wait, set_local]
					as Array[WgEventCommand]
				),
				{"trigger": WgEventPage.Trigger.AUTORUN}
			),
			page([], {"condition": "local:A"}),
		]
	)
	_advance()
	assert_bool(_world.walkers.is_busy(_player)).is_true()
	_advance(20)
	assert_int(_value(1)).is_equal(1)
	assert_object(event.page).is_same(event.pages[1])
	assert_bool(_world.walkers.is_busy(_player)).is_false()


func test_an_autorun_starts_again_each_time_its_list_ends_while_its_page_shows() -> void:
	var wait := WgEventWait.new()
	wait.seconds = 0.1
	var event := _event(
		Vector2i(2, 2),
		[
			page(
				[variable(1, WgEventSetVariables.Operation.ADD, 1), wait] as Array[WgEventCommand],
				{"trigger": WgEventPage.Trigger.AUTORUN}
			),
			page([], {"condition": "switch_5"}),
		]
	)
	var free_frames := 0
	for _frame in 40:
		_advance()
		if not _world.walkers.is_busy(_player):
			free_frames += 1
	assert_int(_value(1)).is_greater_equal(3)
	assert_int(free_frames).is_equal(0)
	_world.story.set_flag(&"switch_5")
	_advance(20)
	var reached := _value(1)
	_advance(20)
	assert_object(event.page).is_same(event.pages[1])
	assert_int(_value(1)).is_equal(reached)
	assert_bool(_world.walkers.is_busy(_player)).is_false()


func test_a_parallel_list_runs_beside_and_again_and_stops_with_its_page() -> void:
	var wait := WgEventWait.new()
	wait.seconds = 0.1
	var event := _event(
		Vector2i(2, 2),
		[
			page(
				[variable(1, WgEventSetVariables.Operation.ADD, 1), wait] as Array[WgEventCommand],
				{"trigger": WgEventPage.Trigger.PARALLEL}
			),
			page([], {"condition": "switch_5"}),
		]
	)
	_advance(20)
	assert_int(_value(1)).is_between(2, 4)
	assert_bool(_world.walkers.is_busy(_player)).is_false()
	_world.story.set_flag(&"switch_5")
	_advance()
	var stopped := _value(1)
	_advance(20)
	assert_int(_value(1)).is_equal(stopped)
	assert_object(event.page).is_same(event.pages[1])


func test_a_list_goes_on_after_its_event_changes_page() -> void:
	var wait := WgEventWait.new()
	wait.seconds = 0.2
	_event(
		Vector2i(5, 4),
		[page([switch_on(2), wait, switch_on(1)]), page([], {"condition": "switch_2"})]
	)
	_world.walkers.interact(_player)
	_advance(30)
	assert_bool(_flag(1)).is_true()


func test_conditions_branch_and_else() -> void:
	var on := WgEventIf.new()
	on.number = 7
	var off := WgEventIf.new()
	off.number = 7
	off.on = false
	var compare := WgEventIf.new()
	compare.kind = WgEventIf.Kind.VARIABLE
	compare.number = 1
	compare.comparison = WgEventIf.Comparison.AT_LEAST
	compare.value = 2
	compare.against_variable = true
	var commands: Array[WgEventCommand] = [
		variable(1, WgEventSetVariables.Operation.SET, 5),
		variable(2, WgEventSetVariables.Operation.SET, 5),
		on,
		at(switch_on(10), 1),
		at(WgEventBlockEnd.new(), 1),
		WgEventElse.new(),
		at(switch_on(11), 1),
		at(WgEventBlockEnd.new(), 1),
		WgEventBlockEnd.new(),
		off,
		at(switch_on(12), 1),
		at(WgEventBlockEnd.new(), 1),
		WgEventBlockEnd.new(),
		compare,
		at(switch_on(13), 1),
		at(WgEventBlockEnd.new(), 1),
		WgEventBlockEnd.new(),
	]
	_event(Vector2i(5, 4), [page(commands)])
	_world.walkers.interact(_player)
	_advance()
	assert_array([_flag(10), _flag(11), _flag(12), _flag(13)]).is_equal([false, true, true, true])


func test_a_loop_repeats_until_a_break_and_a_jump_goes_to_its_label() -> void:
	var enough := WgEventIf.new()
	enough.kind = WgEventIf.Kind.VARIABLE
	enough.number = 1
	enough.comparison = WgEventIf.Comparison.AT_LEAST
	enough.value = 3
	enough.indent = 1
	var label := WgEventLabel.new()
	label.label = "end"
	var jump := WgEventJump.new()
	jump.label = "end"
	var commands: Array[WgEventCommand] = [
		WgEventLoop.new(),
		variable(1, WgEventSetVariables.Operation.ADD, 1, 1),
		enough,
		at(WgEventBreak.new(), 2),
		at(WgEventBlockEnd.new(), 2),
		at(WgEventBlockEnd.new(), 1),
		at(WgEventBlockEnd.new(), 1),
		WgEventRepeat.new(),
		jump,
		switch_on(1),
		label,
		switch_on(2),
	]
	_event(Vector2i(5, 4), [page(commands)])
	_world.walkers.interact(_player)
	_advance()
	assert_int(_value(1)).is_equal(3)
	assert_array([_flag(1), _flag(2)]).is_equal([false, true])


func test_a_loop_that_never_waits_gives_the_frame_back() -> void:
	var commands: Array[WgEventCommand] = [
		WgEventLoop.new(),
		variable(1, WgEventSetVariables.Operation.ADD, 1, 1),
		at(WgEventBlockEnd.new(), 1),
		WgEventRepeat.new()
	]
	_event(Vector2i(5, 4), [page(commands)])
	_world.walkers.interact(_player)
	_advance()
	assert_int(_value(1)).is_between(1, WgEventCommand._Run.MAX_COMMANDS)


func test_variables_take_each_operation_floored_and_kept_within_bounds() -> void:
	var ops := WgEventSetVariables.Operation
	var other := variable(3, ops.SET, 0)
	other.operand = WgEventSetVariables.Operand.VARIABLE
	other.value = 1
	var commands: Array[WgEventCommand] = [
		variable(1, ops.SET, -7),
		variable(2, ops.SET, -7),
		variable(1, ops.DIVIDE, 2),
		variable(2, ops.MODULO, 3),
		other,
		variable(4, ops.SET, 99999998),
		variable(4, ops.ADD, 5),
		variable(5, ops.SET, 4),
		variable(5, ops.DIVIDE, 0),
		variable(5, ops.MULTIPLY, 3),
		variable(5, ops.SUBTRACT, 1),
	]
	_event(Vector2i(5, 4), [page(commands)])
	_world.walkers.interact(_player)
	_advance()
	assert_array([_value(1), _value(2), _value(3), _value(4), _value(5)]).is_equal(
		[-4, 2, -4, 99999999, 11]
	)


func test_a_local_switch_belongs_to_its_event_and_erasing_hides_it() -> void:
	var commands: Array[WgEventCommand] = [
		WgEventSetLocalSwitch.new(), WgEventErase.new(), switch_on()
	]
	var event := _event(Vector2i(5, 4), [page(commands)])
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_world.story.has(_world.story.local(event, &"A"))).is_true()
	assert_bool(event.erased).is_true()
	assert_object(event.page).is_null()
	_advance()
	assert_bool(_flag()).is_true()


func test_an_event_erased_for_good_stays_erased_in_the_game_saved_not_in_a_new_one() -> void:
	var event := _event(Vector2i(5, 4), [page()])
	_world.events.erase_forever(event)
	var saved: Variant = JSON.parse_string(JSON.stringify(_world.story.state()))
	_world.story.reset()
	event.erased = false
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	assert_bool(event.erased).is_false()
	_world.story.restore(saved)
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	assert_bool(event.erased).is_true()


func test_an_event_follows_the_event_of_its_map_it_names_a_step_behind_it() -> void:
	var runner := _event(Vector2i(3, 8), [page()], true, 13)
	var partner := _event(Vector2i(2, 8), [page()], true, 14)
	partner.follows = 13
	var alone := _event(Vector2i(8, 8), [page()], true, 15)
	alone.follows = 15
	var lost := _event(Vector2i(9, 8), [page()], true, 16)
	lost.follows = 40
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	(
		assert_array(
			[
				_world.walkers.led_by(runner),
				_world.walkers.led_by(partner),
				_world.walkers.led_by(alone),
				_world.walkers.led_by(lost),
			]
		)
		. is_equal([partner, null, null, null])
	)
	runner.step(Vector2i.RIGHT)
	runner.advance(runner.step_seconds)
	partner.advance(partner.step_seconds)
	assert_array([runner.cell, partner.cell]).is_equal([Vector2i(4, 8), Vector2i(3, 8)])


func test_an_event_following_itself_keeps_the_one_that_follows_it() -> void:
	# Event 5 linked first, as the map holds it before 20.
	var follower := _event(Vector2i(2, 8), [page()], true, 5)
	follower.follows = 20
	var leader := _event(Vector2i(3, 8), [page()], true, 20)
	leader.follows = 20
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	assert_object(_world.walkers.led_by(leader)).is_same(follower)


func test_an_event_erased_or_following_one_erased_follows_no_one() -> void:
	var leader := _event(Vector2i(3, 8), [page()], true, 1)
	var follower := _event(Vector2i(2, 8), [page()], true, 2)
	follower.follows = 1
	var gone := _event(Vector2i(6, 8), [page()], true, 3)
	var behind_gone := _event(Vector2i(7, 8), [page()], true, 4)
	behind_gone.follows = 3
	_world.events.erase_forever(follower)
	_world.events.erase_forever(gone)
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	assert_array([_world.walkers.led_by(leader), _world.walkers.led_by(gone)]).is_equal(
		[null, null]
	)


func test_a_common_event_is_called_and_runs_by_itself_while_its_switch_is_on() -> void:
	_world.sandbox.set_setting(
		"wildgrass/paths/common_events", _world.sandbox.root + "common_events/"
	)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "common_events")
	var called := WgCommonEvent.new()
	called.commands = [switch_on(2)]
	ResourceSaver.save(called, _world.sandbox.root + "common_events/4.tres")
	var by_itself := WgCommonEvent.new()
	by_itself.trigger = WgCommonEvent.Trigger.AUTORUN
	by_itself.switch = &"switch_8"
	by_itself.commands = [variable(1, WgEventSetVariables.Operation.ADD, 1), switch_on(8, false)]
	ResourceSaver.save(by_itself, _world.sandbox.root + "common_events/9.tres")
	var call := WgEventCallCommon.new()
	call.common_event = 4
	var missing := WgEventCallCommon.new()
	missing.common_event = 77
	_event(Vector2i(5, 4), [page([call, switch_on(3), missing] as Array[WgEventCommand])])
	_world.walkers.interact(_player)
	_advance(2)
	assert_array([_flag(2), _flag(3)]).is_equal([true, true])
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("common event 77")
			)
		)
		. has_size(1)
	)
	_world.story.set_flag(&"switch_8")
	_advance(3)
	assert_int(_value(1)).is_equal(1)


func test_while_a_battle_is_played_the_map_stands_still() -> void:
	_world.sandbox.set_setting(
		"wildgrass/paths/common_events", _world.sandbox.root + "common_events/"
	)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "common_events")
	var counting := WgCommonEvent.new()
	counting.trigger = WgCommonEvent.Trigger.PARALLEL
	counting.switch = &"switch_8"
	counting.commands = [variable(2, WgEventSetVariables.Operation.ADD, 1)]
	ResourceSaver.save(counting, _world.sandbox.root + "common_events/9.tres")
	_world.story.set_flag(&"switch_8")
	var add := variable(1, WgEventSetVariables.Operation.ADD, 1)
	_event(Vector2i(5, 4), [page([add], {"trigger": WgEventPage.Trigger.PARALLEL})])
	_event(
		Vector2i(7, 4), [page([switch_on(3)], {"trigger": WgEventPage.Trigger.AUTORUN})], true, 2
	)
	var screen := _world.screen
	_world.battles.playing = true
	screen.tone_to(Vector4(-255, 0, 0, 0), 1.0)
	screen.flash(Color.WHITE, 1.0)
	_advance(30)
	screen.advance(0.5)
	# A parallel list, a common event's, an event starting by itself: none
	# moved on; nor the tone and the flash.
	assert_array([_value(1), _value(2), _flag(3), screen.tone.x, screen.flash_color.a]).is_equal(
		[0, 0, false, 0.0, 1.0]
	)
	_world.battles.playing = false
	_advance(2)
	screen.advance(0.5)
	assert_array([_value(1) > 0, _value(2) > 0, _flag(3)]).is_equal([true, true, true])
	assert_float(screen.tone.x).is_less(0.0)
	assert_float(screen.flash_color.a).is_less(1.0)


func test_under_a_screen_of_its_own_the_map_stands_still_not_under_the_words() -> void:
	var add := variable(1, WgEventSetVariables.Operation.ADD, 1)
	_event(Vector2i(5, 4), [page([add], {"trigger": WgEventPage.Trigger.PARALLEL})])
	var screen := _world.screen
	screen.flash(Color.WHITE, 1.0)
	var bag := _world.screens.open(&"bag")
	_advance(10)
	screen.advance(0.5)
	assert_array([_value(1), screen.flash_color.a]).is_equal([0, 1.0])
	bag.close()
	await get_tree().process_frame
	_advance(2)
	assert_int(_value(1)).is_greater(0)
	# The message box: the map goes on under the words.
	var before := _value(1)
	_world.dialogue.say("Hello.")
	await get_tree().process_frame
	assert_bool(_world.screens.is_open(&"message_box")).is_true()
	_advance(2)
	screen.advance(0.5)
	assert_int(_value(1)).is_greater(before)
	assert_float(screen.flash_color.a).is_less(1.0)
	# What shows over the map leaves it going: an item shown, a field
	# move's bar, a map's transition.
	for scene: String in [
		"res://addons/wildgrass/bag/item_reveal.tscn",
		"res://addons/wildgrass/party/field_move_screen.tscn",
		"res://addons/wildgrass/maps/transitions/fade.tscn",
	]:
		var shown := (load(scene) as PackedScene).instantiate() as WgScreen
		assert_bool(shown.stills_map).override_failure_message(scene).is_false()
		shown.free()


func test_common_event_calls_nest_100_deep_a_deeper_one_refused_and_the_list_goes_on() -> void:
	_world.sandbox.set_setting(
		"wildgrass/paths/common_events", _world.sandbox.root + "common_events/"
	)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "common_events")
	var again := WgEventCallCommon.new()
	again.common_event = 1
	var calling := WgCommonEvent.new()
	calling.commands = [variable(1, WgEventSetVariables.Operation.ADD, 1), again]
	ResourceSaver.save(calling, _world.sandbox.root + "common_events/1.tres")
	var call := WgEventCallCommon.new()
	call.common_event = 1
	_event(Vector2i(5, 4), [page([call, switch_on(3)] as Array[WgEventCommand])])
	_world.walkers.interact(_player)
	_advance(4)
	assert_int(_value(1)).is_equal(100)
	assert_bool(_flag(3)).is_true()
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("nested deeper than 100")
			)
		)
		. has_size(1)
	)


func test_a_command_with_no_class_yet_is_told_once_and_the_list_goes_on() -> void:
	var raw := WgEventRaw.new()
	raw.code = 999
	var script := WgEventRaw.new()
	script.code = 355
	script.about = "a script to write: res://x.gd"
	var commands: Array[WgEventCommand] = [raw, raw, script, switch_on()]
	_event(Vector2i(5, 4), [page(commands)])
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_true()
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return line.contains("command 999"))
		)
		. has_size(1)
	)
	# One that says what it is says so, not its code.
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("a script to write: res://x.gd")
			)
		)
		. has_size(1)
	)
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return line.contains("command 355"))
		)
		. is_empty()
	)


func test_a_game_started_or_loaded_keeps_no_list_nor_route_of_the_one_before() -> void:
	var loop := WgEventLoop.new()
	var moving := WgEventMoveRoute.new()
	moving.character = 0
	moving.route = WgMoveRoute.new()
	moving.route.repeat = true
	var step := WgMoveStep.new()
	step.kind = WgMoveStep.Kind.TURN_LEFT
	moving.route.steps.append(step)
	var wait := WgEventWait.new()
	wait.seconds = 0.1
	var event := _event(
		Vector2i(5, 4), [page([moving, loop, at(wait, 1), at(WgEventRepeat.new(), 0)])]
	)
	# A game saved; its map, built here with no id, left out of the file.
	_world.save.write(1)
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))
	(file["parts"] as Dictionary).erase("map")
	FileAccess.open(_world.save.path_of(1), FileAccess.WRITE).store_string(JSON.stringify(file))
	# A new game, then a game loaded: each stops them.
	for loading: bool in [false, true]:
		_world.walkers.interact(_player)
		_advance(3)
		assert_bool(_world.events.main.is_running()).is_true()
		assert_bool(_world.events.routes.any_forced_route()).is_true()
		if loading:
			assert_bool(await _world.save.load_game(1)).is_true()
		else:
			_world.save.new_game(2)
		assert_bool(_world.events.main.is_running()).is_false()
		assert_bool(_world.events.routes.any_forced_route()).is_false()
		assert_bool(_world.walkers.is_scripted(event)).is_false()
		assert_bool(event.is_locked()).is_false()
		assert_bool(_world.walkers.is_busy(_player)).is_false()
		assert_dict(_world.events.lists.state()).is_empty()


func test_a_game_loaded_ends_every_route_though_a_walker_with_one_was_freed() -> void:
	var turning := WgMoveRoute.new()
	turning.repeat = true
	var step := WgMoveStep.new()
	step.kind = WgMoveStep.Kind.TURN_LEFT
	turning.steps.append(step)
	# The first walker given a route freed with its map, the player's still
	# forced.
	var gone := _event(Vector2i(5, 4), [page()])
	_world.events.routes.force_route(gone, turning)
	_world.events.routes.force_route(_player, turning)
	gone.free()
	_world.events.stop_all()
	assert_bool(_world.events.routes.is_forced(_player)).is_false()
	assert_bool(_world.walkers.is_busy(_player)).is_false()
	assert_int(_world.events.routes._movers.size()).is_equal(0)


func test_an_event_moving_by_itself_goes_on_after_a_game_is_loaded() -> void:
	var wandering := page()
	wandering.move_type = WgEventPage.MoveType.RANDOM
	var event := _event(Vector2i(5, 4), [wandering])
	# A game loaded: its map built, then its lists part stops every list.
	_world.events.stop_all()
	assert_bool(_world.walkers.is_scripted(event)).is_true()
	assert_object(_world.events.routes._movers.get(event)).is_not_null()


func test_a_list_goes_on_after_a_warp_frees_its_map() -> void:
	var wait := WgEventWait.new()
	wait.seconds = 0.2
	_event(Vector2i(5, 4), [page([wait, switch_on()])])
	_world.walkers.interact(_player)
	_advance()
	var old := _world.maps.current
	_player.reparent(_world.map({}, Vector2i(6, 6)).entities_node())
	old.free()
	_advance(30)
	assert_bool(_flag()).is_true()
	assert_bool(_world.walkers.is_busy(_player)).is_false()


func test_a_break_leaves_only_the_loop_it_is_in() -> void:
	var inner_done := WgEventIf.new()
	inner_done.kind = WgEventIf.Kind.VARIABLE
	inner_done.number = 2
	inner_done.comparison = WgEventIf.Comparison.AT_LEAST
	inner_done.value = 2
	inner_done.indent = 2
	var outer_done := WgEventIf.new()
	outer_done.kind = WgEventIf.Kind.VARIABLE
	outer_done.number = 1
	outer_done.comparison = WgEventIf.Comparison.AT_LEAST
	outer_done.value = 3
	outer_done.indent = 1
	var ops := WgEventSetVariables.Operation
	var commands: Array[WgEventCommand] = [
		WgEventLoop.new(),
		variable(1, ops.ADD, 1, 1),
		variable(2, ops.SET, 0, 1),
		at(WgEventLoop.new(), 1),
		variable(2, ops.ADD, 1, 2),
		variable(3, ops.ADD, 1, 2),
		inner_done,
		at(WgEventBreak.new(), 3),
		at(WgEventBlockEnd.new(), 3),
		at(WgEventBlockEnd.new(), 2),
		at(WgEventBlockEnd.new(), 2),
		at(WgEventRepeat.new(), 1),
		outer_done,
		at(WgEventBreak.new(), 2),
		at(WgEventBlockEnd.new(), 2),
		at(WgEventBlockEnd.new(), 1),
		at(WgEventBlockEnd.new(), 1),
		WgEventRepeat.new(),
		switch_on(),
	]
	_event(Vector2i(5, 4), [page(commands)])
	_world.walkers.interact(_player)
	_advance()
	assert_array([_value(1), _value(3), _flag()]).is_equal([3, 6, true])


func test_a_new_parallel_page_drops_the_list_of_the_page_before() -> void:
	var wait := WgEventWait.new()
	wait.seconds = 0.2
	var ops := WgEventSetVariables.Operation
	var event := _event(
		Vector2i(2, 2),
		[
			page(
				[wait, variable(1, ops.ADD, 1)] as Array[WgEventCommand],
				{"trigger": WgEventPage.Trigger.PARALLEL}
			),
			page(
				[variable(2, ops.ADD, 1)] as Array[WgEventCommand],
				{"trigger": WgEventPage.Trigger.PARALLEL, "condition": "switch_5"}
			),
		]
	)
	_advance(3)
	_world.story.set_flag(&"switch_5")
	_advance(30)
	assert_object(event.page).is_same(event.pages[1])
	assert_int(_value(1)).is_equal(0)
	assert_int(_value(2)).is_greater(0)


func test_a_break_skips_a_loop_that_follows_it_in_the_same_body() -> void:
	var ops := WgEventSetVariables.Operation
	var commands: Array[WgEventCommand] = [
		WgEventLoop.new(),
		variable(1, ops.ADD, 1, 1),
		at(WgEventBreak.new(), 1),
		at(WgEventLoop.new(), 1),
		variable(2, ops.ADD, 1, 2),
		at(WgEventBlockEnd.new(), 2),
		at(WgEventRepeat.new(), 1),
		at(WgEventBlockEnd.new(), 1),
		WgEventRepeat.new(),
		switch_on(),
	]
	_event(Vector2i(5, 4), [page(commands)])
	_world.walkers.interact(_player)
	_advance()
	assert_array([_value(1), _value(2), _flag()]).is_equal([1, 0, true])


func test_the_events_service_and_its_lists_keep_no_service_alive() -> void:
	var other := World.new(self)
	var events_ref: WeakRef = weakref(other.events)
	var walkers_ref: WeakRef = weakref(other.walkers)
	other.root.free()
	other.cleanup()
	other = null
	assert_object(events_ref.get_ref()).is_null()
	assert_object(walkers_ref.get_ref()).is_null()
