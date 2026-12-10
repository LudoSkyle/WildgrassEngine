extends GdUnitTestSuite

# Studio's trainer card (feature 35): the engine's card drawn as the
# reference draws it; pictures made by the test, their sizes Studio's, and a
# bitmap font whose letters' advances and ink the test knows.

const World := preload("res://tests/support/walking_world.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")

## 15 March 2026, noon UTC.
const STARTED := 1773576000

var _world: World
var _folder := ""
var _french := Translation.new()


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["tcard/background", 320, 240],
		["tcard/badges", 64, 128],
	]:
		var path := _folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(_world.sandbox.root + "skins/_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": _folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	_world.screens.set_scene(
		&"trainer_card", "res://addons/wildgrass/studio/look/studio_trainer_card_screen.tscn"
	)
	_french.locale = "fr"
	for word: Array in [
		["wg.card.started_word", "Debut de l'aventure :"],
		["wg.card.id_word", "No ID :"],
		["wg.slots.badges", "Badges :"],
		["wg.slots.time", "Temps de jeu :"],
		["wg.card.time_separator", ":"],
		["wg.card.key_quit", ": quitter"],
	]:
		_french.add_message(word[0], word[1])
	TranslationServer.add_translation(_french)
	_world.trainer.random.seed = 3
	_world.trainer.now = func() -> int: return STARTED
	_world.trainer.time_zone = func() -> int: return 0
	_world.trainer.reset()
	_world.trainer.config().badges.assign(
		range(1, 49).map(func(n: int) -> String: return "badge_%d" % n)
	)
	# Letters the test measures: each 6 wide, its ink 5 from its start; a
	# space 3.
	var look := _look()
	var path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % path] = _bitmap_font()


func after_test() -> void:
	TranslationServer.remove_translation(_french)
	StudioWords.remove()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _bitmap_font() -> FontFile:
	var font := FontFile.new()
	font.fixed_size = 13
	var size := Vector2i(13, 0)
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	font.set_texture_image(0, size, 0, Image.create(8, 16, false, Image.FORMAT_RGBA8))
	for code in range(32, 127):
		var glyph: Array = [3, 21, 0] if code == 32 else [6, 0, 5]
		font.set_glyph_advance(0, 13, code, Vector2(glyph[0], 0))
		font.set_glyph_offset(0, size, code, Vector2(glyph[1] - 1, -10))
		font.set_glyph_size(0, size, code, Vector2(glyph[2] + 2, 12))
		font.set_glyph_uv_rect(0, size, code, Rect2(0, 0, glyph[2] + 2, 12))
		font.set_glyph_texture_idx(0, size, code, 0)
	return font


func _open() -> WgStudioTrainerCardScreen:
	return _world.screens.open(&"trainer_card") as WgStudioTrainerCardScreen


## A text's top as the reference places it in a box 16 high at `y`: font
## 0's size 13 and ascent 10.
func _top(y: float) -> float:
	return y - 2 + floori((16 - 13) / 2.0) + 13 - 10


func _look_color(id: int) -> Color:
	var palette := Image.load_from_file(_world.sandbox.root + "skins/_colors.png")
	return palette.get_pixel(id, 1)


func _card_picture(size: int) -> void:
	var look := WgPlayerLook.new()
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	look.boy = {&"card": ImageTexture.create_from_image(image)}
	_world.player_look.set_look(look)


func _the_card_as_played() -> void:
	_world.trainer.boy_id = 123456789
	_world.trainer.name = "Alex"
	_world.bag.add_money(950)
	# An hour and five minutes.
	_world.clock.restore({"seconds": 3925.0})


func test_the_texts_stand_where_the_reference_writes_them_in_its_colour_9() -> void:
	_the_card_as_played()
	var screen := _open()
	for written: Array in [
		[&"started", "Adventure started on: 15/03/2026", Vector2(4, _top(4))],
		# "950$" inks 3 × 6 + 5 = 23: right in the box from 225, 88 wide.
		[&"money", "950$", Vector2(225 + 88 - 23, _top(4))],
		# "Alex" inks 23: centred in the box from 217, 96 wide.
		[&"name", "Alex", Vector2(217 + 36, _top(26))],
		[&"id", "ID No.: 56789", Vector2(217, _top(128))],
		[&"badges", "Badges: 0", Vector2(122, _top(156))],
		[&"time", "Time: 01 : 05", Vector2(122, _top(190))],
	]:
		var made := screen.text_node(written[0])
		assert_str(made.text).override_failure_message(str(written[0])).is_equal(written[1])
		assert_vector(made.position).override_failure_message(str(written[0])).is_equal(written[2])
		assert_that(made.get_theme_color(&"font_color")).is_equal(_look_color(9))


func test_in_french_the_card_says_studio_s_french_lines() -> void:
	_the_card_as_played()
	_world.texts.language = "fr"
	var screen := _open()
	assert_str(screen.text_node(&"started").text).is_equal("Debut de l'aventure : 15/03/2026")
	assert_str(screen.text_node(&"id").text).is_equal("No ID : 56789")
	assert_str(screen.text_node(&"badges").text).is_equal("Badges : 0")
	assert_str(screen.text_node(&"time").text).is_equal("Temps de jeu : 01 : 05")
	assert_str((screen.get_node("Keys/Key3/Word") as Label).text).is_equal(": quitter")


func test_a_short_id_keeps_five_digits_and_more_money_moves_left() -> void:
	_world.trainer.boy_id = 42
	_world.bag.add_money(123456)
	var screen := _open()
	assert_str(screen.text_node(&"id").text).is_equal("ID No.: 00042")
	assert_str(screen.text_node(&"money").text).is_equal("123456$")
	# 6 × 6 + 5 = 41.
	assert_float(screen.text_node(&"money").position.x).is_equal(225.0 + 88 - 41)


func test_a_game_saved_before_the_start_was_kept_writes_no_date() -> void:
	_world.trainer.started = 0
	assert_str(_open().text_node(&"started").text).is_empty()


func test_the_pictures_stand_where_the_reference_puts_them_the_quit_key_alone() -> void:
	var screen := _open()
	assert_vector((screen.get_node("Background") as Control).position).is_equal(Vector2(-16, -16))
	var panels := screen.get_node("Panels") as TextureRect
	assert_vector(panels.position).is_equal(Vector2.ZERO)
	assert_vector(panels.size).is_equal(Vector2(320, 240))
	var shown := []
	for at in 4:
		shown.append((screen.get_node("Keys/Key%d" % at) as Control).visible)
	assert_array(shown).is_equal([false, false, false, true])
	assert_str((screen.get_node("Keys/Key3/Word") as Label).text).is_equal(": quit")


func test_each_of_region_1_s_badges_stands_in_its_panel_shown_once_won() -> void:
	_world.trainer.give_badge(&"badge_2")
	_world.trainer.give_badge(&"badge_7")
	# Region 2's first: counted, not drawn.
	_world.trainer.give_badge(&"badge_9")
	var screen := _open()
	assert_object(screen.badge_node(8)).is_null()
	var shown := []
	for index in 8:
		var badge := screen.badge_node(index)
		var cut := badge.texture as AtlasTexture
		assert_vector(badge.position).is_equal(
			Vector2(14 + 48 * (index % 2), 30 + 49 * (index / 2))
		)
		assert_vector(badge.size).is_equal(Vector2(32, 32))
		assert_that(cut.region).is_equal(Rect2(32 * (index % 2), 32 * (index / 2), 32, 32))
		if badge.visible:
			shown.append(index)
	assert_array(shown).is_equal([1, 6])
	assert_str(screen.text_node(&"badges").text).is_equal("Badges: 3")


func test_the_player_s_picture_is_centred_in_its_frame_as_the_reference_sets_its_origin() -> void:
	_card_picture(80)
	var player := _open().player_node()
	assert_bool(player.visible).is_true()
	# (80 − 80) / 2 = 0 and (80 − 73) / 2 = 3, rounded down.
	assert_vector(player.position).is_equal(Vector2(222, 46))
	assert_vector(player.size).is_equal(Vector2(80, 80))
	_world.screens.top().close()
	_world.screens.advance(1.0)
	_card_picture(96)
	player = _open().player_node()
	# 8 and 11.
	assert_vector(player.position).is_equal(Vector2(214, 38))
	assert_vector(player.size).is_equal(Vector2(96, 96))


func test_without_a_card_picture_none_shows() -> void:
	assert_bool(_open().player_node().visible).is_false()


func test_cancel_closes_without_a_sound() -> void:
	var screen := _open()
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)
	_world.screens.advance(1.0)
	assert_bool(event.has_meta(&"quiet")).is_true()
	assert_bool(screen.is_closed()).is_true()


func _click(pressed: bool, at: Vector2, button := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = pressed
	click.position = at
	return click


func test_a_click_released_on_the_quit_key_closes_the_card() -> void:
	var screen := _open()
	_world.screens.advance(1.0)
	var quit := screen.get_node("Keys/Key3") as Control
	assert_int(quit.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	quit.gui_input.emit(_click(true, Vector2(10, 5)))
	quit.gui_input.emit(_click(false, Vector2(10, 5), MOUSE_BUTTON_RIGHT))
	quit.gui_input.emit(_click(false, quit.size + Vector2(1, 1)))
	# Past any crossfade a close would start.
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_false()
	quit.gui_input.emit(_click(false, Vector2(10, 5)))
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()


func test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing() -> void:
	var look := _look()
	look.fonts = {
		"0": look.fonts["0"],
		"20": {"file": "Small.ttf", "size": 11, "line": 13},
	}
	# Font 0 not read yet either.
	look.built.erase("font %s 13" % look.fonts_folder.path_join(str(look.fonts["0"]["file"])))
	WgStudioTrainerCardScreen._prepare(_world.services)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	_card_picture(80)
	_open()
	assert_dict(look.built).is_equal(built)


func test_the_importer_copies_every_trainer_card_picture() -> void:
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/interface/tcard")
	for picture: String in ["background", "badges", "player_m", "hero_01_red"]:
		Image.create(4, 4, false, Image.FORMAT_RGBA8).save_png(
			_world.sandbox.root + "graphics/interface/tcard/%s.png" % picture
		)
	_world.sandbox.write("graphics/interface/tcard/notes.txt", "not a picture")
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	(
		assert_array(Array(DirAccess.get_files_at(_world.sandbox.root + "game/interface/tcard/")))
		. contains_exactly_in_any_order(
			[
				"background.png",
				"badges.png",
				"button_background.png",
				"player_m.png",
				"hero_01_red.png"
			]
		)
	)
