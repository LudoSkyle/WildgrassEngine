extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _layer: WgWeatherLayer


func before_test() -> void:
	_world = World.new(self)
	_layer = WgWeatherLayer.new()
	_world.root.add_child(_layer)
	_layer.set_process(false)
	_layer.seed(11)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _picture(width: int, height: int) -> Texture2D:
	return ImageTexture.create_from_image(Image.create(width, height, false, Image.FORMAT_RGBA8))


func _rain() -> WgWeather:
	var rain := WgWeather.new()
	rain.id = &"rain"
	rain.particles.assign([_picture(2, 8), _picture(2, 12), _picture(2, 16)])
	rain.splashes.assign([_picture(6, 2)])
	rain.particle_velocity = Vector2(-90, 360)
	rain.tone = Vector3(-30, -30, -30) / 255.0
	rain.gray = 10.0 / 255.0
	return rain


func test_sixty_particles_half_of_them_splashes_by_rank() -> void:
	_layer.show_weather(_rain())
	assert_int(_layer.sprites.size()).is_equal(60)
	var drops := 0
	for rank in 60:
		if _layer.sprites[rank].texture.get_height() >= 8:
			drops += 1
	assert_int(drops).is_equal(30)


func test_a_drop_falls_along_its_slope_and_is_born_again_after_its_distance() -> void:
	_layer.show_weather(_rain())
	_layer.advance(0.01)
	_layer.advance(0.01)
	var before: Array[Vector2] = []
	for rank in 60:
		before.append(_layer.sprites[rank].position)
	_layer.advance(0.1)
	var along := 0
	for rank in range(0, 60, 2):
		var moved := _layer.sprites[rank].position - before[rank]
		if moved.y > 0.0 and absf(moved.x / moved.y + 0.25) < 0.05:
			along += 1
	assert_int(along).is_greater(20)
	var reborn := 0
	for step in 100:
		var at := _layer.sprites[0].position
		_layer.advance(0.05)
		var jump := _layer.sprites[0].position - at
		if jump.length() > 40.0:
			reborn += 1
	assert_int(reborn).is_greater(2)


func test_drops_are_born_around_the_view_and_splashes_show_only_their_last_moment() -> void:
	_layer.show_weather(_rain())
	_layer.view = Rect2(1000, 2000, 320, 240)
	var shown_splash := 0
	var hidden_splash := 0
	for step in 40:
		_layer.advance(0.05)
		for rank in 60:
			var sprite := _layer.sprites[rank]
			if rank % 2 == 0:
				(
					assert_bool(Rect2(1000 - 330, 2000 - 260, 980, 740).has_point(sprite.position))
					. override_failure_message(str(sprite.position))
					. is_true()
				)
			elif sprite.modulate.a > 0.0:
				shown_splash += 1
			else:
				hidden_splash += 1
	assert_int(shown_splash).is_greater(0)
	assert_int(hidden_splash).is_greater(shown_splash)


func test_a_splash_lives_0_3_to_0_5_s_and_shows_its_last_0_2() -> void:
	_layer.show_weather(_rain())
	_layer.view = Rect2(0, 0, 320, 240)
	var splash := _layer.sprites[1]
	var place := splash.position
	var lives: Array[int] = []
	var shows: Array[int] = []
	var steps := 0
	var shown := 0
	var births := 0
	for step in 1500:
		_layer.advance(0.01)
		if splash.position != place:
			if births > 0:
				lives.append(steps)
				shows.append(shown)
			births += 1
			steps = 0
			shown = 0
			place = splash.position
		steps += 1
		if splash.modulate.a > 0.0:
			shown += 1
	assert_int(lives.size()).is_greater(25)
	for life in lives:
		assert_int(life).is_between(30, 50)
	assert_int(lives.min()).is_less(34)
	assert_int(lives.max()).is_greater(45)
	for count in shows:
		assert_int(count).is_between(19, 21)


func test_particles_stay_anchored_to_the_map_when_the_view_moves() -> void:
	var still := _rain()
	still.particle_velocity = Vector2(0, 0.0001)
	still.splashes.clear()
	_layer.show_weather(still)
	_layer.advance(0.01)
	_layer.advance(0.01)
	var before: Array[Vector2] = []
	for rank in 60:
		before.append(_layer.sprites[rank].position)
	_layer.view = Rect2(16, 8, 320, 240)
	_layer.advance(0.01)
	var kept := 0
	for rank in 60:
		if _layer.sprites[rank].position == before[rank]:
			kept += 1
	assert_int(kept).is_greater(50)


func test_snow_floats_off_its_line() -> void:
	var snow := WgWeather.new()
	snow.particles.assign([_picture(3, 3)])
	snow.particle_velocity = Vector2(-120, 120)
	_layer.show_weather(snow)
	_layer.advance(0.01)
	var straight := [0]
	for step in 20:
		var at := _layer.sprites[5].position
		_layer.advance(0.05)
		var moved := _layer.sprites[5].position - at
		if moved.length() < 30.0 and absf(moved.x + moved.y) < 0.5:
			straight[0] += 1
	snow.floating = true
	var floating := 0
	for step in 20:
		var at := _layer.sprites[5].position
		_layer.advance(0.05)
		var moved := _layer.sprites[5].position - at
		if moved.length() < 30.0 and absf(moved.x + moved.y) >= 0.5:
			floating += 1
	assert_int(straight[0]).is_greater(10)
	assert_int(floating).is_greater(5)


func test_the_layer_tiles_the_view_plus_one_and_drifts() -> void:
	var fog := WgWeather.new()
	fog.layer = _picture(64, 64)
	fog.layer_velocity = Vector2(-16, 0)
	_layer.show_weather(fog)
	assert_int(_layer.tiles.size()).is_equal(6 * 5)
	_layer.advance(0.0)
	var first := _layer.tiles[0].position
	_layer.advance(1.0)
	assert_float(_layer.tiles[0].position.x).is_equal(first.x - 16.0)
	for step in 10:
		_layer.advance(1.0)
	var covered := Rect2()
	for tile in _layer.tiles:
		covered = (
			covered.merge(Rect2(tile.position, Vector2(64, 64)))
			if covered.has_area()
			else Rect2(tile.position, Vector2(64, 64))
		)
	assert_bool(covered.encloses(_layer.view)).is_true()


func test_the_tone_is_set_shown_and_hidden_without_one() -> void:
	_layer.show_weather(_rain())
	_layer.advance(0.1)
	var material := _layer.tone_rect.material as ShaderMaterial
	assert_that(material.get_shader_parameter(&"tone")).is_equal(Vector3(-30, -30, -30) / 255.0)
	assert_float(material.get_shader_parameter(&"gray")).is_equal_approx(10.0 / 255.0, 0.0001)
	assert_bool(_layer.tone_rect.visible).is_true()
	assert_that(_layer.tone_rect.size).is_equal(Vector2(384, 304))
	_layer.show_weather(WgWeather.new())
	_layer.advance(0.1)
	assert_bool(_layer.tone_rect.visible).is_false()
	_layer.show_weather(null)
	_layer.advance(0.1)
	assert_bool(_layer.tone_rect.visible).is_false()
	assert_int(_layer.sprites.size()).is_equal(0)


func test_the_sun_beats_and_fades_as_night_falls() -> void:
	var sun := WgWeather.new()
	sun.tone = Vector3(64, 64, 32) / 255.0
	sun.pulse = 60.0 / 255.0
	sun.sunlight = true
	_layer.daytime = _world.daytime
	var map := _world.map()
	map.outside = true
	_world.daytime.forced_hour = 12.0
	_layer.show_weather(sun)
	var reds: Array[float] = []
	for step in 20:
		_layer.advance(0.1)
		var tone: Vector3 = (_layer.tone_rect.material as ShaderMaterial).get_shader_parameter(
			&"tone"
		)
		reds.append(tone.x * 255.0)
		# Blue takes half the beat.
		assert_float((tone.x * 255.0 - 64.0) - 2.0 * (tone.z * 255.0 - 32.0)).is_equal_approx(
			0.0, 0.001
		)
	assert_float(reds.max()).is_between(120.0, 132.0)
	assert_float(reds.min()).is_less(70.0)
	assert_float(reds[7]).is_greater(reds[0])
	assert_float(reds[12]).is_less(reds[8])
	_world.daytime.forced_hour = 23.0
	_layer.advance(0.1)
	(
		assert_that((_layer.tone_rect.material as ShaderMaterial).get_shader_parameter(&"tone"))
		. is_equal(Vector3.ZERO)
	)
	assert_bool(_layer.tone_rect.visible).is_false()


func test_the_sun_s_tone_is_drawn_over_a_set_of_tones_which_stays() -> void:
	var daytime := _world.daytime
	var tones := [[0, [-85, -85, -20, 0]], [7, [17, -17, -34, 0]], [11, [0, 0, 0, 0]]]
	var problems := daytime.config().load_data({"tone_sets": {"steps": {"tones": tones}}}, "test")
	assert_array(Array(problems)).is_empty()
	daytime.tone_set = &"steps"
	_world.map().outside = true
	daytime.forced_hour = 9.0
	daytime.advance(0.0)
	var sun := WgWeather.new()
	sun.tone = Vector3(64, 64, 32) / 255.0
	sun.sunlight = true
	_layer.daytime = daytime
	_layer.show_weather(sun)
	_layer.advance(0.1)
	assert_that(daytime.map_tone()).is_equal(Vector4(17, -17, -34, 0))
	var tone: Vector3 = (_layer.tone_rect.material as ShaderMaterial).get_shader_parameter(&"tone")
	var wanted := sun.tone * (1.0 - daytime.map_light())
	assert_vector(tone).is_equal_approx(wanted, Vector3.ONE * 0.0001)
	assert_bool(tone == Vector3.ZERO).is_false()


func test_the_weather_shows_on_maps_outside_only() -> void:
	_world.weather.register(_rain())
	_world.weather.current = &"rain"
	var map := _world.map()
	map.outside = true
	_world.maps.map_changed.emit(map)
	var layer := _world.weather.layer
	assert_object(layer.get_parent()).is_same(_world.maps.host)
	# Over a walker always on top; the screens' layer over both.
	var walker := WgWalker.new()
	walker.on_top = true
	_world.root.add_child(walker)
	assert_int(layer.z_index).is_greater(walker.z_index)
	assert_bool(layer.z_as_relative).is_true()
	assert_object(_world.maps.host.get_parent() as CanvasLayer).is_null()
	assert_int(layer.sprites.size()).is_equal(60)
	map.outside = false
	_world.maps.map_changed.emit(map)
	assert_int(layer.sprites.size()).is_equal(0)
	map.outside = true
	_world.maps.map_changed.emit(map)
	_world.weather.current = &"none"
	assert_int(layer.sprites.size()).is_equal(0)


func test_the_weather_shows_on_every_map_as_the_config_says() -> void:
	_world.weather.register(_rain())
	_world.weather.current = &"rain"
	assert_bool(_world.weather.config().outside_only).is_true()
	_world.weather.config().outside_only = false
	var map := _world.map()
	map.outside = false
	_world.maps.map_changed.emit(map)
	assert_int(_world.weather.layer.sprites.size()).is_equal(60)


func test_the_power_shows_its_tenths_of_the_particles_and_of_the_layer() -> void:
	var snow := WgWeather.new()
	snow.id = &"snow"
	snow.particles.assign([_picture(6, 6)])
	snow.particle_count = 61
	snow.layer = _picture(64, 64)
	_layer.power = 7
	_layer.show_weather(snow)
	assert_int(_layer.sprites.size()).is_equal(49)
	assert_float(_layer.tiles[0].modulate.a).is_equal(1.0)
	snow.layer_by_power = true
	_layer.show_weather(snow)
	assert_float(_layer.tiles[0].modulate.a).is_equal_approx(0.8, 0.0001)
	_layer.power = 0
	_layer.show_weather(snow)
	assert_int(_layer.sprites.size()).is_equal(7)
	assert_float(_layer.tiles[0].modulate.a).is_equal_approx(0.1, 0.0001)
	_layer.power = 12
	assert_float(_layer.share()).is_equal(1.0)
	# The service gives the layer its power, kept between 0 and 9.
	_world.weather.register(snow)
	_world.weather.current = &"none"
	var map := _world.map()
	map.outside = true
	_world.maps.map_changed.emit(map)
	_world.weather.power = 3
	_world.weather.current = snow.id
	assert_int(_world.weather.layer.power).is_equal(3)
	assert_int(_world.weather.layer.sprites.size()).is_equal(25)
	_world.weather.power = -2
	assert_int(_world.weather.power).is_equal(0)
	assert_int(_world.weather.layer.sprites.size()).is_equal(7)


func test_a_fading_particle_is_born_in_the_view_and_again_once_a_quarter_shown() -> void:
	var snow := WgWeather.new()
	snow.particles.assign([_picture(6, 6)])
	snow.particle_velocity = Vector2(-60, 240)
	snow.fade_seconds = 255.0 / 8.0 / 60.0
	_layer.view = Rect2(1000, 2000, 320, 240)
	_layer.show_weather(snow)
	_layer.advance(1.0 / 60.0)
	var area := Rect2(1000 - 6, 2000 - 6, 320 + 12, 240 + 12)
	var alphas := {}
	for rank in 60:
		assert_bool(area.has_point(_layer.sprites[rank].position)).is_true()
		var alpha := _layer.sprites[rank].modulate.a
		assert_float(alpha).is_between(0.25, 1.0)
		alphas[snappedf(alpha, 0.01)] = true
	# First shown at any moment of their fade: not fading as one.
	assert_int(alphas.size()).is_greater(20)
	var at := _layer.sprites[0].position
	var before := _layer.sprites[0].modulate.a
	_layer.advance(1.0 / 60.0)
	assert_that(_layer.sprites[0].position - at).is_equal(Vector2(-1, 4))
	assert_float(_layer.sprites[0].modulate.a).is_equal_approx(before - 8.0 / 255.0, 0.0001)
	# Born again whole once a quarter shown.
	while _layer.sprites[0].modulate.a <= before:
		before = _layer.sprites[0].modulate.a
		_layer.advance(1.0 / 60.0)
	assert_float(_layer.sprites[0].modulate.a).is_equal_approx(1.0, 0.0001)
	_layer.advance(1.0 / 60.0)
	assert_float(_layer.sprites[0].modulate.a).is_equal_approx(1.0 - 8.0 / 255.0, 0.0001)
	# As the reference's: shown 24 steps, the last at 71 / 255; then born again.
	var shown := 1.0
	var steps := 1
	while _layer.sprites[0].modulate.a <= shown:
		shown = _layer.sprites[0].modulate.a
		_layer.advance(1.0 / 60.0)
		steps += 1
	assert_int(steps).is_equal(24)
	assert_float(shown).is_equal_approx(71.0 / 255.0, 0.0001)


func test_a_layer_held_to_the_view_follows_it() -> void:
	var fog := WgWeather.new()
	fog.layer = _picture(320, 240)
	fog.layer_fixed = true
	_layer.show_weather(fog)
	_layer.advance(0.0)
	assert_that(_layer.tiles[0].position).is_equal(Vector2.ZERO)
	_layer.view = Rect2(37, 21, 320, 240)
	_layer.advance(0.5)
	assert_that(_layer.tiles[0].position).is_equal(Vector2(37, 21))
	fog.layer_velocity = Vector2(10, 0)
	_layer.advance(1.0)
	assert_that(_layer.tiles[0].position).is_equal(Vector2(37 + 10 - 320, 21))


func test_the_beat_goes_to_each_channel_as_the_weather_says() -> void:
	var sun := WgWeather.new()
	sun.tone = Vector3(90, 50, 0) / 255.0
	sun.pulse = 40.0 / 255.0
	sun.pulse_channels = Vector3(0, 0, 1)
	_layer.show_weather(sun)
	var tones: Array[Vector3] = []
	for step in 10:
		_layer.advance(0.1)
		tones.append((_layer.tone_rect.material as ShaderMaterial).get_shader_parameter(&"tone"))
	for tone in tones:
		assert_that(Vector2(tone.x, tone.y)).is_equal(Vector2(90, 50) / 255.0)
	assert_float(tones[9].z).is_greater(tones[0].z)


func _particles_scene() -> PackedScene:
	var root := Node2D.new()
	var drops := GPUParticles2D.new()
	root.add_child(drops)
	drops.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	return packed


func test_a_weather_s_own_particle_scene_follows_the_view_and_the_power() -> void:
	var rain := WgWeather.new()
	rain.particles_scene = _particles_scene()
	_layer.view = Rect2(40, 80, 320, 240)
	_layer.show_weather(rain)
	var scene := _layer.scene
	assert_object(scene.get_parent()).is_same(_layer)
	assert_that(scene.position).is_equal(Vector2(40, 80))
	var drops := scene.get_child(0) as GPUParticles2D
	assert_float(drops.amount_ratio).is_equal(1.0)
	_layer.view = Rect2(50, 60, 320, 240)
	_layer.advance(1.0 / 60.0)
	assert_that(scene.position).is_equal(Vector2(50, 60))
	# Shown again (a new map, a new power): the same scene goes on falling.
	_layer.power = 3
	_layer.show_weather(rain)
	assert_object(_layer.scene).is_same(scene)
	assert_float(drops.amount_ratio).is_equal_approx(0.4, 0.0001)
	var other := WgWeather.new()
	other.particles_scene = _particles_scene()
	_layer.show_weather(other)
	assert_object(_layer.scene).is_not_same(scene)
	assert_bool(scene.is_queued_for_deletion()).is_true()
	_layer.show_weather(null)
	assert_object(_layer.scene).is_null()


func test_an_emitter_alone_is_a_scene_and_a_root_not_drawn_is_left_out() -> void:
	var emitter := GPUParticles2D.new()
	var alone := PackedScene.new()
	alone.pack(emitter)
	emitter.free()
	var rain := WgWeather.new()
	rain.particles_scene = alone
	_layer.power = 4
	_layer.show_weather(rain)
	assert_float((_layer.scene as GPUParticles2D).amount_ratio).is_equal_approx(0.5, 0.0001)
	_layer.show_weather(null)
	var root := Node.new()
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	var odd := WgWeather.new()
	odd.particles_scene = packed
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_layer.show_weather(odd)
	assert_object(_layer.scene).is_null()
	assert_float(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)).is_equal(orphans)
