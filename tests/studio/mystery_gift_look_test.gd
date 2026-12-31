extends GdUnitTestSuite

# Studio's look of the mystery gifts' screens: the reference's pictures of
# `mystery_gift/` at their places, the cursor, the arrow, the scroll bars, the
# window unfolding, the gift opening; and its pictures copied by the import.

const World := preload("res://tests/support/gift_screens_world.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const FOLDER := "res://addons/wildgrass/studio/look/studio_%s_screen.tscn"
const SIZES := {
	"anim_gift": Vector2i(96, 320),
	"anim_ground": Vector2i(128, 32),
	"arrow": Vector2i(16, 14),
	"background": Vector2i(336, 256),
	"button_scroll": Vector2i(8, 8),
	"cursor_main": Vector2i(242, 64),
	"overlay_en": Vector2i(320, 240),
	"overlay_fr": Vector2i(320, 239),
	"scroll_list": Vector2i(6, 168),
	"scroll_result": Vector2i(6, 111),
	"win_border": Vector2i(279, 8),
	"win_code": Vector2i(234, 25),
	"win_content": Vector2i(279, 107),
	"win_gift": Vector2i(131, 32),
	"win_main": Vector2i(234, 25),
	"win_result": Vector2i(278, 143),
}
const MANY := {
	"title": "Many",
	"items": [{"id": "potion", "count": 3}],
	"creatures": [{"id": "aquamon"}, {"id": "aquamon"}, {"id": "leafmon"}, {"id": "leafmon"}],
}

var _world: World
var _gifts: WgMysteryGiftsService
var _source: World.TestSource


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	_gifts = _world.mystery_gifts
	_source = World.TestSource.new()
	var interface := _world.sandbox.root + "graphics/interface/"
	DirAccess.make_dir_recursive_absolute(interface + "mystery_gift")
	for picture: String in SIZES:
		var size: Vector2i = SIZES[picture]
		Image.create(size.x, size.y, false, Image.FORMAT_RGBA8).save_png(
			interface + "mystery_gift/" + picture + ".png"
		)
	_world.sandbox.write_json("config/look.json", {"interface_folder": interface})
	for screen_name: String in [
		"mystery_gift", "mystery_gift_online", "mystery_gift_received", "mystery_gift_opening"
	]:
		_world.screens.register(StringName(screen_name), FOLDER % screen_name)
	_world.save.new_game(1)


func after_test() -> void:
	StudioWords.remove()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _size(screen: Node, path: NodePath) -> Vector2:
	var texture := (screen.get_node(path) as TextureRect).texture
	return texture.get_size() if texture != null else Vector2.ZERO


func _place(screen: Node, path: NodePath) -> Vector2:
	return (screen.get_node(path) as Control).position


func _receive(gifts: Array) -> void:
	_world.give(gifts)
	for gift: Dictionary in gifts:
		assert_bool(_gifts.receive(StringName(gift["giftId"])).is_received()).is_true()


func _received() -> WgStudioMysteryGiftReceivedScreen:
	var screen := _world.screens.open(&"mystery_gift_received") as WgStudioMysteryGiftReceivedScreen
	_world.screens.advance(1.0)
	screen.set_process(false)
	return screen


func test_the_menu_draws_its_lines_at_the_reference_s_first_places() -> void:
	_world.turn_on()
	var screen := _world.screens.top() as WgStudioMysteryGiftScreen
	assert_vector(_size(screen, ^"Background")).is_equal(Vector2(336, 256))
	assert_vector(_size(screen, ^"Overlay")).is_equal(Vector2(320, 240))
	assert_vector(_size(screen, ^"List/Line0")).is_equal(Vector2(234, 25))
	assert_vector(_place(screen, ^"List/Line0")).is_equal(Vector2(43, 77))
	assert_vector(_place(screen, ^"List/Line1")).is_equal(Vector2(43, 108))
	assert_object(screen.get_node_or_null(^"List/Line2")).is_null()
	assert_str((screen.get_node(^"List/Line1/Text") as Label).text).is_equal("See your gifts")
	assert_vector(_place(screen, ^"List/Cursor")).is_equal(Vector2(39, 73))
	assert_vector(_size(screen, ^"List/Cursor")).is_equal(Vector2(242, 32))
	_world.press("ui_down")
	assert_vector(_place(screen, ^"List/Cursor")).is_equal(Vector2(39, 104))
	assert_bool((screen.get_node(^"Code") as Control).visible).is_false()
	assert_float(screen.crossfade).is_greater(0.0)
	_world.press("ui_cancel")
	_gifts.source = _source
	_world.turn_on()
	assert_vector(_place(_world.screens.top(), ^"List/Line2")).is_equal(Vector2(43, 139))


func test_the_cursor_shows_its_second_drawing_first() -> void:
	_world.turn_on()
	var screen := _world.screens.top() as WgStudioMysteryGiftScreen
	var rows := []
	for clock: float in [0.0, 0.49, 0.5, 0.99, 1.0]:
		screen._clock = clock
		screen._draw_cursor()
		var cut := (screen.get_node(^"List/Cursor") as TextureRect).texture as AtlasTexture
		rows.append(cut.region.position.y)
	assert_array(rows).is_equal([32.0, 32.0, 0.0, 0.0, 32.0])


func test_the_title_s_picture_is_the_language_s() -> void:
	TranslationServer.set_locale("fr")
	_world.turn_on()
	assert_vector(_size(_world.screens.top(), ^"Overlay")).is_equal(Vector2(320, 239))


func test_a_code_looked_for_shows_in_its_window_then_its_gift_opens() -> void:
	var code := World.Codes.fingerprint("spring", "SPRING")
	_world.give([World.gift("spring", {"code": code})])
	_world.turn_on()
	var screen := _world.screens.top() as WgStudioMysteryGiftScreen
	_world.press("ui_accept")
	_world.type("spring")
	await _world.until_said("Looking for gifts…")
	assert_bool((screen.get_node(^"Code") as Control).visible).is_true()
	assert_bool((screen.get_node(^"List") as Control).visible).is_false()
	assert_str((screen.get_node(^"Code/Text") as Label).text).is_equal("SPRING")
	assert_vector(_size(screen, ^"Code")).is_equal(Vector2(234, 25))
	await _world.pass_opening()
	await _world.until_top(&"mystery_gift")
	assert_bool(_gifts.has_received(&"spring")).is_true()
	assert_bool((screen.get_node(^"List") as Control).visible).is_true()


func test_the_code_s_naming_screen_shows_gift_char_if_the_project_has_it() -> void:
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_world.turn_on()
	_world.press("ui_accept")
	var naming := _world.screens.top() as WgNamingScreen
	assert_bool((naming.get_node(naming.character) as Control).visible).is_false()
	assert_array(_world.warnings()).is_empty()
	_world.type("")
	await _world.until_top(&"mystery_gift")
	await _world.frames_pass(2)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/characters")
	Image.create(128, 192, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "graphics/characters/gift_char.png"
	)
	_world.press("ui_accept")
	naming = _world.screens.top() as WgNamingScreen
	var shown := naming.get_node(naming.character) as TextureRect
	assert_bool(shown.visible).is_true()
	assert_vector(shown.texture.get_size()).is_equal(Vector2(32, 48))


func test_the_list_draws_its_lines_its_arrow_and_its_bar() -> void:
	for number in 8:
		(_source.gifts as Array).append(World.gift("g%d" % number, {"title": "G%d" % number}))
	_gifts.source = _source
	var screen := _world.screens.open(&"mystery_gift_online") as WgStudioMysteryGiftOnlineScreen
	await _world.until_said("Choose the gift you want.")
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift_online")
	screen.set_process(false)
	assert_vector(_size(screen, ^"Panel")).is_equal(Vector2(278, 143))
	assert_vector(_place(screen, ^"Panel")).is_equal(Vector2(21, 50))
	assert_vector(_place(screen, ^"Panel/Line0")).is_equal(Vector2(15, 25))
	assert_vector(_place(screen, ^"Panel/Line5")).is_equal(Vector2(15, 120))
	assert_float(_place(screen, ^"Panel/Arrow").y).is_equal(25.0)
	assert_float(_place(screen, ^"Panel/Bar/Thumb").y).is_equal(4.0)
	Mouse.move_onto(screen.get_node(^"Panel/Line2") as Control)
	assert_int(screen.cursor).is_equal(2)
	assert_float(_place(screen, ^"Panel/Arrow").y).is_equal(63.0)
	for _step in 5:
		_world.press("ui_down")
	assert_int(screen.offset).is_equal(2)
	assert_float(_place(screen, ^"Panel/Arrow").y).is_equal(120.0)
	assert_float(_place(screen, ^"Panel/Bar/Thumb").y).is_equal(100.0)
	screen._clock = 0.0
	screen._process(0.25)
	assert_float(_place(screen, ^"Panel/Arrow").x).is_equal(0.0)
	screen._process(0.25)
	assert_float(_place(screen, ^"Panel/Arrow").x).is_equal(-2.0)


func test_the_gifts_received_slide_a_line_no_key_taken_meanwhile() -> void:
	_receive([World.gift("a", {"title": "A"}), World.gift("b", {"title": "B"})])
	var screen := _received()
	assert_vector(_place(screen, ^"List/Line0")).is_equal(Vector2(19, 41))
	assert_vector(_place(screen, ^"List/Line1")).is_equal(Vector2(19, 69))
	assert_bool((screen.get_node(^"Bar") as Control).visible).is_true()
	assert_bool((screen.get_node(^"None") as Control).visible).is_false()
	_world.press("ui_down")
	assert_int(screen.cursor).is_equal(1)
	assert_vector(_place(screen, ^"List/Line0")).is_equal(Vector2(19, 69))
	_world.press("ui_up")
	assert_int(screen.cursor).is_equal(1)
	screen._process(0.125)
	assert_vector(_place(screen, ^"List/Line0")).is_equal(Vector2(19, 55))
	screen._process(0.13)
	assert_vector(_place(screen, ^"List/Line0")).is_equal(Vector2(19, 41))
	assert_float(_place(screen, ^"Bar/Thumb").y).is_equal(157.0)
	_world.press("ui_up")
	assert_int(screen.cursor).is_equal(0)


func test_a_gift_unfolds_in_half_a_second_and_pushes_the_others_down() -> void:
	_receive([World.gift("b"), World.gift("many", MANY)])
	var screen := _received()
	assert_float((screen.get_node(^"List/Line0/Window") as Control).size.y).is_equal(20.0)
	_world.press("ui_accept")
	assert_bool(screen.is_unfolded).is_true()
	_world.press("ui_cancel")
	assert_bool(screen.is_unfolded).is_true()
	screen._process(0.25)
	assert_float((screen.get_node(^"List/Line0/Window") as Control).size.y).is_equal(64.0)
	screen._process(0.25)
	assert_float((screen.get_node(^"List/Line0/Window") as Control).size.y).is_equal(107.0)
	assert_vector(_place(screen, ^"List/Line0/Border")).is_equal(Vector2(0, 104))
	assert_vector(_place(screen, ^"List/Line1")).is_equal(Vector2(19, 156))
	assert_vector(_place(screen, ^"Clip/Contents")).is_equal(Vector2(23, 63))
	assert_vector(_place(screen, ^"Clip/Contents/Slot3")).is_equal(Vector2(137, 36))
	assert_vector(_size(screen, ^"Clip/Contents/Slot0")).is_equal(Vector2(131, 32))
	assert_float((screen.get_node(^"Clip") as Control).size.y).is_equal(148.0)
	var said := screen.get_node(^"Clip/Contents/Slot0/Count") as Label
	assert_str(said.text).is_equal("x1")
	_world.press("ui_right")
	assert_str(said.text).is_equal("x3")
	var mark := (screen.get_node(screen.contents) as WgMysteryGiftContents).page_mark()
	assert_array([mark.is_visible_in_tree(), mark.text]).is_equal([true, "2/2"])
	# Under the four places, which end at 68, in the window; its text's top.
	assert_vector(_place(screen, ^"Clip/Contents/Page")).is_equal(Vector2(205, 66))
	await _world.frames_pass(2)
	Mouse.press_on(mark)
	assert_str(mark.text).is_equal("1/2")
	_world.press("ui_cancel")
	screen._process(0.5)
	assert_float((screen.get_node(^"List/Line0/Window") as Control).size.y).is_equal(20.0)
	assert_bool((screen.get_node(^"Clip/Contents") as Control).visible).is_false()
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_no_gift_received_says_so_in_a_line_s_window() -> void:
	var screen := _received()
	assert_bool((screen.get_node(^"None") as Control).is_visible_in_tree()).is_true()
	assert_bool((screen.get_node(^"Arrow") as Control).visible).is_false()
	assert_bool((screen.get_node(^"Bar") as Control).visible).is_false()


func test_a_gift_opens_through_its_five_drawings_then_shows_what_it_held() -> void:
	_receive([World.gift("many", MANY)])
	var screen := (
		_world.screens.open(&"mystery_gift_opening", {"gift": _gifts.received()[0]})
		as WgStudioMysteryGiftOpeningScreen
	)
	screen.set_process(false)
	var rows := []
	for seconds: float in [0.0, 3.0, 3.1, 3.2, 3.3, 3.39, 3.9]:
		screen.draw_at(seconds)
		var cut := (screen.get_node(^"Animation/Gift") as TextureRect).texture as AtlasTexture
		rows.append(cut.region.position.y / 64.0)
	assert_array(rows).is_equal([0.0, 0.0, 1.0, 2.0, 3.0, 4.0, 4.0])
	assert_vector(_size(screen, ^"Animation/Gift")).is_equal(Vector2(96, 64))
	assert_float(_place(screen, ^"Animation/Gift").x).is_equal(112.0)
	assert_vector(_place(screen, ^"Animation/Ground")).is_equal(Vector2(96, 140))
	assert_bool((screen.get_node(^"Keys") as CanvasItem).visible).is_false()
	screen._process(4.0)
	assert_bool((screen.get_node(^"Keys") as CanvasItem).visible).is_true()
	assert_vector(_size(screen, ^"Summary/Window")).is_equal(Vector2(279, 107))
	assert_str((screen.get_node(screen.title) as Label).text).is_equal("Many")
	assert_int((screen.get_node(screen.contents) as WgMysteryGiftContents).things.size()).is_equal(
		5
	)


func test_the_screens_open_without_a_picture_of_studio_s() -> void:
	_world.sandbox.write_json(
		"config/look.json", {"interface_folder": _world.sandbox.root + "none/"}
	)
	_receive([World.gift("a")])
	_world.turn_on()
	_received().close()
	_world.screens.open(&"mystery_gift_opening", {"gift": _gifts.received()[0]})
	assert_str(_world.top()).is_equal("mystery_gift_opening")


func test_the_importer_copies_the_pictures() -> void:
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	var copied := DirAccess.get_files_at(_world.sandbox.root + "game/interface/mystery_gift/")
	assert_array(Array(copied)).contains_exactly_in_any_order(
		SIZES.keys().map(func(picture: String) -> String: return picture + ".png")
	)
