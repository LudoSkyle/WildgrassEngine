extends GdUnitTestSuite

# The transfers' own transitions: the circle, the sweep and the zoom
# (MAP-068 to MAP-071), and how the `map` config chooses them.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const CIRCLE := "res://addons/wildgrass/maps/transitions/circle.tscn"
const SWEEP := "res://addons/wildgrass/maps/transitions/sweep.tscn"
const ZOOM := "res://addons/wildgrass/maps/transitions/zoom.tscn"

var _world: World
## The transitions opened, by name, and the sweep's facing.
var _opened: Array[String] = []


func before_test() -> void:
	_world = (
		World
		. new(
			self,
			{
				"transition_value": "chosen",
				"transitions": {"1": "circle", "2": "sweep"},
				"zoom_flag": "zoom_on",
			}
		)
	)
	var build := MapBuilder.new(_world.sandbox)
	for spec: Array in [["hub", true], ["inn", false]]:
		var made := build.map(&"", Vector2i(10, 10))
		MapBuilder.spawn(made, "Spawn", Vector2(8, 8))
		made.warp_out = spec[1]
		build.save(spec[0], made)
	_world.maps.traveller = WgWalker.new()
	_opened = []
	_world.screens.screen_opened.connect(_on_opened)
	await _world.maps.go_to(&"hub", &"Spawn")
	_opened.clear()


func after_test() -> void:
	var traveller := _world.maps.traveller
	if traveller != null and not traveller.is_inside_tree():
		traveller.free()
	_world.root.free()
	_world.cleanup()


func _on_opened(screen_name: StringName, screen: WgScreen) -> void:
	if not String(screen_name).begins_with("transition_"):
		return
	# At once: the lengths are each transition's own.
	for length: StringName in [&"length", &"held", &"fading"]:
		if length in screen:
			screen.set(length, 0.0)
	var facing: Variant = screen.get(&"facing")
	_opened.append(
		String(screen_name).trim_prefix("transition_") + (" %s" % facing if facing else "")
	)


func _transition(path: String, size := Vector2(320, 240)) -> WgTransition:
	var made: WgTransition = auto_free((load(path) as PackedScene).instantiate())
	add_child(made)
	made.size = size
	return made


func test_a_transfer_goes_through_the_transition_the_value_numbers_then_sets_it_back() -> void:
	_world.story.set_value(&"chosen", 1)
	assert_bool(await _world.maps.transfer(&"inn", Vector2i(2, 2))).is_true()
	assert_int(_world.story.value(&"chosen")).is_equal(0)
	_world.story.set_value(&"chosen", 2)
	await _world.maps.transfer(&"hub", Vector2i(2, 2), Vector2i.LEFT, &"none")
	# 0: the transfer's own.
	await _world.maps.transfer(&"inn", Vector2i(2, 2))
	assert_array(_opened).is_equal(["circle", "sweep (-1, 0)", "dissolve"])
	(
		assert_array(_world.logged.filter(func(line: String) -> bool: return "numbered" in line))
		. is_empty()
	)


func test_a_number_no_transition_has_is_logged_and_set_back() -> void:
	_world.story.set_value(&"chosen", 3)
	await _world.maps.transfer(&"inn", Vector2i(2, 2))
	assert_array(_opened).is_equal(["dissolve"])
	assert_int(_world.story.value(&"chosen")).is_equal(0)
	assert_str(" ".join(_world.logged)).contains("no transition numbered 3")


func test_a_warp_by_a_door_keeps_its_own_and_the_value() -> void:
	_world.story.set_value(&"chosen", 1)
	_world.story.set_flag(&"zoom_on")
	await _world.maps.warp(&"inn", &"Spawn", &"none")
	assert_array(_opened).is_equal(["none"])
	assert_int(_world.story.value(&"chosen")).is_equal(1)


func test_the_zoom_flag_zooms_a_transfer_with_none_onto_a_map_not_warped_out_of() -> void:
	_world.story.set_flag(&"zoom_on")
	_world.story.set_value(&"chosen", 1)
	await _world.maps.transfer(&"inn", Vector2i(2, 2), Vector2i.ZERO, &"none")
	# The zoom wins: the number waits for the next transfer.
	assert_int(_world.story.value(&"chosen")).is_equal(1)
	_world.story.set_value(&"chosen", 0)
	# With a fade, or onto a map one warps out of: not.
	await _world.maps.transfer(&"inn", Vector2i(3, 3))
	await _world.maps.transfer(&"hub", Vector2i(2, 2), Vector2i.ZERO, &"none")
	# Kept on: the next transfer zooms too; off, not.
	await _world.maps.transfer(&"inn", Vector2i(2, 2), Vector2i.ZERO, &"none")
	_world.story.clear_flag(&"zoom_on")
	await _world.maps.transfer(&"inn", Vector2i(3, 3), Vector2i.ZERO, &"none")
	assert_array(_opened).is_equal(["zoom", "dissolve", "none", "zoom", "none"])


func test_the_circle_closes_on_the_middle_then_opens() -> void:
	var circle := _transition(CIRCLE)
	circle.set(&"length", 0.1)
	circle.set(&"held", 0.05)
	circle.cover()
	assert_float(circle.call(&"radius")).is_equal(240.0)
	assert_float(circle.call(&"darkness_at", Vector2(0, 0))).is_equal(0.0)
	await circle.cover()
	assert_float(circle.call(&"radius")).is_equal(0.0)
	assert_float(circle.call(&"darkness_at", Vector2(160, 120))).is_equal(1.0)
	circle.uncover()
	assert_float(circle.call(&"radius")).is_less(240.0)
	await circle.uncover()
	assert_float(circle.call(&"radius")).is_equal(240.0)


func test_the_circle_s_edge_is_three_rings_a_quarter_lighter_each() -> void:
	var circle := _transition(CIRCLE)
	circle.set(&"length", 0.0)
	circle.set(&"held", 0.0)
	await circle.cover()
	circle.call(&"_set_radius", 100.0)
	var middle := Vector2(160, 120)
	var dark: Array = []
	for away: float in [105.0, 100.0, 95.0, 90.0, 85.0, 75.0, 70.0, 65.0]:
		dark.append(circle.call(&"darkness_at", middle + Vector2(away, 0)))
	assert_array(dark).is_equal([1.0, 1.0, 0.75, 0.75, 0.5, 0.25, 0.25, 0.0])


func test_the_circle_wide_open_clears_a_wide_screen_s_corners() -> void:
	assert_float(_transition(CIRCLE).call(&"widest")).is_equal(240.0)
	var wide := _transition(CIRCLE, Vector2(480, 240))
	assert_float(wide.call(&"widest")).is_equal_approx(Vector2(240, 120).length() + 30.0, 0.001)


func test_the_sweep_brings_the_dark_from_the_side_faced_then_takes_it_away() -> void:
	var sweep := _transition(SWEEP)
	sweep._on_open({"facing": Vector2i.DOWN})
	sweep.set(&"length", 0.1)
	sweep.set(&"held", 0.0)
	sweep.cover()
	# A screen's width past the bottom: all clear.
	assert_float(sweep.get(&"edge")).is_equal(560.0)
	assert_float(sweep.call(&"darkness_at", Vector2(160, 239))).is_equal(0.0)
	await sweep.cover()
	assert_float(sweep.call(&"darkness_at", Vector2(0, 0))).is_equal(1.0)
	sweep.uncover()
	# The bottom first.
	assert_float(sweep.call(&"darkness_at", Vector2(0, 0))).is_equal(1.0)
	await sweep.uncover()
	assert_float(sweep.get(&"edge")).is_equal(-400.0)
	assert_float(sweep.call(&"darkness_at", Vector2(0, 0))).is_equal(0.0)


func test_the_sweep_s_edge_is_nine_steps_a_tenth_lighter_each_on_the_clear_side() -> void:
	var sweep := _transition(SWEEP)
	sweep._on_open({"facing": Vector2i.LEFT})
	sweep.set(&"length", 0.0)
	sweep.set(&"held", 0.0)
	await sweep.cover()
	# From a screen's width left of the screen to its right side.
	assert_float(sweep.get(&"edge")).is_equal(-320.0)
	sweep.set(&"edge", -100.0)
	var dark: Array = []
	# Left: the dark left of x 100, the steps right of it.
	for x: float in [95.0, 100.0, 105.0, 110.0, 115.0, 185.0, 190.0, 195.0]:
		dark.append(sweep.call(&"darkness_at", Vector2(x, 50)))
	assert_array(dark).is_equal([1.0, 1.0, 0.9, 0.9, 0.8, 0.1, 0.1, 0.0])
	# Going: the dark behind the edge, the steps on the faced side.
	await sweep.uncover()
	sweep.set(&"edge", -100.0)
	(
		assert_array(
			[
				sweep.call(&"darkness_at", Vector2(105, 0)),
				sweep.call(&"darkness_at", Vector2(95, 0))
			]
		)
		. is_equal([1.0, 0.9])
	)


func test_the_sweep_draws_each_step_as_a_band_across_the_screen() -> void:
	var sweep := _transition(SWEEP)
	sweep._on_open({"facing": Vector2i.UP})
	sweep.set(&"edge", 100.0)
	var reach := Vector2(320, 240).length() * 4.0
	# Up: the black above y -100, the third step 20 to 30 pixels below it.
	assert_that(sweep.call(&"_band", 0)).is_equal(Rect2(-reach, -100.0 - reach, reach * 2.0, reach))
	assert_that(sweep.call(&"_band", 3)).is_equal(Rect2(-reach, -80.0, reach * 2.0, 10.0))
	sweep._on_open({"facing": Vector2i.RIGHT})
	assert_that(sweep.call(&"_band", 0)).is_equal(Rect2(100.0, -reach, reach, reach * 2.0))
	assert_that(sweep.call(&"_band", 1)).is_equal(Rect2(90.0, -reach, 10.0, reach * 2.0))


func test_the_sweep_faces_down_unless_told_a_way() -> void:
	var sweep := _transition(SWEEP)
	sweep._on_open({"facing": Vector2i(2, 0)})
	assert_that(sweep.get(&"facing")).is_equal(Vector2i.DOWN)
	sweep._on_open({"facing": Vector2i.RIGHT})
	assert_that(sweep.get(&"facing")).is_equal(Vector2i.RIGHT)
	sweep._on_open({})
	assert_that(sweep.get(&"facing")).is_equal(Vector2i.DOWN)


func test_the_zoom_grows_the_old_picture_slowly_then_faster_as_it_fades() -> void:
	var zoom := _transition(ZOOM)
	var zoomed: Array = []
	for seconds: float in [0.0, 1.0, 1.5, 3.0]:
		zoomed.append(snappedf(zoom.call(&"zoom_at", seconds), 0.0001))
	var slow := snappedf(pow(1.005, 60.0), 0.0001)
	var fast := snappedf(pow(1.005, 60.0) * pow(1.01, 30.0), 0.0001)
	assert_array(zoomed).is_equal([1.0, slow, fast, fast])
	(zoom.get_child(0) as TextureRect).texture = ImageTexture.create_from_image(
		Image.create(2, 2, false, Image.FORMAT_RGBA8)
	)
	var shown: Array = []
	for seconds: float in [0.5, 1.0, 1.25, 1.5]:
		shown.append(snappedf(zoom.call(&"opacity_at", seconds), 0.0001))
	assert_array(shown).is_equal([1.0, 1.0, snappedf(1.0 - 15.0 * 9.0 / 255.0, 0.0001), 0.0])


func test_the_zoom_with_no_picture_shows_the_new_map_at_once() -> void:
	var zoom := _transition(ZOOM)
	zoom.cover()
	assert_float(zoom.call(&"opacity")).is_equal(0.0)
	await zoom.uncover()
	assert_float(zoom.call(&"opacity")).is_equal(0.0)
