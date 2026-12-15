extends GdUnitTestSuite

# The particles of the ground (feature 22, step 6; feature 36): tiles that
# name a particle, walkers stepping, jumping and put onto them, advanced by
# hand.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const TICK := 1.0 / 60.0


## The audio service, its sound effects recorded instead of played.
class Recorder:
	extends WgAudioService
	var played: Array[StringName] = []

	func effect(sound_name: StringName, _volume := 1.0, _pitch := 1.0) -> void:
		played.append(sound_name)


var _world: World
var _player: WgWalker
var _sounds: Recorder


func before_test() -> void:
	_world = World.new(self)
	_sounds = Recorder.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.particles.audio = _sounds
	for id: String in [
		"puddle",
		"mud/puddle",
		"snow_down",
		"snow_left",
		"snow_right",
		"snow_up",
		"ripple",
		"dust",
		"water_dust",
		"plain"
	]:
		_world.particles._loaded[id] = _particle(id)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A particle that plays a sound named after it as it enters, then stays.
static func _particle(id: String) -> WgParticle:
	var made := WgParticle.new()
	made.enter = WgParticleState.new()
	made.enter.ticks = 2
	made.enter.actions = [{"sound": id}]
	made.stay = WgParticleState.new()
	made.stay.loop = true
	made.leave = WgParticleState.new()
	return made


## A map of `cells` with the player on `at`, a sprite showing it.
func _field(cells := {}, at := Vector2i(5, 5)) -> void:
	_world.map(cells, Vector2i(12, 12))
	_player = _world.walker(at, null, World.frames(["walk_down", "walk_left", "walk_right"]))
	_world.maps.traveller = _player


## What the particles show: [walker, id, cell, state] each.
func _shown() -> Array:
	var found := []
	for item in _world.particles.shown:
		if not item.ended:
			found.append([item.walker, item.id, item.cell, item.state])
	return found


func test_a_step_onto_a_puddle_shows_its_particle_at_once_on_the_cell_it_goes_to() -> void:
	_field({Vector2i(6, 5): T.PUDDLE})
	assert_bool(_player.step(Vector2i.RIGHT)).is_true()
	assert_array(_shown()).is_equal([[_player, &"puddle", Vector2i(6, 5), &"enter"]])
	assert_array(_sounds.played).is_equal([&"puddle"])


func test_a_ground_naming_none_shows_none() -> void:
	_field()
	_player.step(Vector2i.RIGHT)
	_player.place_at(Vector2i(2, 2))
	assert_array(_shown()).is_empty()
	assert_array(_world.logged).is_empty()


func test_of_four_names_the_one_of_the_way_the_walker_faces_shows() -> void:
	_field({Vector2i(4, 5): T.SNOW, Vector2i(4, 6): T.SNOW})
	_player.step(Vector2i.LEFT)
	_player.advance(1.0)
	_player.step(Vector2i.DOWN)
	(
		assert_array(_shown().map(func(entry: Array) -> StringName: return entry[1]))
		. is_equal([&"snow_left", &"snow_down"])
	)


func test_a_print_shows_on_the_cell_left_as_the_step_starts_fading_by_steps_of_19_ticks() -> void:
	# The reference's sand print (`:sand_r`'s `leave`): 125, then down by
	# steps, each held 19 ticks (its opacity, its wait started, 17 waited).
	var sand := _particle("snow_right")
	sand.leave = WgParticleState.new()
	sand.leave.ticks = 19
	sand.leave.actions = [{"opacity": 125, "place": &"center", "z": -16.0}]
	for opacity: int in [115, 100, 85, 70, 55, 40, 25, 10, 0]:
		sand.leave.actions.append_array([{"wait": 17}, {"opacity": opacity}])
	_world.particles._loaded["snow_right"] = sand
	_field({Vector2i(5, 5): T.SNOW, Vector2i(6, 5): T.SNOW})
	_player.facing = Vector2i.RIGHT
	_player.place_at(Vector2i(5, 5))
	var left: WgParticlesService.Shown = _world.particles.shown[0]
	_player.step(Vector2i.RIGHT)
	var seen := []
	var last := -1
	for tick in range(1, 180):
		_world.particles.advance(TICK)
		var now := -1 if left.ended else roundi(left.sprite.modulate.a * 255)
		if now != last:
			seen.append([tick, now])
			last = now
	assert_that(left.cell).is_equal(Vector2i(5, 5))
	(
		assert_array(seen)
		. is_equal(
			[
				[1, 255],
				[2, 125],
				[21, 115],
				[40, 100],
				[59, 85],
				[78, 70],
				[97, 55],
				[116, 40],
				[135, 25],
				[154, 10],
				[173, 0],
				[174, -1],
			]
		)
	)


func test_a_print_is_left_only_by_a_walker_whose_prints_are_on() -> void:
	_field({Vector2i(6, 5): T.SNOW, Vector2i(4, 5): T.PUDDLE})
	_player.prints = false
	_player.step(Vector2i.RIGHT)
	assert_array(_shown()).is_empty()
	_player.advance(1.0)
	_player.place_at(Vector2i(4, 5))
	# A puddle is no print: it splashes still.
	assert_array(_shown()).is_equal([[_player, &"puddle", Vector2i(4, 5), &"stay"]])


func test_a_ground_for_no_bike_shows_none_to_a_walker_on_one_snow_still_does() -> void:
	_field({Vector2i(6, 5): T.SAND, Vector2i(4, 5): T.SNOW})
	_player.cycles = true
	_player.step(Vector2i.RIGHT)
	assert_array(_shown()).is_empty()
	_player.advance(1.0)
	_player.place_at(Vector2i(5, 5))
	_player.step(Vector2i.LEFT)
	assert_array(_shown()).is_equal([[_player, &"snow_left", Vector2i(4, 5), &"enter"]])


func test_of_eight_names_the_walker_s_leading_foot_changes_at_each() -> void:
	_field({Vector2i(6, 5): T.SAND, Vector2i(7, 5): T.SAND})
	_player.step(Vector2i.RIGHT)
	_player.advance(1.0)
	_player.step(Vector2i.RIGHT)
	(
		assert_array(_shown().map(func(entry: Array) -> StringName: return entry[1]))
		. is_equal([&"footprint_right_0", &"footprint_right_1"])
	)


func test_a_walker_whose_ground_particles_are_off_shows_none() -> void:
	_field({Vector2i(6, 5): T.PUDDLE})
	_player.ground_particles = false
	_player.step(Vector2i.RIGHT)
	_player.advance(1.0)
	_player.jump_by(Vector2i.ZERO, 0.2)
	_player.advance(1.0)
	_world.walkers.movement().landing_particle = "dust"
	_player.jump_by(Vector2i.ZERO, 0.2)
	_player.advance(1.0)
	assert_array(_shown()).is_empty()


func test_on_water_only_a_swimmer_shows_them() -> void:
	_field({Vector2i(6, 5): T.WAVES})
	_player.place_at(Vector2i(6, 5))
	assert_array(_shown()).is_empty()
	_player.place_at(Vector2i(5, 5))
	_player.swims = true
	assert_bool(_player.step(Vector2i.RIGHT)).is_true()
	assert_array(_shown()).is_equal([[_player, &"ripple", Vector2i(6, 5), &"enter"]])


func test_a_walker_put_on_a_cell_shows_its_particle_already_there_silent() -> void:
	_field({Vector2i(2, 2): T.PUDDLE})
	_player.place_at(Vector2i(2, 2))
	assert_array(_shown()).is_equal([[_player, &"puddle", Vector2i(2, 2), &"stay"]])
	assert_array(_sounds.played).is_empty()
	# Put there again, it keeps the one it shows.
	_player.place_at(Vector2i(2, 2))
	assert_int(_shown().size()).is_equal(1)


func test_the_traveller_arriving_shows_the_particle_of_its_cell_already_there() -> void:
	_field({Vector2i(2, 2): T.PUDDLE})
	_player.position = _world.tiles.center_of(Vector2i(2, 2))
	_world.maps.traveller_arrived.emit(Vector2i.DOWN, null)
	assert_array(_shown()).is_equal([[_player, &"puddle", Vector2i(2, 2), &"stay"]])


func test_a_map_shown_shows_the_particles_of_its_walkers_cells_already_there() -> void:
	_field({Vector2i(5, 5): T.PUDDLE, Vector2i(3, 3): T.PUDDLE})
	var other := _world.walker(Vector2i(3, 3), null, World.frames(["walk_down"]))
	var elsewhere := WgMap.new()
	_world.maps.host.add_child(elsewhere)
	_world.hooks.run(&"map_loaded", [elsewhere])
	assert_array(_shown()).is_empty()
	_world.hooks.run(&"map_loaded", [_world.maps.current])
	assert_array(_shown()).contains_exactly_in_any_order(
		[[_player, &"puddle", Vector2i(5, 5), &"stay"], [other, &"puddle", Vector2i(3, 3), &"stay"]]
	)
	assert_array(_sounds.played).is_empty()


func test_a_jump_shows_the_particle_of_its_landing_cell_then_the_landing_dust() -> void:
	_field({Vector2i(5, 6): T.LEDGE, Vector2i(5, 7): T.PUDDLE})
	_world.walkers.movement().landing_particle = "dust"
	assert_bool(_player.step(Vector2i.DOWN)).is_true()
	assert_bool(_player.is_jumping).is_true()
	assert_array(_shown()).is_equal([[_player, &"puddle", Vector2i(5, 7), &"enter"]])
	_player.advance(1.0)
	assert_array(_shown()).is_equal(
		[
			[_player, &"puddle", Vector2i(5, 7), &"enter"],
			[_player, &"dust", Vector2i(5, 7), &"enter"]
		]
	)


func test_a_landing_shows_its_cells_own_particle_and_none_with_no_dust() -> void:
	_field({Vector2i(6, 5): T.WAVES})
	_player.swims = true
	_player.jump_by(Vector2i.RIGHT, 0.2)
	assert_array(_shown()).is_equal([[_player, &"ripple", Vector2i(6, 5), &"enter"]])
	_player.advance(1.0)
	_player.jump_by(Vector2i.LEFT, 0.2)
	_player.advance(1.0)
	(
		assert_array(_shown().filter(func(entry: Array) -> bool: return entry[1] != &"ripple"))
		. is_equal([[_player, &"water_dust", Vector2i(6, 5), &"enter"]])
	)


func test_a_follower_stepping_onto_a_puddle_shows_it_on_its_cell() -> void:
	_field({Vector2i(5, 5): T.PUDDLE, Vector2i(6, 5): T.PUDDLE})
	var follower := WgFollower.new()
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = World.frames(["walk_down", "walk_right"])
	follower.add_child(sprite)
	_world.followers.add(follower)
	follower.set_process(false)
	# Waiting hidden on the player's cell, it shows nothing there.
	(
		assert_array(_shown().filter(func(entry: Array) -> bool: return entry[0] == follower))
		. is_empty()
	)
	_player.step(Vector2i.RIGHT)
	_player.advance(0.1)
	follower.advance(0.1)
	_player.advance(1.0)
	follower.advance(1.0)
	_player.step(Vector2i.RIGHT)
	_player.advance(0.1)
	follower.advance(0.1)
	(
		assert_array(_shown().filter(func(entry: Array) -> bool: return entry[0] == follower))
		. is_equal([[follower, &"puddle", Vector2i(6, 5), &"enter"]])
	)
	_world.followers.remove(follower)
	follower.free()


func test_a_ground_s_own_set_wins_then_the_default_set_then_the_plain_one() -> void:
	var settings := _world.config.get_config(&"particles") as WgParticlesConfig
	settings.set_value = "variable_9"
	settings.set_format = "terrain_%d"
	_world.particles._loaded["terrain_2/puddle"] = _particle("terrain_2/puddle")
	_world.story.set_value(&"variable_9", 2)
	_field({Vector2i(6, 5): T.MIRE, Vector2i(4, 5): T.PUDDLE})
	_player.step(Vector2i.RIGHT)
	assert_object(_world.particles.shown[0].particle).is_same(
		_world.particles._loaded["mud/puddle"]
	)
	_player.advance(1.0)
	assert_str(_world.particles.default_set()).is_equal("terrain_2")
	_player.place_at(Vector2i(4, 5))
	assert_object(_world.particles.shown.back().particle).is_same(
		_world.particles._loaded["terrain_2/puddle"]
	)
	# No such set: the plain one.
	_world.story.set_value(&"variable_9", 3)
	_player.place_at(Vector2i(3, 3))
	# The one it showed there leaves, then ends.
	_world.particles.advance(TICK * 3)
	_player.place_at(Vector2i(4, 5))
	assert_object(_world.particles.shown.back().particle).is_same(
		_world.particles._loaded["puddle"]
	)
	assert_array(_world.logged).is_empty()
	_world.story.set_value(&"variable_9", 0)
	assert_str(_world.particles.default_set()).is_empty()
	settings.set_value = ""
	_world.story.set_value(&"variable_9", 2)
	assert_str(_world.particles.default_set()).is_empty()


func test_a_set_format_without_its_number_is_refused() -> void:
	var settings := WgParticlesConfig.new()
	var problems := settings.load_data({"set_format": "terrain"}, "test")
	assert_array(problems).has_size(1)
	assert_str(settings.set_format).is_equal("%d")
