extends GdUnitTestSuite

# Studio's words for events' scripts on the dynamic lights (feature 40):
# `dynamic_light`, the engine's lights underneath.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")

var _world: World
var _lights: WgLightsService


func before_test() -> void:
	_world = World.new(self)
	_lights = _world.services.lights


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_start_adds_lights_on_the_player_and_events_and_says_it_started() -> void:
	_world.event_at(Vector2i(2, 2), 3)
	assert_bool(_world.holds("dynamic_light.started()", null)).is_false()
	await _world.run_script("dynamic_light.start()\ndynamic_light.add(0, 2, 2, 0, 0, 0.6)")
	assert_bool(_world.holds("dynamic_light.started()", null)).is_true()
	await _world.run_script("dynamic_light.add(3, 1, 1, 4, 5)")
	await _world.run_script("dynamic_light.add(3, 0)")
	var first := _lights.light(0)
	assert_array([first.character, first.kind, first.animation, first.target_scale]).is_equal(
		[0, 2, 2, 0.6]
	)
	var second := _lights.light(1)
	(
		assert_array(
			[
				second.character,
				second.kind,
				second.animation,
				second.first_zoom_tick,
				second.first_opacity_tick,
				second.target_scale
			]
		)
		. is_equal([3, 1, 1, 4, 5, 1.0])
	)
	var third := _lights.light(2)
	assert_array([third.animation, third.first_zoom_tick, third.first_opacity_tick]).is_equal(
		[0, 0, 0]
	)
	assert_bool(_world.holds("dynamic_light.add(0, 9) == -1", null)).is_true()


func test_start_with_a_callable_adds_its_lights_at_the_end_of_the_next_warp() -> void:
	await _world.run_script("dynamic_light.start(func(dl): dl.add(0, 2, 2, 0, 0, 0.45))")
	assert_bool(_world.holds("dynamic_light.started()", null)).is_true()
	assert_object(_lights.light(0)).is_null()
	_world.maps.map_changed.emit(_world.maps.current)
	assert_float(_lights.light(0).target_scale).is_equal(0.45)
	assert_bool(_lights.is_shown()).is_true()


func test_switch_on_and_off_show_a_light_and_light_sprite_tells_and_steps_it() -> void:
	await _world.run_script("dynamic_light.start()\ndynamic_light.add(0, 2, 1)")
	assert_bool(_world.holds("dynamic_light.light_sprite(0).on", null)).is_true()
	await _world.run_script("dynamic_light.switch_off(0)")
	assert_bool(_lights.light(0).on).is_false()
	assert_bool(_world.holds("dynamic_light.light_sprite(0).on", null)).is_false()
	await _world.run_script("dynamic_light.switch_on(0)")
	assert_bool(_lights.light(0).on).is_true()
	await _world.run_script("dynamic_light.light_sprite(0).update()")
	var flame: Dictionary = _lights.config().animations[1]
	assert_float(_lights.light(0).zoom).is_equal(flame["zoom"][1])
	assert_int(_lights.light(0).opacity).is_equal(flame["opacity"][1])
	assert_bool(_world.holds("dynamic_light.light_sprite(1) == null", null)).is_true()
	assert_bool(_world.holds("dynamic_light.light_sprite(-1) == null", null)).is_true()


func test_scale_to_grows_a_light_over_its_ticks_or_at_once() -> void:
	await _world.run_script("dynamic_light.start()\ndynamic_light.add(0, 2, 0, 0, 0, 0.45)")
	await _world.run_script("dynamic_light.light_sprite(0).scale_to(0.6, 2)")
	var light := _lights.light(0)
	assert_float(light.target_scale).is_equal(0.6)
	assert_float(light.scale).is_equal(0.45)
	light.step()
	light.step()
	assert_float(light.scale).is_equal_approx(0.6, 0.0001)
	await _world.run_script("dynamic_light.light_sprite(0).scale_to(0.3)")
	assert_float(light.scale).is_equal(0.3)


func test_saved_gives_a_light_as_the_game_keeps_it_or_null() -> void:
	await _world.run_script("dynamic_light.start()\ndynamic_light.add(0, 2, 1)")
	assert_bool(_world.holds("dynamic_light.saved(0) != null", null)).is_true()
	assert_bool(_world.holds("dynamic_light.saved(0).kind == 2", null)).is_true()
	assert_bool(_world.holds("dynamic_light.saved(1) == null", null)).is_true()
	assert_bool(_world.holds("dynamic_light.saved(-1) == null", null)).is_true()


func test_stop_clears_the_lights_and_stop_delay_waits_for_the_warp() -> void:
	await _world.run_script("dynamic_light.start()\ndynamic_light.add(0, 2)")
	await _world.run_script("dynamic_light.stop_delay()")
	assert_bool(_lights.is_still()).is_true()
	assert_object(_lights.light(0)).is_not_null()
	_world.maps.map_changed.emit(_world.maps.current)
	assert_bool(_world.holds("dynamic_light.started()", null)).is_false()
	await _world.run_script("dynamic_light.start()\ndynamic_light.add(0, 2)")
	await _world.run_script("dynamic_light.stop()")
	assert_bool(_lights.is_started()).is_false()
	assert_object(_lights.light(0)).is_null()


func test_without_lights_the_word_is_null() -> void:
	_world.events.lights = null
	assert_bool(_world.holds("dynamic_light == null", null)).is_true()


func test_the_look_s_import_copies_every_dynamic_light_picture() -> void:
	var folder := _world.sandbox.root + "graphics/particles/dynamic_light/"
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in ["circle_320", "flash_light_mask", "wall_light_48"]:
		Image.create(8, 8, false, Image.FORMAT_RGBA8).save_png(folder + name + ".png")
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	var copied := _world.sandbox.root + "game/particles/dynamic_light/"
	assert_array(Array(DirAccess.get_files_at(copied))).contains_exactly_in_any_order(
		["circle_320.png", "flash_light_mask.png", "wall_light_48.png"]
	)
