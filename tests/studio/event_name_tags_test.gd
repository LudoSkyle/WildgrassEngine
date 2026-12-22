extends GdUnitTestSuite

# The tags in a Studio event's name (feature 10 quater) that change how it is
# drawn and how it moves.

const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const EventsTest := preload("res://tests/studio/events_test.gd")

var _events := StudioEvents.new("")


func before_test() -> void:
	_events = StudioEvents.new("")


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


func test_particle_off_or_sprite_off_in_its_name_shows_no_particle_of_the_ground() -> void:
	var shown: Array = []
	for name: String in ["[particle=off] Froslass", "Suie[sprite=off]", "Chansey"]:
		var made := _events.build_event(EventsTest.event([EventsTest.page([])], name), 16)
		shown.append(made.ground_particles)
		made.free()
	assert_array(shown).is_equal([false, false, true])


func test_an_event_named_with_surf_swims_and_one_with_noslide_on_never_slides() -> void:
	var made: Array = []
	for name: String in ["§surf_Swimmer", "$surf_swimmer", "[noslide=on] Skater", "Chansey"]:
		var built := _events.build_event(EventsTest.event([EventsTest.page([])], name), 16)
		made.append([built.swims, built.slides])
		built.free()
	assert_array(made).is_equal([[true, true], [true, true], [false, false], [false, true]])


func test_only_an_event_named_with_reflection_on_shows_its_reflection() -> void:
	var shown: Array = []
	for name: String in ["[reflection=on] Lapras", "Chansey"]:
		var made := _events.build_event(EventsTest.event([EventsTest.page([])], name), 16)
		shown.append(made.reflects)
		made.free()
	assert_array(shown).is_equal([true, false])


func test_an_event_named_with_follow_follows_that_event_of_its_map() -> void:
	var follows: Array = []
	for name: String in ["[follow=13] Croagunk", "Croagunk [follow=7][follow=2]", "Runner"]:
		var made := _events.build_event(EventsTest.event([EventsTest.page([])], name), 16)
		follows.append(made.follows)
		made.free()
	assert_array(follows).is_equal([13, 7, 0])


func test_a_height_in_its_name_raises_it_from_2_draws_it_below_under_1() -> void:
	var heights: Array = []
	for name: String in [
		"§[z=5] Blocker", "[z=2]Ledge", "[z=1] Lucie", "[z=0]Door", "[z=-1] Mat", "Runner"
	]:
		var made := _events.build_event(EventsTest.event([EventsTest.page([])], name), 16)
		heights.append([made.height, made.below, made.level])
		made.free()
	(
		assert_array(heights)
		. is_equal(
			[
				[5, false, 0],
				[2, false, 0],
				[0, false, 0],
				[0, true, 0],
				[0, true, 0],
				[0, false, 0],
			]
		)
	)


func test_an_offset_aside_in_its_name_moves_its_shadow_too_not_one_down() -> void:
	var made := _events.build_event(
		EventsTest.event([EventsTest.page([])], "[offset_x=8][offset_y=-24] Wingull"), 16
	)
	assert_that(made.shadow_offset).is_equal(Vector2(4, 0))
	# Kept in its map's scene.
	var packed := PackedScene.new()
	packed.pack(made)
	made.free()
	var read := packed.instantiate() as WgEvent
	assert_that(read.shadow_offset).is_equal(Vector2(4, 0))
	read.free()


func test_a_name_starting_with_the_reference_s_sup_sign_is_sorted_two_units_down() -> void:
	var drawn: Array = []
	for name: String in ["¤Leaves", "¤[offset_x=8][offset_y=-24] Wingull", "Leaves¤"]:
		var made := _events.build_event(EventsTest.event([EventsTest.page([])], name), 16)
		var sprite := made.get_node("Sprite") as WgCharacterSprite
		drawn.append([made.y_sort_enabled, sprite.position, sprite.position.y + sprite.foot_line])
		made.free()
	# Drawn where it would be: its feet on its cell's bottom, 8, and its offset.
	assert_array(drawn).is_equal(
		[[true, Vector2(0, 1), 8.0], [true, Vector2(4, 1), -4.0], [false, Vector2.ZERO, 8.0]]
	)
