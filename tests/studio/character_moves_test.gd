extends GdUnitTestSuite

# A character's steps and turns as Studio's scripts call them on it
# (`Game_Character`): each a move route's step forced at once, its
# `through`, its lock, the cell and the event it faces.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _frames(count: int) -> void:
	for _frame in count:
		await get_tree().process_frame


## Event `number` at `cell`, moving on its own frames.
func _event(cell: Vector2i, number := 7, facing := Vector2i.DOWN) -> WgEvent:
	var event := _world.event_at(cell, number, facing)
	event.set_process(true)
	return event


## Runs `word` on event 7, waits until its route has ended, and gives its
## cell and way.
func _after(event: WgEvent, word: String) -> Array:
	await _world.run_script("ge(7).%s" % word, event)
	await _settled(event)
	return [event.cell, event.facing]


## Waits until `walker` ends its step and its route, 300 frames at most.
func _settled(walker: WgWalker) -> void:
	for _frame in 300:
		if not walker.is_moving and not walker.is_jumping:
			if not _world.events.routes.is_forced(walker):
				return
		await get_tree().process_frame


func test_each_turn_as_a_move_route_s_none_while_its_direction_is_fixed() -> void:
	var event := _event(Vector2i(5, 9))
	var turns := [
		["turn_left()", Vector2i.LEFT],
		["turn_right_90()", Vector2i.UP],
		["turn_180()", Vector2i.DOWN],
		["turn_left_90()", Vector2i.RIGHT],
		["turn_toward_player()", Vector2i.UP],
		["turn_away_from_player()", Vector2i.DOWN],
		["turn_up()", Vector2i.UP],
		["turn_right()", Vector2i.RIGHT],
		["turn_down()", Vector2i.DOWN],
	]
	for turn: Array in turns:
		var seen := await _after(event, turn[0])
		assert_array([turn[0], seen[1]]).is_equal(turn)
	var either := await _after(event, "turn_right_or_left_90()")
	assert_bool(either[1] in [Vector2i.LEFT, Vector2i.RIGHT]).is_true()
	var any := await _after(event, "turn_random()")
	assert_bool(any[1] in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]).is_true()
	event.fixed_direction = true
	event.facing = Vector2i.DOWN
	assert_array(await _after(event, "turn_left()")).is_equal([Vector2i(5, 9), Vector2i.DOWN])
	await _world.run_script("ge(7).turn_toward_character(gp)", event)
	assert_that(event.facing).is_equal(Vector2i.DOWN)


func test_a_character_turned_toward_another_the_player_or_an_event() -> void:
	var event := _event(Vector2i(5, 9))
	var other := _event(Vector2i(2, 9), 8)
	await _world.run_script("ge(7).turn_toward_character(gp)", event)
	assert_that(event.facing).is_equal(Vector2i.UP)
	await _world.run_script("ge(7).turn_toward_character(ge(8))", event)
	assert_that(event.facing).is_equal(Vector2i.LEFT)
	# Nothing given: nothing.
	await _world.run_script("ge(7).turn_toward_character(null)", event)
	assert_that(event.facing).is_equal(Vector2i.LEFT)
	assert_that(other.facing).is_equal(Vector2i.DOWN)


func test_each_step_as_a_move_route_s_or_as_it_faces_without_turning() -> void:
	var event := _event(Vector2i(2, 2))
	var steps := [
		["move_right()", Vector2i(3, 2)],
		["move_down()", Vector2i(3, 3)],
		["move_lower_right()", Vector2i(4, 4)],
		["move_upper_left()", Vector2i(3, 3)],
		["move_upper_right()", Vector2i(4, 2)],
		["move_lower_left()", Vector2i(3, 3)],
		["move_left()", Vector2i(2, 3)],
		["move_up()", Vector2i(2, 2)],
		["move_backward()", Vector2i(2, 3)],
	]
	for step: Array in steps:
		var seen := await _after(event, step[0])
		assert_array([step[0], seen[0]]).is_equal(step)
	# Backward: still facing up.
	assert_that(event.facing).is_equal(Vector2i.UP)
	assert_array(await _after(event, "move_left(false)")).is_equal([Vector2i(1, 3), Vector2i.UP])
	var moved := await _after(event, "move_random()")
	assert_int(absi(moved[0].x - 1) + absi(moved[0].y - 3)).is_less_equal(1)


func test_a_step_away_from_the_player_and_a_jump() -> void:
	var event := _event(Vector2i(5, 9))
	assert_that((await _after(event, "move_away_from_player()"))[0]).is_equal(Vector2i(5, 10))
	assert_that((await _after(event, "jump(-2, 0)"))[0]).is_equal(Vector2i(3, 10))
	# Into the wall at (9, 9): no jump.
	var walled := _event(Vector2i(9, 10), 8)
	await _world.run_script("ge(8).jump(0, -1)", walled)
	await _settled(walled)
	assert_that(walled.cell).is_equal(Vector2i(9, 10))


func test_through_read_and_set() -> void:
	var event := _event(Vector2i(5, 9))
	await _world.run_script("ge(7).through = true", event)
	assert_bool(event.through).is_true()
	assert_bool(_world.holds("ge(7).through", event)).is_true()
	await _world.run_script("ge(7).through = false", event)
	assert_bool(event.through).is_false()


func test_an_event_locked_faces_the_player_then_turns_back_the_player_never() -> void:
	var event := _event(Vector2i(5, 9))
	await _world.run_script("ge(7).lock()", event)
	assert_array([event.facing, _world.holds("ge(7).locked()", event)]).is_equal(
		[Vector2i.UP, true]
	)
	await _world.run_script("ge(7).unlock()", event)
	assert_array([event.facing, _world.holds("ge(7).locked()", event)]).is_equal(
		[Vector2i.DOWN, false]
	)
	await _world.run_script("gp.lock()", event)
	assert_bool(_world.holds("gp.locked()", event)).is_false()
	await _world.run_script("gp.unlock()", event)


func test_the_cell_and_the_event_faced() -> void:
	# The player at (5, 6) faces up.
	assert_bool(_world.holds("gp.front_tile() == [5, 5]", null)).is_true()
	assert_bool(_world.holds("gp.front_tile_event() == null", null)).is_true()
	assert_bool(_world.holds("gp.front_tile_event_id() == 0", null)).is_true()
	var event := _event(Vector2i(5, 5), 3)
	assert_bool(_world.holds("gp.front_tile_event_id() == 3", null)).is_true()
	assert_bool(_world.holds("gp.front_tile_event().x == 5", null)).is_true()
	# Another level: not faced.
	event.place_at(Vector2i(5, 5), 1)
	assert_bool(_world.holds("gp.front_tile_event_id() == 0", null)).is_true()


func test_the_player_looks_at_the_event_the_main_list_runs_for() -> void:
	var event := _event(Vector2i(8, 6), 4)
	await _world.run_script("gp.look_this_event()", event)
	assert_that(_world.player.facing).is_equal(Vector2i.UP)
	_world.events.main.event = event
	await _world.run_script("gp.look_this_event()", event)
	assert_that(_world.player.facing).is_equal(Vector2i.RIGHT)


func test_the_words_do_nothing_without_the_events() -> void:
	var event := _event(Vector2i(5, 9))
	var seen := StudioCharacter.new(event, null)
	seen.turn_left()
	seen.lock()
	seen.look_this_event()
	await _frames(10)
	(
		assert_array(
			[event.facing, seen.locked(), seen.front_tile_event(), seen.front_tile_event_id()]
		)
		. is_equal([Vector2i.DOWN, false, null, 0])
	)
