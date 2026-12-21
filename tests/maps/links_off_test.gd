extends GdUnitTestSuite

# The `map` config's `links_off_flag`: on as the player arrives on a map or
# crosses into one, that map shows none of the maps it links to, and the
# camera stays within it.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

## 40 cells of 16 pixels: wider than the camera's view.
const SIDE := 40

var _world: World
var _camera: WgCamera


func before_test() -> void:
	_world = World.new(self, {"links_off_flag": "links_off"})
	var build := MapBuilder.new(_world.sandbox)
	for spec: Array in [
		["hub", WgMapLink.Side.EAST, &"harbour"], ["harbour", WgMapLink.Side.WEST, &"hub"]
	]:
		var made := build.map(&"", Vector2i(SIDE, SIDE))
		MapBuilder.spawn(made, "Spawn", Vector2(8, 8))
		MapBuilder.link(made, spec[1], spec[2])
		build.save(spec[0], made)
	var walker := WgWalker.new()
	walker.walkers = _world.walkers
	_camera = WgCamera.new()
	_camera.zoom = Vector2(4, 4)
	walker.add_child(_camera)
	_world.maps.traveller = walker


func after_test() -> void:
	# Out of the tree once the maps are cleared.
	var traveller := _world.maps.traveller
	if traveller != null and not traveller.is_inside_tree():
		traveller.free()
	_world.root.free()
	_world.cleanup()


func test_a_map_set_up_while_the_flag_is_on_shows_no_link_and_holds_the_camera() -> void:
	var maps := _world.maps
	_world.story.set_flag(&"links_off")
	await maps.go_to(&"hub", &"Spawn")
	assert_array(maps.neighbours).is_empty()
	assert_bool(maps.links_off).is_true()
	assert_object(maps.map_at(Vector2(SIDE * 16 + 8, 8))).is_null()
	assert_array([_camera.limit_left, _camera.limit_right]).is_equal([0, SIDE * 16])
	# Off again, the next arrival shows them, the camera free.
	_world.story.clear_flag(&"links_off")
	await maps.go_to(&"harbour", &"Spawn")
	assert_array(maps.neighbours).has_size(1)
	assert_bool(maps.links_off).is_false()
	assert_int(_camera.limit_left).is_equal(-WgCamera.FAR)
	# Back to the title: nothing set up.
	_world.story.set_flag(&"links_off")
	await maps.go_to(&"hub", &"Spawn")
	maps.clear()
	assert_bool(maps.links_off).is_false()


func test_the_flag_turned_on_on_a_map_hides_its_links_from_the_next_crossing() -> void:
	var maps := _world.maps
	await maps.go_to(&"hub", &"Spawn")
	_world.story.set_flag(&"links_off")
	# The maps shown stay until the player crosses.
	assert_array(maps.neighbours).has_size(1)
	assert_bool(maps.links_off).is_false()
	maps.traveller.global_position = Vector2(SIDE * 16 + 8, 8)
	assert_bool(maps.cross()).is_true()
	assert_str(maps.current_id).is_equal("harbour")
	assert_array(maps.neighbours).is_empty()
	assert_bool(maps.links_off).is_true()
	assert_array([_camera.limit_left, _camera.limit_right]).is_equal([SIDE * 16, SIDE * 32])


func test_with_no_flag_named_the_links_always_show() -> void:
	(_world.config.get_config(&"map") as WgMapConfig).links_off_flag = ""
	# Not even a flag named "" on.
	_world.story.set_flag(&"links_off")
	_world.story.set_flag(&"")
	await _world.maps.go_to(&"hub", &"Spawn")
	assert_array(_world.maps.neighbours).has_size(1)
	assert_bool(_world.maps.links_off).is_false()


func test_a_game_loaded_shows_its_map_as_the_flag_it_was_saved_with_says() -> void:
	var maps := _world.maps
	_world.story.set_flag(&"links_off")
	await maps.go_to(&"hub", &"Spawn")
	_world.save.write(1)
	_world.story.clear_flag(&"links_off")
	await maps.go_to(&"harbour", &"Spawn")
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_str(maps.current_id).is_equal("hub")
	assert_array(maps.neighbours).is_empty()
	assert_array([_camera.limit_left, _camera.limit_right]).is_equal([0, SIDE * 16])
	# Saved with it off, loaded while it is on: the save's.
	_world.story.clear_flag(&"links_off")
	_world.save.write(2)
	_world.story.set_flag(&"links_off")
	await maps.go_to(&"harbour", &"Spawn")
	assert_bool(await _world.save.load_game(2)).is_true()
	assert_array(maps.neighbours).has_size(1)
	assert_int(_camera.limit_left).is_equal(-WgCamera.FAR)
