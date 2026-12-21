extends GdUnitTestSuite

# The panorama of a Studio map's tileset (feature 10 ter): its picture copied
# beside the tiles, as it is, and the map's scene drawing it.

const World := preload("res://tests/studio/support/studio_maps_world.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Tilesets 1 (with the panorama `panorama`) and 2 (none); map 1 on
## `tileset`.
func _tilesets(panorama: String, tileset := 1) -> void:
	_store(
		"Tilesets.rxdata",
		[
			null,
			{"class": "RPG::Tileset", "id": 1, "panorama_name": panorama, "panorama_hue": 0},
			{"class": "RPG::Tileset", "id": 2, "panorama_name": "", "panorama_hue": 0},
		]
	)
	_store("Map001.rxdata", {"class": "RPG::Map", "tileset_id": tileset, "events": {}})


func _store(name: String, value: Variant) -> void:
	var file := FileAccess.open(_world.data + name, FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of(value))
	file.close()


func _sky(name: String) -> void:
	var image := Image.create(16, 8, false, Image.FORMAT_RGB8)
	image.fill(Color.SKY_BLUE)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/panoramas")
	image.save_png(_world.sandbox.root + "graphics/panoramas/%s.png" % name)


func test_a_map_s_tileset_s_panorama_is_copied_as_it_is_and_drawn_under_its_tiles() -> void:
	_tilesets("puddle_sky")
	_sky("Puddle_Sky")
	var written := _world.importer.write_textures(["map001"])
	var copy := _world.sandbox.root + "maps/panoramas/puddle_sky.png"
	assert_array(written).contains([copy])
	assert_vector(Vector2(Image.load_from_file(copy).get_size())).is_equal(Vector2(16, 8))
	var map := _world.import_map()
	assert_vector(map.panorama.get_size()).is_equal(Vector2(16, 8))
	assert_array(_world.importer.problems).is_empty()
	# Written once.
	assert_array(_world.importer.write_textures(["map001"])).not_contains([copy])


func test_a_tileset_with_no_panorama_or_none_read_gives_the_map_none() -> void:
	_tilesets("puddle_sky", 2)
	_sky("puddle_sky")
	assert_object(_world.import_map().panorama).is_null()
	assert_array(_world.importer.problems).is_empty()
	_world.root.free()
	_world.cleanup()
	_world = World.new(self)
	_store("Map001.rxdata", {"class": "RPG::Map", "tileset_id": 1, "events": {}})
	assert_object(_world.import_map().panorama).is_null()
	assert_array(_world.importer.problems).is_empty()


func test_a_panorama_without_its_picture_or_tilesets_unread_is_reported() -> void:
	_tilesets("gone")
	assert_object(_world.import_map().panorama).is_null()
	assert_array(_world.importer.problems).is_equal(
		["map 1: no panorama graphics/panoramas/gone.png"]
	)
	_world.root.free()
	_world.cleanup()
	_world = World.new(self)
	_store("Map001.rxdata", {"class": "RPG::Map", "tileset_id": 1, "events": {}})
	var file := FileAccess.open(_world.data + "Tilesets.rxdata", FileAccess.WRITE)
	file.store_string("nothing")
	file.close()
	assert_object(_world.import_map().panorama).is_null()
	assert_array(_world.importer.problems).is_equal(
		["Tilesets.rxdata: not Marshal data 4.8: no panoramas"]
	)
