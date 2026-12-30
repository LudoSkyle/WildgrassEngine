extends GdUnitTestSuite

# Studio's shop (feature 34): the engine's shop drawn as the reference
# draws it, for items and for Pokémon; pictures made by the test, their
# sizes Studio's, and a bitmap font whose letters' advances and ink the
# test knows.

const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const World := preload("res://tests/support/shop_world.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const Mouse := preload("res://tests/support/mouse.gd")

const FRAME := 1.0 / 60.0
const GOODS: Array[StringName] = [&"poke_ball", &"potion", &"bell", &"tm06"]

var _world: World


## A game's service: 7 tickets.
class TicketShops:
	extends WgShopsService

	func money() -> int:
		return 7

	func money_text(key: String) -> String:
		return {"wg.money.title": "Tickets", "wg.money.amount": "{money} T"}.get(key, key)


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	var folder := _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["shop/money_window", 126, 25],
		["shop/banner_en", 320, 26],
		["shop/banner_fr", 320, 27],
		["shop/button_list", 178, 34],
		["shop/arrow", 16, 14],
		["shop/item_desc_window", 306, 92],
		["shop/img_item_in_bag", 15, 11],
		["shop/pkm_desc_window", 306, 52],
		["shop/scroll", 6, 99],
		["shop/pkm_scroll", 6, 137],
		["shop/button_scroll", 8, 8],
	]:
		var path := folder + "%s.png" % picture[0]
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
		{"interface_folder": folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	_world.screens.set_scene(&"shop", "res://addons/wildgrass/studio/look/studio_shop_screen.tscn")
	# Letters the test measures: each 6 wide, its ink 5 from its start; a
	# space 3.
	var look := _look()
	var path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % path] = _bitmap_font()
	_world.bag.add_money(1000)


func after_test() -> void:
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


func _open(goods: Variant = GOODS, options := {}) -> WgStudioShopScreen:
	return _world.shop(goods, options) as WgStudioShopScreen


## Pikachu at 2500 (level 50), Meowth's second form at 500, Eevee at 300.
func _open_pokemon() -> WgStudioShopScreen:
	_world.pokemon_species()
	var goods := [
		{"species": &"pikachu", "price": 2500, "level": 50},
		{"species": &"meowth", "price": 500, "level": 15, "form": 1},
		{"species": &"eevee", "price": 300},
	]
	return _world.shops.open_pokemon(goods) as WgStudioShopScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	# Any crossfade over: the key reaches the screen.
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)


func _node(screen: Node, path: String) -> Control:
	return screen.get_node(path) as Control


## A text's top as the reference places it in a box `height` high at `y`:
## font 0's size 13 and ascent 10.
func _top(y: int, height: int) -> float:
	return y - 2 + (height - 13) / 2 + 13 - 10


## Each button's place, name, price and price's x; null when hidden.
func _buttons(screen: WgStudioShopScreen) -> Array:
	var shown := []
	var slot := 0
	while screen.button_node(slot) != null:
		var button := screen.button_node(slot)
		var price := button.get_node("Price") as Label
		shown.append(
			(
				[
					button.position,
					(button.get_node("Name") as Label).text,
					price.text,
					price.position.x
				]
				if button.visible
				else null
			)
		)
		slot += 1
	return shown


func _frames(screen: WgStudioShopScreen, count: int) -> void:
	for _frame in count:
		screen._process(FRAME)


func test_the_pictures_stand_where_the_reference_draws_them() -> void:
	var screen := _open()
	var places := {
		"Background": Vector2(-16, -16),
		"Money": Vector2(7, 4),
		"Banner": Vector2(0, 0),
		"Arrow": Vector2(105, 79),
		"Details": Vector2(7, 144),
		"Details/InBag": Vector2(256, 76),
		"Scroll": Vector2(310, 33),
		"Thumb": Vector2(309, 36),
	}
	for path: String in places:
		assert_that(_node(screen, path).position).override_failure_message(path).is_equal(
			places[path]
		)
	# The banner in the game's language; the windows' order, back to front.
	assert_that((_node(screen, "Banner") as TextureRect).size).is_equal(Vector2(320, 26))
	var order := ["Background", "Button0", "Money", "Banner", "Arrow", "Details", "Scroll", "Thumb"]
	var indexes := order.map(func(child: String) -> int: return _node(screen, child).get_index())
	var sorted := indexes.duplicate()
	sorted.sort()
	assert_array(indexes).is_equal(sorted)
	assert_bool(_node(screen, "Background").visible).is_true()


func test_in_french_the_banner_is_french_s() -> void:
	TranslationServer.set_locale("fr")
	var screen := _open()
	assert_that((_node(screen, "Banner") as TextureRect).size).is_equal(Vector2(320, 27))


func test_with_no_background_asked_the_map_shows_behind() -> void:
	var screen := _open(GOODS, {"background": false})
	assert_bool(_node(screen, "Background").visible).is_false()
	assert_bool(_node(screen, "Money").visible).is_true()


func test_three_buttons_about_the_cursor_s_line_the_second_chosen_their_prices_bare() -> void:
	var screen := _open()
	# Figures 6 wide, the last's ink 5: "200" ends at 170, from 153.
	(
		assert_array(_buttons(screen))
		. is_equal(
			[
				null,
				[Vector2(114, 68), "Poké Ball", "200", 153.0],
				[Vector2(128, 106), "Potion", "300", 153.0],
			]
		)
	)
	var first := screen.button_node(1)
	assert_object((first.get_node("Icon") as TextureRect).texture).is_null()
	assert_that((first.get_node("Icon") as Control).position).is_equal(Vector2(3, 2))
	assert_object((screen.button_node(2).get_node("Icon") as TextureRect).texture).is_same(
		_world.potion_icon
	)
	# The name centred by its ink in its 92 from 37: "Potion" inks 35.
	var name_label := screen.button_node(2).get_node("Name") as Label
	assert_that(name_label.position).is_equal(Vector2(37 + 28, _top(8, 18)))
	# The last line: no button after it.
	screen._cursor = 3
	screen._show_selected(true)
	(
		assert_array(_buttons(screen))
		. is_equal(
			[
				[Vector2(128, 30), "Bell", "500", 153.0],
				[Vector2(114, 68), "TM06", "3000", 147.0],
				null,
			]
		)
	)


func test_a_line_down_slides_the_buttons_up_13_twice_holds_then_draws_them_again() -> void:
	var screen := _open()
	_press("ui_down")
	# The details at once, the buttons as they were.
	assert_str((_node(screen, "Details/Name") as Label).text).is_equal("Potion")
	assert_int(screen.slide_frame).is_equal(0)
	assert_that(screen.button_node(1).position).is_equal(Vector2(114, 68))
	var places := func() -> Array:
		return range(3).map(func(slot: int) -> Vector2: return screen.button_node(slot).position)
	_frames(screen, 1)
	assert_array(places.call()).is_equal([Vector2(128, 17), Vector2(114, 55), Vector2(128, 93)])
	assert_str((screen.button_node(1).get_node("Name") as Label).text).is_equal("Poké Ball")
	# No key taken meanwhile.
	_press("ui_down")
	assert_dict(screen.selected()).contains_key_value("id", &"potion")
	_frames(screen, 1)
	assert_array(places.call()).is_equal([Vector2(128, 4), Vector2(114, 42), Vector2(128, 80)])
	_frames(screen, 1)
	assert_array(places.call()).is_equal([Vector2(128, 4), Vector2(114, 42), Vector2(128, 80)])
	_frames(screen, 1)
	assert_int(screen.slide_frame).is_equal(-1)
	(
		assert_array(_buttons(screen))
		. is_equal(
			[
				[Vector2(128, 30), "Poké Ball", "200", 153.0],
				[Vector2(114, 68), "Potion", "300", 153.0],
				[Vector2(128, 106), "Bell", "500", 153.0],
			]
		)
	)


func test_a_line_up_slides_them_down_12_twice_the_chosen_one_3_right_and_round_jumps() -> void:
	var screen := _open()
	_press("ui_down")
	_frames(screen, 4)
	_press("ui_up")
	var places := func() -> Array:
		return range(3).map(func(slot: int) -> Vector2: return screen.button_node(slot).position)
	_frames(screen, 2)
	assert_array(places.call()).is_equal([Vector2(128, 54), Vector2(120, 92), Vector2(128, 130)])
	_frames(screen, 2)
	assert_array(_buttons(screen)[1]).is_equal([Vector2(114, 68), "Poké Ball", "200", 153.0])
	# Going round the end: drawn at once.
	_press("ui_up")
	assert_int(screen.slide_frame).is_equal(-1)
	assert_array(_buttons(screen)[1]).is_equal([Vector2(114, 68), "TM06", "3000", 147.0])


func test_the_scroll_bar_s_thumb_goes_down_90_from_the_first_line_to_the_last() -> void:
	var screen := _open()
	var thumb := _node(screen, "Thumb")
	assert_float(thumb.position.y).is_equal(36.0)
	_press("ui_down")
	# A third of the way: 90 × 1 / 3.
	assert_float(thumb.position.y).is_equal(66.0)
	_frames(screen, 4)
	_press("ui_up")
	_frames(screen, 4)
	_press("ui_up")
	assert_float(thumb.position.y).is_equal(126.0)


func test_the_item_s_details_its_count_held_bare_beside_the_bag_s_picture() -> void:
	_world.bag.add(&"poke_ball", 7)
	var screen := _open()
	var written := {
		"Details/Name": ["Poké Ball", Vector2(22, _top(8, 9))],
		"Details/Description": ["A ball.", Vector2(10, _top(22, 16))],
		"Details/Held": ["7", Vector2(276, _top(76, 8))],
	}
	for path: String in written:
		var label := _node(screen, path) as Label
		assert_str(label.text).override_failure_message(path).is_equal(written[path][0])
		assert_that(label.position).override_failure_message(path).is_equal(written[path][1])
	# The description wrapped in its 286; nothing left told outside a
	# limited shop.
	var description := _node(screen, "Details/Description") as Label
	assert_int(description.autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
	assert_float(description.size.x).is_equal(286.0)
	assert_bool(_node(screen, "Details/Stock").visible).is_false()


func test_a_limited_shop_tells_what_is_left_in_colour_10() -> void:
	_world.shops.stock(&"corner", {&"potion": 2})
	var screen := _open(&"corner")
	var stock := _node(screen, "Details/Stock") as Label
	assert_bool(stock.visible).is_true()
	assert_str(stock.text).is_equal("Left: 2")
	assert_that(stock.position).is_equal(Vector2(23, _top(73, 13)))
	var palette := Image.load_from_file(_world.sandbox.root + "skins/_colors.png")
	assert_that(stock.get_theme_color(&"font_color")).is_equal(palette.get_pixel(10, 1))


func test_the_money_window_its_title_and_the_amount_against_the_right_in_white() -> void:
	var screen := _open()
	var title := _node(screen, "Money/Title") as Label
	var amount := _node(screen, "Money/Amount") as Label
	assert_str(title.text).is_equal("Money :")
	assert_str(amount.text).is_equal("$1,000")
	assert_that(title.position).is_equal(Vector2(5, _top(7, 11)))
	# "$1,000" inks 5 × 6 + 5 = 35: it ends at 118.
	assert_that(amount.position).is_equal(Vector2(118 - 35, _top(8, 9)))
	for label: Label in [title, amount]:
		assert_that(label.get_theme_color(&"font_color")).is_equal(Color.WHITE)
	# Bought: the amount follows the money, its right kept.
	_world.bag.spend(500)
	assert_str(amount.text).is_equal("$500")
	assert_float(amount.position.x).is_equal(118.0 - 23)


func test_the_money_window_says_the_shop_s_currency_its_words_the_game_s() -> void:
	_world.services.shops = TicketShops.new(
		_world.logger, _world.config, _world.items, _world.bag, _world.screens, _world.species
	)
	var screen := _world.shop([&"poke_ball"], {"currency": &"tickets"}) as WgShopScreen
	assert_str((_node(screen, "Money/Title") as Label).text).is_equal("Tickets :")
	assert_str((_node(screen, "Money/Amount") as Label).text).is_equal("7 T")


func test_the_reference_s_unshadowed_texts_have_no_shadow_its_names_theirs() -> void:
	var screen := _open()
	for path: String in [
		"Money/Title",
		"Money/Amount",
		"Button1/Price",
		"Details/Name",
		"Details/Description",
		"Details/Stock",
		"Details/Held",
	]:
		var label := _node(screen, path) as Label
		assert_int(label.get_child_count()).override_failure_message(path).is_equal(0)
		(
			assert_that(label.get_theme_color(&"font_shadow_color"))
			. override_failure_message(path)
			. is_equal(Color.TRANSPARENT)
		)
	var name_label := _node(screen, "Button1/Name") as Label
	assert_object(name_label.get_node_or_null("Shadow10")).is_not_null()
	assert_that(name_label.get_theme_color(&"font_shadow_color")).is_not_equal(Color.TRANSPARENT)


func test_the_arrow_steps_aside_every_other_half_second() -> void:
	var screen := _open()
	var arrow := _node(screen, "Arrow")
	_frames(screen, 29)
	assert_float(arrow.position.x).is_equal(105.0)
	_frames(screen, 2)
	assert_float(arrow.position.x).is_equal(104.0)
	_frames(screen, 30)
	assert_float(arrow.position.x).is_equal(105.0)


func test_bought_the_list_is_drawn_again_and_the_thumb_stays_at_the_cursor() -> void:
	var screen := _open()
	for _line in 2:
		_press("ui_down")
		_frames(screen, 4)
	# The Bell, kept once bought: Yes, then the thanks.
	for _step in 2:
		_world.press("ui_accept")
		_world.write()
	_world.press("ui_accept")
	assert_bool(_world.bag.has(&"bell")).is_true()
	(
		assert_array(_buttons(screen))
		. is_equal(
			[
				[Vector2(128, 30), "Potion", "300", 153.0],
				[Vector2(114, 68), "TM06", "3000", 147.0],
				null,
			]
		)
	)
	assert_float(_node(screen, "Thumb").position.y).is_equal(36.0 + 90 * 2 / 2)


func test_a_pokemon_shop_four_buttons_its_window_below_them() -> void:
	var screen := _open_pokemon()
	(
		assert_array(_buttons(screen))
		. is_equal(
			[
				null,
				[Vector2(114, 68), "Pikachu", "2500", 147.0],
				[Vector2(128, 106), "Meowth", "500", 153.0],
				[Vector2(128, 144), "Eevee", "300", 153.0],
			]
		)
	)
	assert_that((screen.button_node(1).get_node("Icon") as Control).position).is_equal(
		Vector2(2, 0)
	)
	var icon := (screen.button_node(1).get_node("Icon") as TextureRect).texture
	assert_object(icon).is_same(_world.pikachu_icon)
	assert_that(_node(screen, "Details").position).is_equal(Vector2(7, 184))
	var written := {
		"Details/Name": ["Pikachu", Vector2(20, _top(9, 9))],
		"Details/Level": ["Lv. 50", Vector2(14, _top(26, 16))],
		"Details/Genus": ["Mouse Pokémon", Vector2(58, _top(26, 16))],
	}
	for path: String in written:
		var label := _node(screen, path) as Label
		assert_str(label.text).override_failure_message(path).is_equal(written[path][0])
		assert_that(label.position).override_failure_message(path).is_equal(written[path][1])
		assert_int(label.get_child_count()).override_failure_message(path).is_equal(0)
	assert_that((_node(screen, "Details/Name") as Label).get_theme_color(&"font_color")).is_equal(
		Color.WHITE
	)
	assert_bool(_node(screen, "Details/Stock").visible).is_false()
	assert_object(screen.get_node_or_null("Details/InBag")).is_null()
	# Its own scroll bar: 128 long.
	assert_that((_node(screen, "Scroll") as TextureRect).size).is_equal(Vector2(6, 137))
	_press("ui_up")
	assert_float(_node(screen, "Thumb").position.y).is_equal(36.0 + 128)


func test_a_limited_pokemon_shop_tells_what_is_left_where_the_reference_writes_it() -> void:
	_world.pokemon_species()
	_world.shops.stock_pokemon(&"farm", [{"species": &"eevee", "price": 300, "count": 2}])
	var screen := _world.shops.open_pokemon(&"farm") as WgStudioShopScreen
	var stock := _node(screen, "Details/Stock") as Label
	assert_str(stock.text).is_equal("Left: 2")
	assert_that(stock.position).is_equal(Vector2(205, _top(27, 13)))


func test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing() -> void:
	var look := _look()
	WgStudioShopScreen._prepare(_world.services)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	var screen := _open()
	_press("ui_down")
	assert_dict(look.built).is_equal(built)
	screen.close()


func test_the_importer_copies_the_shop_s_pictures_both_banners_too() -> void:
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	(
		assert_array(Array(DirAccess.get_files_at(_world.sandbox.root + "game/interface/shop/")))
		. contains_exactly_in_any_order(
			[
				"arrow.png",
				"banner_en.png",
				"banner_fr.png",
				"button_list.png",
				"button_scroll.png",
				"img_item_in_bag.png",
				"item_desc_window.png",
				"money_window.png",
				"pkm_desc_window.png",
				"pkm_scroll.png",
				"scroll.png",
			]
		)
	)


# Feature 45: the pointer reaches the buttons about the cursor's line; the
# list slides a line to the one under it, the pointer waiting meanwhile; a
# click on the chosen one buys it.
func test_the_mouse_reaches_the_buttons_a_line_slides_a_click_buys() -> void:
	var screen := _open()
	_world.screens.advance(1.0)
	await get_tree().process_frame
	# The chosen line stays on the second button: over the third, nothing.
	Mouse.move_onto(screen.button_node(2))
	assert_dict(screen.selected()).contains_key_value("id", &"poke_ball")
	# Resting at the list's bottom edge: the next line, sliding.
	var last := screen.button_node(2)
	Mouse.move_onto(last, Vector2(4, last.size.y - 1))
	var edges := screen.get_node("PointerEdges") as Edges
	edges.advance(Edges.STEP_SECONDS)
	assert_dict(screen.selected()).contains_key_value("id", &"potion")
	assert_int(screen.slide_frame).is_equal(0)
	Mouse.press_on(screen.button_node(1), Vector2(4, 8))
	assert_bool(_world.dialogue.is_open()).is_false()
	_frames(screen, 4)
	assert_int(screen.slide_frame).is_equal(-1)
	Mouse.move_onto(screen.button_node(0), Vector2(4, 1))
	edges.advance(Edges.STEP_SECONDS)
	assert_dict(screen.selected()).contains_key_value("id", &"poke_ball")
	_frames(screen, 4)
	Mouse.press_on(screen.button_node(1))
	_world.write()
	assert_str(_world.box_text()).is_equal("How many Poké Balls?")
