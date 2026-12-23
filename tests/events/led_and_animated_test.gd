extends GdUnitTestSuite

# Sheets animated, characters led, paths found (feature 22, step 5): events
# and lists built by the tests; walkers advanced by hand, tick by tick.

const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const Moves := preload("res://tests/events/moves_test.gd")
const T := preload("res://tests/support/tile_builder.gd")
const Path := preload("res://addons/wildgrass/events/path.gd")

const K := WgMoveStep.Kind
const TICK := 1.0 / 60.0

var _world: World
var _player: WgWalker
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	# A wall across the middle, open at its ends: x 6, rows 2 to 8.
	var cells := {}
	for row in range(2, 9):
		cells[Vector2i(6, row)] = T.WALL
	_world.map(cells, Vector2i(14, 12))
	_player = _world.walker(Vector2i(2, 10), WgPlayerInput.new())
	_player.facing = Vector2i.UP
	_world.maps.traveller = _player
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _event(
	cell: Vector2i, number := 1, commands: Array[WgEventCommand] = [], options := {}
) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.position = _world.tiles.center_of(cell)
	var page := Events.page(commands, options)
	page.sheet = _sheet
	page.pattern = int(options.get("pattern", 0))
	event.pages = [page]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	event.walkers = _world.walkers
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


## The events, then every walker, `ticks` of RPG Maker's.
func _tick(ticks := 1) -> void:
	for _tick_count in ticks:
		_world.events.advance(TICK)
		for walker in _world.walkers.all():
			walker.advance(TICK)


## `walker` walks a path to `target`, its search given time enough however
## busy the machine: the reference's 150 cells a tick alone, the same on
## every machine.
func _walk_path(walker: WgWalker, target: Variant, options := {}) -> void:
	_world.events.walk_path(walker, target, options)
	_world.events.routes._movers[walker].path.tick_budget_usec = 1000000000


func _shown(event: WgEvent) -> Array:
	var sprite := event.get_node("Sprite") as AnimatedSprite2D
	return [sprite.animation, sprite.frame]


static func _script(source: String) -> WgEventScript:
	var made := WgEventScript.new()
	made.source = source
	return made


static func _cells(row: int, columns: Array) -> Array[Vector2i]:
	var made: Array[Vector2i] = []
	for column: int in columns:
		made.append(Vector2i(column, row))
	return made


func test_a_sheet_animation_shows_each_cell_its_ticks_then_rests_on_the_last() -> void:
	var event := _event(Vector2i(2, 2))
	event.animate_sheet(_cells(1, [0, 1, 2, 3]), 3)
	assert_array(_shown(event)).is_equal([&"walk_left", 0])
	assert_that(event.facing).is_equal(Vector2i.LEFT)
	_tick(3)
	assert_array(_shown(event)).is_equal([&"walk_left", 1])
	_tick(5)
	assert_array(_shown(event)).is_equal([&"walk_left", 2])
	assert_bool(event.is_sheet_animating()).is_true()
	_tick(1)
	assert_bool(event.is_sheet_animating()).is_false()
	# Its last column is the one it shows at rest from now.
	assert_int(event.pattern).is_equal(3)
	assert_array(_shown(event)).is_equal([&"walk_left", 3])


func test_a_counted_animation_holds_its_last_cell_and_goes_back_to_the_first() -> void:
	var event := _event(Vector2i(2, 2), 1, [], {"pattern": 2})
	event.animate_sheet(
		_cells(3, [0, 1]), 2, {"repeat": 2, "last_frame_delay": true, "reset_at_end": true}
	)
	# Twice through, the last cell held its ticks once more on the last time.
	_tick(7)
	assert_bool(event.is_sheet_animating()).is_true()
	assert_array(_shown(event)).is_equal([&"walk_up", 1])
	_tick(1)
	assert_bool(event.is_sheet_animating()).is_false()
	assert_that(event.facing).is_equal(Vector2i.UP)
	# Back to the first cell: its column at rest stays its own.
	assert_int(event.pattern).is_equal(2)


func test_without_last_frame_delay_a_count_ends_on_its_last_cell() -> void:
	var event := _event(Vector2i(2, 2))
	event.animate_sheet(_cells(0, [0, 1]), 2, {"repeat": 2})
	_tick(5)
	assert_bool(event.is_sheet_animating()).is_true()
	_tick(1)
	assert_bool(event.is_sheet_animating()).is_false()
	assert_int(event.pattern).is_equal(1)


func test_an_animation_for_ever_runs_until_stopped_and_nothing_waits_for_it() -> void:
	var event := _event(Vector2i(2, 2))
	event.animate_sheet(_cells(2, [0, 1, 2]), 2, {"repeat": true})
	_tick(100)
	assert_bool(event.is_sheet_animating()).is_true()
	assert_bool(event.is_sheet_animation_ending()).is_false()
	event.wait_for_sheet = true
	assert_bool(event.waits_for_sheet()).is_false()
	event.stop_sheet_animation()
	assert_bool(event.is_sheet_animating()).is_false()


func test_a_route_waiting_for_its_sheet_steps_once_the_animation_ends() -> void:
	var event := _event(Vector2i(2, 2))
	var call := WgMoveStep.new()
	call.kind = K.CALL
	call.call = (
		"moving.animate_sheet([Vector2i(0, 0), Vector2i(1, 0)] as "
		+ "Array[Vector2i], 10)\nwait_for_sheet()"
	)
	var route := Moves.route([[K.WAIT, 1], K.MOVE_RIGHT])
	route.steps.push_front(call)
	_world.events.routes.force_route(event, route)
	_tick(9)
	assert_bool(event.is_moving).is_false()
	_tick(1)
	assert_bool(event.is_moving).is_true()
	assert_bool(event.wait_for_sheet).is_false()


func test_a_list_waits_for_a_character_s_sheet_unless_it_repeats_for_ever() -> void:
	var event := _event(Vector2i(2, 2), 2)
	_event(
		Vector2i(3, 3),
		1,
		(
			[
				_script(
					(
						"character(2).animate_sheet([Vector2i(0, 0), Vector2i(1, 0)] "
						+ "as Array[Vector2i], 5)\nwait_for_sheet(2)"
					)
				),
				Events.switch_on(9),
				_script(
					(
						"character(2).animate_sheet([Vector2i(0, 0)] as "
						+ "Array[Vector2i], 5, {repeat = true})\nwait_for_sheet(2)"
					)
				),
				Events.switch_on(10),
			]
			as Array[WgEventCommand]
		),
		{"trigger": WgEventPage.Trigger.AUTORUN}
	)
	_tick(5)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_tick(1)
	assert_bool(_world.story.has(&"switch_9")).is_true()
	assert_bool(_world.story.has(&"switch_10")).is_true()
	assert_bool(event.is_sheet_animating()).is_true()


func test_a_led_walker_steps_into_the_cell_its_leader_left() -> void:
	var leader := _event(Vector2i(3, 9))
	_world.walkers.lead(leader, _player)
	_player.place_at(Vector2i(3, 10), 0, Vector2i.UP)
	_world.events.routes.force_route(leader, Moves.route([K.MOVE_UP, K.MOVE_UP, K.MOVE_RIGHT]))
	_tick(2)
	# It goes at its leader's pace.
	assert_float(_player.step_seconds).is_equal_approx(leader.step_seconds, 0.0001)
	_tick(120)
	assert_array([leader.cell, _player.cell, _player.facing]).is_equal(
		[Vector2i(4, 7), Vector2i(3, 7), Vector2i.UP]
	)


func test_a_walker_led_steps_late_once_its_own_step_ends() -> void:
	var leader := _event(Vector2i(3, 9))
	_world.walkers.lead(leader, _player)
	_player.place_at(Vector2i(4, 10), 0, Vector2i.UP)
	_player.step(Vector2i.LEFT)
	_world.events.routes.force_route(leader, Moves.route([K.MOVE_UP]))
	_tick(60)
	assert_array([leader.cell, _player.cell]).is_equal([Vector2i(3, 8), Vector2i(3, 9)])


func test_a_slower_walker_led_goes_on_at_once_and_is_drawn_catching_up() -> void:
	var leader := _event(Vector2i(3, 9))
	_world.walkers.lead(leader, _player)
	_player.place_at(Vector2i(3, 11), 0, Vector2i.UP)
	_player.pace = 1.0
	_player.step(Vector2i.UP)
	_player.advance(0.1)
	var drawn := _player.global_position
	leader.step(Vector2i.UP)
	# On the cell it was going to, stepping from there, drawn where it was.
	assert_array([_player.cell, _player.destination]).is_equal([Vector2i(3, 10), Vector2i(3, 9)])
	assert_that(_player.global_position).is_equal(drawn)
	# 1.9 cells left at its leader's pace, not one.
	assert_float(_player.step_pace).is_equal_approx(leader.step_pace, 0.0001)
	assert_float(_player.step_seconds).is_equal_approx(1.9 / leader.step_pace, 0.0001)
	_player.advance(1.0 / leader.step_pace)
	assert_bool(_player.is_moving).is_true()
	assert_float(drawn.y - _player.global_position.y).is_equal_approx(16.0, 0.01)
	_player.advance(0.91 / leader.step_pace)
	assert_bool(_player.is_moving).is_false()
	assert_that(_player.global_position).is_equal(_world.tiles.center_of(Vector2i(3, 9)))
	# Its next step takes its own time again.
	_player.step(Vector2i.RIGHT)
	assert_float(_player.step_seconds).is_equal_approx(1.0, 0.0001)


func test_a_walker_led_jumping_or_blocked_ends_its_step_first() -> void:
	var leader := _event(Vector2i(3, 9))
	_world.walkers.lead(leader, _player)
	_player.place_at(Vector2i(3, 10), 0, Vector2i.UP)
	_player.jump_by(Vector2i.ZERO, 0.5)
	leader.step(Vector2i.UP)
	assert_array([_player.is_jumping, _player.destination]).is_equal([true, Vector2i(3, 10)])
	leader.advance(1.0)
	_player.advance(0.5)
	assert_that(_player.destination).is_equal(Vector2i(3, 9))
	# Someone on the cell its leader left: its step goes on.
	_event(Vector2i(3, 9), 2)
	leader.place_at(Vector2i(3, 9), 0, Vector2i.UP)
	_player.place_at(Vector2i(3, 11), 0, Vector2i.UP)
	_player.pace = 1.0
	_player.step(Vector2i.UP)
	_player.advance(0.1)
	var drawn := _player.global_position
	leader.step(Vector2i.UP)
	assert_that(_player.global_position).is_equal(drawn)
	assert_array([_player.is_moving, _player.destination]).is_equal([true, Vector2i(3, 10)])


func test_a_walker_led_goes_along_the_other_axis_first() -> void:
	var leader := _event(Vector2i(4, 7))
	_player.place_at(Vector2i(3, 8), 0, Vector2i.UP)
	_world.walkers.lead(leader, _player)
	_world.events.routes.force_route(leader, Moves.route([K.MOVE_RIGHT]))
	_tick(60)
	assert_array([leader.cell, _player.cell]).is_equal([Vector2i(5, 7), Vector2i(3, 7)])


func test_a_walker_on_its_leader_s_cell_waits_for_a_cell_between_them() -> void:
	var leader := _event(Vector2i(3, 9))
	_world.walkers.lead(leader, _player)
	leader.place_at(Vector2i(3, 9), 0, Vector2i.UP)
	var bumps: Array[Vector2i] = []
	_player.bumped.connect(func(direction: Vector2i) -> void: bumps.append(direction))
	_world.events.routes.force_route(leader, Moves.route([K.MOVE_UP, K.MOVE_UP]))
	_tick(120)
	# It never tries the cell its leader steps into.
	assert_array([leader.cell, _player.cell, bumps]).is_equal([Vector2i(3, 7), Vector2i(3, 8), []])


func test_a_walker_led_is_put_with_its_leader_until_let_go() -> void:
	var leader := _event(Vector2i(3, 9))
	_world.walkers.lead(leader, _player)
	leader.place_at(Vector2i(8, 4), 0, Vector2i.LEFT)
	assert_array([_player.cell, _player.facing]).is_equal([Vector2i(8, 4), Vector2i.LEFT])
	_world.walkers.let_go(leader)
	assert_object(_world.walkers.led_by(leader)).is_null()
	_world.events.routes.force_route(leader, Moves.route([K.MOVE_LEFT]))
	_tick(60)
	assert_array([leader.cell, _player.cell]).is_equal([Vector2i(7, 4), Vector2i(8, 4)])


func test_a_path_goes_round_a_wall_and_a_list_waits_for_it() -> void:
	var event := _event(Vector2i(4, 5), 2)
	_walk_path(event, Vector2i(8, 5))
	var wait := WgEventWaitForMoves.new()
	wait.character = 2
	_event(
		Vector2i(1, 1),
		1,
		[wait, Events.switch_on(9)] as Array[WgEventCommand],
		{"trigger": WgEventPage.Trigger.AUTORUN}
	)
	_tick(1)
	assert_bool(_world.events.routes.is_forced(event)).is_true()
	assert_bool(_world.events.routes.any_forced_route()).is_true()
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_tick(600)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_that(event.cell).is_equal(Vector2i(8, 5))
	# Round the wall's end: 4 cells up, 4 across, 4 down.
	assert_int(event.step_count).is_equal(12)
	assert_bool(_world.story.has(&"switch_9")).is_true()


func test_a_path_ends_once_its_last_step_does() -> void:
	var event := _event(Vector2i(8, 2), 2)
	var routes := _world.events.routes
	_walk_path(event, Vector2i(10, 2))
	var early := false
	for _frame in 200:
		_tick(1)
		if not routes.is_forced(event):
			break
		early = early or event.step_count == 2 and event.is_moving
	assert_bool(early).is_true()
	assert_bool(routes.is_forced(event) or routes.any_forced_route()).is_false()
	assert_bool(event.is_moving).is_false()
	assert_that(event.cell).is_equal(Vector2i(10, 2))
	event.turn(Vector2i.UP)
	assert_that(event.facing).is_equal(Vector2i.UP)


func test_a_path_that_arrived_takes_no_other_step() -> void:
	var event := _event(Vector2i(6, 2), 2)
	var target := _event(Vector2i(12, 2), 3)
	_walk_path(event, target, {"radius": 3})
	for _frame in 200:
		_tick(1)
		if event.is_moving:
			break
	# Its first step under way, the target comes within reach, then leaves.
	target.place_at(Vector2i(10, 2))
	_tick(1)
	target.place_at(Vector2i(12, 2))
	# A long frame: time left for another step once the last one ended.
	event.advance(1.0)
	_tick(200)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_array([event.cell, event.step_count]).is_equal([Vector2i(7, 2), 1])


func test_the_way_is_the_one_the_reference_s_search_finds() -> void:
	var event := _event(Vector2i(8, 2), 2)
	_walk_path(event, Vector2i(11, 5))
	_tick(1)
	var found: Array[Vector2i] = _world.events.routes._movers[event].path.steps
	# Its cheapest cells first, going on straight one less, a cell taken once
	# found: not always the fewest turns (worked out apart, from the reference's code).
	assert_array(found).is_equal(
		[
			Vector2i.RIGHT,
			Vector2i.RIGHT,
			Vector2i.DOWN,
			Vector2i.DOWN,
			Vector2i.DOWN,
			Vector2i.RIGHT
		]
	)


func test_a_search_looks_at_150_cells_a_tick_and_stops_once_its_time_is_spent() -> void:
	var event := _event(Vector2i(8, 2), 2)
	# The wall's cell: no way, the 160 cells it can reach (the player stands
	# on the 161st) all looked at.
	var path := Path.new(event, _world.hooks, {})
	# Time enough: the reference's count alone.
	path.tick_budget_usec = 1000000000
	path.to_cell(Vector2i(6, 5))
	path.tick()
	assert_array([path._closed.size(), path.state]).is_equal([150, Path.State.SEARCH])
	path.tick()
	assert_array([path._closed.size(), path.state]).is_equal([160, Path.State.WAIT])
	# Its time spent at once: a cell a tick, the frame never held.
	var slow := Path.new(event, _world.hooks, {})
	slow.tick_budget_usec = -1
	slow.to_cell(Vector2i(6, 5))
	slow.tick()
	slow.tick()
	assert_int(slow._closed.size()).is_equal(2)


func test_a_path_jumps_a_ledge_open_on_its_near_side() -> void:
	# Row 9 fenced but for a ledge at x 4, closed on its lower side.
	var layer: TileMapLayer
	for child in _world.maps.current.get_children():
		if child is TileMapLayer:
			layer = child
	for x in range(0, 14):
		layer.set_cell(Vector2i(x, 9), 0, T.OPEN_LEDGE if x == 4 else T.WALL)
	var event := _event(Vector2i(4, 7), 2)
	_walk_path(event, Vector2i(4, 10))
	_tick(600)
	assert_that(event.cell).is_equal(Vector2i(4, 10))
	assert_int(event.step_count).is_equal(2)


func test_a_path_goes_round_a_ledge_with_nowhere_to_land() -> void:
	var layer: TileMapLayer
	for child in _world.maps.current.get_children():
		if child is TileMapLayer:
			layer = child
	layer.set_cell(Vector2i(4, 9), 0, T.OPEN_LEDGE)
	layer.set_cell(Vector2i(4, 10), 0, T.WALL)
	var event := _event(Vector2i(4, 8), 2)
	_walk_path(event, Vector2i(4, 11))
	_tick(600)
	assert_that(event.cell).is_equal(Vector2i(4, 11))
	# Round by its side, not over it.
	assert_int(event.step_count).is_equal(5)


func test_a_path_asked_during_a_step_starts_where_the_step_ends() -> void:
	var event := _event(Vector2i(8, 2), 2)
	_world.events.routes.force_route(event, Moves.route([K.MOVE_RIGHT]))
	# Behind it: a way from where it was would end a cell off.
	_walk_path(event, Vector2i(7, 3))
	_tick(300)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_array([event.cell, event.step_count]).is_equal([Vector2i(7, 3), 4])


func test_a_path_stops_within_its_radius() -> void:
	var event := _event(Vector2i(8, 2), 2)
	_walk_path(event, Vector2i(12, 2), {"radius": 2})
	_tick(300)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_that(event.cell).is_equal(Vector2i(10, 2))


func test_no_way_is_searched_again_after_a_second_then_given_up() -> void:
	var event := _event(Vector2i(8, 2), 2)
	# Cell (6, 5) is the wall's.
	_walk_path(event, Vector2i(6, 5), {"tries": 2})
	_tick(30)
	assert_bool(_world.events.routes.is_forced(event)).is_true()
	_tick(40)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	var other := _event(Vector2i(9, 2), 3)
	_walk_path(other, Vector2i(6, 5), {"tries": &"infinity"})
	_tick(600)
	assert_bool(_world.events.routes.is_forced(other)).is_true()
	_world.events.routes.stop_path(other)
	assert_bool(_world.events.routes.is_forced(other)).is_false()


func test_a_way_blocked_is_searched_again_round_what_blocks_it() -> void:
	var event := _event(Vector2i(7, 5), 2)
	_walk_path(event, Vector2i(12, 5))
	_tick(1)
	_event(Vector2i(10, 5), 3)
	_tick(600)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_that(event.cell).is_equal(Vector2i(12, 5))
	assert_int(event.step_count).is_equal(7)


func test_a_path_to_a_walker_follows_it_where_it_goes() -> void:
	var event := _event(Vector2i(8, 2), 2)
	var target := _event(Vector2i(12, 2), 3)
	_walk_path(event, target, {"radius": 1})
	_world.events.routes.force_route(target, Moves.route([K.MOVE_DOWN, K.MOVE_DOWN, K.MOVE_DOWN]))
	_tick(600)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_int(absi(event.cell.x - target.cell.x) + absi(event.cell.y - target.cell.y)).is_equal(1)
	assert_that(target.cell).is_equal(Vector2i(12, 5))


func test_the_player_runs_a_path_and_an_event_goes_at_speed_four() -> void:
	_walk_path(_player, Vector2i(5, 10), {"running": true})
	var event := _event(Vector2i(8, 2), 2)
	var pace := event.pace
	_walk_path(event, Vector2i(12, 2), {"running": true})
	_tick(2)
	assert_bool(_player.is_running).is_true()
	assert_float(event.step_pace).is_equal_approx(60.0 * 16.0 / 128.0, 0.001)
	_tick(300)
	assert_that(_player.cell).is_equal(Vector2i(5, 10))
	assert_float(event.pace).is_equal(pace)


func test_the_path_cost_hook_steers_the_way() -> void:
	_world.hooks.add(
		&"path_cost",
		&"test",
		func(cost: int, cell: Vector2i, _walker: WgWalker) -> int:
			return 1000 if cell.x == 9 and cell.y < 5 else cost
	)
	var event := _event(Vector2i(8, 2), 2)
	_walk_path(event, Vector2i(10, 2))
	_tick(1)
	var found: Array[Vector2i] = _world.events.routes._movers[event].path.steps
	# Round the costly cells: down to row 5, across, back up.
	assert_int(found.size()).is_equal(8)
	var at := Vector2i(8, 2)
	for direction in found:
		at += direction
		assert_bool(at.x == 9 and at.y < 5).is_false()


func test_waiting_for_one_character_s_moves_lets_another_s_go_on() -> void:
	var slow := _event(Vector2i(8, 2), 2)
	var quick := _event(Vector2i(8, 4), 3)
	_world.events.routes.force_route(
		slow, Moves.route([K.MOVE_RIGHT, K.MOVE_RIGHT, K.MOVE_RIGHT, K.MOVE_RIGHT])
	)
	_world.events.routes.force_route(quick, Moves.route([K.MOVE_RIGHT]))
	var wait := WgEventWaitForMoves.new()
	wait.character = 3
	_event(
		Vector2i(1, 1),
		1,
		[wait, Events.switch_on(9)] as Array[WgEventCommand],
		{"trigger": WgEventPage.Trigger.AUTORUN}
	)
	_tick(30)
	assert_bool(_world.story.has(&"switch_9")).is_true()
	assert_bool(_world.events.routes.is_forced(slow)).is_true()


func test_a_page_s_column_stays_shown_as_it_glides_and_its_cell_is_the_one_it_goes_to() -> void:
	var event := _event(Vector2i(2, 2), 1, [], {"pattern": 2})
	event.walk_animation = false
	event.step(Vector2i.RIGHT)
	_tick(2)
	assert_bool(event.is_moving).is_true()
	assert_array(_shown(event)).is_equal([&"walk_right", 2])
	# Scripts and variables read the cell its step goes to, from its start.
	var reading := WgEventSetVariables.new()
	reading.operand = WgEventSetVariables.Operand.CHARACTER
	reading.value = 1
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	assert_int(reading.operand_value(run)).is_equal(3)
	reading.character_value = WgEventSetVariables.Of.Y
	assert_int(reading.operand_value(run)).is_equal(2)
	event.walk_animation = true
	_tick(1)
	assert_array(_shown(event)).is_not_equal([&"walk_right", 2])
