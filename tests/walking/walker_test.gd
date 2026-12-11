extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Steady := preload("res://tests/support/steady_controller.gd")
const T := preload("res://tests/support/tile_builder.gd")

const UP := Vector2i.UP
const DOWN := Vector2i.DOWN
const LEFT := Vector2i.LEFT
const RIGHT := Vector2i.RIGHT

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _events(walker: WgWalker) -> Array[String]:
	var events: Array[String] = []
	walker.turned.connect(func(direction: Vector2i) -> void: events.append("turned %s" % direction))
	walker.step_started.connect(
		func(from: Vector2i, to: Vector2i) -> void: events.append("started %s %s" % [from, to])
	)
	walker.step_finished.connect(func(cell: Vector2i) -> void: events.append("finished %s" % cell))
	walker.bumped.connect(func(direction: Vector2i) -> void: events.append("bumped %s" % direction))
	return events


func test_a_walker_settles_on_the_centre_of_its_cell_and_holds_it() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(2, 3))
	assert_that(walker.position).is_equal(Vector2(40, 56))
	assert_that(walker.cell).is_equal(Vector2i(2, 3))
	assert_object(_world.walkers.at(Vector2i(2, 3))).is_same(walker)


func test_a_step_goes_at_its_pace_to_the_next_centre_and_cannot_be_doubled() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(2, 2))
	var events := _events(walker)
	assert_bool(walker.step(RIGHT)).is_true()
	assert_bool(walker.step(DOWN)).is_false()
	walker.advance(0.125)
	assert_that(walker.position).is_equal(Vector2(48, 40))
	assert_bool(walker.is_moving).is_true()
	walker.advance(0.125)
	assert_that(walker.position).is_equal(Vector2(56, 40))
	assert_bool(walker.is_moving).is_false()
	assert_array(events).is_equal(["turned (1, 0)", "started (2, 2) (3, 2)", "finished (3, 2)"])


func test_a_held_direction_covers_pace_times_time_however_the_frames_fall() -> void:
	_world.map({}, Vector2i(40, 3))
	var steady := Steady.new()
	var walker := _world.walker(Vector2i(0, 1), steady)
	for delta: float in [0.1, 0.37, 0.013, 0.5, 0.25, 0.03]:
		walker.advance(delta)
	assert_float(walker.position.x).is_equal_approx(8.0 + 16.0 * 4.0 * 1.263, 0.001)
	assert_bool(walker.is_moving).is_true()


func test_running_and_the_pace_hook_set_the_pace_of_each_step() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(1, 1))
	walker.step(RIGHT, true)
	walker.advance(0.125)
	assert_bool(walker.is_moving).is_false()
	var asked: Array[String] = []
	_world.hooks.add(
		&"step_pace",
		&"bike",
		func(pace: float, who: WgWalker, direction: Vector2i, run: bool) -> float:
			asked.append("%s %s %s %s" % [pace, who == walker, direction, run])
			return 16.0
	)
	walker.step(RIGHT)
	walker.advance(0.0625)
	assert_bool(walker.is_moving).is_false()
	assert_array(asked).is_equal(["4.0 true (1, 0) false"])


func test_a_refused_step_faces_the_obstacle_and_bumps_once_per_push() -> void:
	_world.map({Vector2i(3, 2): T.WALL})
	var walker := _world.walker(Vector2i(2, 2))
	var events := _events(walker)
	for frame in 3:
		assert_bool(walker.step(RIGHT)).is_false()
		walker.advance(0.016)
	walker.advance(0.016)
	walker.step(RIGHT)
	assert_array(events).is_equal(["turned (1, 0)", "bumped (1, 0)", "bumped (1, 0)"])
	assert_that(walker.cell).is_equal(Vector2i(2, 2))


func test_backing_away_keeps_the_facing() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(2, 2))
	walker.turn(DOWN)
	walker.step(UP, false, false)
	assert_that(walker.facing).is_equal(DOWN)
	assert_bool(walker.is_moving).is_true()


func test_walkers_never_head_for_the_same_cell_unless_going_through() -> void:
	_world.map()
	var first := _world.walker(Vector2i(1, 1))
	var second := _world.walker(Vector2i(3, 1))
	assert_bool(first.step(RIGHT)).is_true()
	assert_bool(second.step(LEFT)).is_false()
	assert_object(_world.walkers.at(Vector2i(2, 1))).is_same(first)
	assert_object(_world.walkers.at(Vector2i(1, 1))).is_same(first)
	first.advance(1.0)
	assert_object(_world.walkers.at(Vector2i(1, 1))).is_null()
	var ghost := _world.walker(Vector2i(2, 2))
	ghost.through = true
	assert_object(_world.walkers.at(Vector2i(2, 2))).is_null()
	assert_bool(ghost.step(UP)).is_true()


func test_a_walker_below_is_drawn_under_its_level_s_walkers_on_any_level_on_top_winning() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(2, 2))
	walker.below = true
	assert_int(walker.z_index).is_equal(-1)
	walker.step(RIGHT)
	walker.advance(1.0)
	assert_int(walker.z_index).is_equal(-1)
	walker.place_at(walker.cell, 1)
	assert_int(walker.z_index).is_equal(1)
	walker.on_top = true
	assert_int(walker.z_index).is_equal(WgWalker.ON_TOP_Z)
	walker.on_top = false
	walker.below = false
	assert_int(walker.z_index).is_equal(2)


func test_a_ramp_lifts_the_walker_and_its_z_index_and_levels_do_not_meet() -> void:
	var map := _world.map()
	T.layer(
		map,
		_world.tile_set,
		{Vector2i(2, 1): T.RAMP, Vector2i(2, 2): T.DECK, Vector2i(2, 3): T.DECK}
	)
	var walker := _world.walker(Vector2i(2, 0))
	walker.step(DOWN)
	walker.advance(1.0)
	walker.step(DOWN)
	walker.advance(1.0)
	assert_int(walker.level).is_equal(1)
	assert_int(walker.z_index).is_equal(2)
	var below := _world.walker(Vector2i(1, 2))
	assert_bool(below.step(RIGHT)).is_true()
	assert_object(_world.walkers.at(Vector2i(2, 2), 1)).is_same(walker)


func test_a_ledge_is_jumped_its_way_in_one_step_of_two_cells() -> void:
	_world.map({Vector2i(2, 2): T.LEDGE})
	var walker := _world.walker(Vector2i(2, 1), null, World.frames(["walk_down"]))
	var sprite := walker.get_node("Sprite") as AnimatedSprite2D
	var shadow := walker.get_node("Shadow") as Sprite2D
	assert_bool(walker.step(DOWN)).is_true()
	walker.advance(0.2)
	assert_bool(walker.is_jumping).is_true()
	assert_that(walker.position).is_equal(Vector2(40, 40))
	assert_that(sprite.position).is_equal(Vector2(0, -8))
	assert_bool(shadow.visible).is_true()
	walker.advance(0.2)
	assert_that(walker.cell).is_equal(Vector2i(2, 3))
	assert_that(sprite.position).is_equal(Vector2.ZERO)
	assert_bool(shadow.visible).is_false()
	assert_bool(walker.step(UP)).is_false()


func test_the_service_tells_a_step_left_as_it_starts_and_its_last_cell_entered_halfway() -> void:
	_world.map({Vector2i(2, 2): T.LEDGE})
	var runner := _world.walker(Vector2i(5, 5))
	var jumper := _world.walker(Vector2i(2, 1))
	var heard: Array = []
	_world.walkers.walker_left.connect(
		func(walker: WgWalker, cell: Vector2i, direction: Vector2i, running: bool) -> void:
			heard.append(["left", walker.name, cell, direction, running])
	)
	_world.walkers.walker_entered.connect(
		func(walker: WgWalker, cell: Vector2i) -> void: heard.append(["entered", walker.name, cell])
	)
	# A run step: left as it starts, entered halfway (0.0625 s of 0.125).
	assert_bool(runner.step(RIGHT, true)).is_true()
	assert_array(heard).is_equal([["left", runner.name, Vector2i(5, 5), RIGHT, true]])
	runner.advance(0.06)
	assert_int(heard.size()).is_equal(1)
	runner.advance(0.01)
	assert_array(heard[1]).is_equal(["entered", runner.name, Vector2i(6, 5)])
	# A jump asked running is no run; entered halfway into its landing
	# cell, three quarters of the way (0.3 s of 0.4).
	heard.clear()
	assert_bool(jumper.step(DOWN, true)).is_true()
	assert_array(heard).is_equal([["left", jumper.name, Vector2i(2, 1), DOWN, false]])
	jumper.advance(0.29)
	assert_int(heard.size()).is_equal(1)
	jumper.advance(0.02)
	assert_array(heard[1]).is_equal(["entered", jumper.name, Vector2i(2, 3)])


func test_a_ledge_with_nowhere_to_land_or_a_walker_that_does_not_jump_bumps() -> void:
	_world.map({Vector2i(2, 2): T.LEDGE, Vector2i(2, 3): T.WALL, Vector2i(5, 2): T.LEDGE})
	assert_bool(_world.walker(Vector2i(2, 1)).step(DOWN)).is_false()
	var grounded := _world.walker(Vector2i(5, 1))
	grounded.jumps = false
	assert_bool(grounded.step(DOWN)).is_false()


func test_a_ledge_open_on_its_near_side_is_jumped_its_way_and_walked_onto_from_the_sides() -> void:
	_world.map({Vector2i(2, 2): T.OPEN_LEDGE, Vector2i(5, 2): T.OPEN_LEDGE})
	var walker := _world.walker(Vector2i(2, 1))
	assert_bool(walker.can_step(DOWN)).is_true()
	assert_bool(walker.step(DOWN)).is_true()
	assert_bool(walker.is_jumping).is_true()
	walker.advance(0.4)
	assert_that(walker.cell).is_equal(Vector2i(2, 3))
	assert_bool(walker.step(UP)).is_false()
	var side := _world.walker(Vector2i(4, 2))
	assert_bool(side.step(RIGHT)).is_true()
	assert_bool(side.is_jumping).is_false()
	side.advance(0.4)
	assert_that(side.cell).is_equal(Vector2i(5, 2))
	assert_bool(side.step(DOWN)).is_false()


func test_a_ledge_behind_an_edge_is_not_jumped() -> void:
	_world.map({Vector2i(2, 2): T.LEDGE})
	T.layer(_world.maps.current, _world.tile_set, {Vector2i(2, 2): T.TOP_EDGE}, -1)
	assert_bool(_world.walker(Vector2i(2, 1)).step(DOWN)).is_false()


func test_a_deck_over_an_open_ledge_is_walked_over() -> void:
	var map := _world.map({Vector2i(2, 3): T.OPEN_LEDGE})
	T.layer(
		map,
		_world.tile_set,
		{
			Vector2i(2, 1): T.RAMP,
			Vector2i(2, 2): T.DECK,
			Vector2i(2, 3): T.DECK,
			Vector2i(2, 4): T.DECK
		}
	)
	var walker := _world.walker(Vector2i(2, 0))
	for _step in 2:
		walker.step(DOWN)
		walker.advance(1.0)
	assert_int(walker.level).is_equal(1)
	assert_bool(walker.step(DOWN)).is_true()
	assert_bool(walker.is_jumping).is_false()
	walker.advance(1.0)
	assert_array([walker.cell, walker.level]).is_equal([Vector2i(2, 3), 1])


func test_an_open_ledge_with_nowhere_to_land_or_someone_on_it_is_not_walked_onto() -> void:
	_world.map(
		{
			Vector2i(2, 2): T.OPEN_LEDGE,
			Vector2i(2, 3): T.WALL,
			Vector2i(5, 2): T.OPEN_LEDGE,
			Vector2i(8, 2): T.OPEN_LEDGE,
			Vector2i(4, 9): T.OPEN_LEDGE,
			Vector2i(6, 6): T.OPEN_LEDGE
		}
	)
	var walled := _world.walker(Vector2i(2, 1))
	assert_bool(walled.can_step(DOWN)).is_false()
	assert_bool(walled.step(DOWN)).is_false()
	assert_that(walled.cell).is_equal(Vector2i(2, 1))
	_world.walker(Vector2i(5, 2))
	assert_bool(_world.walker(Vector2i(5, 1)).step(DOWN)).is_false()
	# Off the map, or onto someone.
	assert_bool(_world.walker(Vector2i(4, 8)).step(DOWN)).is_false()
	_world.walker(Vector2i(6, 7))
	assert_bool(_world.walker(Vector2i(6, 5)).step(DOWN)).is_false()
	# One that does not jump walks onto it, as onto any open cell.
	var grounded := _world.walker(Vector2i(8, 1))
	grounded.jumps = false
	assert_bool(grounded.step(DOWN)).is_true()
	grounded.advance(0.4)
	assert_that(grounded.cell).is_equal(Vector2i(8, 2))


func test_ice_slides_the_walker_straight_until_stopped_or_off_the_ice() -> void:
	_world.map(
		{
			Vector2i(2, 1): T.ICE,
			Vector2i(3, 1): T.ICE,
			Vector2i(4, 1): T.ICE,
			Vector2i(5, 1): T.WALL,
			Vector2i(2, 3): T.ICE
		}
	)
	var steady := Steady.new()
	steady.direction = Vector2i.ZERO
	var walker := _world.walker(Vector2i(1, 1), steady)
	walker.step(RIGHT)
	walker.advance(2.0)
	assert_that(walker.cell).is_equal(Vector2i(4, 1))
	assert_bool(walker.is_sliding).is_false()
	assert_int(steady.asked).is_equal(0)
	var other := _world.walker(Vector2i(1, 3))
	other.step(RIGHT)
	other.advance(2.0)
	assert_that(other.cell).is_equal(Vector2i(3, 3))


func test_a_walker_that_does_not_slide_walks_on_ice() -> void:
	_world.map({Vector2i(2, 1): T.ICE, Vector2i(3, 1): T.ICE})
	var walker := _world.walker(Vector2i(1, 1))
	walker.slides = false
	walker.step(RIGHT)
	walker.advance(2.0)
	assert_that(walker.cell).is_equal(Vector2i(2, 1))


func test_bad_directions_are_logged_and_refused() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(1, 1))
	assert_bool(walker.step(Vector2i(2, 0))).is_false()
	walker.turn(Vector2i.ZERO)
	walker.turn(Vector2i(1, 1))
	assert_that(walker.facing).is_equal(DOWN)
	assert_array(_world.logged).is_equal(
		[
			"ERROR (2, 0) is not a step to a cell around",
			"ERROR (0, 0) is not up, down, left or right",
			"ERROR (1, 1) is not up, down, left or right"
		]
	)


func test_a_freed_walker_gives_its_cells_back() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(1, 1))
	walker.step(RIGHT)
	walker.free()
	assert_object(_world.walkers.at(Vector2i(1, 1))).is_null()
	assert_object(_world.walkers.at(Vector2i(2, 1))).is_null()


func _sprite(walker: WgWalker) -> AnimatedSprite2D:
	return walker.get_node("Sprite") as AnimatedSprite2D


func test_each_state_plays_its_animation_facing_the_right_way() -> void:
	_world.map()
	var walker := _world.walker(
		Vector2i(2, 1),
		null,
		World.frames(["idle_down", "walk_right", "run_right", "turn_left", "idle_left"])
	)
	var sprite := _sprite(walker)
	assert_str(sprite.animation).is_equal("idle_down")
	walker.step(RIGHT)
	walker.advance(0.1)
	assert_str(sprite.animation).is_equal("walk_right")
	walker.advance(0.2)
	walker.step(RIGHT, true)
	walker.advance(0.01)
	assert_str(sprite.animation).is_equal("run_right")
	assert_float(sprite.speed_scale).is_equal(1.0)
	walker.advance(1.0)
	walker.step(RIGHT)
	walker.advance(0.0)
	assert_str(sprite.animation).is_equal("walk_right")
	walker.advance(1.0)
	walker.turn(LEFT)
	walker.advance(0.0)
	assert_str(sprite.animation).is_equal("turn_left")


func test_missing_animations_fall_back_on_the_walk() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(2, 1), null, World.frames(["walk_right", "walk_down"]))
	var sprite := _sprite(walker)
	assert_str(sprite.animation).is_equal("walk_down")
	assert_bool(sprite.is_playing()).is_false()
	assert_int(sprite.frame).is_equal(0)
	walker.step(RIGHT, true)
	walker.advance(0.01)
	assert_str(sprite.animation).is_equal("walk_right")
	assert_float(sprite.speed_scale).is_equal(2.0)
	walker.advance(1.0)
	walker.turn(DOWN)
	walker.advance(0.0)
	assert_str(sprite.animation).is_equal("walk_down")
	assert_bool(sprite.is_playing()).is_false()


func test_the_animation_hook_names_another_state() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(2, 1), null, World.frames(["bike_down", "walk_down"]))
	_world.hooks.add(
		&"walker_animation",
		&"bike",
		func(state: String, who: WgWalker) -> String: return "bike" if who == walker else state
	)
	walker.advance(0.0)
	assert_str(_sprite(walker).animation).is_equal("bike_down")


func test_feet_go_on_from_step_to_step_and_freeze_on_ice() -> void:
	_world.map({Vector2i(5, 1): T.ICE, Vector2i(6, 1): T.ICE})
	var walker := _world.walker(Vector2i(1, 1), Steady.new(), World.frames(["walk_right"]))
	var sprite := _sprite(walker)
	walker.advance(0.1)
	sprite.frame = 1
	walker.advance(0.3)
	assert_that(walker.cell).is_equal(Vector2i(2, 1))
	assert_int(sprite.frame).is_equal(1)
	assert_bool(sprite.is_playing()).is_true()
	walker.advance(0.7)
	assert_bool(walker.is_sliding).is_true()
	assert_bool(sprite.is_playing()).is_false()


## A walker drawn from a 4 × 4 character sheet: a standing drawing, a
## foot, standing, the other foot.
func _sheet_walker(cell: Vector2i) -> WgWalker:
	var walker := _world.walker(cell)
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	sprite.sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	walker.add_child(sprite)
	walker._sprite = sprite
	return walker


func test_a_step_from_rest_starts_on_a_foot_the_other_one_each_time() -> void:
	_world.map({}, Vector2i(10, 10))
	var walker := _sheet_walker(Vector2i(2, 2))
	var sprite := _sprite(walker)
	walker.step(RIGHT)
	walker.advance(0.0)
	assert_array([sprite.animation, sprite.frame]).is_equal([&"walk_right", 1])
	walker.advance(1.0)
	assert_str(sprite.animation).is_equal("idle_right")
	walker.step(RIGHT)
	walker.advance(0.0)
	assert_int(sprite.frame).is_equal(3)


func test_a_turn_or_a_run_while_stepping_goes_on_with_the_same_foot() -> void:
	_world.map({}, Vector2i(10, 10))
	var walker := _sheet_walker(Vector2i(2, 2))
	var steady := Steady.new()
	walker.add_child(steady)
	walker.controller = steady
	var sprite := _sprite(walker)
	walker.advance(0.0)
	assert_array([sprite.animation, sprite.frame]).is_equal([&"walk_right", 1])
	sprite.frame = 2
	# The next step, down and running, starts as the first ends.
	steady.direction = DOWN
	steady.run = true
	walker.advance(1.0 / walker.walkers.movement().walk_pace + 0.001)
	assert_array([sprite.animation, sprite.frame, walker.is_running]).is_equal(
		[&"run_down" if sprite.sprite_frames.has_animation(&"run_down") else &"walk_down", 2, true]
	)


func test_a_cadence_sets_how_fast_the_drawings_go_at_each_pace() -> void:
	var config := WgMovementConfig.new()
	var problems := config.load_data(
		{"cadence": [[8.0, 9.0], [4.0, 6.0], [2.0], [-1.0, 3.0]]}, "movement.json"
	)
	assert_int(problems.size()).is_equal(2)
	(
		assert_array(
			[
				config.drawings_at(1.0),
				config.drawings_at(4.0),
				config.drawings_at(6.0),
				config.drawings_at(20.0)
			]
		)
		. is_equal([6.0, 6.0, 7.5, 9.0])
	)
	_world.map({}, Vector2i(10, 10))
	(_world.config.get_config(&"movement") as WgMovementConfig).cadence = [[4.0, 6.0], [8.0, 12.0]]
	var walker := _sheet_walker(Vector2i(2, 2))
	walker.step(RIGHT, true)
	walker.advance(0.0)
	# Running at 8 cells a second: 12 drawings a second, the sheet's 8.
	assert_float(_sprite(walker).speed_scale).is_equal_approx(12.0 / 8.0, 0.0001)
	(_world.config.get_config(&"movement") as WgMovementConfig).cadence = []


func test_movement_config_resets_impossible_values_and_keeps_unset_actions() -> void:
	var config := WgMovementConfig.new()
	var problems := config.load_data(
		{
			"walk_pace": 0,
			"jump_height": -2,
			"hold_seconds": -1,
			"actions": {"run": "dash", "jump": "x"}
		},
		"movement.json"
	)
	assert_array(problems).has_size(4)
	assert_float(config.walk_pace).is_equal(4.0)
	assert_float(config.jump_height).is_equal(8.0)
	assert_float(config.hold_seconds).is_equal(0.12)
	assert_str(config.actions["run"]).is_equal("dash")
	assert_str(config.actions["up"]).is_equal("ui_up")
	assert_bool(config.actions.has("jump")).is_false()


func test_a_walker_always_stepping_plays_its_walk_at_one_cadence_and_stills_it_on_ice() -> void:
	_world.map({Vector2i(4, 1): T.ICE, Vector2i(5, 1): T.ICE})
	var walker := _world.walker(
		Vector2i(2, 1),
		null,
		World.frames(
			[
				"idle_down",
				"walk_down",
				"walk_right",
				"run_right",
				"turn_left",
				"walk_left",
				"jump_right"
			]
		)
	)
	walker.always_stepping = true
	var sprite := _sprite(walker)
	walker.advance(0.0)
	assert_str(sprite.animation).is_equal("walk_down")
	assert_bool(sprite.is_playing()).is_true()
	assert_float(sprite.speed_scale).is_equal(1.0)
	walker.turn(LEFT)
	walker.advance(0.0)
	assert_str(sprite.animation).is_equal("walk_left")
	walker.step(RIGHT, true)
	walker.advance(0.01)
	assert_str(sprite.animation).is_equal("walk_right")
	assert_float(sprite.speed_scale).is_equal(1.0)
	walker.advance(0.2)
	walker.step(RIGHT)
	walker.advance(0.01)
	assert_bool(walker.is_sliding).is_true()
	assert_bool(sprite.is_playing()).is_false()


func test_a_walker_always_stepping_keeps_its_jump() -> void:
	_world.map({Vector2i(2, 2): T.LEDGE})
	var walker := _world.walker(Vector2i(2, 1), null, World.frames(["walk_down", "jump_down"]))
	walker.always_stepping = true
	walker.step(DOWN)
	walker.advance(0.01)
	assert_bool(walker.is_jumping).is_true()
	assert_str(_sprite(walker).animation).is_equal("jump_down")


func test_a_diagonal_step_goes_round_either_side_of_the_corner() -> void:
	_world.map({Vector2i(3, 4): T.WALL, Vector2i(6, 6): T.WALL, Vector2i(7, 5): T.WALL})
	var walker := _world.walker(Vector2i(3, 3))
	# Down is walled: the way through the right is free.
	assert_bool(walker.step(Vector2i(1, 1))).is_true()
	walker.advance(1.0)
	assert_that(walker.cell).is_equal(Vector2i(4, 4))
	var boxed := _world.walker(Vector2i(6, 5))
	# Both ways round the corner walled: refused.
	assert_bool(boxed.step(Vector2i(1, 1))).is_false()
	assert_that(boxed.cell).is_equal(Vector2i(6, 5))


func test_a_diagonal_step_faces_aside_only_from_the_other_side() -> void:
	_world.map()
	var walker := _world.walker(Vector2i(5, 5))
	walker.facing = RIGHT
	walker.step(Vector2i(-1, 1))
	walker.advance(1.0)
	assert_that(walker.facing).is_equal(LEFT)
	walker.facing = DOWN
	walker.step(Vector2i(-1, 1))
	walker.advance(1.0)
	assert_that(walker.facing).is_equal(DOWN)
	walker.facing = UP
	walker.step(Vector2i(1, 1))
	walker.advance(1.0)
	assert_that(walker.facing).is_equal(DOWN)


func test_a_jump_lands_where_it_may_stand_faces_its_longer_way_or_does_not_jump() -> void:
	_world.map({Vector2i(5, 2): T.WALL})
	var walker := _world.walker(Vector2i(2, 2))
	_world.walker(Vector2i(2, 5))
	assert_bool(walker.jump_by(Vector2i(2, 1), 0.5)).is_true()
	assert_bool(walker.is_jumping).is_true()
	assert_that(walker.facing).is_equal(RIGHT)
	walker.advance(0.4)
	assert_bool(walker.is_moving).is_true()
	walker.advance(0.2)
	assert_that(walker.cell).is_equal(Vector2i(4, 3))
	assert_bool(walker.jump_by(Vector2i(1, -1), 0.5)).is_false()
	assert_bool(walker.jump_by(Vector2i(-2, 2), 0.5)).is_false()
	assert_that(walker.cell).is_equal(Vector2i(4, 3))
	# In place: a hop.
	assert_bool(walker.jump_by(Vector2i.ZERO, 0.3)).is_true()
	walker.advance(1.0)
	assert_that(walker.cell).is_equal(Vector2i(4, 3))
	assert_bool(walker.is_jumping).is_false()


func test_passing_walls_goes_through_any_tile_on_the_map_not_off_it() -> void:
	_world.map({Vector2i(3, 2): T.WALL}, Vector2i(5, 5))
	var walker := _world.walker(Vector2i(2, 2))
	walker.passes_walls = true
	assert_bool(walker.step(RIGHT)).is_true()
	walker.advance(1.0)
	assert_that(walker.cell).is_equal(Vector2i(3, 2))
	walker.place_at(Vector2i(4, 2))
	assert_bool(walker.step(RIGHT)).is_false()
	assert_bool(walker.jump_by(Vector2i(-1, 0), 0.3)).is_true()


func test_a_fixed_direction_keeps_its_facing_and_no_walk_animation_glides() -> void:
	_world.map()
	var walker := _world.walker(
		Vector2i(5, 5), null, World.frames(["idle_down", "walk_down", "idle_left", "walk_left"])
	)
	walker.fixed_direction = true
	walker.turn(LEFT)
	walker.step(LEFT)
	assert_that(walker.facing).is_equal(DOWN)
	walker.advance(1.0)
	walker.fixed_direction = false
	walker.walk_animation = false
	walker.step(LEFT)
	walker.advance(0.05)
	assert_str(String((walker.get_node("Sprite") as AnimatedSprite2D).animation)).is_equal(
		"idle_left"
	)


func test_the_walker_facing_hook_decides_the_way_a_walker_turns_to() -> void:
	_world.map()
	var walker := _world.walker(
		Vector2i(5, 5), null, World.frames(["idle_down", "turn_down", "idle_up", "turn_up"])
	)
	var turned: Array[Vector2i] = []
	walker.turned.connect(func(way: Vector2i) -> void: turned.append(way))
	_world.hooks.add(
		&"walker_facing",
		&"test",
		func(way: Vector2i, _walker: WgWalker) -> Vector2i: return DOWN if way.x != 0 else way
	)
	walker.turn(LEFT)
	walker.advance(0.01)
	assert_that(walker.facing).is_equal(DOWN)
	assert_str(_sprite(walker).animation).is_equal("idle_down")
	walker.step(LEFT)
	assert_that(walker.facing).is_equal(DOWN)
	walker.advance(1.0)
	walker.turn(UP)
	assert_that(walker.facing).is_equal(UP)
	assert_array(turned).is_equal([UP])


func test_its_looks_and_shadow_move_apart_from_its_cell_and_its_shadow_may_hide() -> void:
	_world.map({Vector2i(2, 2): T.LEDGE})
	var walker := _world.walker(Vector2i(2, 1), null, World.frames(["walk_down"]))
	var sprite := walker.get_node("Sprite") as AnimatedSprite2D
	var shadow := walker.get_node("Shadow") as Sprite2D
	var shadow_rest := shadow.position
	walker.look_offset = Vector2(3, -40)
	walker.shadow_offset = Vector2(0, -20)
	assert_that(sprite.position).is_equal(Vector2(3, -40))
	assert_that(shadow.position).is_equal(shadow_rest + Vector2(0, -20))
	assert_that(walker.cell).is_equal(Vector2i(2, 1))
	assert_bool(walker.step(DOWN)).is_true()
	walker.advance(0.2)
	assert_that(sprite.position).is_equal(Vector2(3, -48))
	assert_bool(shadow.visible).is_true()
	walker.shadow_shown = false
	assert_bool(shadow.visible).is_false()
	walker.advance(0.2)
	assert_that(sprite.position).is_equal(Vector2(3, -40))
	walker.look_offset = Vector2.ZERO
	assert_that(sprite.position).is_equal(Vector2.ZERO)
	walker.shadow_shown = true
	assert_bool(walker.step(DOWN)).is_true()
	walker.advance(0.1)
	assert_bool(shadow.visible).is_false()


func test_the_bump_hook_takes_the_traveller_s_bump_only_and_once_a_push() -> void:
	_world.map({Vector2i(3, 2): T.WALL, Vector2i(3, 4): T.WALL})
	var player := _world.walker(Vector2i(2, 2))
	var other := _world.walker(Vector2i(2, 4))
	_world.maps.traveller = player
	var asked: Array[Vector2i] = []
	_world.hooks.add(
		&"bump",
		&"test_take",
		func(_taken: bool, _walker: WgWalker, direction: Vector2i) -> bool:
			asked.append(direction)
			return true
	)
	var events := _events(player)
	var others := _events(other)
	assert_bool(player.step(RIGHT)).is_false()
	assert_bool(player.step(RIGHT)).is_false()
	other.step(RIGHT)
	assert_array(asked).is_equal([RIGHT])
	assert_array(events).is_equal(["turned (1, 0)"])
	assert_array(others).is_equal(["turned (1, 0)", "bumped (1, 0)"])
