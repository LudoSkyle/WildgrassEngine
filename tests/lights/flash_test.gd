extends GdUnitTestSuite

# Flash in the dark (feature 42): the lights config's flag grows the
# player's lights until the player leaves the map.

const World := preload("res://tests/support/walking_world.gd")

const TICK := WgLightsService.TICK

var _world: World
var _lights: WgLightsService


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_world.maps.traveller = _world.walker(Vector2i(5, 5))
	_lights = _world.services.lights
	_lights.config().flash_flag = "flash"
	_lights.config().flash_scale = 2.0
	_lights.config().flash_ticks = 4


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _warp(crossing := false) -> void:
	_world.maps.is_crossing = crossing
	_world.maps.map_changed.emit(_world.maps.current)
	_world.maps.is_crossing = false


func _event(number: int) -> void:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(2, 2))
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)


func test_a_light_s_flash_grows_in_even_steps_its_zoom_multiplied() -> void:
	var light := WgLight.new([2.0], [255], 0, 0, 1.5)
	light.flash_to(2.0, 4)
	var flashes: Array[float] = []
	for _tick: int in 5:
		light.step()
		flashes.append(light.flash)
	assert_array(flashes).is_equal([1.25, 1.5, 1.75, 2.0, 2.0])
	assert_float(light.zoom).is_equal(6.0)
	# From where it stands.
	light.flash_to(1.0, 2)
	light.step()
	assert_float(light.flash).is_equal(1.5)
	light.flash_to(1.0)
	assert_float(light.flash).is_equal(1.0)
	light.step()
	assert_float(light.zoom).is_equal(3.0)
	# Hidden, it waits.
	light.flash_to(3.0, 2)
	light.on = false
	light.step()
	assert_float(light.flash).is_equal(1.0)


func test_the_flag_grows_the_player_s_lights_only_in_the_config_s_ticks() -> void:
	_event(7)
	_lights.start()
	_lights.add(0, 0)
	_lights.add(7, 2)
	assert_bool(_lights.is_flashing()).is_false()
	_world.story.set_flag(&"flash")
	assert_bool(_lights.is_flashing()).is_true()
	_lights.advance(TICK * 2)
	assert_float(_lights.light(0).flash).is_equal(1.5)
	# Another flag changes nothing.
	_world.story.set_flag(&"other")
	_lights.advance(TICK * 3)
	assert_array([_lights.light(0).flash, _lights.light(1).flash]).is_equal([2.0, 1.0])
	# A light of the player's added meanwhile is grown at once.
	_lights.add(0, 2)
	_lights.add(7, 0)
	assert_array([_lights.light(2).flash, _lights.light(3).flash]).is_equal([2.0, 1.0])
	# Cleared, back at once.
	_world.story.clear_flag(&"flash")
	assert_array([_lights.light(0).flash, _lights.light(2).flash]).is_equal([1.0, 1.0])


func test_a_warp_clears_the_flag_a_crossing_keeps_it() -> void:
	_lights.start()
	_lights.add(0, 0)
	_world.story.set_flag(&"flash")
	_warp(true)
	assert_bool(_world.story.has(&"flash")).is_true()
	_warp()
	assert_bool(_world.story.has(&"flash")).is_false()
	assert_float(_lights.light(0).flash).is_equal(1.0)


func test_a_load_gives_the_flash_back_at_once_and_no_flag_grows_nothing() -> void:
	_lights.start()
	_lights.add(0, 0)
	_world.story.restore({"flags": ["flash"]})
	assert_float(_lights.light(0).flash).is_equal(2.0)
	_lights.config().flash_flag = ""
	_world.story.set_flag(&"other")
	assert_bool(_lights.is_flashing()).is_false()
	_warp()
	assert_bool(_world.story.has(&"flash")).is_true()


func test_a_wrong_flash_scale_or_ticks_gives_back_two_and_thirty() -> void:
	var config := WgLightsConfig.new()
	assert_array([config.flash_flag, config.flash_scale, config.flash_ticks]).is_equal(
		["", 2.0, 30]
	)
	config.flash_scale = 0.0
	config.flash_ticks = 5
	assert_array(config._validate()).has_size(1)
	assert_array([config.flash_scale, config.flash_ticks]).is_equal([2.0, 30])
	config.flash_ticks = -1
	assert_array(config._validate()).has_size(1)
