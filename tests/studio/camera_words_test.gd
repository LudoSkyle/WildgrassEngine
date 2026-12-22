## Studio's camera words in events' scripts: `move_camera_to_event` and
## `move_camera_to_tiles`.
extends GdUnitTestSuite

const World := preload("res://tests/studio/support/studio_script_world.gd")
const MapMoveWords := preload("res://addons/wildgrass/studio/studio_map_move_words.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_view_slides_to_an_event_the_script_waiting() -> void:
	var cell := float(_world.maps.tile_size())
	var event := _world.event_at(Vector2i(8, 6), 4)
	await _world.run_script("await move_camera_to_event(4, 0.05)")
	assert_vector(_world.screen.scroll_offset).is_equal(Vector2(3 * cell, 0))
	# Event 0, even an event's own script's, and a missing one move nothing.
	await _world.run_script("await move_camera_to_event(-1, 0.05)", event)
	await _world.run_script("await move_camera_to_event(0, 0.05)", event)
	await _world.run_script("await move_camera_to_event(9, 0.05)")
	assert_vector(_world.screen.scroll_offset).is_equal(Vector2.ZERO)
	# From where the view is: a slide back starts there.
	await _world.run_script("await move_camera_to_event(4, 0.05)")
	await _world.run_script("await move_camera_to_event(-1, 1.0, false)")
	for _frame in 3:
		await get_tree().process_frame
	assert_float(_world.screen.scroll_offset.x).is_greater(2 * cell)
	# Ruby's keyword arguments in place of `block_interpreter`; this move
	# takes the last one's place.
	await _world.run_script('await move_camera_to_event(4, 0.05, {distortion = &"SIN"})')
	assert_array(_world.logged_lines("the camera's SIN")).has_size(1)
	for _frame in 10:
		await get_tree().process_frame
	assert_vector(_world.screen.scroll_offset).is_equal(Vector2(3 * cell, 0))


func test_the_view_slides_to_a_cell_the_script_going_on_if_not_blocking() -> void:
	var cell := float(_world.maps.tile_size())
	await _world.run_script("await move_camera_to_tiles(5, 2, 0.05, false)\nset_gs(3, true)")
	assert_bool(_world.events.story.has(&"switch_3")).is_true()
	assert_vector(_world.screen.scroll_offset).is_not_equal(Vector2(0, -4 * cell))
	for _frame in 30:
		await get_tree().process_frame
	assert_vector(_world.screen.scroll_offset).is_equal(Vector2(0, -4 * cell))
	await _world.run_script(
		'await move_camera_to_tiles(5, 6, 0.05, {distortion = &"SMOOTH_DISTORTION"})'
	)
	assert_vector(_world.screen.scroll_offset).is_equal(Vector2.ZERO)
	# From the map's origin, the world's cells.
	_world.maps.current.position = Vector2(2 * cell, cell)
	await _world.run_script("await move_camera_to_tiles(5, 2, 0.05)")
	assert_vector(_world.screen.scroll_offset).is_equal(Vector2(0, -4 * cell))
	assert_array(_world.logged_lines("the camera's")).is_empty()


func test_the_camera_s_distortions_steady_or_slow_at_both_ends() -> void:
	assert_float(MapMoveWords._distorted(&"UNICITY_DISTORTION", 0.25)).is_equal(0.25)
	assert_float(MapMoveWords._distorted(&"SMOOTH_DISTORTION", 0.5)).is_equal_approx(0.5567, 0.001)
	assert_float(MapMoveWords._distorted(&"SMOOTH_DISTORTION", 1.0)).is_equal_approx(1.0, 0.0001)
	await _world.run_script('await move_camera_to_tiles(5, 7, 0.05, {distortion = &"SIN"})')
	assert_array(_world.logged_lines("the camera's SIN")).has_size(1)
	assert_vector(_world.screen.scroll_offset).is_equal(Vector2(0, float(_world.maps.tile_size())))
