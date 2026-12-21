extends GdUnitTestSuite

# A weather coming or going over time (TIM-070, TIM-069): the layer's share
# eases from what shows to what the power asks; a weather going for none
# falls on, thinning, until it is gone.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _layer: WgWeatherLayer


func before_test() -> void:
	_world = World.new(self)
	_layer = WgWeatherLayer.new()
	_layer.set_process(false)
	_world.root.add_child(_layer)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A snow of 60 particles over a tiled layer shown by power.
func _snow(id := &"snow") -> WgWeather:
	var snow := WgWeather.new()
	snow.id = id
	var flake := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	snow.particles.assign([flake])
	snow.particle_count = 60
	snow.particle_velocity = Vector2(0, 60)
	snow.layer = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	snow.layer_by_power = true
	return snow


func test_a_power_eases_to_the_new_one_its_particles_kept_or_added() -> void:
	var snow := _snow()
	_layer.show_weather(snow)
	_layer.fade_seconds = 1.0
	_layer.power = 4
	_layer.show_weather(snow)
	assert_bool(_layer.is_fading()).is_true()
	assert_int(_layer.sprites.size()).is_equal(60)
	_layer.advance(0.1)
	assert_int(_layer.sprites.size()).is_equal(57)
	var first := _layer.sprites[0]
	var place := first.position
	_layer.advance(0.4)
	assert_float(_layer.share()).is_equal_approx(0.75, 0.0001)
	assert_int(_layer.sprites.size()).is_equal(45)
	assert_float(_layer.tiles[0].modulate.a).is_equal_approx(0.75, 0.0001)
	# The first one fell on, not born again.
	assert_object(_layer.sprites[0]).is_same(first)
	# 24 pixels down, wrapped in the view's 240.
	assert_float(fposmod(first.position.y - place.y, 240.0)).is_equal_approx(24.0, 1.0)
	_layer.advance(0.6)
	assert_bool(_layer.is_fading()).is_false()
	assert_float(_layer.share()).is_equal_approx(0.5, 0.0001)
	assert_int(_layer.sprites.size()).is_equal(30)
	# Read once: the next change is at once.
	_layer.power = 9
	_layer.show_weather(snow)
	assert_int(_layer.sprites.size()).is_equal(60)


func test_a_weather_going_for_none_falls_on_thinning_until_gone() -> void:
	var snow := _snow()
	_layer.show_weather(snow)
	_layer.fade_seconds = 2.0
	_layer.show_weather(null)
	assert_object(_layer.weather).is_same(snow)
	_layer.advance(1.0)
	assert_object(_layer.weather).is_same(snow)
	assert_int(_layer.sprites.size()).is_equal(30)
	_layer.advance(1.0)
	assert_object(_layer.weather).is_null()
	assert_array(_layer.sprites).is_empty()
	assert_bool(_layer.is_fading()).is_false()


func test_a_weather_coming_from_none_shows_at_once_its_share_growing() -> void:
	var snow := _snow()
	_layer.fade_seconds = 1.0
	_layer.show_weather(snow)
	assert_object(_layer.weather).is_same(snow)
	assert_int(_layer.sprites.size()).is_equal(0)
	_layer.advance(0.5)
	assert_int(_layer.sprites.size()).is_equal(30)


func test_another_weather_takes_over_at_once_from_the_share_shown() -> void:
	_layer.show_weather(_snow())
	_layer.power = 4
	var rain := _snow(&"rain")
	_layer.fade_seconds = 1.0
	_layer.show_weather(rain)
	assert_object(_layer.weather).is_same(rain)
	assert_int(_layer.sprites.size()).is_equal(60)
	_layer.advance(1.0)
	assert_int(_layer.sprites.size()).is_equal(30)


func test_the_service_changes_the_weather_over_time_its_state_at_once() -> void:
	var snow := _snow()
	_world.weather.register(snow)
	var map := _world.map()
	map.outside = true
	_world.maps.map_changed.emit(map)
	_world.weather.change(&"snow", 4, 1.0)
	assert_array([_world.weather.current, _world.weather.power]).is_equal([&"snow", 4])
	var layer := _world.weather.layer
	assert_bool(layer.is_fading()).is_true()
	layer.advance(1.0)
	assert_int(layer.sprites.size()).is_equal(30)
	# The length was the change's only: a power set after, at once.
	_world.weather.power = 9
	assert_bool(layer.is_fading()).is_false()
	assert_int(layer.sprites.size()).is_equal(60)
	# With no length: at once.
	_world.weather.change(&"none", 9)
	assert_str(layer.weather.id).is_equal("none")
	_world.weather.change(&"snow", 9, -1.0)
	assert_bool(layer.is_fading()).is_false()


func test_the_weather_command_s_seconds_are_its_fade() -> void:
	_world.weather.register(_snow())
	var map := _world.map()
	map.outside = true
	_world.maps.map_changed.emit(map)
	var command := WgEventWeather.new()
	command.weather = &"snow"
	command.power = 9
	command.seconds = 2.0
	var run := preload("res://addons/wildgrass/events/event_run.gd").new(_world.events)
	command.run(run)
	assert_str(_world.weather.current).is_equal("snow")
	assert_bool(_world.weather.layer.is_fading()).is_true()


func test_a_zone_s_weather_comes_over_the_config_s_length_none_only_where_one_flies_out() -> void:
	_world.config.add_source(&"weather", func() -> Dictionary: return {"zone_fade_seconds": 0.5})
	_world.weather.register(_snow())
	var wet := WgZone.new()
	wet.id = &"wet"
	wet.weather = &"snow"
	var clear := WgZone.new()
	clear.id = &"clear"
	clear.weather = &"none"
	for zone: WgZone in [wet, clear]:
		_world.zones.register(zone)
	var map := _world.map()
	map.outside = true
	_world.maps.map_changed.emit(map)
	_world.maps.zone_changed.emit(&"", &"wet")
	var layer := _world.weather.layer
	assert_bool(layer.is_fading()).is_true()
	layer.advance(0.5)
	# Outside, flown out of: none comes over time too.
	_world.maps.zone_changed.emit(&"wet", &"clear")
	assert_bool(layer.is_fading()).is_true()
	assert_str(layer.weather.id).is_equal("snow")
	layer.advance(0.5)
	assert_str(layer.weather.id).is_equal("none")
	# Not flown out of: at once.
	_world.maps.zone_changed.emit(&"clear", &"wet")
	layer.advance(0.5)
	map.warp_out = false
	_world.maps.zone_changed.emit(&"wet", &"clear")
	assert_bool(layer.is_fading()).is_false()
	assert_str(layer.weather.id).is_equal("none")
