extends GdUnitTestSuite

# How the reference measures and breaks a text (feature 27, steps 5 to 7), with a
# bitmap font whose letters' advances and ink the test knows: each 6 wide,
# its ink 5 from its start; a "1" inked from its second pixel, 3 wide; a
# space 3, its cache far off as a real font's.

const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

var _look: WgStudioLookConfig


func before_test() -> void:
	_look = WgStudioLookConfig.new()
	var path := _look.fonts_folder.path_join(str(_look.fonts["0"]["file"]))
	_look.built["font %s 13" % path] = _bitmap_font()


func _bitmap_font() -> FontFile:
	var font := FontFile.new()
	font.fixed_size = 13
	var size := Vector2i(13, 0)
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	font.set_texture_image(0, size, 0, Image.create(8, 16, false, Image.FORMAT_RGBA8))
	for code in range(32, 127):
		var glyph: Array = [3, 21, 0] if code == 32 else ([6, 1, 3] if code == 49 else [6, 0, 5])
		font.set_glyph_advance(0, 13, code, Vector2(glyph[0], 0))
		font.set_glyph_offset(0, size, code, Vector2(glyph[1] - 1, -10))
		font.set_glyph_size(0, size, code, Vector2(glyph[2] + 2, 12))
		font.set_glyph_uv_rect(0, size, code, Rect2(0, 0, glyph[2] + 2, 12))
		font.set_glyph_texture_idx(0, size, code, 0)
	return font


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
