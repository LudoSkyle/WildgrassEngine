extends GdUnitTestSuite

# The GIF reader and its import (feature 21, step 4): GIF files written by
# the tests, read into animations whose frames are drawn whole as the
# reference's reader draws them.

const World := preload("res://tests/support/walking_world.gd")
const Writer := preload("res://tests/support/gif_writer.gd")
const Reader := preload("res://addons/wildgrass/screen/gif_reader.gd")
const RED := Color.RED
const GREEN := Color(0, 1, 0)
const BLUE := Color.BLUE
const WHITE := Color.WHITE
const CLEAR := Color(0, 0, 0, 0)
const TABLE := [RED, GREEN, BLUE, WHITE]

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Each frame of `made`, drawn whole.
static func _frames(made: WgAnimatedPicture) -> Array[Image]:
	var canvas := Image.create_empty(made.size.x, made.size.y, false, Image.FORMAT_RGBA8)
	var drawn: Array[Image] = []
	for index in made.frame_count():
		made.lay(canvas, index)
		drawn.append(canvas.duplicate() as Image)
	return drawn


## The colours of `image`, row by row.
static func _colours(image: Image) -> Array:
	var colours := []
	for y in image.get_height():
		for x in image.get_width():
			colours.append(image.get_pixel(x, y))
	return colours


static func _indices(values: Array) -> PackedByteArray:
	return PackedByteArray(values)


func test_frames_are_drawn_on_the_one_before_their_clear_colour_leaving_it() -> void:
	var bytes := (
		Writer
		. gif(
			Vector2i(3, 2),
			TABLE,
			[
				{"rect": Rect2i(0, 0, 3, 2), "indices": _indices([0, 1, 2, 3, 0, 1]), "delay": 2},
				{"rect": Rect2i(1, 1, 2, 1), "indices": _indices([3, 2]), "transparent": 2},
			]
		)
	)
	var made := Reader.read(bytes)
	assert_that(made.size).is_equal(Vector2i(3, 2))
	assert_array(made.seconds).is_equal(PackedFloat64Array([0.02, 0.0]))
	var frames := _frames(made)
	assert_array(_colours(frames[0])).is_equal([RED, GREEN, BLUE, WHITE, RED, GREEN])
	assert_array(_colours(frames[1])).is_equal([RED, GREEN, BLUE, WHITE, WHITE, GREEN])


func test_a_frame_with_no_control_block_shows_a_second_and_its_own_colours() -> void:
	var bytes := (
		Writer
		. gif(
			Vector2i(2, 1),
			TABLE,
			[
				{"rect": Rect2i(0, 0, 2, 1), "indices": _indices([0, 1]), "delay": 5},
				{"rect": Rect2i(0, 0, 2, 1), "indices": _indices([0, 1]), "table": [WHITE, BLUE]},
				{"rect": Rect2i(0, 0, 2, 1), "indices": _indices([1, 0])},
			]
		)
	)
	var made := Reader.read(bytes)
	assert_array(made.seconds).is_equal(PackedFloat64Array([0.05, 1.0, 1.0]))
	var frames := _frames(made)
	assert_array(_colours(frames[1])).is_equal([WHITE, BLUE])
	assert_array(_colours(frames[2])).is_equal([GREEN, RED])


func test_a_frame_cleared_gives_its_part_back_clear_or_in_the_background_colour() -> void:
	var whole := Rect2i(0, 0, 2, 1)
	var bytes := (
		Writer
		. gif(
			Vector2i(2, 1),
			TABLE,
			[
				{"rect": whole, "indices": _indices([0, 0])},
				{"rect": Rect2i(1, 0, 1, 1), "indices": _indices([1]), "disposal": 2},
				{"rect": Rect2i(0, 0, 1, 1), "indices": _indices([3])},
				{"rect": whole, "indices": _indices([2, 2]), "disposal": 2, "transparent": 3},
				{"rect": Rect2i(0, 0, 1, 1), "indices": _indices([0])},
			],
			2
		)
	)
	var frames := _frames(Reader.read(bytes))
	assert_array(_colours(frames[2])).is_equal([WHITE, BLUE])
	assert_array(_colours(frames[4])).is_equal([RED, CLEAR])


func test_a_frame_put_back_leaves_the_picture_as_it_was_before_it() -> void:
	var whole := Rect2i(0, 0, 2, 1)
	var bytes := (
		Writer
		. gif(
			Vector2i(2, 1),
			TABLE,
			[
				{"rect": Rect2i(0, 0, 1, 1), "indices": _indices([0]), "disposal": 3},
				{"rect": Rect2i(1, 0, 1, 1), "indices": _indices([1])},
				{"rect": whole, "indices": _indices([2, 2]), "disposal": 4},
				{"rect": Rect2i(0, 0, 1, 1), "indices": _indices([3]), "disposal": 3},
				{"rect": Rect2i(1, 0, 1, 1), "indices": _indices([3])},
			]
		)
	)
	var frames := _frames(Reader.read(bytes))
	assert_array(_colours(frames[1])).is_equal([CLEAR, GREEN])
	assert_array(_colours(frames[3])).is_equal([WHITE, GREEN])
	assert_array(_colours(frames[4])).is_equal([CLEAR, WHITE])


func test_an_interlaced_frame_s_rows_land_by_the_four_passes() -> void:
	# Rows in the file's order: every eighth, every eighth from 4, every
	# fourth from 2, then the odd ones.
	for order: Array in [[0, 8, 4, 2, 6, 1, 3, 5, 7, 9], [0, 8, 4, 2, 6, 10, 1, 3, 5, 7, 9]]:
		var height := order.size()
		var indices := PackedByteArray()
		for row: int in order:
			indices.append(row % 4)
		var bytes := Writer.gif(
			Vector2i(1, height),
			TABLE,
			[{"rect": Rect2i(0, 0, 1, height), "indices": indices, "interlaced": true}]
		)
		var shown := _colours(_frames(Reader.read(bytes))[0])
		var wanted := []
		for row in height:
			wanted.append(TABLE[row % 4])
		assert_array(shown).is_equal(wanted)


func test_with_no_table_black_white_and_the_rest_clear() -> void:
	var bytes := Writer.gif(
		Vector2i(3, 1), [], [{"rect": Rect2i(0, 0, 3, 1), "indices": _indices([0, 1, 2])}]
	)
	assert_array(_colours(_frames(Reader.read(bytes))[0])).is_equal([Color.BLACK, WHITE, CLEAR])


func test_a_screen_given_wrong_takes_the_frames_extent() -> void:
	var frame := {"rect": Rect2i(1, 2, 2, 1), "indices": _indices([0, 1])}
	for screen: Vector2i in [
		Vector2i(640, 480),
		Vector2i(640, 512),
		Vector2i(800, 600),
		Vector2i(1024, 768),
		Vector2i(1280, 1024),
		Vector2i(1600, 1200),
		Vector2i(0, 5),
		Vector2i(5, 0),
		Vector2i(2049, 2),
		Vector2i(2, 2049),
	]:
		assert_that(Reader.read(Writer.gif(screen, TABLE, [frame])).size).is_equal(Vector2i(3, 3))
	assert_that(Reader.read(Writer.gif(Vector2i(2, 4), TABLE, [frame])).size).is_equal(
		Vector2i(3, 4)
	)
	assert_that(Reader.read(Writer.gif(Vector2i(2048, 4), TABLE, [frame])).size).is_equal(
		Vector2i(2048, 4)
	)


func test_codes_widen_up_to_twelve_bits_and_the_table_stops_full() -> void:
	var noise := RandomNumberGenerator.new()
	noise.seed = 7
	var indices := PackedByteArray()
	for _pixel in 160 * 160:
		indices.append(noise.randi_range(0, 3))
	# A long run: a code read as it is being made.
	for _pixel in 40:
		indices.append(1)
	var area := Vector2i(160, 161)
	indices.resize(area.x * area.y)
	var bytes := Writer.gif(
		area, TABLE, [{"rect": Rect2i(Vector2i.ZERO, area), "indices": indices}]
	)
	var shown := _frames(Reader.read(bytes))[0].get_data()
	var wanted := PackedByteArray()
	for index in indices:
		wanted.append_array([TABLE[index].r8, TABLE[index].g8, TABLE[index].b8, 255])
	assert_bool(shown == wanted).is_true()


func test_a_clear_code_starts_the_table_again() -> void:
	var indices := _indices([0, 1, 2, 3, 0, 1, 2, 3, 3, 3, 3, 3])
	var data := Writer.compressed(indices, 2, 6)
	var bytes := Writer.gif(
		Vector2i(12, 1), TABLE, [{"rect": Rect2i(0, 0, 12, 1), "indices": indices, "data": data}]
	)
	var shown := _colours(_frames(Reader.read(bytes))[0])
	var wanted := []
	for index in indices:
		wanted.append(TABLE[index])
	assert_array(shown).is_equal(wanted)


func test_data_ending_early_or_wrong_leaves_the_rest_as_it_was() -> void:
	var rect := Rect2i(0, 0, 4, 1)
	# An end code after two pixels, codes after it.
	var ended := Writer.packed(
		PackedInt32Array([4, 0, 1, 5, 2, 2]), PackedInt32Array([3, 3, 3, 3, 3, 3])
	)
	# A code past the table: the frame stops there.
	var wrong := Writer.packed(PackedInt32Array([4, 2, 7, 1]), PackedInt32Array([3, 3, 3, 3]))
	# Data cut in the middle of a code.
	var cut := Writer.packed(PackedInt32Array([4, 3, 3]), PackedInt32Array([3, 3, 3])).slice(0, 1)
	# A first code that is not yet made.
	var unmade := Writer.packed(PackedInt32Array([4, 6]), PackedInt32Array([3, 3]))
	var frames := []
	for data: PackedByteArray in [ended, wrong, cut, unmade]:
		frames.append({"rect": rect, "indices": PackedByteArray(), "data": data})
	frames.append({"rect": rect, "indices": _indices([3, 3, 3, 3]), "minimum": 0})
	frames.append({"rect": rect, "indices": _indices([3, 3, 3, 3]), "minimum": 12})
	var drawn := _frames(Reader.read(Writer.gif(Vector2i(4, 1), TABLE, frames)))
	assert_array(_colours(drawn[0])).is_equal([RED, GREEN, CLEAR, CLEAR])
	assert_array(_colours(drawn[1])).is_equal([BLUE, GREEN, CLEAR, CLEAR])
	assert_array(_colours(drawn[2])).is_equal([WHITE, GREEN, CLEAR, CLEAR])
	assert_array(_colours(drawn[3])).is_equal([WHITE, GREEN, CLEAR, CLEAR])
	assert_array(_colours(drawn[5])).is_equal([WHITE, GREEN, CLEAR, CLEAR])


func test_a_last_run_longer_than_the_frame_stops_at_its_end() -> void:
	# 1, 1, 0, then the code for 1 1: one pixel too many.
	var data := Writer.packed(PackedInt32Array([4, 1, 1, 0, 6]), PackedInt32Array([3, 3, 3, 3, 4]))
	var frame := {"rect": Rect2i(0, 0, 4, 1), "indices": PackedByteArray(), "data": data}
	var drawn := _frames(Reader.read(Writer.gif(Vector2i(4, 1), TABLE, [frame])))
	assert_array(_colours(drawn[0])).is_equal([GREEN, GREEN, RED, GREEN])


func test_a_block_of_no_known_kind_ends_the_frames() -> void:
	var frame := {"rect": Rect2i(0, 0, 2, 1), "indices": _indices([0, 1])}
	var two := Writer.gif(Vector2i(2, 1), TABLE, [frame, frame])
	var one := Writer.gif(Vector2i(2, 1), TABLE, [frame])
	var second := two.slice(one.size() - 1)
	var unknown := one.slice(0, one.size() - 1) + PackedByteArray([0x99]) + second
	assert_int(Reader.read(two).frame_count()).is_equal(2)
	assert_int(Reader.read(unknown).frame_count()).is_equal(1)


func test_what_is_not_a_gif_with_a_frame_reads_as_nothing() -> void:
	assert_object(Reader.read(PackedByteArray())).is_null()
	assert_object(Reader.read("PNG89a1234567890".to_ascii_buffer())).is_null()
	assert_object(Reader.read(Writer.gif(Vector2i(2, 2), TABLE, []))).is_null()
	var shown := Writer.gif(
		Vector2i(2, 1), TABLE, [{"rect": Rect2i(0, 0, 2, 1), "indices": _indices([0, 1])}]
	)
	assert_object(Reader.read(shown)).is_not_null()
	shown[2] = "X".unicode_at(0)
	assert_object(Reader.read(shown)).is_null()
	var frame := Writer.gif(
		Vector2i(2, 1),
		TABLE,
		[{"rect": Rect2i(0, 0, 2, 1), "indices": _indices([0, 1]), "table": [WHITE, BLUE]}]
	)
	# Past the header (13 bytes), the table (12) and the loop block (19): the
	# frame's block (10), its table (6), its data.
	assert_object(Reader.read(frame.slice(0, 44 + 8))).is_null()
	assert_object(Reader.read(frame.slice(0, 44 + 16))).is_null()
	assert_object(Reader.read(frame.slice(0, 44) + PackedByteArray([0x99, 0, 0, 0]))).is_null()
	# A block begun at the very end, after a frame.
	var ended := frame.slice(0, frame.size() - 1) + PackedByteArray([0x21])
	assert_int(Reader.read(ended).frame_count()).is_equal(1)


func test_imported_a_gif_is_an_animated_picture() -> void:
	var source := _world.sandbox.root + "spin.gif"
	var file := FileAccess.open(source, FileAccess.WRITE)
	file.store_buffer(
		Writer.gif(
			Vector2i(2, 1), TABLE, [{"rect": Rect2i(0, 0, 2, 1), "indices": _indices([0, 1])}]
		)
	)
	file.close()
	var saved := _world.sandbox.root + "spin.res"
	assert_int(Reader.save(source, saved)).is_equal(OK)
	var made := load(saved) as WgAnimatedPicture
	assert_array([made.size, made.frame_count()]).is_equal([Vector2i(2, 1), 1])
	var broken := _world.sandbox.root + "broken.gif"
	FileAccess.open(broken, FileAccess.WRITE).store_string("GIF")
	assert_int(Reader.save(broken, saved)).is_equal(ERR_FILE_CORRUPT)
