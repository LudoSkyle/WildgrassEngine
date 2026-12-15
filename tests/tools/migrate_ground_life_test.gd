extends GdUnitTestSuite

# The migration from the former footprints and tall grass (feature 36): a
# TileSet's data turned into the particles of the ground.

const Migrate := preload("res://tools/migrate_ground_life.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")

const SAND := Vector2i(0, 0)
const TUFT := Vector2i(1, 0)
const PARTING := Vector2i(2, 0)
const PARTED := Vector2i(3, 0)
const ROCK := Vector2i(4, 0)
const REED := Vector2i(5, 0)

var _sandbox: Sandbox
var _tiles: TileSet
var _source: TileSetAtlasSource


func before_test() -> void:
	_sandbox = Sandbox.new()
	_tiles = TileSet.new()
	for data: Array in [
		["footprints", TYPE_BOOL], ["front_source", TYPE_INT], ["rustle", TYPE_ARRAY]
	]:
		_tiles.add_custom_data_layer()
		var index := _tiles.get_custom_data_layers_count() - 1
		_tiles.set_custom_data_layer_name(index, data[0])
		_tiles.set_custom_data_layer_type(index, data[1])
	_source = TileSetAtlasSource.new()
	_source.texture = ImageTexture.create_from_image(
		Image.create(96, 16, false, Image.FORMAT_RGBA8)
	)
	_source.texture_region_size = Vector2i(16, 16)
	for coords: Vector2i in [SAND, TUFT, PARTING, PARTED, ROCK, REED]:
		_source.create_tile(coords)
	_tiles.add_source(_source, 0)
	_tile(SAND).set_custom_data("footprints", true)
	_tile(TUFT).set_custom_data("front_source", 9)
	_tile(TUFT).set_custom_data("rustle", [PARTING, PARTED, PARTED, PARTING])
	_tile(REED).set_custom_data("front_source", 13)


func after_test() -> void:
	DirAccess.remove_absolute(_sandbox.root)


func _tile(coords: Vector2i) -> TileData:
	return _source.get_tile_data(coords, 0)


func test_sand_names_the_eight_prints_left_on_foot() -> void:
	Migrate.migrate(_tiles, {}, _sandbox.root)
	var names := PackedStringArray(_tile(SAND).get_custom_data("step_particle"))
	assert_int(names.size()).is_equal(8)
	assert_array(Array(names.slice(0, 2)) + Array(names.slice(6, 8))).is_equal(
		["footprint_down_0", "footprint_down_1", "footprint_up_0", "footprint_up_1"]
	)
	(
		assert_array(
			[
				_tile(SAND).get_custom_data("step_print"),
				_tile(SAND).get_custom_data("no_bike_particle")
			]
		)
		. is_equal([true, true])
	)
	# No config of its own: the engine's prints, none written.
	assert_bool(FileAccess.file_exists(_sandbox.root + "footprint_down_0.tres")).is_false()


func test_a_tuft_and_the_tiles_it_turns_through_name_its_grass_each_strip_its_own() -> void:
	var report := Migrate.migrate(_tiles, {}, _sandbox.root)
	for coords: Vector2i in [TUFT, PARTING, PARTED]:
		assert_array(Array(_tile(coords).get_custom_data("step_particle"))).is_equal(["tall_grass"])
	assert_array(Array(_tile(REED).get_custom_data("step_particle"))).is_equal(["tall_grass_2"])
	assert_array(Array(report)).contains(["1 tiles of prints, 2 of tall grass"])
	var grass := load(_sandbox.root + "tall_grass.tres") as WgParticle
	var first: Dictionary = grass.enter.actions[0]
	assert_array([first["wait"], first["tile"], first["z"]]).is_equal([7, {"source": 9}, 2.0])
	var turns: Array = []
	for action: Variant in grass.enter.actions:
		if action is Dictionary and (action as Dictionary).has("ground_tile"):
			turns.append(action["ground_tile"])
	assert_array(turns).is_equal(
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i.ZERO]
	)
	assert_int(grass.enter.ticks).is_equal(18)
	assert_int(grass.leave.ticks).is_equal(15)
	var reed := load(_sandbox.root + "tall_grass_2.tres") as WgParticle
	assert_that(reed.stay.actions[0]["tile"]).is_equal({"source": 13})


func test_every_tile_decides_its_ground_and_the_former_data_go() -> void:
	Migrate.migrate(_tiles, {}, _sandbox.root)
	assert_array(Array(_tile(ROCK).get_custom_data("decides"))).is_equal(
		["step_particle", "step_print", "no_bike_particle"]
	)
	for data_name: String in ["footprints", "front_source", "rustle"]:
		assert_bool(_tiles.has_custom_data_layer_by_name(data_name)).is_false()
	Migrate.migrate(_tiles, {}, _sandbox.root)
	assert_int(PackedStringArray(_tile(ROCK).get_custom_data("decides")).size()).is_equal(3)


func test_a_config_of_its_own_makes_the_game_s_prints_from_its_picture() -> void:
	var sheet := Image.create(64, 8, false, Image.FORMAT_RGBA8)
	for cell in 8:
		sheet.fill_rect(Rect2i(cell * 8, 0, 8, 8), Color8(cell * 30 + 10, 0, 0))
	var path := _sandbox.root + "footprints.png"
	sheet.save_png(path)
	Migrate.migrate(_tiles, {"texture": path, "life_seconds": 2.0, "darkness": 0.5}, _sandbox.root)
	var down := load(_sandbox.root + "footprint_down_0.tres") as WgParticle
	assert_int(down.leave.ticks).is_equal(120)
	var first: Dictionary = down.leave.actions[0]
	assert_that(first["color"]).is_equal(Color(0, 0, 0, 0.5))
	assert_that(first["place"]).is_equal(&"ground")
	# Down: its two cells, 0 and 1, one foot each side of the cell's centre,
	# 16 px into a picture twice a cell.
	var picture := (first["texture"] as Texture2D).get_image()
	assert_int(picture.get_pixel(11, 16).r8).is_equal(10)
	assert_int(picture.get_pixel(20, 24).r8).is_equal(40)
	# Faded over its second half, in ticks.
	assert_that(down.leave.actions[59]).is_null()
	assert_int(down.leave.actions[66]["opacity"]).is_equal(229)
	assert_int(down.leave.actions[90]["opacity"]).is_equal(128)
