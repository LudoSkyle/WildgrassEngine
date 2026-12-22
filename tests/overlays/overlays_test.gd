extends GdUnitTestSuite

# Map overlays (feature 48): the service moved on by hand, on a test map,
# with pictures of the tests; its view drawn by hand.

const World := preload("res://tests/support/walking_world.gd")
const OverlaysView := preload("res://addons/wildgrass/overlays/overlays_view.gd")
const ScreenView := preload("res://addons/wildgrass/screen/screen_view.gd")

const TICK := WgOverlaysService.TICK

var _world: World
var _overlays: WgOverlaysService


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_picture(WgOverlaysConfig.NOISE, Vector2i(8, 4))
	_picture(WgOverlaysConfig.IMAGE, Vector2i(16, 16))
	_picture(WgOverlaysConfig.GRADIENT, Vector2i(4, 1))
	_world.map({}, Vector2i(12, 12))
	_overlays = _world.services.overlays


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A picture of `size` written under the test's graphics folder.
func _picture(relative: String, size: Vector2i) -> void:
	var path := _world.sandbox.root + "graphics/" + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	Image.create(size.x, size.y, false, Image.FORMAT_RGBA8).save_png(path)


## The player arrives on a new map `id`, outside or not, with `fog`.
func _arrive(id: StringName, outside := false, fog: WgOverlay = null) -> WgMap:
	var map := _world.map({}, Vector2i(12, 12))
	map.outside = outside
	map.fog = fog
	_world.maps.current_id = id
	_world.maps.map_changed.emit(map)
	return map


## A fog of the tests: the noise, a little see-through.
func _fog() -> WgOverlay:
	var fog := WgOverlaysService.new_map_fog(_overlays.picture(WgOverlaysConfig.NOISE))
	fog.opacity = 0.5
	return fog


func _logged(part: String) -> bool:
	return _world.logged.any(func(line: String) -> bool: return line.contains(part))


func test_a_preset_starts_as_the_config_gives_it() -> void:
	var fog := _overlays.start(&"fog")

	assert_object(_overlays.current).is_same(fog)
	assert_str(String(fog.preset)).is_equal("fog")
	assert_str(fog.shader.resource_path).is_equal(WgOverlaysConfig.SHADERS["fog"])
	assert_vector(Vector3(fog.color.r, fog.color.g, fog.color.b)).is_equal_approx(
		Vector3(0.8, 0.8, 0.8), Vector3.ONE * 0.001
	)
	assert_float(fog.color.a).is_equal(1.0)
	assert_float(fog.clear_middle).is_equal(1.5)
	assert_vector(fog.drift).is_equal(Vector2(16, 12))
	assert_vector(fog.picture.get_size()).is_equal(Vector2(8, 4))
	assert_int(fog.blend).is_equal(WgOverlay.Blend.NORMAL)
	var water := _overlays.start(&"water")
	assert_object(_overlays.current).is_same(water)
	assert_int(water.blend).is_equal(WgOverlay.Blend.MULTIPLY)
	assert_vector(water.gradient.get_size()).is_equal(Vector2(4, 1))
	assert_bool(_overlays.start(&"ripple").at_player).is_true()
	assert_int(_overlays.start(&"godrays").blend).is_equal(WgOverlay.Blend.SCREEN)


func test_each_start_is_a_fresh_copy_of_its_preset() -> void:
	var first := _overlays.start(&"fog")
	first.opacity = 0.25
	first.color = Color.RED

	var second := _overlays.start(&"fog")

	assert_object(second).is_not_same(first)
	assert_float(second.opacity).is_equal(1.0)
	assert_float(second.color.r).is_not_equal(1.0)


func test_the_reference_has_seven_presets() -> void:
	var names: Array = _overlays.config().presets.keys()
	names.sort()

	assert_array(names).is_equal(
		["fog", "godrays", "nausea", "ripple", "scroll", "static_image", "water"]
	)
	for name: String in names:
		assert_object(_overlays.make(StringName(name)).shader).is_not_null()


func test_an_unknown_preset_starts_nothing_and_is_reported() -> void:
	var fog := _overlays.start(&"fog")

	assert_object(_overlays.start(&"sandstorm")).is_null()

	assert_object(_overlays.current).is_same(fog)
	assert_bool(_logged("no overlay preset 'sandstorm'")).is_true()


func test_stop_takes_the_overlay_off() -> void:
	_overlays.start(&"nausea")

	_overlays.stop()

	assert_object(_overlays.current).is_null()


func test_the_clock_goes_half_a_unit_a_second_and_wraps_at_100() -> void:
	_overlays.start(&"fog")

	_overlays.advance(2.0)
	assert_float(_overlays.time).is_equal_approx(1.0, 0.0001)
	assert_vector(_overlays.offset).is_equal_approx(Vector2(32, 24), Vector2.ONE * 0.001)

	_overlays.advance(199.0)
	assert_float(_overlays.time).is_equal_approx(0.5, 0.0001)


func test_a_paused_overlay_and_a_still_map_hold_the_clock() -> void:
	var fog := _overlays.start(&"fog")
	fog.paused = true
	_overlays.advance(2.0)
	assert_float(_overlays.time).is_equal(0.0)
	assert_vector(_overlays.offset).is_equal(Vector2.ZERO)

	fog.paused = false
	_overlays.paused = func() -> bool: return true
	_overlays.advance(2.0)
	assert_float(_overlays.time).is_equal(0.0)


func test_a_new_start_sets_the_clock_back_to_0() -> void:
	_overlays.start(&"fog")
	_overlays.advance(3.0)

	_overlays.start(&"water")

	assert_float(_overlays.time).is_equal(0.0)
	assert_vector(_overlays.offset).is_equal(Vector2.ZERO)


func test_a_game_adds_a_preset_with_its_own_shader() -> void:
	_overlays.config().presets["haze"] = {
		"shader": WgOverlaysConfig.SHADERS["fog"],
		"color": [255, 0, 0, 51],
		"blend": "add",
		"opacity": 0.5,
		"on_map": true,
		"zoom": 2,
		"point": [3, 4],
		"tone": [10, 20, 30, 40],
	}

	var haze := _overlays.start(&"haze")

	assert_object(haze).is_not_null()
	assert_float(haze.color.a).is_equal_approx(0.2, 0.001)
	assert_int(haze.blend).is_equal(WgOverlay.Blend.ADD)
	assert_float(haze.opacity).is_equal(0.5)
	assert_bool(haze.on_map).is_true()
	assert_float(haze.zoom).is_equal(2.0)
	assert_vector(haze.point).is_equal(Vector2i(3, 4))
	assert_vector(haze.tone).is_equal(Vector4(10, 20, 30, 40))


func test_a_wrong_setting_of_a_preset_is_reported_and_left_as_it_was() -> void:
	_overlays.config().presets["odd"] = {
		"shader": "fog",
		"color": [1, 2],
		"drift": "far",
		"point": [1, 2, 3],
		"at_player": 1,
		"blend": "glow",
		"glow": 1,
	}

	var odd := _overlays.start(&"odd")

	assert_object(odd.color).is_equal(Color.WHITE)
	assert_vector(odd.drift).is_equal(Vector2.ZERO)
	assert_bool(odd.at_player).is_false()
	assert_int(odd.blend).is_equal(WgOverlay.Blend.NORMAL)
	assert_bool(_logged("preset 'odd': color")).is_true()
	assert_bool(_logged("preset 'odd': drift")).is_true()
	assert_vector(odd.point).is_equal(Vector2i.ZERO)
	assert_bool(_logged("preset 'odd': point")).is_true()
	assert_bool(_logged("preset 'odd': glow")).is_true()


func test_the_config_leaves_out_a_preset_without_a_shader_and_names_odd_keys() -> void:
	var config := WgOverlaysConfig.new()

	var problems := (
		config
		. load_data(
			{
				"presets":
				{
					"none": {"picture": "x.png"},
					"lost": {"shader": "bubbles"},
					"mine": {"shader": "res://mine.gdshader", "glow": 1, "blend": "glow"},
				}
			},
			"overlays.json"
		)
	)

	assert_array(config.presets.keys()).is_equal(["mine"])
	assert_int(problems.size()).is_equal(4)
	assert_str(problems[2]).contains("unknown setting 'glow'")
	assert_str(problems[3]).contains("blend must be one of")


func test_a_missing_picture_is_reported_once_and_draws_nothing() -> void:
	_overlays.config().presets["dark"] = {"shader": "image", "picture": "fogs/none.png"}
	var missing: Array[String] = []
	_world.services.paths.asset_missing.connect(
		func(path: String, _by: String) -> void: missing.append(path)
	)

	var dark := _overlays.start(&"dark")
	_overlays.start(&"dark")

	assert_object(dark.picture).is_null()
	assert_int(missing.size()).is_equal(1)
	assert_str(missing[0]).ends_with("fogs/none.png")


func test_the_map_shows_its_own_fog_as_the_player_arrives() -> void:
	var own := _fog()

	var map := _arrive(&"marsh", false, own)

	assert_object(_overlays.map_fog).is_not_null()
	assert_object(_overlays.map_fog).is_not_same(own)
	assert_float(_overlays.map_fog.opacity).is_equal(0.5)
	_overlays.map_fog.opacity = 1.0
	assert_float(map.fog.opacity).is_equal(0.5)


func test_a_fog_set_by_an_event_lasts_until_the_next_map() -> void:
	_arrive(&"marsh", false, _fog())
	var by_event := _fog()
	by_event.tone = Vector4(10, 0, 0, 0)
	_overlays.set_map_fog(by_event)
	assert_object(_overlays.map_fog).is_same(by_event)

	_arrive(&"house")

	assert_object(_overlays.map_fog).is_null()


func test_a_fog_put_aside_shows_on_a_map_outside_without_its_own() -> void:
	_arrive(&"route", true, _fog())
	_overlays.keep_map_fog()
	_overlays.map_fog.opacity = 0.9

	_arrive(&"house", false)
	assert_object(_overlays.map_fog).is_null()
	_arrive(&"route2", true)
	assert_float(_overlays.map_fog.opacity).is_equal(0.5)
	var own := _fog()
	own.zoom = 3.0
	_arrive(&"cliff", true, own)
	assert_float(_overlays.map_fog.zoom).is_equal(3.0)
	_overlays.forget_map_fog()
	_arrive(&"route3", true)
	assert_object(_overlays.map_fog).is_null()


func test_keeping_no_fog_puts_none_aside() -> void:
	_arrive(&"route", true, _fog())
	_overlays.keep_map_fog()
	_arrive(&"house")

	_overlays.keep_map_fog()

	assert_object(_overlays.kept_map_fog()).is_null()


func test_the_fog_fades_and_tones_in_rpg_makers_steps() -> void:
	_arrive(&"marsh", false, _fog())

	_overlays.fade_map_fog(1.0, 3 * TICK)
	_overlays.tone_map_fog(Vector4(30, 0, -30, 60), 3 * TICK)
	_overlays.advance(TICK)

	assert_float(_overlays.map_fog.opacity).is_equal_approx(0.5 + 0.5 / 3.0, 0.0001)
	assert_vector(_overlays.map_fog.tone).is_equal_approx(
		Vector4(10, 0, -10, 20), Vector4.ONE * 0.0001
	)
	_overlays.advance(2 * TICK)
	assert_float(_overlays.map_fog.opacity).is_equal_approx(1.0, 0.0001)
	assert_vector(_overlays.map_fog.tone).is_equal_approx(
		Vector4(30, 0, -30, 60), Vector4.ONE * 0.0001
	)


func test_a_fade_of_no_time_is_at_once_and_a_still_map_waits() -> void:
	_arrive(&"marsh", false, _fog())
	_overlays.fade_map_fog(3.0)
	assert_float(_overlays.map_fog.opacity).is_equal(1.0)
	_overlays.fade_map_fog(0.0)
	assert_float(_overlays.map_fog.opacity).is_equal(0.0)
	_overlays.tone_map_fog(Vector4(1, 2, 3, 4))
	assert_vector(_overlays.map_fog.tone).is_equal(Vector4(1, 2, 3, 4))

	_overlays.fade_map_fog(1.0, 2 * TICK)
	_overlays.paused = func() -> bool: return true
	_overlays.advance(TICK * 4)

	assert_float(_overlays.map_fog.opacity).is_equal(0.0)


func test_the_fog_drifts_by_its_own_drift() -> void:
	var fog := _fog()
	fog.drift = Vector2(4, -2)
	_arrive(&"marsh", false, fog)

	_overlays.advance(0.5)

	assert_vector(_overlays.fog_offset).is_equal_approx(Vector2(2, -1), Vector2.ONE * 0.001)
	_overlays.set_map_fog(_fog())
	assert_vector(_overlays.fog_offset).is_equal(Vector2.ZERO)


func test_the_save_keeps_the_overlay_and_its_changes_its_clock_from_0() -> void:
	var fog := _overlays.start(&"fog")
	fog.opacity = 0.25
	fog.picture = _overlays.picture(WgOverlaysConfig.IMAGE)
	_overlays.advance(4.0)
	var saved := _overlays.state()

	_overlays.reset()
	_overlays.restore(JSON.parse_string(JSON.stringify(saved)))

	assert_str(String(_overlays.current.preset)).is_equal("fog")
	assert_float(_overlays.current.opacity).is_equal(0.25)
	assert_vector(_overlays.current.picture.get_size()).is_equal(Vector2(16, 16))
	assert_float(_overlays.time).is_equal(0.0)
	assert_array((saved["overlay"]["settings"] as Dictionary).keys()).contains_exactly_in_any_order(
		["opacity", "picture"]
	)


func test_a_picture_changed_comes_back_named_and_saved_again_the_same() -> void:
	var fog := _overlays.start(&"fog")
	fog.picture = _overlays.picture(WgOverlaysConfig.IMAGE)
	_arrive(&"marsh", false, null)
	_overlays.set_map_fog(WgOverlaysService.new_map_fog(_overlays.picture(WgOverlaysConfig.IMAGE)))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_overlays.state()))

	_overlays.reset()
	_overlays.restore(saved)

	assert_str(_overlays.current.picture.resource_path).ends_with(WgOverlaysConfig.IMAGE)
	assert_str(_overlays.map_fog.picture.resource_path).ends_with(WgOverlaysConfig.IMAGE)
	assert_dict(JSON.parse_string(JSON.stringify(_overlays.state()))).is_equal(saved)
	# A picture never read in this session (a game just started, loaded).
	_picture("fogs/dawn.png", Vector2i(2, 2))
	var dawn := _world.sandbox.root + "graphics/fogs/dawn.png"
	_overlays.restore({"overlay": {"preset": "fog", "settings": {"picture": dawn}}})
	assert_str(_overlays.current.picture.resource_path).is_equal(dawn)


func test_the_save_keeps_the_maps_fog_on_its_map_only() -> void:
	_arrive(&"marsh", true, null)
	var by_event := _fog()
	by_event.drift = Vector2(1, 2)
	_overlays.set_map_fog(by_event)
	_overlays.keep_map_fog()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_overlays.state()))

	_overlays.reset()
	_overlays.restore(saved)
	assert_vector(_overlays.map_fog.drift).is_equal(Vector2(1, 2))
	assert_float(_overlays.map_fog.opacity).is_equal(0.5)
	assert_vector(_overlays.kept_map_fog().drift).is_equal(Vector2(1, 2))

	_world.maps.current_id = &"elsewhere"
	_overlays.restore(saved)
	assert_object(_overlays.map_fog).is_null()


func test_an_old_save_or_a_lost_preset_loads_without_an_overlay() -> void:
	_overlays.start(&"fog")
	_overlays.reset()
	assert_object(_overlays.current).is_null()

	_overlays.restore({"overlay": {"preset": "aurora", "settings": {"opacity": "0.5"}}})

	assert_object(_overlays.current).is_null()
	assert_bool(_logged("no overlay preset 'aurora'")).is_true()


func test_a_saved_setting_of_the_wrong_kind_is_left_out() -> void:
	(
		_overlays
		. restore(
			{
				"overlay":
				{
					"preset": "fog",
					"settings": {"opacity": '"thick"', "zoom": "2.0", "wind": "1.0"},
				}
			}
		)
	)

	assert_float(_overlays.current.opacity).is_equal(1.0)
	assert_float(_overlays.current.zoom).is_equal(2.0)


func test_the_view_draws_the_fog_then_the_overlay_under_the_tone() -> void:
	var view := OverlaysView.new(_overlays, _world.maps)
	_world.root.add_child(view)
	view.set_process(false)
	var layer := view.fog.get_parent() as CanvasLayer
	_overlays.set_map_fog(_fog())
	_overlays.start(&"fog")
	var map := _world.maps.current
	_world.maps.current = null

	view.draw()
	assert_bool(view.fog.visible).is_false()
	assert_bool(view.overlay.visible).is_false()
	_world.maps.current = map
	_arrive(&"marsh", false, _fog())
	var fog := _overlays.start(&"fog")
	fog.opacity = 0.25
	view.draw()

	assert_int(layer.layer).is_equal(OverlaysView.LAYER)
	assert_int(OverlaysView.LAYER).is_less(ScreenView.TONE_LAYER)
	assert_bool(layer.is_in_group(ScreenView.IN_PICTURE)).is_true()
	assert_int(view.fog.get_index()).is_less(view.overlay.get_index())
	assert_object(view.fog.get_parent().get_child(view.fog.get_index() - 1)).is_instanceof(
		BackBufferCopy
	)
	assert_object(view.overlay.get_parent().get_child(view.overlay.get_index() - 1)).is_instanceof(
		BackBufferCopy
	)
	assert_bool(view.fog.visible).is_true()
	assert_bool(view.overlay.visible).is_true()
	var material := view.overlay.material as ShaderMaterial
	assert_object(material.shader).is_same(fog.shader)
	assert_float(material.get_shader_parameter(&"clear_middle")).is_equal(1.5)
	assert_float(material.get_shader_parameter(&"opacity")).is_equal(0.25)
	assert_object(material.get_shader_parameter(&"picture")).is_same(fog.picture)


func test_the_view_hands_the_clock_and_a_wrapped_drift() -> void:
	var view := OverlaysView.new(_overlays, _world.maps)
	_world.root.add_child(view)
	view.set_process(false)
	var fog := _fog()
	fog.drift = Vector2(-2, 2)
	fog.zoom = 2.0
	_arrive(&"marsh", false, fog)
	_overlays.start(&"nausea")
	_overlays.advance(3.0)
	view.draw()

	var overlay := view.overlay.material as ShaderMaterial
	var drawn_fog := view.fog.material as ShaderMaterial
	assert_float(overlay.get_shader_parameter(&"time")).is_equal_approx(1.5, 0.0001)
	assert_float(drawn_fog.get_shader_parameter(&"time")).is_equal(0.0)
	# The noise is 8 × 4, drawn twice as large: it repeats every 16 × 8.
	assert_vector(drawn_fog.get_shader_parameter(&"offset")).is_equal_approx(
		Vector2(10, 6), Vector2.ONE * 0.001
	)
	assert_bool(drawn_fog.get_shader_parameter(&"on_map")).is_true()


func test_a_ripple_starts_on_its_cell_or_the_player() -> void:
	var view := OverlaysView.new(_overlays, _world.maps)
	_world.root.add_child(view)
	view.set_process(false)
	var ripple := _overlays.start(&"ripple")
	ripple.at_player = false
	ripple.point = Vector2i(1, 2)
	var tile := float(_world.maps.tile_size())
	var size := Vector2(tile * 10, tile * 5)

	assert_vector(view.point_of(ripple, Transform2D.IDENTITY, size)).is_equal_approx(
		Vector2(0.15, 0.5), Vector2.ONE * 0.001
	)
	var player := _world.walker(Vector2i(4, 1))
	_world.maps.traveller = player
	ripple.at_player = true
	assert_vector(view.point_of(ripple, Transform2D.IDENTITY, size)).is_equal_approx(
		player.global_position / size, Vector2.ONE * 0.001
	)
