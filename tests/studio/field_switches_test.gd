extends GdUnitTestSuite

# Studio's switches 20 and 21 (feature 36): the player may fly out of the
# map shown, or dig out of it; a bike is ridden where either holds. A warp
# from outside onto a map one digs out of keeps the way back in variables
# 23 to 25, as the reference's, and the Escape Rope's transfer takes it.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


## Map 19, `hub`, outside; 20, `harbour`, inside; `gate`, no warp out of it;
## `field`, outside with no number. The layer installed; the player in hub.
func _maps() -> void:
	_studio = StudioProject.install(_world)
	var build := MapBuilder.new(_world.sandbox)
	for id: String in ["hub", "harbour", "gate", "field"]:
		var made := build.map(&"", Vector2i(12, 12))
		made.outside = id in ["hub", "field"]
		if id == "gate":
			made.set_meta(StudioMaps.NO_WARP, true)
		MapBuilder.spawn(made, "Spawn", _world.tiles.center_of(Vector2i(1, 1)), Vector2i.UP)
		build.save(id, made)
	await _world.maps.go_to(&"hub", &"Spawn")


func _go(map_id: StringName, cell := Vector2i(2, 2)) -> void:
	await _world.maps.transfer(map_id, cell, Vector2i.ZERO, &"none", 0.0)


func _way_back() -> Array:
	return [&"variable_23", &"variable_24", &"variable_25"].map(
		func(value: StringName) -> Variant: return _world.story.value(value)
	)


func test_switch_20_is_outside_21_inside_both_off_where_no_one_warps_out() -> void:
	await _maps()
	var read := func() -> Array: return [_world.holds("gs(20)", null), _world.holds("gs(21)", null)]
	assert_array(read.call()).is_equal([true, false])
	await _go(&"harbour")
	assert_array(read.call()).is_equal([false, true])
	await _go(&"gate")
	assert_array(read.call()).is_equal([false, false])
	# They are the map's: a script setting them changes nothing.
	await _world.run_script("set_gs(20, true)\nset_gs(21, true)")
	assert_array(read.call()).is_equal([false, false])


func test_the_bike_is_ridden_where_one_flies_or_digs_out_and_left_elsewhere() -> void:
	await _maps()
	var ride := _world.services.ride
	assert_str(ride.config().bike_condition).is_equal("switch_20|switch_21")
	assert_bool(ride.can_ride()).is_true()
	ride.ride(&"bike")
	await _go(&"harbour")
	assert_that(ride.mode).is_equal(&"bike")
	await _go(&"gate")
	assert_that(ride.mode).is_equal(&"")
	assert_bool(ride.can_ride()).is_false()
	# The bike item's condition, as the reference's.
	var item := "switch_23|switch_20|switch_21"
	assert_bool(_world.story.check(item)).is_false()
	await _go(&"harbour")
	assert_bool(_world.story.check(item)).is_true()


func test_a_warp_from_outside_inside_keeps_the_way_back_the_escape_rope_takes() -> void:
	await _maps()
	# The map shown off the origin, as a linked one walked into is.
	_world.maps.current.position = Vector2(64, 32)
	_world.player.place_at(Vector2i(7, 5))
	await _go(&"harbour", Vector2i(4, 4))
	assert_array(_way_back()).is_equal([19, 3, 3])
	# A warp from inside keeps nothing, whatever an earlier one kept: the
	# hub's map reloaded, then left by the harbour (as a map linked to it).
	_world.story.set_value(&"variable_23", 0)
	await _go(&"hub")
	await _world.maps.reload(&"none")
	_world.maps.current.outside = false
	await _go(&"harbour")
	assert_int(_world.story.value(&"variable_23")).is_equal(0)
	_world.story.set_value(&"variable_23", 19)
	# Further in, from inside: the way back stays.
	await _go(&"harbour", Vector2i(8, 8))
	await _go(&"gate")
	await _go(&"harbour")
	assert_array(_way_back()).is_equal([19, 3, 3])
	# The Escape Rope's transfer, by those variables.
	await _go(_world.maps.map_of_number(_way_back()[0]), Vector2i(_way_back()[1], _way_back()[2]))
	assert_str(String(_world.maps.current_id)).is_equal("hub")
	assert_that(_world.player.cell).is_equal(Vector2i(3, 3))


func test_no_way_back_from_inside_nor_onto_a_map_no_one_warps_out_of() -> void:
	await _maps()
	await _go(&"gate")
	await _go(&"harbour")
	assert_bool(_world.story.has_value(&"variable_23")).is_false()
	await _go(&"hub")
	await _go(&"gate")
	assert_bool(_world.story.has_value(&"variable_23")).is_false()


func test_an_outside_map_with_no_number_leaves_no_way_back_and_says_so() -> void:
	await _maps()
	await _go(&"field")
	await _go(&"harbour")
	assert_bool(_world.story.has_value(&"variable_23")).is_false()
	assert_array(_world.logged_lines("map 'field' has no number")).has_size(1)


func test_uninstalled_switches_20_and_21_are_the_story_s_and_no_way_back_is_kept() -> void:
	await _maps()
	# Kept: its config sources stay registered once uninstalled.
	var studio := _studio
	_studio = null
	studio.uninstall()
	assert_bool(_world.holds("gs(20)", null)).is_false()
	await _world.run_script("set_gs(21, true)")
	assert_bool(_world.holds("gs(21)", null)).is_true()
	await _go(&"harbour")
	assert_bool(_world.story.has_value(&"variable_23")).is_false()


func test_before_flying_the_player_is_back_on_the_ground_not_held_still_on_its_bike() -> void:
	await _maps()
	var ride := _world.services.ride
	ride.ride(&"bike")
	ride.held = true
	_world.player.level = 1
	var event := _world.event_at(Vector2i(4, 4), 4)
	await _world.run_script("ge(4).fly_reset_attributes()", event)
	assert_bool(ride.held).is_true()
	await _world.run_script("gp.fly_reset_attributes()", event)
	assert_array([_world.player.level, ride.held, ride.mode]).is_equal([0, false, &"bike"])
