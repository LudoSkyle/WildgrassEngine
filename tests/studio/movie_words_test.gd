extends GdUnitTestSuite

# Studio's word that plays a video (feature 51): `play_movie` opens the
# `video` screen on a file of the Studio project's folder, its skip delay
# and smoothing passed on, and waits until it closes.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const FakeVideo := preload("res://tests/support/fake_video.gd")

var _world: World
var _done := false


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/studio", _world.sandbox.root)
	var video := FakeVideo.new()
	video.length = 5.0
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "Movies")
	ResourceSaver.save(video, _world.sandbox.root + "Movies/intro.tres")
	_done = false


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Runs `source` without waiting; `_done` once it ends.
func _start(source: String) -> void:
	await _world.run_script(source)
	_done = true


func test_play_movie_plays_a_file_of_the_studio_folder_and_waits_for_it() -> void:
	_start('await play_movie("Movies/intro.tres", true, 0.05)')
	var screen := _world.screens.top() as WgVideoScreen
	assert_object(screen).is_not_null()
	assert_float(screen.skip_after).is_equal(0.05)
	var player := screen.get_node("Frame/Player") as CanvasItem
	assert_int(player.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	while screen.played < 0.05:
		await get_tree().process_frame
	assert_bool(_done).is_false()
	_world.press("ui_accept")
	await get_tree().process_frame
	assert_bool(_done).is_true()
	assert_array(_world.logged).is_empty()


func test_by_default_play_movie_is_never_skipped_nor_pixelated() -> void:
	_start('await play_movie("Movies/intro.tres")')
	var screen := _world.screens.top() as WgVideoScreen
	assert_float(screen.skip_after).is_equal(WgVideoScreen.NEVER)
	var player := screen.get_node("Frame/Player") as CanvasItem
	assert_int(player.texture_filter).is_not_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	screen.close()
	await get_tree().process_frame
	assert_bool(_done).is_true()


func test_a_movie_missing_is_logged_and_the_script_goes_on() -> void:
	await _world.run_script('await play_movie("Movies/outro.ogv")')
	assert_array(_world.logged).is_equal(
		["ERROR no video at '%sMovies/outro.ogv'" % _world.sandbox.root]
	)
