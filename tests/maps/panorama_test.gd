extends GdUnitTestSuite

# A map's panorama: its picture repeated under all its tiles, over its cells.

const Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const Log := preload("res://addons/wildgrass/core/log/log.gd")
const ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const Maps := preload("res://addons/wildgrass/maps/maps.gd")
const MapPanorama := preload("res://addons/wildgrass/maps/map_panorama.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

var _sandbox: Sandbox
var _build: MapBuilder
var _maps: Maps


func before_test() -> void:
	_sandbox = Sandbox.new()
	_sandbox.use_data_folder()
	_build = MapBuilder.new(_sandbox)
	var logger := Log.new()
	logger.echo = false
	var paths := Paths.new(false)
	var config := ConfigRegistry.new(paths, logger)
	config.register(&"map", WgMapConfig, "map")
	var layer: Node = auto_free(Node.new())
	add_child(layer)
	var screens := ScreenRegistry.new(logger, layer)
	screens.register(&"transition_none", "res://addons/wildgrass/maps/transitions/none.tscn")
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	_maps = Maps.new(paths, logger, config, Hooks.new(), screens, host)
	_maps.traveller = auto_free(Node2D.new())


func after_test() -> void:
	_sandbox.cleanup()


static func _picture() -> Texture2D:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.SKY_BLUE)
	return ImageTexture.create_from_image(image)


func _beach(size: Vector2i, panorama: Texture2D) -> void:
	var beach := _build.map(&"", size)
	beach.panorama = panorama
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.z_index = -1
	beach.add_child(ground)
	MapBuilder.spawn(beach, "Spawn", Vector2(8, 8))
	_build.save("beach", beach)


func test_a_map_s_panorama_repeats_over_its_cells_from_its_corner_under_all_drawn() -> void:
	_beach(Vector2i(3, 2), _picture())
	assert_bool(await _maps.go_to(&"beach", &"Spawn")).is_true()
	var drawn := _maps.current.get_child(0) as Sprite2D
	assert_str(String(drawn.name)).is_equal("Panorama")
	assert_vector(drawn.texture.get_size()).is_equal(Vector2(4, 4))
	assert_bool(drawn.centered).is_false()
	assert_vector(drawn.position).is_equal(Vector2.ZERO)
	assert_bool(drawn.region_enabled).is_true()
	assert_that(drawn.region_rect).is_equal(Rect2(0, 0, 48, 32))
	assert_int(drawn.texture_repeat).is_equal(CanvasItem.TEXTURE_REPEAT_ENABLED)
	# Under the ground and whatever is drawn under it, whatever its parents.
	assert_bool(drawn.z_as_relative).is_false()
	assert_int(drawn.z_index).is_equal(RenderingServer.CANVAS_ITEM_Z_MIN)


func test_the_panorama_covers_the_cells_of_the_map_config_s_tile_size() -> void:
	_sandbox.write_json("config/map.json", {"tile_size": 32})
	_beach(Vector2i(3, 2), _picture())
	await _maps.go_to(&"beach", &"Spawn")
	var drawn := _maps.current.get_node(^"Panorama") as Sprite2D
	assert_that(drawn.region_rect).is_equal(Rect2(0, 0, 96, 64))


func test_a_map_with_no_panorama_or_no_size_draws_none() -> void:
	_beach(Vector2i(3, 2), null)
	await _maps.go_to(&"beach", &"Spawn")
	assert_object(_maps.current.get_node_or_null(^"Panorama")).is_null()
	var sizeless: WgMap = auto_free(WgMap.new())
	sizeless.panorama = _picture()
	assert_object(MapPanorama.add(sizeless, 16)).is_null()
	for size: Vector2i in [Vector2i(2, 0), Vector2i(0, 2)]:
		sizeless.size = size
		assert_object(MapPanorama.add(sizeless, 16)).is_null()
	assert_int(sizeless.get_child_count()).is_equal(0)
