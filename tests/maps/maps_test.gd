extends GdUnitTestSuite

const Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const Log := preload("res://addons/wildgrass/core/log/log.gd")
const ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const Maps := preload("res://addons/wildgrass/maps/maps.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const RecordingTransition := preload("res://tests/support/recording_transition.gd")

var _sandbox: Sandbox
var _build: MapBuilder
var _hooks: Hooks
var _screens: ScreenRegistry
var _maps: Maps
var _host: Node2D
var _traveller: Node2D
var _logged: Array[String]
var _events: Array[String]


func before_test() -> void:
	_sandbox = Sandbox.new()
	_sandbox.use_data_folder()
	_build = MapBuilder.new(_sandbox)
	var logger := Log.new()
	logger.echo = false
	_logged = []
	logger.logged.connect(
		func(level: Log.Level, _channel: StringName, message: String) -> void:
			_logged.append("%s %s" % [Log.Level.keys()[level], message])
	)
	var paths := Paths.new(false)
	var config := ConfigRegistry.new(paths, logger)
	config.register(&"map", WgMapConfig, "map")
	_hooks = Hooks.new()
	var layer: Node = auto_free(Node.new())
	add_child(layer)
	_screens = ScreenRegistry.new(logger, layer)
	_screens.register(&"transition_none", "res://addons/wildgrass/maps/transitions/none.tscn")
	_screens.register(&"transition_fade", "res://addons/wildgrass/maps/transitions/fade.tscn")
	_screens.register(
		&"transition_test", _sandbox.scene("test_transition.tscn", RecordingTransition)
	)
	RecordingTransition.calls.clear()
	_host = auto_free(Node2D.new())
	add_child(_host)
	_maps = Maps.new(paths, logger, config, _hooks, _screens, _host)
	_traveller = auto_free(Node2D.new())
	_maps.traveller = _traveller
	_events = []
	_maps.traveller_arrived.connect(
		func(direction: Vector2i, point: Node2D) -> void:
			_events.append("arrived %s %s" % [direction, point.name if point else "-"])
	)
	_maps.zone_changed.connect(
		func(old_zone: StringName, new_zone: StringName) -> void:
			_events.append("zone %s>%s" % [old_zone, new_zone])
	)
	_maps.map_changed.connect(func(_map: WgMap) -> void: _events.append("changed"))


func after_test() -> void:
	_sandbox.cleanup()


## Two maps: town (zone town) and house (zone town), linked by a door each way.
func _town_and_house() -> void:
	var town := _build.map(&"town")
	MapBuilder.spawn(town, "Spawn", Vector2(32, 32), Vector2i.UP)
	MapBuilder.door(
		town, "HouseDoor", Vector2(64, 48), &"house", &"Mat", WgDoor.Kind.CONTACT, Vector2i.DOWN
	)
	_build.save("town", town)
	var house := _build.map(&"town")
	MapBuilder.door(
		house, "Mat", Vector2(16, 80), &"town", &"HouseDoor", WgDoor.Kind.EXIT, Vector2i.DOWN
	)
	_build.save("house", house)


func test_go_to_shows_the_map_and_puts_the_traveller_at_the_spawn_point() -> void:
	_town_and_house()
	assert_bool(await _maps.go_to(&"town", &"Spawn")).is_true()
	assert_object(_maps.current.get_parent()).is_same(_host)
	assert_that(_maps.current_id).is_equal(&"town")
	assert_object(_traveller.get_parent()).is_same(_maps.current.entities_node())
	assert_that(_traveller.global_position).is_equal(Vector2(32, 32))
	assert_array(_events).is_equal(["arrived (0, -1) Spawn", "zone >town", "changed"])


func test_arriving_at_a_contact_door_puts_you_one_tile_away_facing_its_direction() -> void:
	_town_and_house()
	await _maps.go_to(&"house", &"Mat")
	await _maps.use(_maps.current.find_point(&"Mat") as WgDoor)
	assert_that(_traveller.global_position).is_equal(Vector2(64, 64))
	assert_array(_events.slice(-2)).is_equal(["arrived (0, 1) HouseDoor", "changed"])


func test_arriving_at_an_exit_puts_you_on_it_facing_back() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	await _maps.use(_maps.current.find_point(&"HouseDoor") as WgDoor)
	assert_that(_maps.current_id).is_equal(&"house")
	assert_that(_traveller.global_position).is_equal(Vector2(16, 80))
	assert_str(_events[-2]).is_equal("arrived (0, -1) Mat")


func test_the_tile_size_comes_from_map_config() -> void:
	_sandbox.write_json("config/map.json", {"tile_size": 32})
	_town_and_house()
	await _maps.go_to(&"town", &"HouseDoor")
	assert_that(_traveller.global_position).is_equal(Vector2(64, 80))


func test_a_contact_door_without_direction_sends_you_down_and_is_logged() -> void:
	var town := _build.map()
	MapBuilder.door(town, "Broken", Vector2(0, 0), &"x", &"y", WgDoor.Kind.CONTACT, Vector2i.ZERO)
	_build.save("town", town)
	await _maps.go_to(&"town", &"Broken")
	assert_that(_traveller.global_position).is_equal(Vector2(0, 16))
	assert_array(_logged).is_equal(
		["WARN town: contact door 'Broken' has no direction; using down"]
	)


func test_warp_adds_its_offset_in_tiles_and_may_force_the_direction() -> void:
	_town_and_house()
	await _maps.warp(&"town", &"Spawn", &"none", Vector2i(2, -1), Vector2i.LEFT)
	assert_that(_traveller.global_position).is_equal(Vector2(64, 16))
	assert_str(_events[0]).is_equal("arrived (-1, 0) Spawn")


func test_an_unknown_point_falls_back_to_the_first_spawn_point_then_the_origin() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Nope")
	assert_that(_traveller.global_position).is_equal(Vector2(32, 32))
	assert_array(_logged).is_equal(["WARN town: no door or spawn point 'Nope'"])
	await _maps.go_to(&"house", &"Nope")
	assert_that(_traveller.global_position).is_equal(Vector2.ZERO)


func test_an_empty_point_is_the_first_spawn_point_not_logged() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"")
	assert_that(_traveller.global_position).is_equal(Vector2(32, 32))
	assert_array(_logged).is_empty()


func test_door_used_is_told_before_the_door_s_warp() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	_maps.door_used.connect(
		func(door: WgDoor) -> void:
			_events.append(
				"door %s on %s changing=%s" % [door.name, _maps.current_id, _maps.is_changing]
			)
	)
	_events.clear()
	await _maps.use(_maps.current.find_point(&"HouseDoor") as WgDoor)
	assert_str(_events[0]).is_equal("door HouseDoor on town changing=false")
	(
		assert_int(
			_events.filter(func(told: String) -> bool: return told.begins_with("door")).size()
		)
		. is_equal(1)
	)


func test_an_unknown_map_or_a_scene_that_is_not_a_map_changes_nothing() -> void:
	_town_and_house()
	_sandbox.scene("maps/plain.tscn")
	await _maps.go_to(&"town", &"Spawn")
	var town := _maps.current
	assert_bool(await _maps.go_to(&"nowhere", &"Spawn")).is_false()
	assert_bool(await _maps.go_to(&"plain", &"Spawn")).is_false()
	assert_object(_maps.current).is_same(town)
	assert_bool(_maps.is_changing).is_false()
	assert_array(_logged).has_size(2)


func test_a_warp_within_the_map_only_moves_the_traveller() -> void:
	var town := _build.map(&"town")
	MapBuilder.spawn(town, "A", Vector2(0, 0))
	MapBuilder.spawn(town, "B", Vector2(48, 0))
	MapBuilder.door(town, "ToB", Vector2(16, 0), &"", &"B")
	_build.save("town", town)
	await _maps.go_to(&"town", &"A")
	var map := _maps.current
	var loaded: Array[WgMap] = []
	_hooks.add(&"map_loaded", &"test", func(loaded_map: WgMap) -> void: loaded.append(loaded_map))
	_events.clear()
	await _maps.use(map.find_point(&"ToB") as WgDoor)
	assert_object(_maps.current).is_same(map)
	assert_that(_traveller.global_position).is_equal(Vector2(48, 0))
	assert_array(loaded).is_empty()
	assert_array(_events).is_equal(["arrived (0, 1) B", "changed"])


func test_hooks_and_signals_run_in_order_and_the_old_map_is_freed() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	var town := _maps.current
	_hooks.add(
		&"map_leaving",
		&"test",
		func(map: WgMap) -> void:
			_events.append("leaving %s inside=%s" % [map.zone, map.is_inside_tree()])
	)
	_hooks.add(
		&"map_built",
		&"test",
		func(map: WgMap, id: StringName) -> void:
			_events.append(
				"built %s inside=%s id_of=%s" % [id, map.is_inside_tree(), _maps.id_of(map)]
			)
	)
	_hooks.add(
		&"map_loaded",
		&"test",
		func(map: WgMap) -> void: _events.append("loaded inside=%s" % map.is_inside_tree())
	)
	_events.clear()
	await _maps.go_to(&"house", &"Mat")
	assert_array(_events).is_equal(
		[
			"built house inside=false id_of=house",
			"leaving town inside=true",
			"loaded inside=true",
			"arrived (0, -1) Mat",
			"changed"
		]
	)
	assert_bool(is_instance_valid(town)).is_false()


func test_the_zone_is_announced_only_when_it_changes() -> void:
	_town_and_house()
	var cave := _build.map(&"cave")
	MapBuilder.spawn(cave, "Spawn", Vector2.ZERO)
	_build.save("cave", cave)
	await _maps.go_to(&"town", &"Spawn")
	await _maps.go_to(&"house", &"Mat")
	await _maps.go_to(&"cave", &"Spawn")
	(
		assert_array(_events.filter(func(event: String) -> bool: return event.begins_with("zone")))
		. is_equal(["zone >town", "zone town>cave"])
	)


func test_a_warp_during_a_warp_is_ignored() -> void:
	_town_and_house()
	_maps.warp(&"town", &"Spawn", &"fade")
	assert_bool(_maps.is_changing).is_true()
	assert_bool(await _maps.go_to(&"house", &"Mat")).is_false()
	await _maps.map_changed
	assert_that(_maps.current_id).is_equal(&"town")


func _is_read(map_id: String) -> bool:
	return ResourceLoader.has_cached(_sandbox.root + "maps/%s.tscn" % map_id)


func test_a_map_left_stays_read_and_comes_back_fresh() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	var town := _maps.current
	await _maps.go_to(&"house", &"Mat")
	# Its scene kept: a warp back reads no file.
	assert_array([_is_read("town"), _is_read("house")]).is_equal([true, true])
	assert_bool(await _maps.go_to(&"town", &"Spawn")).is_true()
	assert_bool(is_instance_valid(town)).is_false()
	assert_that(_maps.current_id).is_equal(&"town")
	assert_object(_maps.current.find_point(&"HouseDoor")).is_not_null()


func test_kept_maps_is_12_by_default() -> void:
	assert_int(WgMapConfig.new().kept_maps).is_equal(12)


func test_kept_maps_says_how_many_maps_stay_read() -> void:
	_sandbox.write_json("config/map.json", {"kept_maps": 1})
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	await _maps.go_to(&"house", &"Mat")
	assert_array([_is_read("town"), _is_read("house")]).is_equal([false, true])
	await _maps.go_to(&"town", &"Spawn")
	assert_array([_is_read("town"), _is_read("house")]).is_equal([true, false])


func test_no_map_stays_read_with_kept_maps_0() -> void:
	_sandbox.write_json("config/map.json", {"kept_maps": 0})
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	await _maps.go_to(&"house", &"Mat")
	assert_bool(_is_read("town")).is_false()


## Waits, frame by frame, for the background read of `map_id` to end, taken
## by the service; gives up after a few seconds, so that a read that never
## ends fails a test, not the run. Not on `_is_read`: Godot caches the scene
## as its thread ends, a frame or more before the service takes the read.
func _wait_until_taken(map_id: String) -> void:
	var deadline := Time.get_ticks_msec() + 10000
	while _loading(map_id) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _loading(map_id: String) -> bool:
	var path := _sandbox.root + "maps/%s.tscn" % map_id
	return (
		ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	)


func test_prepare_reads_a_map_ahead_without_showing_it() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	_events.clear()
	_maps.prepare(&"house")
	assert_bool(_loading("house")).is_true()
	await _wait_until_taken("house")
	assert_bool(_loading("house")).is_false()
	# Taken and kept: still read once the service holds it alone.
	assert_bool(_is_read("house")).is_true()
	assert_that(_maps.current_id).is_equal(&"town")
	assert_int(_host.get_child_count()).is_equal(1)
	assert_array(_events).is_empty()
	assert_bool(await _maps.go_to(&"house", &"Mat")).is_true()
	assert_int(_events.size()).is_equal(2)
	assert_str(_events[-1]).is_equal("changed")


func test_a_warp_takes_a_map_still_being_read_ahead() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	_maps.prepare(&"house")
	assert_bool(_loading("house")).is_true()
	assert_bool(await _maps.go_to(&"house", &"Mat")).is_true()
	assert_that(_maps.current_id).is_equal(&"house")
	assert_bool(_loading("house")).is_false()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(_is_read("house")).is_true()
	assert_array(_logged).is_empty()


func test_prepare_does_nothing_for_an_unknown_map() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	_maps.prepare(&"nowhere")
	_maps.prepare(&"")
	assert_array(_logged).is_empty()
	assert_bool(_loading("nowhere")).is_false()


func test_prepare_does_nothing_with_kept_maps_0() -> void:
	_sandbox.write_json("config/map.json", {"kept_maps": 0})
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	_maps.prepare(&"house")
	assert_bool(_loading("house")).is_false()


func test_a_map_read_ahead_by_a_service_dropped_leaves_no_load_behind() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	_maps.prepare(&"house")
	assert_bool(_loading("house")).is_true()
	_maps = null
	assert_bool(_loading("house")).is_false()


func test_reload_gives_a_fresh_map_and_keeps_the_traveller_in_place() -> void:
	_town_and_house()
	await _maps.go_to(&"town", &"Spawn")
	var old := _maps.current
	_traveller.global_position = Vector2(80, 80)
	var loaded: Array[WgMap] = []
	_hooks.add(&"map_loaded", &"test", func(map: WgMap) -> void: loaded.append(map))
	_events.clear()
	_maps.covered.connect(func() -> void: _events.append("covered"))
	assert_bool(await _maps.reload(&"none")).is_true()
	assert_object(_maps.current).is_not_same(old)
	assert_array(loaded).is_equal([_maps.current])
	assert_object(_traveller.get_parent()).is_same(_maps.current.entities_node())
	assert_that(_traveller.global_position).is_equal(Vector2(80, 80))
	assert_array(_events).is_equal(["covered", "changed"])


func test_reload_without_a_map_is_refused() -> void:
	assert_bool(await _maps.reload()).is_false()


func test_the_named_transition_covers_then_uncovers_with_the_configured_length() -> void:
	_sandbox.write_json("config/map.json", {"fade_seconds": 0.5})
	_town_and_house()
	_hooks.add(
		&"map_built",
		&"test",
		func(_map: WgMap, _id: StringName) -> void: RecordingTransition.calls.append("built")
	)
	# The screen covered is said, the next map built, before it is shown.
	_maps.covered.connect(func() -> void: RecordingTransition.calls.append("covered"))
	await _maps.warp(&"town", &"Spawn", &"test")
	assert_array(RecordingTransition.calls).is_equal(["built", "cover 0.5", "covered", "uncover"])
	assert_array(_screens.stack()).is_empty()


func test_an_unknown_transition_is_logged_and_the_warp_still_happens() -> void:
	_town_and_house()
	assert_bool(await _maps.warp(&"town", &"Spawn", &"spiral")).is_true()
	assert_that(_maps.current_id).is_equal(&"town")
	assert_array(_logged).is_equal(["ERROR unknown screen 'transition_spiral'"])


func test_without_a_traveller_maps_still_load() -> void:
	_maps.traveller = null
	_town_and_house()
	assert_bool(await _maps.go_to(&"town", &"Spawn")).is_true()
	assert_str(_events[0]).is_equal("arrived (0, -1) Spawn")


func test_a_map_outside_the_maps_folder_is_reached_by_its_scene_path() -> void:
	var field := _build.map(&"tests")
	MapBuilder.spawn(field, "Spawn", Vector2(48, 32))
	var packed := PackedScene.new()
	for child: Node in field.get_children():
		child.owner = field
	packed.pack(field)
	field.free()
	var path := _sandbox.root + "elsewhere/field.tscn"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	ResourceSaver.save(packed, path)
	assert_bool(_maps.has_map(StringName(path))).is_true()
	assert_bool(_maps.has_map(&"field")).is_false()
	assert_bool(await _maps.go_to(StringName(path), &"Spawn")).is_true()
	assert_that(_maps.current_id).is_equal(StringName(path))
	assert_that(_traveller.global_position).is_equal(Vector2(48, 32))
