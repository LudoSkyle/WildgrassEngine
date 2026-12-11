extends GdUnitTestSuite

# Animated pictures (feature 21, step 4): the frames kept as the parts that
# change, the reference's clock on the screen, the loop held, the save, and
# the view laying the parts on one texture. The frames expected tick by tick
# come from the reference's clock, run outside the engine.

const World := preload("res://tests/support/walking_world.gd")
const Screen := preload("res://addons/wildgrass/screen/screen.gd")
const ScreenView := preload("res://addons/wildgrass/screen/screen_view.gd")
const TICK := 1.0 / 60.0
## Frames 2 or 3 hundredths, the last 30: as the sample's starter choice.
const SAMPLE_DELAYS := [0.03, 0.02, 0.03, 0.3]
const SAMPLE_FRAMES := [
	0,
	0,
	1,
	1,
	2,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	0,
	0,
	1,
	2,
	2,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	0,
	0,
	1,
	2,
	2,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3,
	3
]
## 5 hundredths: three ticks of 1000 / 60 would reach them, the reference's
## three ticks do not.
const FIVE_FRAMES := [
	0, 0, 0, 0, 1, 1, 1, 0, 0, 0, 1, 1, 1, 0, 0, 0, 1, 1, 1, 0, 0, 0, 1, 1, 1, 0, 0, 0, 1, 1
]

var _world: World
var _screen: Screen


func before_test() -> void:
	_world = World.new(self)
	_screen = Screen.new(_world.logger, _world.config)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A picture of `size`, all `color`.
static func _image(color: Color, size := Vector2i(6, 4)) -> Image:
	var made := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	made.fill(color)
	return made


## An animation of 2×2 frames, each its own grey, frame `i` shown `delays[i]`.
static func _animation(delays: Array) -> WgAnimatedPicture:
	var frames: Array[Image] = []
	for index in delays.size():
		frames.append(_image(Color(index / 10.0, 0, 0), Vector2i(2, 2)))
	return WgAnimatedPicture.from_frames(frames, PackedFloat64Array(delays))


## `value`, `count` times.
static func _times(value: int, count: int) -> Array:
	var made := []
	made.resize(count)
	made.fill(value)
	return made


## The frame picture `number` shows after each of `ticks` ticks.
func _played(ticks: int, number := 2) -> Array:
	var frames := []
	for _tick in ticks:
		_screen.advance(TICK)
		frames.append(_screen.picture(number)["frame"])
	return frames


func test_each_frame_keeps_the_part_changed_since_the_one_before() -> void:
	var first := _image(Color.RED)
	var second := first.duplicate() as Image
	second.set_pixel(5, 3, Color.BLUE)
	var third := second.duplicate() as Image
	third.set_pixel(1, 1, Color(0, 1, 0, 0))
	third.set_pixel(2, 2, Color.WHITE)
	var corner := third.duplicate() as Image
	corner.set_pixel(0, 0, Color.BLACK)
	var frames: Array[Image] = [first, second, third, third.duplicate(), corner]
	var made := WgAnimatedPicture.from_frames(frames, PackedFloat64Array([1, 2, 3, 4, 5]))
	assert_that(made.size).is_equal(Vector2i(6, 4))
	assert_array(made.rects).is_equal(
		[Rect2i(0, 0, 6, 4), Rect2i(5, 3, 1, 1), Rect2i(1, 1, 2, 2), Rect2i(), Rect2i(0, 0, 1, 1)]
	)
	assert_bool(made.parts[3].is_empty()).is_true()
	# Laid over: changes all opaque; replaced: one to a clear pixel.
	assert_array(made.overlays).is_equal(PackedByteArray([0, 1, 0, 0, 1]))
	assert_int(made.frame_count()).is_equal(5)
	var canvas := _image(Color(0, 0, 0, 0))
	for index in frames.size():
		made.lay(canvas, index)
		assert_bool(canvas.get_data() == frames[index].get_data()).is_true()


func test_a_part_laid_over_keeps_only_the_pixels_that_changed() -> void:
	var first := _image(Color.RED)
	var second := first.duplicate() as Image
	second.set_pixel(0, 0, Color.BLUE)
	second.set_pixel(2, 0, Color.BLUE)
	var frames: Array[Image] = [first, second]
	var made := WgAnimatedPicture.from_frames(frames, PackedFloat64Array([1, 1]))
	assert_that(made.rects[1]).is_equal(Rect2i(0, 0, 3, 1))
	var part := Image.new()
	part.load_webp_from_buffer(made.parts[1])
	part.convert(Image.FORMAT_RGBA8)
	assert_array([part.get_pixel(0, 0), part.get_pixel(1, 0)]).is_equal(
		[Color.BLUE, Color(0, 0, 0, 0)]
	)


func test_a_frame_laid_replaces_what_was_there_its_clear_pixels_too() -> void:
	var frames: Array[Image] = [
		_image(Color.WHITE, Vector2i(2, 2)), _image(Color(0, 0, 0, 0), Vector2i(2, 2))
	]
	var made := WgAnimatedPicture.from_frames(frames, PackedFloat64Array([1, 1]))
	var canvas := _image(Color.WHITE, Vector2i(2, 2))
	made.lay(canvas, 1)
	assert_that(canvas.get_pixel(1, 1)).is_equal(Color(0, 0, 0, 0))
	made.lay(canvas, 0)
	assert_that(canvas.get_pixel(1, 1)).is_equal(Color.WHITE)


func test_frames_of_another_size_or_count_or_none_make_no_animation() -> void:
	var frame := _image(Color.RED)
	var none: Array[Image] = []
	var one: Array[Image] = [frame]
	var taller: Array[Image] = [frame, _image(Color.RED, Vector2i(6, 5))]
	var blank: Array[Image] = [frame, Image.new()]
	var lost: Array[Image] = [frame, null]
	var twice := PackedFloat64Array([1, 1])
	assert_object(WgAnimatedPicture.from_frames(none, PackedFloat64Array())).is_null()
	assert_object(WgAnimatedPicture.from_frames(one, twice)).is_null()
	assert_object(WgAnimatedPicture.from_frames(taller, twice)).is_null()
	assert_object(WgAnimatedPicture.from_frames(blank, twice)).is_null()
	assert_object(WgAnimatedPicture.from_frames(lost, twice)).is_null()
	var shown := WgAnimatedPicture.from_frames(one, PackedFloat64Array([1]))
	shown.seconds = PackedFloat64Array()
	assert_int(shown.frame_count()).is_equal(0)
	shown.seconds = PackedFloat64Array([1])
	shown.size = Vector2i(6, 0)
	assert_int(shown.frame_count()).is_equal(0)
	shown.size = Vector2i(0, 4)
	assert_int(shown.frame_count()).is_equal(0)


func test_a_frame_s_time_is_counted_in_thousandths_as_the_reference() -> void:
	var made := _animation([0.03, 1.0, 0.0])
	assert_array([made.milliseconds(0), made.milliseconds(1), made.milliseconds(2)]).is_equal(
		[30.0, 1000.0, 0.0]
	)


func test_frames_follow_the_reference_s_clock_tick_by_tick() -> void:
	_screen.show_picture(2, _animation(SAMPLE_DELAYS))
	assert_array(_played(60)).is_equal(SAMPLE_FRAMES)
	_screen.show_picture(2, _animation([0.05, 0.05]))
	assert_array(_played(30)).is_equal(FIVE_FRAMES)
	_screen.show_picture(2, _animation([0.0, 0.0, 0.05]))
	assert_array(_played(12)).is_equal([0, 1, 2, 2, 0, 1, 2, 0, 1, 2, 0, 1])
	_screen.show_picture(2, _animation([0.1]))
	assert_array(_played(3)).is_equal([0, 0, 0])
	# After 21 ticks the reference counts 350 ms exactly: a frame of 350 ms,
	# its time given with a float's error (7 × 50 ms), is left at the next.
	_screen.show_picture(2, _animation([7 * 0.05, 0.35]))
	assert_array(_played(22)).is_equal(_times(0, 21) + [1])
	var warned := func(line: String) -> bool: return line.contains("shows nothing")
	assert_bool(_world.logged.any(warned)).is_false()


func test_shown_again_it_starts_from_its_first_frame() -> void:
	var played := _animation(SAMPLE_DELAYS)
	_screen.show_picture(2, played)
	_played(10)
	_screen.show_picture(2, played)
	assert_array(_played(60)).is_equal(SAMPLE_FRAMES)


func test_done_on_the_last_frame_and_for_a_still_picture_or_none() -> void:
	assert_bool(_screen.picture_done(2)).is_true()
	_screen.show_picture(2, ImageTexture.create_from_image(_image(Color.RED)))
	assert_bool(_screen.picture_done(2)).is_true()
	_screen.show_picture(2, _animation(SAMPLE_DELAYS))
	var done := []
	for _tick in 7:
		done.append(_screen.picture_done(2))
		_screen.advance(TICK)
	assert_array(done).is_equal([false, false, false, false, false, false, true])
	_screen.show_picture(3, _animation([0.1]))
	assert_bool(_screen.picture_done(3)).is_true()
	assert_bool(_screen.picture_done(51)).is_true()
	var warned := func(line: String) -> bool: return line.contains("no picture numbered 51")
	assert_bool(_world.logged.any(warned)).is_true()


func test_a_loop_held_stays_on_the_last_frame_for_its_number_until_let_go() -> void:
	_screen.set_picture_looping(2, false)
	assert_bool(_screen.is_picture_looping(2)).is_false()
	assert_bool(_screen.is_picture_looping(3)).is_true()
	_screen.show_picture(2, _animation(SAMPLE_DELAYS))
	assert_array(_played(40)).is_equal([0, 0, 1, 1, 2] + _times(3, 35))
	_screen.step_picture(2)
	assert_int(_screen.picture(2)["frame"]).is_equal(3)
	_screen.erase_picture(2)
	_screen.show_picture(2, _animation(SAMPLE_DELAYS))
	assert_array(_played(12)).is_equal([0, 0, 1, 1, 2, 3, 3, 3, 3, 3, 3, 3])
	_screen.set_picture_looping(2, true)
	# Its time stood still while held: frame 3 shows its 300 ms from there.
	assert_array(_played(20)).is_equal(_times(3, 17) + [0, 0, 1])
	_screen.set_picture_looping(2, false)
	_screen.set_picture_looping(60, false)
	var warned := func(line: String) -> bool: return line.contains("no picture numbered 60")
	assert_bool(_world.logged.any(warned)).is_true()
	_screen.reset()
	assert_bool(_screen.is_picture_looping(2)).is_true()


func test_a_step_moves_the_clock_one_tick_at_once() -> void:
	_screen.show_picture(2, _animation([0.05, 0.05]))
	_screen.step_picture(2)
	assert_array(_played(9)).is_equal(FIVE_FRAMES.slice(1, 10))
	_screen.step_picture(4)
	_screen.step_picture(0)
	assert_array(_screen.picture_numbers()).is_equal([2])


func test_an_animation_with_no_frame_shows_nothing() -> void:
	_screen.show_picture(2, WgAnimatedPicture.new())
	assert_object(_screen.picture(2)["animation"]).is_null()
	assert_bool(_screen.picture_done(2)).is_true()
	var warned := func(line: String) -> bool: return line.contains("picture 2 shows nothing")
	assert_bool(_world.logged.any(warned)).is_true()


func test_kept_by_the_save_with_its_frame_its_time_and_the_loops_held() -> void:
	var path := _world.sandbox.root + "played.res"
	ResourceSaver.save(_animation(SAMPLE_DELAYS), path)
	_screen.show_picture(2, load(path))
	_screen.set_picture_looping(5, false)
	_played(3)
	var saved: Variant = JSON.parse_string(JSON.stringify(_screen.state()))
	var back := Screen.new(_world.logger, _world.config)
	back.restore(saved)
	assert_str((back.picture(2)["animation"] as Resource).resource_path).is_equal(path)
	assert_bool(back.is_picture_looping(5)).is_false()
	assert_bool(back.is_picture_looping(2)).is_true()
	var frames := []
	for _tick in 57:
		back.advance(TICK)
		frames.append(back.picture(2)["frame"])
	assert_array(frames).is_equal(SAMPLE_FRAMES.slice(3))
	back.restore({"held": [5, 51, "x"]})
	assert_array([back.is_picture_looping(5), back.is_picture_looping(51)]).is_equal([false, true])


func test_a_picture_saved_before_or_beyond_its_frames_starts_from_the_first() -> void:
	var path := _world.sandbox.root + "played.res"
	ResourceSaver.save(_animation(SAMPLE_DELAYS), path)
	var texture := _world.sandbox.root + "still.png"
	_image(Color.RED).save_png(texture)
	var shown_texture := ImageTexture.create_from_image(_image(Color.RED))
	shown_texture.take_over_path(texture)
	_screen.show_picture(1, shown_texture, {"position": Vector2(3, 4)})
	for number: int in [2, 3, 4]:
		_screen.show_picture(number, load(path))
	var saved := _screen.state()
	var pictures: Dictionary = saved["pictures"]
	# Saved before pictures played.
	var old: Dictionary = pictures["1"]
	for key: String in ["animation", "frame", "counter"]:
		old.erase(key)
	var beyond: Dictionary = pictures["2"]
	beyond.merge({"frame": "4", "counter": "5.0"}, true)
	var below: Dictionary = pictures["3"]
	below.merge({"frame": "-1", "counter": '"x"'}, true)
	var lost: Dictionary = pictures["4"]
	lost["animation"] = "res://none.res"
	_screen.restore(saved)
	var shown := _screen.picture(1)
	(
		assert_array([shown["animation"], shown["frame"], shown["counter"], shown["position"]])
		. is_equal([null, 0, 0.0, Vector2(3, 4)])
	)
	assert_array([_screen.picture(2)["frame"], _screen.picture(2)["counter"]]).is_equal([0, 5.0])
	assert_array([_screen.picture(3)["frame"], _screen.picture(3)["counter"]]).is_equal([0, 0.0])
	assert_object(_screen.picture(4)["animation"]).is_null()
	_screen.advance(TICK)
	assert_int(_screen.picture(1)["frame"]).is_equal(0)


func test_the_view_lays_each_frame_s_part_on_one_texture() -> void:
	var view := ScreenView.new(_screen)
	_world.root.add_child(view)
	var frames: Array[Image] = []
	for index in 4:
		var frame := _image(Color.RED)
		frame.set_pixel(index, index % 4, Color.BLUE)
		frames.append(frame)
	var played := WgAnimatedPicture.from_frames(frames, PackedFloat64Array(SAMPLE_DELAYS))
	_screen.show_picture(2, played)
	view.draw()
	var sprite := view.get_node("Pictures/Pictures/Picture2") as Sprite2D
	var texture := sprite.texture as ImageTexture
	assert_that(texture.get_size()).is_equal(Vector2(6, 4))
	var drawn := []
	for frame: int in [0, 1, 3, 0, 2, 3]:
		_screen.picture(2)["frame"] = frame
		view.draw()
		drawn.append(view._playing[2].canvas.get_data() == frames[frame].get_data())
	assert_array(drawn).is_equal([true, true, true, true, true, true])
	assert_object(sprite.texture).is_same(texture)
	_screen.show_picture(2, _animation([0.1]))
	view.draw()
	assert_object(sprite.texture).is_not_same(texture)
	assert_that(sprite.texture.get_size()).is_equal(Vector2(2, 2))
	_screen.show_picture(2, ImageTexture.create_from_image(_image(Color.RED)))
	view.draw()
	assert_bool(view._playing.has(2)).is_false()
	_screen.show_picture(3, played)
	view.draw()
	_screen.erase_picture(3)
	view.draw()
	assert_bool(view._playing.has(3)).is_false()


func test_a_still_picture_shown_over_an_animation_replaces_it() -> void:
	var view := ScreenView.new(_screen)
	_world.root.add_child(view)
	_screen.show_picture(3, _animation(SAMPLE_DELAYS))
	_played(5, 3)
	view.draw()
	var still := ImageTexture.create_from_image(_image(Color.GREEN))
	_screen.show_picture(3, still)
	assert_object(_screen.picture(3)["animation"]).is_null()
	var sprite := view.get_node("Pictures/Pictures/Picture3") as Sprite2D
	for _tick in 30:
		_screen.advance(TICK)
		view.draw()
		assert_object(sprite.texture).is_same(still)
