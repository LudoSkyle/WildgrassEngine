extends GdUnitTestSuite

# Studio's surfing (feature 36): its events as the ride config's, the
# rides' music; variable 9, the default set of particles.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)


func after_test() -> void:
	StudioWords.remove()
	if _studio != null:
		_studio.uninstall()
	EngineWords.reset()
	_world.root.free()
	_world.cleanup()


func test_variable_9_names_the_terrain_of_the_particles_read_where_the_ground_names_none() -> void:
	_studio = StudioProject.install(_world)
	_world.story.set_value(&"variable_9", 1)
	assert_str(_world.particles.default_set()).is_equal("terrain_1")


func test_studio_s_reflections_are_under_the_tiles_off_by_switch_51() -> void:
	_studio = StudioProject.install(_world)
	var reflections := _world.config.get_config(&"reflections") as WgReflectionsConfig
	assert_array([reflections.style, reflections.off_condition]).is_equal(
		["under_tiles", "switch_51"]
	)


func test_studio_s_swamps_are_the_reference_s_speeds_and_holds() -> void:
	_studio = StudioProject.install(_world)
	var movement := _world.config.get_config(&"movement") as WgMovementConfig
	assert_array(movement.swamp_paces).is_equal([1.875, 0.9375])
	assert_float(movement.swamp_stuck_chance).is_equal(0.5)
	assert_vector(movement.swamp_stuck_turns).is_equal(Vector2i(4, 7))


func test_studio_s_stairs_slow_a_step_a_speed_from_speed_2() -> void:
	_studio = StudioProject.install(_world)
	var movement := _world.config.get_config(&"movement") as WgMovementConfig
	assert_array([movement.stairs_factor, movement.stairs_slowest]).is_equal([0.5, 0.9375])


func test_studio_s_surfing_events_are_the_ride_config_s() -> void:
	_studio = StudioProject.install(_world)
	var ride := _world.config.get_config(&"ride") as WgRideConfig
	(
		assert_array(
			[
				ride.surf_event,
				ride.land_event,
				ride.water_events,
				ride.surf_on_bump,
				ride.current_turns,
				ride.hole_event
			]
		)
		. is_equal([9, 10, {"waterfall": 26, "whirlpool": 28}, "switch_4", "switch_54", 8])
	)
	# The holes of map 7, 35 cells down it; the bike's switches; the map's
	# warps out (feature 36).
	assert_dict(ride.hole_warps).is_equal({"7": [7, 0, 35]})
	assert_array([ride.bike_condition, ride.bike_flags, ride.held_flag]).is_equal(
		["switch_20|switch_21", {"bike": "switch_23", "acro_bike": "switch_17"}, "switch_76"]
	)
	var map := _world.config.get_config(&"map") as WgMapConfig
	assert_array([map.fly_flag, map.dig_flag, map.way_back_values, map.links_off_flag]).is_equal(
		["switch_20", "switch_21", ["variable_23", "variable_24", "variable_25"], "switch_6"]
	)
	# A transfer's own transitions: variable 32's number, switch 15's zoom.
	assert_array([map.transition_value, map.transitions, map.zoom_flag]).is_equal(
		["variable_32", {1: &"circle", 2: &"sweep"}, "switch_15"]
	)
	# Flash's switch 55 grows the player's light (feature 42).
	var lights := _world.config.get_config(&"lights") as WgLightsConfig
	assert_str(lights.flash_flag).is_equal("switch_55")


func test_studio_s_ride_musics_are_the_rides_roles_the_mach_bike_s_the_bike_s() -> void:
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"klass": "Configs::Project::SoundDesign",
			"backgroundMusic":
			{
				"acroBike": {"name": "audio/bgm/bicycle.ogg", "volume": 100, "pitch": 100},
				"machBike": {"name": "audio/bgm/bicycle.ogg", "volume": 90, "pitch": 100},
				"surf": {"name": "audio/bgm/surfing.ogg", "volume": 100, "pitch": 100}
			}
		}
	)
	_studio = StudioProject.install(_world)
	var sounds := _world.audio.config().sounds
	var root := _world.sandbox.root
	(
		assert_array(
			[
				sounds["bike"],
				sounds["surf"]["name"],
				sounds["acro_bike"]["kind"],
				sounds.has("mach_bike")
			]
		)
		. is_equal(
			[
				{
					"kind": "music",
					"name": root + "audio/bgm/bicycle.ogg",
					"volume": 90.0,
					"pitch": 100.0
				},
				root + "audio/bgm/surfing.ogg",
				"music",
				false
			]
		)
	)
