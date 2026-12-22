extends GdUnitTestSuite

# The fog of a Studio map's tileset (feature 48): its picture copied beside
# the tiles, as it is, and the map's scene showing it as the reference
# draws it; RPG Maker's numbers in the engine's units.

const World := preload("res://tests/studio/support/studio_maps_world.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")
const StudioFogs := preload("res://addons/wildgrass/studio/studio_fogs.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Tilesets 1 (with the fog `fog`) and 2 (none); map 1 on `tileset`.
func _tilesets(fog: String, tileset := 1) -> void:
	_store(
		"Tilesets.rxdata",
		[
			null,
			{
				"class": "RPG::Tileset",
				"id": 1,
				"panorama_name": "",
				"fog_name": fog,
				"fog_hue": 120,
				"fog_opacity": 51,
				"fog_blend_type": 1,
				"fog_zoom": 200,
				"fog_sx": 4,
				"fog_sy": -2,
			},
			{"class": "RPG::Tileset", "id": 2, "panorama_name": "", "fog_name": ""},
		]
	)
	_store("Map001.rxdata", {"class": "RPG::Map", "tileset_id": tileset, "events": {}})


func _store(name: String, value: Variant) -> void:
	var file := FileAccess.open(_world.data + name, FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of(value))
	file.close()


func _mist(name: String) -> void:
	var image := Image.create(16, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color.GRAY)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/fogs")
	image.save_png(_world.sandbox.root + "graphics/fogs/%s.png" % name)


func test_a_map_s_tileset_s_fog_is_copied_and_shown_as_the_reference_draws_it() -> void:
	_tilesets("forest_mist")
	_mist("Forest_Mist")

	var written := _world.importer.write_textures(["map001"])
	var copy := _world.sandbox.root + "maps/fogs/forest_mist.png"
	assert_array(written).contains([copy])
	var fog := _world.import_map().fog

	assert_vector(fog.picture.get_size()).is_equal(Vector2(16, 8))
	assert_float(fog.opacity).is_equal_approx(0.2, 0.0001)
	assert_int(fog.blend).is_equal(WgOverlay.Blend.ADD)
	assert_float(fog.zoom).is_equal(2.0)
	# An eighth of a half pixel a frame, 60 frames a second.
	assert_vector(fog.drift).is_equal(Vector2(15, -7.5))
	assert_float(fog.map_speed).is_equal(0.5)
	assert_bool(fog.on_map).is_true()
	assert_object(fog.color).is_equal(Color.WHITE)
	assert_array(_world.importer.problems).is_empty()
	assert_array(_world.importer.write_textures(["map001"])).not_contains([copy])


func test_a_tileset_with_no_fog_gives_the_map_none_a_missing_picture_is_reported() -> void:
	_tilesets("forest_mist", 2)
	_mist("forest_mist")
	assert_object(_world.import_map().fog).is_null()
	assert_array(_world.importer.problems).is_empty()
	_world.root.free()
	_world.cleanup()
	_world = World.new(self)

	_tilesets("gone")
	assert_object(_world.import_map().fog).is_null()
	assert_array(_world.importer.problems).is_equal(["map 1: no fog graphics/fogs/gone.png"])


func test_odd_numbers_are_brought_within_rpg_maker_s() -> void:
	var fog := StudioFogs.fog(null, 300, 5, 0, 0, 0)

	assert_float(fog.opacity).is_equal(1.0)
	assert_int(fog.blend).is_equal(WgOverlay.Blend.NORMAL)
	assert_float(fog.zoom).is_equal(0.01)
	assert_float(StudioFogs.fog(null, -4, 2, 100, 0, 0).opacity).is_equal(0.0)
	assert_int(StudioFogs.fog(null, 0, 2, 100, 0, 0).blend).is_equal(WgOverlay.Blend.SUBTRACT)
	assert_int(StudioFogs.fog(null, 0, -1, 100, 0, 0).blend).is_equal(WgOverlay.Blend.NORMAL)


func test_a_fog_command_s_duration_counts_two_frames_each() -> void:
	assert_float(StudioFogs.seconds(15)).is_equal(0.5)
	assert_float(StudioFogs.seconds(0)).is_equal(0.0)
	assert_float(StudioFogs.seconds(-3)).is_equal(0.0)
