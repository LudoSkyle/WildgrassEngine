extends GdUnitTestSuite

# Dynamic lights (feature 40): the service ticked by hand, its view drawn by
# hand on a test map, with pictures of the tests.

const World := preload("res://tests/support/walking_world.gd")
const LightsView := preload("res://addons/wildgrass/lights/lights_view.gd")
const ScreenView := preload("res://addons/wildgrass/screen/screen_view.gd")

const TICK := WgLightsService.TICK

var _world: World
var _lights: WgLightsService
var _player: WgWalker


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 5))
	_world.maps.traveller = _player
	_lights = _world.services.lights


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## An event of id `number` on the current map, on `cell`.
func _event(number: int, cell := Vector2i(2, 2)) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	return event


## An event of id `number`, on no map yet.
func _event_alone(number: int) -> WgEvent:
	var event := WgEvent.new()
	event.event_id = number
	event.walkers = _world.walkers
	return event


## A follower in line.
func _follower() -> WgFollower:
	var follower := WgFollower.new()
	_world.followers.add(follower)
	follower.set_process(false)
	return follower


## A picture of `size` written under the test's graphics folder.
func _picture(relative: String, size: Vector2i) -> void:
	var path := _world.sandbox.root + "graphics/" + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	Image.create(size.x, size.y, false, Image.FORMAT_RGBA8).save_png(path)


## The view, in the world, its kinds the tests': 0 a centred light of 20×10,
## 1 a flash light of 10×30 with a colour of 6×8, 2 a centred light with a
## colour.
func _view() -> LightsView:
	_picture("round.png", Vector2i(20, 10))
	_picture("flash.png", Vector2i(10, 30))
	_picture("flash_color.png", Vector2i(6, 8))
	_lights.config().kinds = [
		{"mode": "normal", "mask": "round.png", "color": ""},
		{"mode": "direction", "mask": "flash.png", "color": "flash_color.png"},
		{"mode": "normal", "mask": "round.png", "color": "flash_color.png"},
	]
	var view := LightsView.new(_lights)
	_world.root.add_child(view)
	view.set_process(false)
	return view


## Where a light stands under `walker`: the bottom middle of its cell.
func _foot(walker: WgWalker) -> Vector2:
	return walker.global_position + Vector2(0.0, _world.maps.tile_size() / 2.0)


func _warp(crossing := false) -> void:
	_world.maps.is_crossing = crossing
	_world.maps.map_changed.emit(_world.maps.current)
	_world.maps.is_crossing = false


func test_the_default_kinds_and_animations_are_the_reference_s() -> void:
	var config := WgLightsConfig.new()
	(
		assert_array(config.kinds.map(func(kind: Dictionary) -> String: return kind["mode"]))
		. is_equal(["normal", "direction", "normal"])
	)
	assert_str(config.kinds[1]["mask"]).is_equal("particles/dynamic_light/flash_light_mask.png")
	assert_str(config.kinds[1]["color"]).is_equal("particles/dynamic_light/flash_light_color.png")
	assert_str(config.kinds[2]["mask"]).is_equal("particles/dynamic_light/circle_96.png")
	assert_array(config.animations[0]["zoom"]).is_equal([1.0])
	assert_array(config.animations[0]["opacity"]).is_equal([255])
	var flame: Dictionary = config.animations[1]
	assert_int((flame["zoom"] as Array).size()).is_equal(120)
	assert_float(flame["zoom"][0]).is_equal_approx(0.75, 0.000001)
	# Its wave turns by 6.28, not 2π: a hair short of a half turn at 60.
	assert_float(flame["zoom"][60]).is_equal_approx(0.70 + 0.05 * cos(3.14), 0.000001)
	assert_int(flame["opacity"][0]).is_equal(255)
	# Its opacity drops its fraction toward 0: 240 - 14.99, not 225.
	assert_int(flame["opacity"][60]).is_equal(226)
	assert_int((flame["opacity"] as Array).size()).is_equal(120)
	var breath: Dictionary = config.animations[2]
	assert_float(breath["zoom"][0]).is_equal_approx(1.0, 0.000001)
	assert_float(breath["zoom"][60]).is_equal_approx(0.95 + 0.05 * cos(3.14), 0.000001)
	assert_array(breath["opacity"]).is_equal([255])


func test_a_config_s_wrong_kind_or_animation_gives_back_the_defaults() -> void:
	var config := WgLightsConfig.new()
	var problems := config.load_data({"kinds": [{"mode": "around", "mask": "a.png"}]}, "test")
	assert_int(problems.size()).is_equal(1)
	assert_int(config.kinds.size()).is_equal(3)
	problems = config.load_data({"kinds": [{"mode": "normal", "mask": ""}]}, "test")
	assert_int(problems.size()).is_equal(1)
	assert_int(config.kinds.size()).is_equal(3)
	problems = config.load_data({"animations": [{"zoom": [], "opacity": [1]}]}, "test")
	assert_int(problems.size()).is_equal(1)
	assert_int(config.animations.size()).is_equal(3)
	problems = config.load_data({"animations": [{"zoom": [1], "opacity": ["a"]}]}, "test")
	assert_int(problems.size()).is_equal(1)
	assert_int(config.animations.size()).is_equal(3)
	problems = config.load_data(
		{
			"kinds": [{"mode": "direction", "mask": "a.png"}],
			"animations": [{"zoom": [1, 0.5], "opacity": [9]}]
		},
		"test"
	)
	assert_array(problems).is_empty()
	assert_int(config.kinds.size()).is_equal(1)
	assert_array(config.animations[0]["zoom"]).is_equal([1, 0.5])


func test_a_light_steps_its_ticks_before_showing_them_and_on_while_hidden() -> void:
	var light := WgLight.new([1.0, 2.0, 3.0], [10, 20], 1, 0)
	assert_float(light.zoom).is_equal(2.0)
	assert_int(light.opacity).is_equal(10)
	light.step()
	assert_float(light.zoom).is_equal(3.0)
	assert_int(light.opacity).is_equal(20)
	light.on = false
	light.step()
	assert_float(light.zoom).is_equal(3.0)
	assert_int(light.opacity).is_equal(20)
	light.on = true
	light.step()
	assert_float(light.zoom).is_equal(2.0)
	assert_int(light.opacity).is_equal(20)
	# Ticks past the lists' ends loop.
	var far := WgLight.new([1.0, 2.0], [5, 6, 7], 3, -1)
	assert_float(far.zoom).is_equal(2.0)
	assert_int(far.opacity).is_equal(7)
	assert_int(far.first_zoom_tick).is_equal(3)
	assert_int(far.first_opacity_tick).is_equal(-1)
	assert_int(WgLight.new([1.0], [5, 6, 7], 0, 4).opacity).is_equal(6)


func test_a_light_grows_to_its_target_in_even_steps_while_shown() -> void:
	var light := WgLight.new([2.0], [255], 0, 0, 1.5)
	assert_float(light.zoom).is_equal(3.0)
	light.scale_to(2.5, 4)
	assert_float(light.target_scale).is_equal(2.5)
	var scales: Array[float] = []
	for _tick: int in 5:
		light.step()
		scales.append(light.scale)
	assert_array(scales).is_equal([1.75, 2.0, 2.25, 2.5, 2.5])
	assert_float(light.zoom).is_equal(5.0)
	light.scale_to(1.0, 2)
	light.on = false
	light.step()
	assert_float(light.scale).is_equal(2.5)
	light.on = true
	light.step()
	assert_float(light.scale).is_equal(1.75)
	light.scale_to(3.0, 0)
	assert_float(light.scale).is_equal(3.0)
	light.step()
	assert_float(light.scale).is_equal(3.0)
	assert_float(light.zoom).is_equal(6.0)
	light.scale_to(4.0, -2)
	assert_float(light.scale).is_equal(4.0)
	# Better than the reference: in one tick, as in many, it ends on its
	# target, where the reference's would not move.
	light.scale_to(5.0, 1)
	light.step()
	assert_float(light.scale).is_equal(5.0)
	light.scale_to(4.2, 3)
	for _tick: int in 3:
		light.step()
	assert_float(light.scale).is_equal(4.2)


func test_add_gives_minus_two_until_started_and_minus_one_for_what_is_not_there() -> void:
	assert_int(_lights.add(0, 0)).is_equal(WgLightsService.NOT_STARTED)
	assert_bool(_lights.is_started()).is_false()
	_lights.start()
	assert_bool(_lights.is_started()).is_true()
	assert_bool(_lights.is_shown()).is_true()
	assert_int(_lights.add(0, 0)).is_equal(0)
	for wrong: Array in [[0, -1], [0, 3], [0, 0, -1], [0, 0, 3], [7, 0], [-1, 0]]:
		assert_int(_lights.callv(&"add", wrong)).is_equal(WgLightsService.NOT_FOUND)
	_event(7)
	_follower()
	assert_int(_lights.add(7, 2, 2)).is_equal(1)
	assert_int(_lights.add(-1, 1, 1, 4, 5, 2.0)).is_equal(2)
	var light := _lights.light(2)
	assert_int(light.character).is_equal(-1)
	assert_int(light.kind).is_equal(1)
	assert_int(light.animation).is_equal(1)
	assert_int(light.first_zoom_tick).is_equal(4)
	assert_int(light.first_opacity_tick).is_equal(5)
	assert_float(light.scale).is_equal(2.0)
	assert_object(_lights.light(3)).is_null()
	assert_object(_lights.light(-1)).is_null()
	assert_int(_lights.lights().size()).is_equal(3)


func test_a_light_s_character_is_the_player_a_follower_or_an_event_of_the_map() -> void:
	var event := _event(3)
	var first := _follower()
	var second := _follower()
	assert_object(_lights.walker_of(0)).is_same(_player)
	_world.maps.current.entities_node().remove_child(_player)
	assert_object(_lights.walker_of(0)).is_null()
	_world.maps.current.entities_node().add_child(_player)
	assert_object(_lights.walker_of(-1)).is_same(first)
	assert_object(_lights.walker_of(-2)).is_same(second)
	assert_object(_lights.walker_of(-3)).is_null()
	assert_object(_lights.walker_of(3)).is_same(event)
	assert_object(_lights.walker_of(4)).is_null()
	_world.followers.remove(first)
	assert_object(_lights.walker_of(-1)).is_same(second)
	first.free()
	# An event gone, then one of the same id on the next map.
	_world.maps.current.entities_node().remove_child(event)
	assert_object(_lights.walker_of(3)).is_null()
	var other := _event(3)
	assert_object(_lights.walker_of(3)).is_same(other)
	event.free()
	# A warp forgets the events of the map left, still there until freed.
	_world.maps.current.entities_node().add_child(_event_alone(5))
	assert_object(_lights.walker_of(5)).is_not_null()
	var next := _world.map({}, Vector2i(4, 4))
	_warp()
	assert_object(_lights.walker_of(5)).is_null()
	assert_object(next).is_not_null()


func test_switch_shows_or_hides_a_light() -> void:
	_lights.start()
	_lights.add(0, 0)
	_lights.switch(0, false)
	assert_bool(_lights.light(0).on).is_false()
	_lights.switch(0, true)
	assert_bool(_lights.light(0).on).is_true()
	_lights.switch(1, false)
	_lights.switch(-1, false)
	assert_bool(_lights.light(0).on).is_true()


func test_the_lights_tick_sixty_times_a_second_unless_the_map_stands_still() -> void:
	_world.services.lights.config().animations = [
		{"zoom": [0, 1, 2, 3, 4, 5, 6, 7], "opacity": [1]}
	]
	_lights.start()
	_lights.add(0, 0)
	_lights.advance(TICK)
	assert_float(_lights.light(0).zoom).is_equal(1.0)
	_lights.advance(TICK * 2.5)
	assert_float(_lights.light(0).zoom).is_equal(3.0)
	_lights.advance(TICK * 0.5)
	assert_float(_lights.light(0).zoom).is_equal(4.0)
	_lights.advance(TICK * 0.5)
	var still := [true]
	_lights.paused = func() -> bool: return still[0]
	_lights.advance(TICK * 3)
	assert_float(_lights.light(0).zoom).is_equal(4.0)
	# What waited is not made up after.
	still[0] = false
	_lights.advance(TICK * 0.6)
	assert_float(_lights.light(0).zoom).is_equal(4.0)


func test_start_after_warp_starts_at_the_end_of_a_warp_not_of_a_crossing() -> void:
	_lights.start()
	_lights.add(0, 0)
	var added: Array[int] = []
	var lights := _lights
	_lights.start_after_warp(func() -> void: added.append(lights.add(0, 2, 1, 0, 0)))
	assert_bool(_lights.is_started()).is_true()
	assert_bool(_lights.is_shown()).is_true()
	assert_bool(_lights.is_still()).is_true()
	assert_int(_lights.add(0, 0)).is_equal(WgLightsService.NOT_STARTED)
	var held := _lights.light(0).zoom
	_lights.advance(TICK * 2)
	assert_float(_lights.light(0).zoom).is_equal(held)
	_warp(true)
	assert_array(added).is_empty()
	_warp()
	assert_array(added).is_equal([0])
	assert_int(_lights.lights().size()).is_equal(1)
	assert_bool(_lights.is_still()).is_false()
	# Added at the warp's end, it took the reference's tick there.
	var flame: Dictionary = _lights.config().animations[1]
	assert_int(_lights.light(0).opacity).is_equal(flame["opacity"][1])
	_warp()
	assert_array(added).is_equal([0])
	assert_int(_lights.light(0).opacity).is_equal(flame["opacity"][2])
	# From the title, the dark shows only at the warp's end.
	_lights.stop()
	_lights.start_after_warp()
	assert_bool(_lights.is_started()).is_true()
	assert_bool(_lights.is_shown()).is_false()
	assert_int(_lights.add(0, 0)).is_equal(WgLightsService.NOT_STARTED)
	_warp()
	assert_bool(_lights.is_shown()).is_true()
	assert_int(_lights.add(0, 0)).is_equal(0)


func test_stop_after_warp_holds_the_lights_then_stops_them_at_the_warp_s_end() -> void:
	_lights.stop_after_warp()
	assert_bool(_lights.is_still()).is_false()
	_lights.start()
	_lights.add(0, 0, 1)
	_lights.stop_after_warp()
	assert_bool(_lights.is_still()).is_true()
	var held := _lights.light(0).opacity
	_lights.advance(TICK * 3)
	assert_int(_lights.light(0).opacity).is_equal(held)
	assert_int(_lights.add(0, 0)).is_equal(1)
	_warp(true)
	assert_bool(_lights.is_started()).is_true()
	_warp()
	assert_bool(_lights.is_started()).is_false()
	assert_bool(_lights.is_shown()).is_false()
	assert_bool(_lights.is_still()).is_false()
	assert_array(_lights.lights()).is_empty()


func test_stop_clears_the_lights_and_the_dark_and_start_clears_what_ran() -> void:
	_lights.start()
	_lights.add(0, 0)
	_lights.start()
	assert_array(_lights.lights()).is_empty()
	_lights.add(0, 0)
	var then_called: Array[bool] = []
	_lights.start_after_warp(func() -> void: then_called.append(true))
	_lights.stop()
	assert_bool(_lights.is_started()).is_false()
	assert_bool(_lights.is_shown()).is_false()
	assert_array(_lights.lights()).is_empty()
	_warp()
	assert_array(then_called).is_empty()
	assert_bool(_lights.is_shown()).is_false()


func test_a_start_after_a_warp_lets_go_of_its_function_once_called_or_stopped() -> void:
	var kept := _start_holding()
	# Asked as a bool: an assertion on the object would hold it.
	assert_bool(kept.get_ref() != null).is_true()
	_warp()
	assert_object(kept.get_ref()).is_null()
	kept = _start_holding()
	_lights.stop()
	assert_object(kept.get_ref()).is_null()


## Starts the lights after a warp with a function holding an object; that
## object, held weakly.
func _start_holding() -> WeakRef:
	var held := RefCounted.new()
	_lights.start_after_warp((func(_held: RefCounted) -> void: pass).bind(held))
	return weakref(held)


func test_the_save_part_starts_again_the_lights_as_they_were_added() -> void:
	_lights.start()
	_lights.add(0, 1, 1, 5, 7)
	_lights.add(0, 0, 0, 0, 0, 2.0)
	_lights.light(1).scale_to(3.0, 10)
	_lights.switch(0, false)
	_lights.advance(TICK * 4)
	var saved := _lights.state()
	_lights.reset()
	assert_bool(_lights.is_started()).is_false()
	_lights.restore(saved)
	assert_bool(_lights.is_started()).is_true()
	assert_bool(_lights.is_shown()).is_true()
	assert_int(_lights.lights().size()).is_equal(2)
	var first := _lights.light(0)
	assert_bool(first.on).is_false()
	assert_array([first.character, first.kind, first.animation]).is_equal([0, 1, 1])
	assert_array([first.first_zoom_tick, first.first_opacity_tick]).is_equal([5, 7])
	var flame: Dictionary = _lights.config().animations[1]
	assert_int(first.opacity).is_equal(flame["opacity"][7])
	var second := _lights.light(1)
	assert_bool(second.on).is_true()
	assert_float(second.scale).is_equal(3.0)
	assert_float(second.target_scale).is_equal(3.0)
	# A light of a kind the config lacks is left; nothing saved, no dark.
	_lights.restore({"lights": [{"kind": 9}, {"kind": 2, "animation": 2, "character": 4}]})
	assert_int(_lights.lights().size()).is_equal(1)
	assert_int(_lights.light(0).character).is_equal(4)
	assert_int(_lights.light(0).kind).is_equal(2)
	_lights.restore({"lights": [{"animation": 7}, 3]})
	assert_bool(_lights.is_started()).is_false()
	_lights.restore({"lights": "none"})
	assert_bool(_lights.is_shown()).is_false()
	_lights.restore({})
	assert_bool(_lights.is_started()).is_false()


func test_the_lights_are_a_part_of_the_save_after_the_map_and_cleared_at_the_title() -> void:
	var parts := _world.save.part_names()
	assert_bool(parts.has(&"lights")).is_true()
	assert_int(parts.find(&"lights")).is_greater(parts.find(&"map"))
	_lights.start()
	_lights.add(0, 0)
	_world.maps.cleared.emit()
	assert_bool(_lights.is_started()).is_false()
	assert_array(_lights.lights()).is_empty()


func test_the_lights_wait_while_the_map_stands_still_and_read_the_lights_config() -> void:
	assert_bool(_lights.paused == _world.services.is_map_still).is_true()
	assert_object(_world.config.get_config(&"lights")).is_instanceof(WgLightsConfig)


func test_the_dark_is_the_lights_screen_laid_with_the_reference_s_blend() -> void:
	var view := _view()
	assert_bool(view.mask.visible).is_false()
	var layer := view.mask.get_parent() as CanvasLayer
	assert_int(layer.layer).is_equal(15)
	assert_bool(layer.is_in_group(ScreenView.IN_PICTURE)).is_true()
	assert_object(view.mask.texture).is_same(view.screen.get_texture())
	var code := ((view.mask.material as ShaderMaterial).shader as Shader).code
	assert_str(code).contains("render_mode blend_mul;")
	assert_str(code).contains(
		"COLOR = vec4(clamp(2.0 * texture(TEXTURE, UV).rgb - 1.0, 0.0, 1.0), 1.0);"
	)
	assert_int(view.screen.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	assert_float(view.mask.anchor_right).is_equal(1.0)
	assert_float(view.mask.anchor_bottom).is_equal(1.0)
	assert_int(view.mask.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_int(view.mask.expand_mode).is_equal(TextureRect.EXPAND_IGNORE_SIZE)
	assert_int(view.mask.stretch_mode).is_equal(TextureRect.STRETCH_SCALE)
	var black := view.screen.get_child(0) as ColorRect
	assert_that(black.color).is_equal(Color.BLACK)
	_lights.start()
	view.draw()
	assert_bool(view.mask.visible).is_true()
	assert_vector(black.size).is_equal(Vector2(view.screen.size))
	assert_int(view.screen.render_target_update_mode).is_equal(SubViewport.UPDATE_ALWAYS)
	assert_vector(Vector2(view.screen.size)).is_equal(view.get_viewport().get_visible_rect().size)
	_lights.stop()
	view.draw()
	assert_bool(view.mask.visible).is_false()
	assert_int(view.screen.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)


func test_each_light_is_drawn_above_its_character_s_foot_and_turned_its_way() -> void:
	var view := _view()
	_lights.start()
	_player.look_offset = Vector2(2.5, -6.25)
	_lights.add(0, 0)
	_lights.add(0, 1, 1)
	_player.facing = Vector2i.LEFT
	_lights.advance(TICK)
	view.draw()
	var held := view.screen.get_node("Held")
	var round := held.get_child(0) as Sprite2D
	var flash := held.get_child(1) as Sprite2D
	var foot := _foot(_player) + Vector2(2.5, -6.25)
	assert_vector(round.position).is_equal(foot.floor() - Vector2(0, 8))
	assert_vector(round.offset).is_equal(Vector2.ZERO)
	assert_int(round.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_int(round.texture.get_width()).is_equal(20)
	assert_float(round.rotation).is_equal(0.0)
	assert_vector(round.scale).is_equal(Vector2.ONE)
	assert_float(round.modulate.a).is_equal(1.0)
	assert_bool(round.visible).is_true()
	assert_vector(flash.position).is_equal(foot.floor() - Vector2(0, 12))
	# Drawn from its bottom middle.
	assert_vector(flash.offset).is_equal(Vector2(0, -15))
	assert_float(flash.rotation).is_equal_approx(-PI / 2.0, 0.0001)
	var flame: Dictionary = _lights.config().animations[1]
	assert_vector(flash.scale).is_equal(Vector2.ONE * float(flame["zoom"][1]))
	assert_float(flash.modulate.a).is_equal_approx(flame["opacity"][1] / 255.0, 0.0001)
	for facing: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT]:
		_player.facing = facing
		view.draw()
		assert_float(flash.rotation).is_equal_approx(LightsView.TURNS[facing], 0.0001)
	assert_float(LightsView.TURNS[Vector2i.DOWN]).is_equal_approx(PI, 0.0001)
	assert_float(LightsView.TURNS[Vector2i.RIGHT]).is_equal_approx(PI / 2.0, 0.0001)
	assert_float(LightsView.TURNS[Vector2i.UP]).is_equal(0.0)


func test_a_flash_light_s_colour_is_drawn_in_the_map_under_or_over_its_character() -> void:
	var view := _view()
	_lights.start()
	_lights.add(0, 1)
	_player.facing = Vector2i.LEFT
	view.draw()
	var color := _world.maps.current.entities_node().get_node("LightColor") as Node2D
	var picture := color.get_child(0) as Sprite2D
	var foot := _foot(_player)
	assert_int(color.z_index).is_equal(WgWalker.ON_TOP_Z)
	assert_float(color.global_position.y).is_equal(_player.global_position.y)
	assert_vector(picture.global_position).is_equal(foot - Vector2(0, 12))
	assert_vector(picture.offset).is_equal(Vector2(0, -4))
	assert_float(picture.rotation).is_equal_approx(-PI / 2.0, 0.0001)
	assert_vector(picture.scale).is_equal(Vector2.ONE)
	assert_bool(picture.visible).is_true()
	_player.facing = Vector2i.UP
	_player.z_index = 3
	view.draw()
	assert_int(color.z_index).is_equal(3)
	assert_float(color.global_position.y).is_equal(_player.global_position.y - 0.5)
	assert_float(picture.rotation).is_equal(0.0)
	_lights.light(0).scale_to(2.0)
	_lights.light(0).step()
	view.draw()
	assert_vector(picture.scale).is_equal(Vector2(2, 2))
	# Its character on another map, it goes with it.
	var first := _world.maps.current.entities_node()
	var next := _world.map({}, Vector2i(6, 6)).entities_node()
	_player.reparent(next)
	view.draw()
	assert_object(color.get_parent()).is_same(next)
	assert_bool(first.get_children().has(color)).is_false()


func test_a_centred_light_s_colour_is_drawn_lower_under_its_character() -> void:
	var view := _view()
	_lights.start()
	_lights.add(0, 2)
	_player.facing = Vector2i.LEFT
	view.draw()
	var color := _world.maps.current.entities_node().get_node("LightColor") as Node2D
	var picture := color.get_child(0) as Sprite2D
	assert_vector(picture.offset).is_equal(Vector2(0, 8))
	assert_vector(picture.global_position).is_equal(_foot(_player) - Vector2(0, 8))
	assert_float(picture.rotation).is_equal(0.0)
	assert_int(color.z_index).is_equal(_player.z_index)


func test_a_light_off_or_whose_character_is_gone_is_hidden_and_held_while_still() -> void:
	var view := _view()
	var event := _event(4, Vector2i(2, 3))
	_lights.start()
	_lights.add(4, 1)
	_lights.add(0, 0)
	view.draw()
	var held := view.screen.get_node("Held")
	var flash := held.get_child(0) as Sprite2D
	var round := held.get_child(1) as Sprite2D
	var color := (
		(_world.maps.current.entities_node().get_node("LightColor") as Node2D).get_child(0)
		as Sprite2D
	)
	assert_bool(flash.visible).is_true()
	_lights.switch(0, false)
	view.draw()
	assert_bool(flash.visible).is_false()
	assert_bool(color.visible).is_false()
	_lights.switch(0, true)
	_world.maps.current.entities_node().remove_child(event)
	_warp()
	view.draw()
	assert_bool(flash.visible).is_false()
	assert_bool(color.visible).is_false()
	assert_bool(round.visible).is_true()
	_world.maps.current.entities_node().add_child(event)
	_warp()
	view.draw()
	assert_bool(flash.visible).is_true()
	assert_bool(color.visible).is_true()
	# Held where it is while the lights wait for a warp's end.
	var at := round.position
	_lights.stop_after_warp()
	_player.position += Vector2(16, 0)
	view.draw()
	assert_vector(round.position).is_equal(at)
	_warp()
	view.draw()
	await await_idle_frame()
	assert_int(held.get_child_count()).is_equal(0)


func test_the_view_makes_its_sprites_again_as_lights_are_added_or_cleared() -> void:
	var view := _view()
	_lights.start()
	_lights.add(0, 0)
	view.draw()
	var held := view.screen.get_node("Held")
	assert_int(held.get_child_count()).is_equal(1)
	_lights.add(0, 1)
	view.draw()
	await await_idle_frame()
	assert_int(held.get_child_count()).is_equal(2)
	(
		assert_int(
			(
				_world
				. maps
				. current
				. entities_node()
				. get_children()
				. filter(func(node: Node) -> bool: return node.name.begins_with("LightColor"))
				. size()
			)
		)
		. is_equal(1)
	)
	_lights.stop()
	view.draw()
	await await_idle_frame()
	assert_int(held.get_child_count()).is_equal(0)
	(
		assert_int(
			(
				_world
				. maps
				. current
				. entities_node()
				. get_children()
				. filter(func(node: Node) -> bool: return node.name.begins_with("LightColor"))
				. size()
			)
		)
		. is_equal(0)
	)
	# A colour is made as it first shows, and again once freed with its map.
	_lights.start()
	_lights.add(0, 1)
	_lights.switch(0, false)
	view.draw()
	assert_object(_world.maps.current.entities_node().get_node_or_null("LightColor")).is_null()
	_lights.switch(0, true)
	view.draw()
	var color := _world.maps.current.entities_node().get_node("LightColor")
	color.free()
	view.draw()
	assert_object(_world.maps.current.entities_node().get_node_or_null("LightColor")).is_not_null()


func test_a_light_s_picture_is_read_once_and_a_missing_one_said_once() -> void:
	var missing: Array[String] = []
	_world.paths.asset_missing.connect(
		func(path: String, _requester: String) -> void: missing.append(path)
	)
	assert_object(_lights.texture("")).is_null()
	assert_array(missing).is_empty()
	assert_object(_lights.texture("nowhere.png")).is_null()
	assert_object(_lights.texture("nowhere.png")).is_null()
	assert_array(missing).is_equal([_world.sandbox.root + "graphics/nowhere.png"])
	_picture("here.png", Vector2i(4, 4))
	var read := _lights.texture("here.png")
	assert_object(read).is_not_null()
	assert_object(_lights.texture("here.png")).is_same(read)
