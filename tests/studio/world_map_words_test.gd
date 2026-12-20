extends GdUnitTestSuite

# Studio's words for events' scripts on the world map (feature 38):
# `world_map` opens the town map, `$env` puts the player elsewhere on it and
# a script's markers; a world map named by its number in Studio.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const Studio := preload("res://addons/wildgrass/studio/studio.gd")
const StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# Studio's world map 0 is the isle, 1 the far land, listed first.
	for spec: Array in [[&"isle", 0], [&"far", 1]]:
		var world_map := WgWorldMap.new()
		world_map.id = spec[0]
		world_map.width = 4
		world_map.grid.assign([&"", &"", &"", &"", &"", &"", &"", &""])
		world_map.set_meta(StudioZones.NUMBER, spec[1])
		_world.zones.register_world_map(world_map)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Runs `source` as a list would, without waiting; its run, `[ended]` once
## done.
func _start(source: String, ended: Array) -> _Run:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	var running := func() -> void:
		await run.run_script(source)
		ended.append(true)
	running.call()
	return run


func test_world_map_opens_the_town_map_the_list_waiting_until_it_closes_then_two_frames() -> void:
	var ended := []
	var run := _start('await world_map(&"view")', ended)
	await get_tree().process_frame
	var screen := _world.screens.top() as WgWorldMapScreen
	assert_object(screen).is_not_null()
	assert_array([screen.mode, screen.world_map.id]).is_equal([&"view", &"far"])
	assert_array(ended).is_empty()
	_world.press("ui_cancel")
	for _frame in 3:
		await get_tree().process_frame
	# Closed, then freed.
	assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()
	assert_array(ended).is_equal([true])
	assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)


func test_a_world_map_s_number_opens_that_one_and_its_french_name_too() -> void:
	var ended := []
	_start('await carte_du_monde(&"view", 0)', ended)
	await get_tree().process_frame
	var screen := _world.screens.top() as WgWorldMapScreen
	assert_str(screen.world_map.id).is_equal("isle")
	screen.close()
	# A number no world map has: logged, the player's shown.
	_start('await world_map(&"view", 7)', ended)
	await get_tree().process_frame
	screen = _world.screens.top() as WgWorldMapScreen
	assert_str(screen.world_map.id).is_equal("far")
	assert_array(_world.logged_lines("no world map numbered 7")).has_size(1)
	# A world map Studio did not number has none.
	assert_int(StudioZones.number_of(WgWorldMap.new())).is_equal(-1)


func test_fly_s_mode_flies_to_the_zone_chosen_by_common_event_15() -> void:
	# Any other mode is the town map's: a text not of three letters.
	for source: String in ['world_map("view")', 'world_map("go")', 'world_map(&"map")']:
		_start("await " + source, [])
		await get_tree().process_frame
		var shown := _world.screens.top() as WgWorldMapScreen
		assert_str(shown.mode).is_equal("view")
		shown.close()
	var zone := WgZone.new()
	zone.id = &"port"
	zone.maps.assign([&"harbour"])
	zone.fly_point = {"map": &"harbour", "cell": Vector2i(5, 7)}
	_world.zones.register(zone)
	_world.zones.restore({"visited_zones": ["port"]})
	(_world.zones.world_map(&"far") as WgWorldMap).grid[1] = &"port"
	# Studio's map config: Fly runs common event 15 with variables 26 to 28.
	var rules := _world.config.get_config(&"map") as WgMapConfig
	rules.fly_event = Studio.MAP["fly_event"]
	rules.fly_values.assign(Studio.MAP["fly_values"])
	# Fly's, a text of three letters too.
	for source: String in ['world_map(&"fly")', 'world_map("xyz")']:
		var ended := []
		_start("await " + source, ended)
		await get_tree().process_frame
		var screen := _world.screens.top() as WgWorldMapScreen
		assert_str(screen.mode).is_equal("fly")
		assert_array(screen.cells).is_equal([Vector2i(1, 0)])
		_world.press("ui_right")
		_world.press("ui_accept")
		for _frame in 3:
			await get_tree().process_frame
		assert_array(ended).is_equal([true])
		(
			assert_array([_world.story.value(&"variable_27"), _world.story.value(&"variable_28")])
			. is_equal([5, 7])
		)
		assert_int(_world.events.commons.wanted).is_equal(15)
		_world.events.commons.wanted = 0


func test_env_puts_the_player_elsewhere_on_the_world_map_until_reset() -> void:
	await _world.run_script("env.set_worldmap_position(3, 1, 0)")
	var zones := _world.zones
	assert_str(zones.player_world_map().id).is_equal("isle")
	assert_object(zones.player_cell(&"isle")).is_equal(Vector2i(3, 1))
	# No world map: its zone's (here the first known).
	await _world.run_script("env.set_worldmap_position(2, 0)")
	assert_str(zones.player_world_map().id).is_equal("far")
	assert_object(zones.player_cell(&"far")).is_equal(Vector2i(2, 0))
	# A number no world map has: nothing, logged.
	await _world.run_script("env.set_worldmap_position(1, 1, 9)")
	assert_object(zones.player_cell(&"far")).is_equal(Vector2i(2, 0))
	assert_array(_world.logged_lines("no world map numbered 9")).has_size(1)
	await _world.run_script("env.reset_worldmap_position()")
	assert_object(zones.player_cell(&"far")).is_equal(Vector2i.ZERO)


func test_env_puts_a_script_s_markers_and_takes_them_off() -> void:
	await _world.run_script('env.add_worldmap_custom_icon("star", 0, 2, 1)')
	await _world.run_script('env.add_worldmap_custom_icon("star", 0, 3, 0, &"base", &"base")')
	await _world.run_script('env.add_worldmap_custom_icon("flag", 1, 2, 1)')
	var markers := _world.zones.world_map_markers(&"isle").map(
		func(marker: Dictionary) -> Array: return marker.values()
	)
	assert_array(markers).is_equal(
		[
			[&"star", Vector2i(2, 1), &"center", &"center"],
			[&"star", Vector2i(3, 0), &"base", &"base"]
		]
	)
	await _world.run_script('env.remove_worldmap_custom_icon("star", 0, 2, 1)')
	assert_array(_world.zones.world_map_markers(&"isle")).has_size(1)
	assert_array(_world.zones.world_map_markers(&"far")).has_size(1)
	# A number no world map has: nothing, logged.
	await _world.run_script('env.add_worldmap_custom_icon("star", 5, 0, 0)')
	await _world.run_script('env.remove_worldmap_custom_icon("star", 5, 0, 0)')
	assert_array(_world.logged_lines("no world map numbered 5")).has_size(2)
	assert_array(_world.zones.world_map_markers(&"")).is_empty()


func test_without_zones_env_is_null() -> void:
	assert_bool(_world.holds("env != null", null)).is_true()
	_world.events.zones = null
	assert_bool(_world.holds("env == null", null)).is_true()
