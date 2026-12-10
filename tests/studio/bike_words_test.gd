extends GdUnitTestSuite

# Studio's words for events' scripts of the bikes (feature 36), as its
# common events and items call them: the player cycling, getting on the bike
# or the Acro Bike, off it; and the switches the engine keeps, 23 on the
# bike, 17 on the Acro Bike, 76 held on it.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func _ride() -> WgRideService:
	return _world.services.ride


func test_the_player_gets_on_the_bike_and_off_it_another_character_never() -> void:
	var event := _world.event_at(Vector2i(2, 2), 4)
	assert_bool(_world.holds("gp.cycling()", event)).is_false()
	await _world.run_script("ge(4).enter_in_cycling_state()", event)
	assert_bool(_ride().riding()).is_false()
	await _world.run_script("gp.enter_in_cycling_state()", event)
	assert_that(_ride().mode).is_equal(&"bike")
	assert_bool(_world.holds("gp.cycling()", event)).is_true()
	assert_bool(_world.holds("ge(4).cycling()", event)).is_false()
	await _world.run_script("gp.leave_cycling_state()", event)
	assert_bool(_ride().riding()).is_false()
	assert_bool(_world.holds("gp.cycling()", event)).is_false()


func test_the_acro_bike_is_cycling_too_and_left_as_the_bike() -> void:
	await _world.run_script("gp.enter_in_acro_bike_state()")
	assert_that(_ride().mode).is_equal(&"acro_bike")
	assert_bool(_world.holds("gp.cycling()", null)).is_true()
	await _world.run_script("gp.leave_acro_bike_state()")
	assert_that(_ride().mode).is_equal(&"")


func test_held_on_the_bike_the_player_stays_on_it() -> void:
	await _world.run_script("gp.enter_in_cycling_state()")
	_ride().held = true
	await _world.run_script("gp.leave_cycling_state()")
	assert_that(_ride().mode).is_equal(&"bike")
	_ride().held = false
	await _world.run_script("gp.leave_cycling_state()")
	assert_that(_ride().mode).is_equal(&"")


func test_leaving_the_bike_on_foot_or_surfing_logs_nothing() -> void:
	await _world.run_script("gp.leave_cycling_state()")
	_ride().restore({"mode": "surf"})
	await _world.run_script("gp.leave_cycling_state()")
	assert_bool(_ride().surfing()).is_true()
	assert_array(_world.logged_lines("get_off")).is_empty()


func test_switches_23_and_17_say_the_bike_ridden_and_ride_it() -> void:
	_studio = StudioProject.install(_world)
	assert_bool(_world.holds("gs(23) or gs(17)", null)).is_false()
	_ride().ride(&"bike")
	assert_bool(_world.holds("gs(23) and not gs(17)", null)).is_true()
	_ride().ride(&"acro_bike")
	assert_bool(_world.holds("gs(17) and not gs(23)", null)).is_true()
	# Off the bike not ridden: the ride stays.
	await _world.run_script("set_gs(23, false)")
	assert_that(_ride().mode).is_equal(&"acro_bike")
	await _world.run_script("set_gs(17, false)")
	assert_that(_ride().mode).is_equal(&"")
	await _world.run_script("set_gs(23, true)")
	assert_that(_ride().mode).is_equal(&"bike")
	assert_bool(_world.story.has(&"switch_23")).is_true()


func test_switch_76_holds_the_player_on_the_bike() -> void:
	_studio = StudioProject.install(_world)
	_ride().ride(&"bike")
	await _world.run_script("set_gs(76, true)")
	assert_bool(_ride().held).is_true()
	assert_bool(_world.holds("gs(76)", null)).is_true()
	await _world.run_script("set_gs(23, false)")
	assert_that(_ride().mode).is_equal(&"bike")
	_ride().held = false
	assert_bool(_world.holds("gs(76)", null)).is_false()


func test_uninstalled_the_switches_are_the_story_s_again() -> void:
	# Kept: its config sources stay registered once uninstalled.
	var studio := StudioProject.install(_world)
	studio.uninstall()
	_ride().ride(&"bike")
	assert_bool(_world.holds("gs(23)", null)).is_false()
	await _world.run_script("set_gs(76, true)")
	assert_bool(_ride().held).is_false()
	assert_bool(_world.story.has(&"switch_76")).is_true()
