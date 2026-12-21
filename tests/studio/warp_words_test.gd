extends GdUnitTestSuite

# Studio's `to` word (`Util::Warp.to`): a transfer onto an event of another
# map, its transition chosen through switch 15 and variable 32 (STU-251).

const World := preload("res://tests/studio/support/studio_script_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var build := MapBuilder.new(_world.sandbox)
	var harbour := build.map(&"", Vector2i(10, 10))
	var nurse := WgEvent.new()
	nurse.name = "Event3"
	nurse.event_id = 3
	nurse.title = "Nurse"
	nurse.position = Vector2(4 * 16 + 8, 2 * 16 + 8)
	harbour.entities_node().add_child(nurse)
	nurse.owner = harbour
	build.save("harbour", harbour)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_to_takes_the_player_below_the_event_numbered_with_the_circle() -> void:
	await _world.run_script("to(20, 3, 1)")
	assert_str(_world.maps.current_id).is_equal("harbour")
	assert_that(_world.player.cell).is_equal(Vector2i(4, 3))
	assert_int(_world.story.value(&"variable_32")).is_equal(1)
	assert_bool(_world.story.has(&"switch_15")).is_false()


func test_to_finds_the_event_by_its_name_and_turns_the_zoom_on() -> void:
	await _world.run_script('to(20, "Nurse", -1, 2, 0, 4)')
	assert_that(_world.player.cell).is_equal(Vector2i(6, 2))
	assert_that(_world.player.facing).is_equal(Vector2i.LEFT)
	assert_bool(_world.story.has(&"switch_15")).is_true()
	assert_bool(_world.story.has_value(&"variable_32")).is_false()


func test_to_an_event_the_map_lacks_lands_by_its_first_cell_and_is_logged() -> void:
	await _world.run_script('to(20, "Nobody")')
	assert_that(_world.player.cell).is_equal(Vector2i(0, 1))
	assert_array(_world.logged_lines("map harbour has no event Nobody")).has_size(1)


func test_to_a_map_with_no_number_is_logged_and_stays() -> void:
	await _world.run_script("to(7, 3)")
	assert_str(_world.maps.current_id).is_not_equal("harbour")
	assert_that(_world.player.cell).is_equal(Vector2i(5, 6))
	assert_array(_world.logged_lines("no map numbered 7")).has_size(1)
