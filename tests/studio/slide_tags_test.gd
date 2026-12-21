extends GdUnitTestSuite

# Studio's tags that move a walker on, on the tiny Studio project of the map
# tests: the Rocket hideout's arrows and the stop, the side slopes; and its
# height tags.

const World := preload("res://tests/studio/support/studio_maps_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The data of system tag `tag` in the imported tile set.
func _tag(tag: int) -> TileData:
	var tile_set := _world.importer.tile_set()
	var tags := (
		tile_set.get_source(tile_set.get_meta(&"studio_sources")["systemtags.tsx"])
		as TileSetAtlasSource
	)
	var index := tag - 384
	var columns := tags.get_atlas_grid_size().x
	return tags.get_tile_data(Vector2i(index % columns, index / columns), 0)


func test_the_arrow_tags_send_their_way_the_last_four_turning_and_the_stop_stops() -> void:
	_world.import_map()
	var ways: Array = [432, 433, 434, 435, 436, 437, 438, 439, 401].map(
		func(tag: int) -> Vector2i: return _tag(tag).get_custom_data("arrow")
	)
	(
		assert_array(ways)
		. is_equal(
			[
				Vector2i.LEFT,
				Vector2i.DOWN,
				Vector2i.UP,
				Vector2i.RIGHT,
				Vector2i.LEFT,
				Vector2i.DOWN,
				Vector2i.UP,
				Vector2i.RIGHT,
				Vector2i.ZERO,
			]
		)
	)
	var turns: Array = [432, 435, 436, 439, 401].map(
		func(tag: int) -> bool: return _tag(tag).get_custom_data("arrow_turns")
	)
	assert_array(turns).is_equal([false, false, true, true, false])
	var stops: Array = [401, 432, 385].map(
		func(tag: int) -> bool: return _tag(tag).get_custom_data("slide_stop")
	)
	assert_array(stops).is_equal([true, false, false])


func test_the_side_slope_tags_rise_left_and_right() -> void:
	_world.import_map()
	var ways: Array = [415, 423, 417, 385].map(
		func(tag: int) -> Vector2i: return _tag(tag).get_custom_data("side_slope")
	)
	assert_array(ways).is_equal([Vector2i.LEFT, Vector2i.RIGHT, Vector2i.ZERO, Vector2i.ZERO])


func test_the_height_tags_give_a_walker_their_height_0_and_1_its_level_s() -> void:
	_world.import_map()
	var heights: Array = [424, 425, 426, 430, 402, 385].map(
		func(tag: int) -> int: return _tag(tag).get_custom_data("height")
	)
	assert_array(heights).is_equal([1, 1, 2, 6, 0, 0])
