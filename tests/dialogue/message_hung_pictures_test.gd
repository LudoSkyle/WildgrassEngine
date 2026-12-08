extends GdUnitTestSuite

# Pictures written in a message's text (feature 4, `[picture=name]`): as
# wide as themselves, their line keeping its height, drawn whole from their
# place over the lines below.

const World := preload("res://tests/support/walking_world.gd")
const Pictures := preload("res://addons/wildgrass/dialogue/message_pictures.gd")

var _world: World


## A picture that says where it is drawn.
class Seen:
	extends Texture2D

	var drawn: Array[Vector2] = []

	func _get_width() -> int:
		return 13

	func _get_height() -> int:
		return 12

	func _draw(_to: RID, at: Vector2, _modulate: Color, _transpose: bool) -> void:
		drawn.append(at)


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _box() -> WgMessageBox:
	var box := _world.dialogue.box
	box.set_process(false)
	return box


func _text() -> RichTextLabel:
	return _box().get_node("Frame/Margin/Text") as RichTextLabel


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## A picture `size` big in the graphics folder, at `relative`.
func _graphic(relative: String, size: Vector2i) -> Texture2D:
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	var path := _world.sandbox.root + "graphics/" + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var made := ImageTexture.create_from_image(
		Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	)
	ResourceSaver.save(made, path)
	return load(path) as Texture2D


## Each line's offset and height, and the characters the label holds.
func _layout() -> Array:
	var text := _text()
	var lines := []
	for line in text.get_line_count():
		lines.append([text.get_line_offset(line), text.get_line_height(line)])
	return [lines, int(_box().get(&"_total"))]


func test_a_tall_picture_in_a_line_keeps_the_line_s_height_one_character_more() -> void:
	_graphic("icons/bike.tres", Vector2i(32, 32))
	_world.dialogue.say("It is perfect to store a\n Bike.")
	_box().advance(10.0)
	var plain := _layout()
	_press("ui_accept")
	_world.dialogue.say("[picture=icons/bike.tres]It is perfect to store a\n Bike.")
	_box().advance(10.0)
	var hung := _layout()
	assert_array(hung[0]).is_equal(plain[0])
	assert_int(hung[1]).is_equal(plain[1] + 1)
	assert_array(_world.logged).is_empty()


func test_the_label_finds_each_picture_while_its_message_shows_then_lets_it_go() -> void:
	var bike := _graphic("icons/bike.tres", Vector2i(32, 32))
	_world.dialogue.say("A [picture=icons/bike.tres]bike, [picture=icons/bike.tres,2,-3]two.")
	var found := RegEx.create_from_string("\\[img=top,top\\]([^\\[]+)\\[/img\\]").search_all(
		_text().text
	)
	assert_int(found.size()).is_equal(2)
	var paths: Array[String] = []
	for each in found:
		var path := each.get_string(1)
		assert_str(path).starts_with(Pictures.HUNG_FOLDER)
		var hung := load(path) as Pictures.Hung
		assert_object(hung.picture).is_same(bike)
		paths.append(path)
	assert_that((load(paths[0]) as Pictures.Hung).shift).is_equal(Vector2.ZERO)
	assert_that((load(paths[1]) as Pictures.Hung).shift).is_equal(Vector2(2, -3))
	_box().advance(10.0)
	_press("ui_accept")
	_world.dialogue.say("Nothing.")
	for path in paths:
		assert_bool(ResourceLoader.has_cached(path)).is_false()


func test_a_picture_is_as_wide_as_itself_one_pixel_tall_drawn_whole_from_its_place() -> void:
	var seen := Seen.new()
	var hung := Pictures.Hung.new(seen, Vector2(2, -3))
	assert_int(hung.get_width()).is_equal(13)
	assert_int(hung.get_height()).is_equal(1)
	var canvas := RenderingServer.canvas_item_create()
	hung.draw_rect(canvas, Rect2(40, 26, 13, 1), false)
	hung.draw_rect_region(canvas, Rect2(5, 6, 13, 1), Rect2(0, 0, 13, 1))
	hung.draw(canvas, Vector2(1, 1))
	RenderingServer.free_rid(canvas)
	assert_array(seen.drawn).is_equal([Vector2(42, 23), Vector2(7, 3), Vector2(3, -2)])


func test_writing_reaches_a_picture_as_one_character_the_tags_after_it_in_place() -> void:
	_graphic("pictures/keys.tres", Vector2i(13, 12))
	_world.dialogue.say("AB[picture=pictures/keys.tres]C[wait]D")
	var tags: Array = _box().get(&"_tags")
	assert_int(tags.size()).is_equal(1)
	assert_int(tags[0]["at"]).is_equal(4)


func test_a_picture_not_found_is_left_out_and_reported_once() -> void:
	var missing: Array[String] = []
	_world.paths.asset_missing.connect(
		func(path: String, _by: String) -> void: missing.append(path)
	)
	_graphic("pictures/keys.tres", Vector2i(13, 12))
	_world.dialogue.say("A[picture=pictures/none]B[picture=pictures/none]C")
	assert_str(_text().text.strip_edges()).is_equal("ABC")
	assert_int(missing.size()).is_equal(1)
	assert_str(missing[0]).ends_with("graphics/pictures/none.png")


func test_a_game_cannot_take_the_picture_tag() -> void:
	assert_bool(_world.dialogue.add_tag(&"picture", func(_value: String) -> void: pass)).is_false()
