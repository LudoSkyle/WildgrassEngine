extends GdUnitTestSuite

# Studio's photo of the map (feature 21): `take_screenshot` writes the
# screen's picture of the map as a PNG in the game's folder, `%d` its first
# free number, `user://` when that folder cannot be written.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const Words := preload("res://addons/wildgrass/studio/studio_screen_words.gd")
# Its own name for each run: suites of other checkouts share `user://`.
var _fallback := "wg_photo_fallback_test_%d_" % OS.get_process_id() + "%d.png"

var _world: World
var _folder: String


## The screen, telling the scale each picture of the map is asked at.
class AskedScreen:
	extends "res://addons/wildgrass/screen/screen.gd"

	var asked: Array[int] = []

	func picture_of_map(scale := 1) -> Image:
		asked.append(scale)
		return await super(scale)


func before_test() -> void:
	_world = World.new(self)
	_folder = _world.sandbox.root.trim_suffix("/")
	Words.screenshot_folder = _folder
	_world.screen.take_picture = func() -> Image:
		var image := Image.create(4, 2, false, Image.FORMAT_RGBA8)
		image.fill(Color.GREEN)
		return image


func after_test() -> void:
	Words.screenshot_folder = ""
	for number in 3:
		var left := OS.get_user_data_dir().path_join(_fallback % number)
		if FileAccess.file_exists(left):
			DirAccess.remove_absolute(left)
	_world.root.free()
	_world.cleanup()


func _size_of(path: String) -> Vector2i:
	return Image.load_from_file(path).get_size()


func test_the_photo_is_written_its_scale_kept_within_one_to_three() -> void:
	for spec: Array in [["one.png", 0], ["two.png", 2], ["three.png", 4], ["four.png", 2.0]]:
		await _world.run_script('take_screenshot("%s", %s)' % spec)
	assert_that(_size_of(_folder.path_join("one.png"))).is_equal(Vector2i(4, 2))
	assert_that(_size_of(_folder.path_join("two.png"))).is_equal(Vector2i(8, 4))
	assert_that(_size_of(_folder.path_join("three.png"))).is_equal(Vector2i(12, 6))
	assert_that(_size_of(_folder.path_join("four.png"))).is_equal(Vector2i(4, 2))
	assert_array(_world.logged_lines("take_screenshot")).is_empty()


func test_the_scale_asked_of_the_screen_is_kept_within_one_to_three() -> void:
	var screen := AskedScreen.new(_world.logger, _world.config)
	screen.take_picture = _world.screen.take_picture
	_world.events.screen = screen
	for scale: String in ["0", "-1", "1", "3", "4", "2.0", '"2"']:
		await _world.run_script('take_screenshot("asked.png", %s)' % scale)
	assert_array(screen.asked).is_equal([1, 1, 1, 3, 3, 1, 1])


func test_a_name_without_a_number_is_written_over() -> void:
	_world.sandbox.write("shot.png", "taken")
	await _world.run_script('take_screenshot("shot.png", 2)')
	assert_that(_size_of(_folder.path_join("shot.png"))).is_equal(Vector2i(8, 4))


func test_its_number_is_the_first_from_zero_no_file_has() -> void:
	_world.sandbox.write("shot1.png", "taken")
	await _world.run_script("take_screenshot()")
	await _world.run_script('take_screenshot("shot%d.png")')
	await _world.run_script('take_screenshot("shot%d.png")')
	assert_bool(FileAccess.file_exists(_folder.path_join("map_screenshot0.png"))).is_true()
	assert_that(_size_of(_folder.path_join("shot0.png"))).is_equal(Vector2i(4, 2))
	assert_that(_size_of(_folder.path_join("shot2.png"))).is_equal(Vector2i(4, 2))
	assert_str(FileAccess.get_file_as_string(_folder.path_join("shot1.png"))).is_equal("taken")


func test_a_folder_it_cannot_write_to_gives_way_to_user_s_logged() -> void:
	Words.screenshot_folder = _folder.path_join("missing/deeper")
	await _world.run_script('take_screenshot("%s")' % _fallback)
	var written := OS.get_user_data_dir().path_join(_fallback % 0)
	assert_that(_size_of(written)).is_equal(Vector2i(4, 2))
	(
		assert_array(
			_world.logged_lines(
				(
					"take_screenshot: %s not writable, written in %s"
					% [Words.screenshot_folder, written]
				)
			)
		)
		. has_size(1)
	)


func test_with_nothing_to_read_nothing_is_written_logged() -> void:
	_world.screen.take_picture = func() -> Image: return null
	await _world.run_script('take_screenshot("none.png")')
	assert_bool(FileAccess.file_exists(_folder.path_join("none.png"))).is_false()
	assert_array(_world.logged_lines("take_screenshot: no picture of the map to take")).has_size(1)


func test_the_game_s_folder_is_the_project_s_the_executable_s_or_the_one_holding_the_app() -> void:
	assert_str(Words.game_folder("/any/godot", true)).is_equal(
		ProjectSettings.globalize_path("res://").trim_suffix("/")
	)
	assert_str(Words.game_folder("/games/sample/Sample.x86_64", false)).is_equal("/games/sample")
	assert_str(Words.game_folder("C:/Games/Sample/Sample.exe", false)).is_equal("C:/Games/Sample")
	(
		assert_str(Words.game_folder("/Applications/Games/Sample.app/Contents/MacOS/Sample", false))
		. is_equal("/Applications/Games")
	)
