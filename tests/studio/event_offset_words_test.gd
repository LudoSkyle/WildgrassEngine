extends GdUnitTestSuite

# Studio's words on an event drawn moved by its name's offsets (feature 10
# quater): what a script reads and sets starts from them.

const World := preload("res://tests/studio/support/studio_script_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_an_event_s_offset_from_its_name_is_read_and_set_over() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	event.title = "§[offset_x=-8][offset_y=32]Platform"
	(
		assert_bool(
			_world.holds("ge(4).offset_screen_y == 32 and ge(4).offset_screen_x == -8", event)
		)
		. is_true()
	)
	await _world.run_script("ge(4).offset_screen_y = 40\nge(4).offset_screen_x = null", event)
	# 16-pixel cells: 8 more units down, the -8 units across gone.
	assert_that(event.look_offset).is_equal(Vector2(4, 4))
	var read := "ge(4).offset_screen_y == 40 and ge(4).offset_screen_x == 0"
	assert_bool(_world.holds(read, event)).is_true()
