extends GdUnitTestSuite

# A capital's accent rises above the height many pixel fonts give: the
# message's text is cut higher than its top, for its first line to show whole
# (feature 4).

const World := preload("res://tests/support/walking_world.gd")
const Layout := preload("res://addons/wildgrass/dialogue/message_layout.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _text(font_size: int, separation: int) -> RichTextLabel:
	var text: RichTextLabel = auto_free(RichTextLabel.new())
	text.add_theme_font_size_override(&"normal_font_size", font_size)
	text.add_theme_constant_override(&"line_separation", separation)
	return text


func test_the_first_line_shown_has_a_third_of_its_size_above_it_for_accents() -> void:
	assert_float(Layout.accent_room(_text(13, 6), 0)).is_equal(5.0)
	assert_float(Layout.accent_room(_text(11, 0), 0)).is_equal(4.0)
	assert_float(Layout.accent_room(_text(13, 6), 1)).is_equal(5.0)
	assert_float(Layout.accent_room(_text(13, 0), 1)).is_equal(5.0)


func test_lines_that_overlap_have_no_room_above_once_scrolled() -> void:
	assert_float(Layout.accent_room(_text(13, -1), 0)).is_equal(5.0)
	assert_float(Layout.accent_room(_text(13, -1), 1)).is_equal(0.0)


func test_the_box_makes_the_room_each_time_its_text_is_drawn_the_text_not_moved() -> void:
	_world.dialogue.say("À lui.")
	var box := _world.dialogue.box
	var text := box.get_node("Frame/Margin/Text") as RichTextLabel
	assert_bool(text.draw.is_connected(box._on_text_drawn)).is_true()
	var before := text.get_rect()
	box._on_text_drawn()
	assert_that(text.get_rect()).is_equal(before)
