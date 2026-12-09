extends GdUnitTestSuite

# How the reference measures and breaks a text (feature 27, steps 5 to 7 and
# 26), with a bitmap font whose letters' advances and ink the test knows
# (`studio_bitmap_font.gd`).

const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const BitmapFont := preload("res://tests/support/studio_bitmap_font.gd")

var _look: WgStudioLookConfig


func before_test() -> void:
	_look = WgStudioLookConfig.new()
	var path := _look.fonts_folder.path_join(str(_look.fonts["0"]["file"]))
	_look.built["font %s 13" % path] = BitmapFont.make()


func test_a_width_runs_from_the_first_letter_s_ink_to_the_last_s() -> void:
	(
		assert_array(
			["a", "ab", "1", "11", "a1", "1a", "a ", " a", ""].map(
				func(text: String) -> int: return Text.width_of(_look, text)
			)
		)
		. is_equal([5, 11, 3, 9, 10, 10, 9, 8, 0])
	)


func test_a_letter_the_font_lacks_keeps_godot_s_width() -> void:
	var font := _look.built.values()[0] as Font
	assert_int(Text.width_of(_look, "aé")).is_equal(
		int(font.get_string_size("aé", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	)
	assert_int(Text.width_of(_look, "éa")).is_equal(
		int(font.get_string_size("éa", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) - 1
	)


func test_without_its_font_a_text_is_no_wide() -> void:
	assert_int(Text.width_of(WgStudioLookConfig.new(), "a")).is_equal(0)


func test_a_centred_text_leaves_half_the_room_rounded_down() -> void:
	assert_array([Text.centred_x(14, 96, 35), Text.centred_x(14, 96, 36)]).is_equal([44.0, 44.0])


func test_a_long_text_breaks_where_its_next_word_would_pass_the_width_each_space_a_pixel_wider(
) -> void:
	# A word counts its ink and a pixel, "aa" 12 (its ink 11), a space its
	# whole width and two, 5: "aa aa aa" 46.
	assert_str(Text.wrapped(_look, "aa aa aa", 46)).is_equal("aa aa aa")
	assert_str(Text.wrapped(_look, "aa aa aa", 45)).is_equal("aa aa\naa")
	assert_str(Text.wrapped(_look, "aa\naa aa", 46)).is_equal("aa\naa aa")
	# A "1" inked from its second pixel counts its ink: "11" 10, not 12.
	assert_str(Text.wrapped(_look, "11 11", 25)).is_equal("11 11")
	assert_str(Text.wrapped(_look, "11 11", 24)).is_equal("11\n11")
	# A word wider than the line stays on its own.
	assert_str(Text.wrapped(_look, "aaaaaaaa aa", 20)).is_equal("aaaaaaaa\naa")


func test_without_its_font_a_long_text_stays_whole() -> void:
	assert_str(Text.wrapped(WgStudioLookConfig.new(), "aa aa\naa", 1)).is_equal("aa aa\naa")


func test_a_centred_label_stands_by_its_ink_again_at_each_new_word() -> void:
	var parent: Control = auto_free(Control.new())
	var written := Frame.new(_look, null).label(
		parent, Vector2(10, 0), 24, HORIZONTAL_ALIGNMENT_CENTER, 0
	)
	# Placed by hand, not by Godot's centring.
	assert_int(written.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_LEFT)
	var lefts := []
	for text: String in ["1", "11", "a", "ab", ""]:
		written.text = text
		Look.follow_shadow(written)
		lefts.append(written.position.x)
	# Inks 3, 9, 5, 11 and none in 24 from 10: half the room left, rounded
	# down; a "1" and an "a" a pixel apart, as Studio's pictures.
	assert_array(lefts).is_equal([20.0, 17.0, 19.0, 16.0, 22.0])
	# Its shadow follows it.
	assert_str((written.get_node("Shadow10") as Label).text).is_empty()


## How wide `message` is written in a rich text in the test's font, as is
## or spaced as the reference spaces its texts (`spaced_as_marked()`).
func _written_width(message: String, spaced: bool) -> int:
	var font := Look.font(_look, "0")
	var written := auto_free(RichTextLabel.new()) as RichTextLabel
	written.bbcode_enabled = true
	written.fit_content = true
	written.autowrap_mode = TextServer.AUTOWRAP_OFF
	written.add_theme_font_override(&"normal_font", font)
	written.add_theme_font_size_override(&"normal_font_size", 13)
	add_child(written)
	written.text = Text.spaced_as_marked(message, font, 13) if spaced else message
	await get_tree().process_frame
	return written.get_content_width()


# The reference writes a message's text between two tags as one text, the
# next a whole text width further (step 26): a text ending in a space a
# pixel further than Godot, its shadow's; in a letter, to its ink and that
# pixel ("b", inked to its advance's last pixel: as Godot; "1", inked to its
# 4th of 6: a pixel back). Tags side by side: one break. The message's last
# text, tags after it or not, and a letter written `[lb]`: no break.
func test_a_message_s_text_ends_a_whole_text_width_before_its_next_text() -> void:
	var red := "[color=#ff0000]%s[/color]"
	var cases := {
		"ab " + red % "cd": 1,
		"ab" + red % "cd": 0,
		"a1" + red % "cd": -1,
		"ab [/color][color=#00ff00]cd": 1,
		"[i]ab [/i][b] [/b]" + red % "cd": 2,
		"ab " + red % "cd ": 1,
		"ab " + red % "cd" + " [b][/b]": 1,
		"a [lb]1" + red % "b": -1,
		"a[lb] [rb]" + red % "b": 0,
		"ab\u00a0" + red % "c": 1,
	}
	for message: String in cases:
		var plain := await _written_width(message, false)
		var spaced := await _written_width(message, true)
		assert_int(spaced - plain).override_failure_message(message).is_equal(cases[message])


# A line break ends a line, not a text; an image's path is no text; in big
# text (`[font_size]`), Studio's font is drawn twice its size, its letters
# their advance and ink twice as wide ("a" a pixel back there), its spacing
# above and below kept.
func test_a_break_an_image_and_big_text_as_the_reference_measures_them() -> void:
	var font := Look.font(_look, "0")
	for message: String in ["ab\n[b]c[/b]", "[img]a1[/img]b", "[img=8x8]a1[/img]b", "abc"]:
		assert_str(Text.spaced_as_marked(message, font, 13)).is_equal(message)
	assert_str(Text.spaced_as_marked("[font_size=26]a1[/font_size]b", font, 13)).is_equal(
		"[font_size=26]a[font glyph_spacing=-3]1[/font][/font_size]b"
	)
	var after := Text.spaced_as_marked("[font_size=26]a[/font_size]1[b]b", font, 13)
	assert_str(after).is_equal(
		(
			"[font_size=26][font glyph_spacing=-1]a[/font][/font_size]"
			+ "[font glyph_spacing=-1]1[/font][b]b"
		)
	)
	var big := Text.spaced_as_marked(
		"a1[i]b[/i][font_size=26]c1[/font_size]d", font, 13, Vector2i(-9, 1)
	)
	assert_str(big).is_equal(
		(
			"a[font glyph_spacing=-1]1[/font][i]b[/i][font_size=26]c"
			+ "[font glyph_spacing=-3 top_spacing=-9 bottom_spacing=1]1[/font][/font_size]d"
		)
	)
	assert_str(Text.spaced_as_marked("a [b]b", null, 13)).is_equal("a [b]b")
