extends GdUnitTestSuite

# Studio's Voltorb Flip: the engine's game drawn as the reference draws it;
# pictures made by the test, their sizes Studio's.

const World := preload("res://tests/support/bag_screen_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const MapConfigs := preload("res://addons/wildgrass/studio/studio_map_configs.gd")
const Parts := preload("res://addons/wildgrass/studio/look/studio_pokedex_parts.gd")
const BitmapFont := preload("res://tests/support/studio_bitmap_font.gd")
const TICK := 1.0 / 60.0
const STEP := WgVoltorbFlipScreen.Step
const SIZES := {
	"voltorbflip/empty_board": Vector2i(320, 240),
	"voltorbflip/tiles": Vector2i(110, 22),
	"voltorbflip/markers": Vector2i(168, 28),
	"voltorbflip/memo_tiles": Vector2i(88, 44),
	"voltorbflip/memo_button": Vector2i(48, 24),
	"voltorbflip/numbers": Vector2i(60, 8),
	"voltorbflip_number": Vector2i(185, 47),
	"voltorbflip_explode": Vector2i(497, 65),
	"transparent_black": Vector2i(320, 240),
}
## Column 0: a Voltorb, then 2, 3, 1, 1; a Voltorb atop columns 1 and 2.
const LAID: Array[int] = [
	0,
	2,
	3,
	1,
	1,
	0,
	1,
	1,
	1,
	1,
	0,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
]

var _world: World
var _folder := ""


func before_test() -> void:
	_world = World.new(self)
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture_name: String in SIZES:
		var path := _folder + picture_name + ".png"
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var size: Vector2i = SIZES[picture_name]
		Image.create(size.x, size.y, false, Image.FORMAT_RGBA8).save_png(path)
	var skins := _world.sandbox.root + "skins/"
	DirAccess.make_dir_recursive_absolute(skins)
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(skins + "_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json", {"interface_folder": _folder, "skins_folder": skins}
	)
	_world.screens.set_scene(
		&"voltorb_flip", "res://addons/wildgrass/studio/look/studio_voltorb_flip_screen.tscn"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _open() -> WgStudioVoltorbFlipScreen:
	_world.story.set_value(&"coins", 100)
	var random := RandomNumberGenerator.new()
	random.seed = 1
	var screen := (
		_world.screens.open(&"voltorb_flip", {"random": random}) as WgStudioVoltorbFlipScreen
	)
	screen.set_process(false)
	return screen


static func _frames(screen: WgVoltorbFlipScreen, count: int) -> void:
	for each in count:
		screen.advance(TICK)


func _read() -> void:
	_world.write()
	_world.press("ui_accept")
	await get_tree().process_frame


func _answer(answer: int) -> void:
	_world.write()
	_world.pick(answer)
	await get_tree().process_frame


## A game open, its round on LAID at play.
func _playing() -> WgStudioVoltorbFlipScreen:
	var screen := _open()
	_frames(screen, 1)
	await _read()
	_frames(screen, 1)
	await _answer(0)
	_frames(screen, 2)
	screen.board = WgVoltorbFlipBoard.of(LAID)
	screen._show()
	return screen


static func _region(screen: WgStudioVoltorbFlipScreen, path: String) -> Rect2:
	var shown := screen.part(path) as TextureRect
	var cut := shown.texture as AtlasTexture
	return cut.region if cut != null else Rect2()


static func _at(screen: WgStudioVoltorbFlipScreen, path: String) -> Vector2:
	return (screen.part(path) as Control).position


static func _text(screen: WgStudioVoltorbFlipScreen, path: String) -> String:
	return (screen.part(path).get_child(0) as Label).text


func _press_once(screen: WgVoltorbFlipScreen, action: String) -> void:
	_world.press(action)
	_frames(screen, 1)
	var released := InputEventAction.new()
	released.action = action
	_world.screens.handle_input(released)


func test_the_board_lies_under_it_all_the_veil_over_it_all_while_asking_to_play() -> void:
	var screen := _open()
	assert_int(screen.part("background").get_index()).is_equal(0)
	assert_object((screen.part("background") as TextureRect).texture).is_not_null()
	var veil := screen.part("veil") as TextureRect
	# Over it all but the pointer's parts, which draw nothing.
	assert_int(veil.get_index()).is_equal(screen.get_child_count() - 2)
	assert_str(screen.get_child(-1).name).is_equal("Pointer")
	assert_object(veil.texture).is_not_null()
	assert_bool(veil.visible).is_true()
	_frames(screen, 1)
	await _read()
	_frames(screen, 1)
	await _answer(0)
	_frames(screen, 2)
	assert_bool(veil.visible).is_false()
	# Back to the question: the veil shows as it is asked.
	_world.press("ui_cancel")
	_frames(screen, 2)
	await _answer(0)
	await _read()
	_frames(screen, 21)
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.INVITE)
	_world.write()
	assert_bool(veil.visible).is_true()


func test_the_title_coins_round_s_coins_and_level_are_written_in_bold_font_20_at_22() -> void:
	var screen := await _playing()
	assert_str(_text(screen, "title")).is_equal("VOLTORB FLIP")
	assert_str(_text(screen, "coins")).is_equal("0000100")
	assert_str(_text(screen, "gain")).is_equal("00000")
	assert_str(_text(screen, "level")).is_equal("L1")
	for text_name: String in ["title", "coins", "gain", "level"]:
		var written := screen.part(text_name)
		assert_str(str(written.get_meta(&"font"))).is_equal("20")
		assert_int(int(written.get_meta(&"size"))).is_equal(22)
		assert_int((written.get_child(0) as Label).get_theme_font_size(&"font_size")).is_equal(22)
	assert_object(screen.part("title").get_meta(&"box")).is_equal(Rect2(0, 0, 320, 35))
	assert_bool(screen.part("title").get_meta(&"centred")).is_true()
	assert_object(screen.part("coins").get_meta(&"box")).is_equal(Rect2(227, 172, 81, 24))
	assert_bool(screen.part("coins").get_meta(&"right")).is_true()
	assert_object(screen.part("gain").get_meta(&"box")).is_equal(Rect2(248, 203, 60, 24))
	assert_object(screen.part("level").get_meta(&"box")).is_equal(Rect2(203, 203, 24, 24))
	assert_bool(screen.part("level").get_meta(&"right")).is_false()


func test_the_title_is_in_color_10_the_numbers_in_color_7_shadow_then_ink() -> void:
	var screen := await _playing()
	for case: Array in [["title", 10], ["coins", 7], ["gain", 7], ["level", 7]]:
		var written := screen.part(case[0])
		var copies := written.get_child_count()
		var shadow := (written.get_child(0) as Label).get_theme_color(&"font_color")
		var ink := (written.get_child(copies - 1) as Label).get_theme_color(&"font_color")
		assert_float(shadow.b).is_equal_approx(case[1] / 32.0, 0.01)
		assert_float(ink.r).is_equal_approx(case[1] / 32.0, 0.01)


func test_its_bold_is_font_20_built_at_22() -> void:
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	look.fonts["20"] = {"file": "Small.ttf", "size": 11, "line": 13}
	var path := look.fonts_folder.path_join("Small.ttf")
	for size: int in [11, 22]:
		look.built["font %s %d" % [path, size]] = BitmapFont.make()
	var screen := await _playing()
	var bold := Parts.bold_font(look, "20", 22) as FontVariation
	assert_object(bold.base_font).is_same(look.built["font %s 22" % path])
	for text_name: String in ["title", "coins", "gain", "level"]:
		var label := screen.part(text_name).get_child(0) as Label
		assert_object(label.get_theme_font(&"font")).is_same(bold)


func test_the_level_is_shown_as_the_coins_are_a_frame_on() -> void:
	var screen := await _playing()
	screen.level = 4
	screen._show()
	assert_str(_text(screen, "level")).is_equal("L1")
	_frames(screen, 1)
	assert_str(_text(screen, "level")).is_equal("L4")


func test_a_sheet_is_cut_in_cells_of_whole_pixels() -> void:
	var shown := TextureRect.new()
	var sheet := ImageTexture.create_from_image(Image.create(11, 5, false, Image.FORMAT_RGBA8))
	WgStudioVoltorbFlipScreen._cut(shown, sheet, 1, 3, 1)
	assert_object((shown.texture as AtlasTexture).region).is_equal(Rect2(3, 0, 3, 5))
	assert_object(shown.size).is_equal(Vector2(3, 5))
	shown.free()


func test_each_line_shows_its_points_and_voltorbs_in_the_numbers() -> void:
	var screen := await _playing()
	# Column 0: 7 points, 1 Voltorb; row 0: 2 points, 3 Voltorbs.
	assert_object(_at(screen, "counters/column0")).is_equal(Vector2(18, 204))
	assert_object(_at(screen, "counters/column4")).is_equal(Vector2(146, 204))
	assert_object(_at(screen, "counters/row0")).is_equal(Vector2(178, 44))
	assert_object(_at(screen, "counters/row4")).is_equal(Vector2(178, 172))
	assert_object(_region(screen, "counters/column0/tens")).is_equal(Rect2(0, 0, 6, 8))
	assert_object(_region(screen, "counters/column0/units")).is_equal(Rect2(42, 0, 6, 8))
	assert_object(_region(screen, "counters/column0/voltorbs")).is_equal(Rect2(6, 0, 6, 8))
	assert_object(_region(screen, "counters/row0/units")).is_equal(Rect2(12, 0, 6, 8))
	assert_object(_region(screen, "counters/row0/voltorbs")).is_equal(Rect2(18, 0, 6, 8))
	assert_object(_at(screen, "counters/row0/units")).is_equal(Vector2(7, 0))
	assert_object(_at(screen, "counters/row0/voltorbs")).is_equal(Vector2(7, 13))
	screen.board = WgVoltorbFlipBoard.of([3, 3, 3, 3, 3] + LAID.slice(5))
	screen._show()
	assert_object(_region(screen, "counters/column0/tens")).is_equal(Rect2(6, 0, 6, 8))
	assert_object(_region(screen, "counters/column0/units")).is_equal(Rect2(30, 0, 6, 8))


func test_a_card_narrows_its_back_in_8_frames_then_widens_its_face() -> void:
	var screen := await _playing()
	var card := screen.part("cards/7")
	assert_object((card as Control).position).is_equal(Vector2(41, 109))
	var back := card.get_node(^"back") as TextureRect
	var front := card.get_node(^"front") as TextureRect
	assert_object(back.pivot_offset).is_equal(Vector2(14, 14))
	assert_object(_region(screen, "cards/7/back")).is_equal(Rect2(0, 0, 22, 22))
	assert_object(_region(screen, "cards/7/front")).is_equal(Rect2(44, 0, 22, 22))
	assert_object(_region(screen, "cards/0/front")).is_equal(Rect2(22, 0, 22, 22))
	assert_object(_region(screen, "cards/2/front")).is_equal(Rect2(88, 0, 22, 22))
	assert_bool(back.visible).is_true()
	assert_bool(front.visible).is_false()
	screen.cursor = Vector2i(1, 2)
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_float(back.scale.x).is_equal(1.0)
	_frames(screen, 4)
	assert_float(back.scale.x).is_equal(0.5)
	_frames(screen, 4)
	assert_float(back.scale.x).is_equal_approx(0.0, 0.001)
	assert_bool(back.visible).is_true()
	_frames(screen, 1)
	assert_bool(back.visible).is_false()
	assert_bool(front.visible).is_true()
	assert_float(front.scale.x).is_equal_approx(0.0, 0.001)
	_frames(screen, 4)
	assert_float(front.scale.x).is_equal(0.5)
	_frames(screen, 3)
	assert_float(front.scale.x).is_equal(0.875)
	_frames(screen, 1)
	assert_float(front.scale.x).is_equal(1.0)
	assert_float(back.scale.x).is_equal(1.0)


func test_the_memo_s_marks_show_on_the_cards_its_rows_and_the_cursor_as_chosen() -> void:
	var screen := await _playing()
	assert_object(_at(screen, "memo/0")).is_equal(Vector2(0, 0))
	assert_object((screen.part("memo") as Control).position).is_equal(Vector2(202, 46))
	assert_object(_at(screen, "memo/3")).is_equal(Vector2(0, 69))
	assert_object(_at(screen, "memo/off")).is_equal(Vector2(-1, 92))
	assert_object(_region(screen, "memo/2")).is_equal(Rect2(44, 0, 22, 22))
	assert_object(_region(screen, "memo/off")).is_equal(Rect2(24, 0, 24, 24))
	assert_object(_region(screen, "cursor")).is_equal(Rect2(0, 0, 28, 28))
	screen.cursor = Vector2i(5, 2)
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_object(_region(screen, "memo/2")).is_equal(Rect2(44, 22, 22, 22))
	assert_object(_region(screen, "memo/1")).is_equal(Rect2(22, 0, 22, 22))
	assert_object(_region(screen, "memo/off")).is_equal(Rect2(0, 0, 24, 24))
	assert_object(_region(screen, "cursor")).is_equal(Rect2(28, 0, 28, 28))
	screen.cursor = Vector2i(4, 2)
	_world.press("ui_accept")
	_frames(screen, 1)
	var mark := screen.part("cards/22/mark2") as TextureRect
	assert_bool(mark.visible).is_true()
	assert_object(mark.position).is_equal(Vector2(-3, -3))
	assert_object(_region(screen, "cards/22/mark2")).is_equal(Rect2(112, 0, 28, 28))
	assert_bool((screen.part("cards/22/mark1") as CanvasItem).visible).is_false()


func test_the_cursor_glides_to_its_cell_in_8_frames_the_first_one_still() -> void:
	var screen := await _playing()
	var shown := screen.part("cursor") as Control
	assert_object(shown.position).is_equal(Vector2(6, 42))
	_press_once(screen, "ui_right")
	assert_object(shown.position).is_equal(Vector2(6, 42))
	_frames(screen, 1)
	assert_object(shown.position).is_equal(Vector2(6, 42))
	_frames(screen, 1)
	assert_object(shown.position).is_equal(Vector2(10, 42))
	_frames(screen, 6)
	assert_object(shown.position).is_equal(Vector2(34, 42))
	_frames(screen, 1)
	assert_object(shown.position).is_equal(Vector2(38, 42))
	# The memo's rows and the quit button.
	assert_object(WgStudioVoltorbFlipScreen.cursor_at(Vector2i(5, 3))).is_equal(Vector2(199, 113))
	assert_object(WgStudioVoltorbFlipScreen.cursor_at(Vector2i(5, 5))).is_equal(Vector2(166, 202))
	assert_object(WgStudioVoltorbFlipScreen.cursor_at(Vector2i(2, 5))).is_equal(Vector2(166, 202))
	assert_object(WgStudioVoltorbFlipScreen.cursor_at(Vector2i(4, 4))).is_equal(Vector2(134, 170))


func test_a_card_s_points_and_a_voltorb_s_blast_play_over_it_frame_by_frame() -> void:
	var screen := await _playing()
	var shown := screen.part("effect") as TextureRect
	assert_bool(shown.visible).is_false()
	screen.cursor = Vector2i(0, 1)
	_world.press("ui_accept")
	_frames(screen, 18)
	assert_bool(shown.visible).is_true()
	# The points' 4 frames of 46 × 47, from 12 left of and 13 above the card.
	assert_object(_region(screen, "effect")).is_equal(Rect2(0, 0, 46, 47))
	assert_object(shown.position).is_equal(Vector2(9, 77) - Vector2(12, 13))
	assert_int(shown.get_index()).is_equal(screen.part("veil").get_index() - 1)
	_frames(screen, 7)
	assert_object(_region(screen, "effect")).is_equal(Rect2(46, 0, 46, 47))
	_frames(screen, 18)
	assert_bool(shown.visible).is_false()
	_frames(screen, 30)
	screen.cursor = Vector2i(2, 0)
	_world.press("ui_accept")
	_frames(screen, 18)
	# The blast's 8 frames of 62 × 65, from 19 left of and 21 above.
	assert_object(_region(screen, "effect")).is_equal(Rect2(0, 0, 62, 65))
	assert_object(shown.position).is_equal(Vector2(73, 45) - Vector2(19, 21))
	_frames(screen, 13)
	assert_object(_region(screen, "effect")).is_equal(Rect2(124, 0, 62, 65))


func test_it_draws_nothing_in_godot_s_theme() -> void:
	var screen := _open()
	await assert_error(func() -> void: screen._draw()).is_success()


func test_its_pictures_are_imported_with_the_look() -> void:
	for picture_name: String in WgStudioVoltorbFlipScreen.PICTURES:
		var source: String = MapConfigs.INTERFACE_PICTURES.find_key(picture_name)
		assert_str(source).is_not_null()
		var folder := "animations/" if picture_name.begins_with("voltorbflip_") else "interface/"
		assert_str(source).is_equal(folder + picture_name)


func test_the_pointer_finds_the_cards_memo_rows_off_and_quit_where_the_reference_draws_them(
) -> void:
	var screen := await _playing()
	var rects := []
	for cell: Vector2i in [
		Vector2i(0, 0), Vector2i(4, 3), Vector2i(5, 1), Vector2i(5, 4), Vector2i(5, 5)
	]:
		rects.append((screen.get_node("Pointer/%d_%d" % [cell.x, cell.y]) as Control).get_rect())
	(
		assert_array(rects)
		. is_equal(
			[
				Rect2(9, 45, 22, 22),
				Rect2(137, 141, 22, 22),
				Rect2(202, 69, 22, 22),
				Rect2(201, 138, 24, 24),
				Rect2(166, 202, 28, 28),
			]
		)
	)
	Mouse.move_onto(screen.get_node("Pointer/5_1") as Control)
	screen._show()
	assert_that(screen.cursor).is_equal(Vector2i(5, 1))
	assert_that((screen.part("cursor") as Control).position).is_equal(Vector2(199, 67))
