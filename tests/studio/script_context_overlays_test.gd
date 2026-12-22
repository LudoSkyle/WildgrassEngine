extends GdUnitTestSuite

# Studio's words for events' scripts on the map overlays and the map's fog
# (feature 48): the engine's overlays underneath.

const World := preload("res://tests/studio/support/studio_script_world.gd")

var _world: World
var _overlays: WgOverlaysService


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	for picture: String in ["fogs/noise_texture.png", "fogs/mist.png", "fogs/sky.png"]:
		var path := _world.sandbox.root + "graphics/" + picture
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(4, 4, false, Image.FORMAT_RGBA8).save_png(path)
	_overlays = _world.services.overlays


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_start_overlay_starts_a_preset_and_stop_overlay_takes_it_off() -> void:
	await _world.run_script('start_overlay(&"fog")')
	assert_str(String(_overlays.current.preset)).is_equal("fog")
	assert_bool(_world.holds('map_overlay().blend_mode == &"normal"', null)).is_true()

	await _world.run_script("stop_overlay()")
	assert_object(_overlays.current).is_null()
	assert_bool(_world.holds("current_overlay_preset() == null", null)).is_true()


func test_an_unknown_preset_starts_nothing_and_the_script_goes_on() -> void:
	await _world.run_script('start_overlay("aurora")\nset_flag(&"after")')

	assert_object(_overlays.current).is_null()
	assert_bool(_world.story.has(&"after")).is_true()
	assert_array(_world.logged_lines("no overlay preset 'aurora'")).is_not_empty()


func test_the_presets_settings_go_by_the_references_names() -> void:
	await (
		_world
		. run_script(
			(
				"\n"
				. join(
					[
						'var fog := start_overlay(&"scroll")',
						"fog.opacity = 0.5",
						'fog.blend_mode = &"subtract"',
						"fog.sample_color = Color(0.1, 0.2, 0.3)",
						"fog.distance_factor = 0.75",
						'fog.extra_texture_name = "mist"',
						'current_overlay_preset().color_gradient_texture_name = "sky"',
						"map_overlay().direction1 = Vector2(0.2, -0.1)",
						"fog.map_affix = true",
						"fog.zoom = 2.0",
						"fog.paused = true",
					]
				)
			)
		)
	)

	var shown := _overlays.current
	assert_float(shown.opacity).is_equal(0.5)
	assert_int(shown.blend).is_equal(WgOverlay.Blend.SUBTRACT)
	assert_object(shown.color).is_equal(Color(0.1, 0.2, 0.3))
	assert_float(shown.clear_middle).is_equal(0.75)
	assert_str(shown.picture.resource_path).ends_with("fogs/mist.png")
	assert_str(shown.gradient.resource_path).ends_with("fogs/sky.png")
	# A fifth of the 320 pixels' screen a clock unit (two seconds), the
	# picture's point going right: the picture drifts left.
	assert_vector(shown.drift).is_equal_approx(Vector2(-32, 12), Vector2.ONE * 0.001)
	assert_bool(shown.on_map).is_true()
	assert_float(shown.zoom).is_equal(2.0)
	assert_bool(shown.paused).is_true()
	assert_bool(_world.holds('map_overlay().extra_texture_name == "mist"', null)).is_true()
	(
		assert_bool(
			_world.holds("map_overlay().direction1.is_equal_approx(Vector2(0.2, -0.1))", null)
		)
		. is_true()
	)


func test_a_blend_mode_that_is_none_is_said_and_left() -> void:
	await _world.run_script('start_overlay(&"fog").blend_mode = &"glow"')

	assert_int(_overlays.current.blend).is_equal(WgOverlay.Blend.NORMAL)
	assert_array(_world.logged_lines("no blend mode 'glow'")).is_not_empty()


func test_update_overlay_position_moves_the_ripple_to_a_cell_or_the_player() -> void:
	await _world.run_script('start_overlay(&"ripple")\nupdate_overlay_position([3, 4])')
	assert_bool(_overlays.current.at_player).is_false()
	assert_vector(_overlays.current.point).is_equal(Vector2i(3, 4))

	await _world.run_script('update_overlay_position(&"game_player")')
	assert_bool(_overlays.current.at_player).is_true()
	assert_bool(_world.holds('map_overlay().position == &"game_player"', null)).is_true()

	await _world.run_script('update_overlay_position("east")')
	assert_bool(_overlays.current.at_player).is_true()
	assert_array(_world.logged_lines("a position is game_player or [x, y]")).is_not_empty()


func test_update_overlay_position_without_an_overlay_does_nothing() -> void:
	await _world.run_script('update_overlay_position([3, 4])\nset_flag(&"after")')

	assert_object(_overlays.current).is_null()
	assert_bool(_world.story.has(&"after")).is_true()


func test_save_this_fog_puts_the_maps_fog_aside_and_clear_saved_fog_forgets_it() -> void:
	_overlays.set_map_fog(WgOverlaysService.new_map_fog())

	await _world.run_script("save_this_fog()")
	assert_object(_overlays.kept_map_fog()).is_not_null()

	await _world.run_script("clear_saved_fog()")
	assert_object(_overlays.kept_map_fog()).is_null()
