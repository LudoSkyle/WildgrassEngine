extends GdUnitTestSuite

# The tags in a Studio event's name (feature 10 quater) that change how it is
# drawn.

const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const EventsTest := preload("res://tests/studio/events_test.gd")


func test_an_offset_in_its_name_moves_its_sprite_not_its_cell() -> void:
	var made := EventsTest.event([EventsTest.page([])], "§[offset_y=32]Cut Tree")
	made["x"] = 2
	made["y"] = 3
	var tree := StudioEvents.new("").build_event(made, 16)
	var bird := StudioEvents.new("").build_event(
		EventsTest.event([EventsTest.page([])], "[offset_x=8][offset_y=-24] Wingull"), 16
	)
	var plain := StudioEvents.new("").build_event(
		EventsTest.event([EventsTest.page([])], "Lucie"), 16
	)
	(
		assert_array(
			[
				tree.position,
				(tree.get_node("Sprite") as Node2D).position,
				(bird.get_node("Sprite") as Node2D).position,
				(plain.get_node("Sprite") as Node2D).position
			]
		)
		. is_equal([Vector2(40, 56), Vector2(0, 16), Vector2(4, -12), Vector2.ZERO])
	)
	tree.free()
	bird.free()
	plain.free()
