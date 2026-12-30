extends GdUnitTestSuite

# Studio's bag (feature 27, step 3): the engine's bag screen drawn as the
# reference draws it; pictures made by the test, their sizes Studio's.

const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const World := preload("res://tests/support/walking_world.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")

var _world: World
var _folder := ""


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["bag/pockets_active", 160, 23],
		["bag/pockets_inactive", 160, 23],
		["bag/win_pocket", 98, 28],
		["bag/bag", 56, 464],
		["bag/bag_girl", 64, 464],
		["bag/button_list", 114, 24],
		["bag/arrow", 16, 14],
		["bag/scroll", 6, 169],
		["bag/button_scroll", 8, 8],
		["bag/win_info_compact", 141, 36],
		["bag/win_info_wide", 164, 157],
		["bag/num_x", 5, 6],
		["bag/icon_fav", 7, 6],
		["bag/selec_compact_shadow", 320, 240],
		["bag/selec_wide_shadow", 320, 240],
		["bag/overlay_en", 320, 28],
		["bag/search_bar", 233, 16],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["icons/return", 32, 32],
		["team/win_txt", 241, 23],
		["team/select_button", 122, 22],
	]:
		var path := _folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	_world.config.register(&"look", WgStudioLookConfig, "look")
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	Image.create(16, 16, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "skins/cursor.png"
	)
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": _folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	(
		_world
		. sandbox
		. write_json(
			"config/bag.json",
			{
				"info": "compact",
				"pockets":
				[
					{"id": "items", "name": "Items"},
					{"id": "medicine", "name": "Medicine"},
					{"id": "key_items", "name": "Key Items"},
					{"id": "favourites", "name": "Favourites", "registered": true},
				]
			}
		)
	)
	_world.screens.set_scene(&"bag", "res://addons/wildgrass/studio/look/studio_bag_screen.tscn")
	for at in 5:
		var item := WgItem.new()
		item.id = StringName("potion_%d" % at)
		item.name = "Potion %d" % at
		item.pocket = &"medicine"
		item.description = "Heals."
		_world.items.register(item)
		_world.bag.add(item.id, at + 1)
	var bell := WgItem.new()
	bell.id = &"bell"
	bell.name = "Bell"
	bell.pocket = &"key_items"
	bell.consumed = false
	_world.items.register(bell)
	_world.bag.add(&"bell")


func after_test() -> void:
	StudioWords.remove()
	_world.root.free()
	_world.cleanup()


func _open(more := {}) -> WgStudioBagScreen:
	var args := {"pocket": &"medicine"}
	args.merge(more, true)
	return _world.screens.open(&"bag", args) as WgStudioBagScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	# Any crossfade over: the key reaches the screen, one it starts ends.
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)
	_world.screens.advance(1.0)


## The choices' first wait gone by, as the reference waits before taking a
## key; `rest`: the rest after a move instead.
func _waited(screen: Node, rest := false) -> void:
	var frame := screen.get("_frame") as _Frame
	frame.advance(_Frame.CHOICE_REST if rest else _Frame.CHOICE_WAIT)


func _node(screen: WgStudioBagScreen, path: String) -> Control:
	return screen.get_node(path) as Control


## The region of an atlas cell shown by `path`.
func _region(screen: WgStudioBagScreen, path: String) -> Rect2:
	return ((_node(screen, path) as TextureRect).texture as AtlasTexture).region


## Each button's place and name, the hidden ones null.
func _buttons(screen: WgStudioBagScreen) -> Array:
	var shown := []
	for slot in WgStudioBagScreen.SLOTS:
		var button := _node(screen, "List/Button%d" % slot)
		shown.append(
			[button.position, (button.get_node("Name") as Label).text] if button.visible else null
		)
	return shown


func test_the_pictures_stand_where_the_reference_draws_them() -> void:
	var screen := _open()
	assert_that(_node(screen, "Pocket").position).is_equal(Vector2(15, 4))
	assert_str((_node(screen, "Pocket/Name") as Label).text).is_equal("Medicine")
	# Its box at (5, 6), 87 wide, 13 high; centred by its ink (no font here:
	# no ink, half the box; its ascent taken as its size).
	assert_that(_node(screen, "Pocket/Name").position).is_equal(Vector2(48, 4))
	assert_that(_node(screen, "Arrow").position).is_equal(Vector2(166, 72))
	assert_that(_node(screen, "Scroll").position).is_equal(Vector2(309, 36))
	assert_that(_node(screen, "Compact").position).is_equal(Vector2(9, 145))
	(
		assert_that(_node(screen, "Compact/Icon").position + _node(screen, "Compact").position)
		. is_equal(Vector2(10, 148))
	)
	assert_that(_node(screen, "Wide").position).is_equal(Vector2(0, 33))
	assert_that(_node(screen, "Keys").position).is_equal(Vector2(0, 214))
	assert_that(_node(screen, "SearchBar").position).is_equal(Vector2(3, 220))
	# The overlay on top of it all, but the key bar and the search bar.
	var order := screen.get_children().map(func(child: Node) -> String: return child.name)
	assert_int(order.find("Overlay")).is_greater(order.find("Wide"))
	assert_int(order.find("Keys")).is_greater(order.find("Overlay"))
	assert_int(order.find("SearchBar")).is_greater(order.find("Keys"))


func test_the_pockets_bar_the_shown_one_raised_and_the_bag_s_drawing_its_own() -> void:
	var screen := _open()
	var cells := _node(screen, "Pockets").get_children()
	assert_int(cells.size()).is_equal(4)
	(
		assert_array(cells.map(func(cell: Control) -> Vector2: return cell.position))
		. is_equal([Vector2(0, 198), Vector2(20, 192), Vector2(40, 198), Vector2(60, 198)])
	)
	# Medicine's cell is the third, key items the fifth, favourites the eighth.
	var cell_x := func(cell: TextureRect) -> float:
		return (cell.texture as AtlasTexture).region.position.x
	assert_array(cells.map(cell_x)).is_equal([0.0, 40.0, 80.0, 140.0])
	assert_that(_region(screen, "Bag")).is_equal(Rect2(0, 116, 56, 58))
	# Centred at (71, 103).
	assert_that(_node(screen, "Bag").position).is_equal(Vector2(43, 74))


## The bag open on `crafts`, a pocket of the game's between Items and
## Favourites, the look's `pocket_icons` as `icons`.
func _open_crafts(icons: Dictionary) -> WgStudioBagScreen:
	_world.config.add_source(&"look", func() -> Dictionary: return {"pocket_icons": icons})
	(
		_world
		. sandbox
		. write_json(
			"config/bag.json",
			{
				"pockets":
				[
					{"id": "items", "name": "Items"},
					{"id": "crafts", "name": "Crafts"},
					{"id": "favourites", "name": "Favourites", "registered": true},
				]
			}
		)
	)
	# Read again, had the bag read it already.
	_world.config.add_source(&"bag", func() -> Dictionary: return {})
	return _open({"pocket": &"crafts"})


func _pocket_regions(screen: WgStudioBagScreen) -> Array:
	return _node(screen, "Pockets").get_children().map(
		func(cell: TextureRect) -> Rect2: return (cell.texture as AtlasTexture).region
	)


func test_a_pocket_of_the_game_s_shows_the_cell_the_look_names() -> void:
	var screen := _open_crafts({"crafts": 3, "items": 1})
	assert_array(_pocket_regions(screen)).is_equal(
		[Rect2(20, 0, 20, 23), Rect2(60, 0, 20, 23), Rect2(140, 0, 20, 23)]
	)
	assert_that(_region(screen, "Bag")).is_equal(Rect2(0, 174, 56, 58))


func test_a_pocket_of_the_game_s_with_no_cell_or_a_wrong_one_shows_the_items() -> void:
	for icons: Dictionary in [{}, {"crafts": -1}, {"crafts": 8}]:
		var screen := _open_crafts(icons)
		assert_array(_pocket_regions(screen)).is_equal(
			[Rect2(0, 0, 20, 23), Rect2(0, 0, 20, 23), Rect2(140, 0, 20, 23)]
		)
		assert_that(_region(screen, "Bag")).is_equal(Rect2(0, 0, 56, 58))
		screen.close()


func test_sheets_of_another_size_keep_eight_cells_while_none_is_named_after_them() -> void:
	for picture: String in ["bag/pockets_active", "bag/pockets_inactive"]:
		Image.create(320, 46, false, Image.FORMAT_RGBA8).save_png(_folder + "%s.png" % picture)
	assert_array(_pocket_regions(_open_crafts({"crafts": 7}))).is_equal(
		[Rect2(0, 0, 40, 46), Rect2(280, 0, 40, 46), Rect2(280, 0, 40, 46)]
	)


func test_the_sheets_hold_the_game_s_cells_after_studio_s() -> void:
	for picture: Array in [
		["bag/pockets_active", 200, 23], ["bag/pockets_inactive", 200, 23], ["bag/bag", 56, 522]
	]:
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(
			_folder + "%s.png" % picture[0]
		)
	var screen := _open_crafts({"crafts": 8})
	assert_array(_pocket_regions(screen)).is_equal(
		[Rect2(0, 0, 20, 23), Rect2(160, 0, 20, 23), Rect2(140, 0, 20, 23)]
	)
	assert_that(_region(screen, "Bag")).is_equal(Rect2(0, 464, 56, 58))


func test_the_mouse_reaches_the_buttons_and_the_pockets_through_their_pictures() -> void:
	var screen := _open()
	_world.screens.advance(1.0)
	# The cursor's line stays on the third button: over the fifth, nothing.
	Mouse.move_onto(_node(screen, "List/Button4"))
	assert_str(screen.selected()).is_equal("potion_0")
	# At the first line, resting at the list's top edge: nothing, no going
	# round.
	Mouse.move_onto(_node(screen, "List/Button0"), Vector2(5, 1))
	(screen.get_node("PointerEdges") as Edges).advance(Edges.STEP_SECONDS)
	assert_str(screen.selected()).is_equal("potion_0")
	# Resting at the list's bottom edge: the next line, a step at a time.
	var last := _node(screen, "List/Button8") as Control
	Mouse.move_onto(last, Vector2(5, last.size.y - 1))
	var edges := screen.get_node("PointerEdges") as Edges
	edges.advance(Edges.STEP_SECONDS - 0.01)
	assert_str(screen.selected()).is_equal("potion_0")
	edges.advance(0.02)
	assert_str(screen.selected()).is_equal("potion_1")
	var cells := _node(screen, "Pockets").get_children()
	Mouse.press_on(cells[0])
	assert_str(screen.pocket).is_equal(String(screen.pockets[0]))
	Mouse.move_onto(cells[1])
	assert_str(screen.pocket).is_equal("medicine")
	# At the top again, the eighth button is the Cancel line.
	Mouse.press_on(_node(screen, "List/Button7"))
	# Gone once its crossfade is.
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()


func test_a_girl_has_her_bag() -> void:
	_world.trainer.girl = true
	var screen := _open()
	assert_that(_region(screen, "Bag")).is_equal(Rect2(0, 116, 64, 58))
	assert_that(_node(screen, "Bag").position).is_equal(Vector2(39, 74))


func test_the_list_s_nine_buttons_about_the_cursor_s_line_the_third() -> void:
	var screen := _open()
	assert_array(_buttons(screen)).is_equal(
		[
			null,
			null,
			[Vector2(183, 68), "Potion 0"],
			[Vector2(191, 93), "Potion 1"],
			[Vector2(191, 118), "Potion 2"],
			[Vector2(191, 143), "Potion 3"],
			[Vector2(191, 168), "Potion 4"],
			[Vector2(191, 193), "Cancel"],
			null
		]
	)
	_press("ui_up")
	# Round to the Cancel line.
	assert_array(_buttons(screen)).is_equal(
		[
			[Vector2(191, 18), "Potion 3"],
			[Vector2(191, 43), "Potion 4"],
			[Vector2(183, 68), "Cancel"],
			null,
			null,
			null,
			null,
			null,
			null
		]
	)


func test_a_line_at_a_time_slides_in_three_frames_and_going_round_jumps() -> void:
	var screen := _open()
	_press("ui_down")
	assert_float(screen.slide).is_equal(25.0)
	assert_float(_node(screen, "List").position.y).is_equal(25.0)
	for frame in 2:
		screen._process(1.0 / 60.0)
	assert_float(snappedf(screen.slide, 0.01)).is_equal(8.33)
	screen._process(1.0 / 60.0)
	assert_float(screen.slide).is_equal(0.0)
	_press("ui_up")
	assert_float(screen.slide).is_equal(-25.0)
	screen._process(1.0)
	_press("ui_up")
	assert_float(screen.slide).is_equal(0.0)


func test_turning_a_pocket_shakes_the_bag_and_it_rests_where_it_was() -> void:
	var screen := _open()
	_press("ui_right")
	var places: Array[float] = []
	for frame in 8:
		places.append(_node(screen, "Bag").position.x + 28)
		screen._process(1.0 / 60.0)
	assert_array(places).is_equal([71.0, 70.0, 69.0, 70.0, 70.0, 72.0, 73.0, 71.0])
	assert_int(screen.shake_frame).is_equal(-1)
	assert_float(_node(screen, "Bag").position.x + 28).is_equal(71.0)
	# The pocket and its drawing turned at once.
	assert_str((_node(screen, "Pocket/Name") as Label).text).is_equal("Key Items")
	assert_that(_region(screen, "Bag").position.y).is_equal(4 * 58.0)


func test_the_background_drifts_and_the_arrow_steps_aside_every_other_half_second() -> void:
	var screen := _open()
	screen._process(0.25)
	assert_that(_node(screen, "Background").position).is_equal(Vector2(-8, -8))
	assert_float(_node(screen, "Arrow").position.x).is_equal(166.0)
	screen._process(0.5)
	assert_float(_node(screen, "Arrow").position.x).is_equal(165.0)
	assert_that(_node(screen, "Background").position).is_equal(Vector2(-8, -8))


func test_the_compact_info_or_the_wide_one_as_the_bag_shows_items() -> void:
	var screen := _open()
	_press("ui_down")
	assert_bool(_node(screen, "Compact").visible).is_true()
	assert_bool(_node(screen, "Bag").visible).is_true()
	assert_bool(_node(screen, "Wide").visible).is_false()
	assert_str((_node(screen, "Compact/Name") as Label).text).is_equal("Potion 1")
	# The font's own figures, as the reference writes a count.
	assert_str((_node(screen, "Compact/Count") as Label).text).is_equal("╡")
	_press("ui_focus_next")
	assert_bool(_node(screen, "Wide").visible).is_true()
	assert_bool(_node(screen, "Bag").visible).is_false()
	assert_str((_node(screen, "Wide/Description") as Label).text).is_equal("Heals.")
	# Its shadow wraps as it does.
	for copy: Node in _node(screen, "Wide/Description").get_children():
		assert_int((copy as Label).autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
	assert_bool(_node(screen, "Wide/Favourite").visible).is_false()
	_world.bag.register(&"potion_1")
	assert_bool(_node(screen, "Wide/Favourite").visible).is_true()


func test_the_cancel_line_shows_the_return_icon_and_nothing_else() -> void:
	var screen := _open()
	_press("ui_up")
	var icon := (_node(screen, "Compact/Icon") as TextureRect).texture
	assert_object(icon).is_not_null()
	assert_that(icon.get_size()).is_equal(Vector2(32, 32))
	assert_str((_node(screen, "Compact/Name") as Label).text).is_empty()
	assert_bool(_node(screen, "Compact/Times").visible).is_false()
	# The wide info shows the same icon, not the last item's.
	_press("ui_focus_next")
	assert_object((_node(screen, "Wide/Icon") as TextureRect).texture).is_same(icon)


func test_an_item_not_consumed_shows_no_count() -> void:
	var screen := _open({"pocket": &"key_items"})
	assert_str((_node(screen, "Compact/Name") as Label).text).is_equal("Bell")
	assert_bool(_node(screen, "Compact/Times").visible).is_false()


func test_the_scroll_bar_s_thumb_follows_the_line() -> void:
	var screen := _open()
	assert_that(_node(screen, "Thumb").position).is_equal(Vector2(308, 36))
	_press("ui_down")
	_press("ui_down")
	assert_that(_node(screen, "Thumb").position).is_equal(Vector2(308, 36 + 160 * 2 / 5))
	_press("ui_up")
	_press("ui_up")
	_press("ui_up")
	assert_that(_node(screen, "Thumb").position).is_equal(Vector2(308, 196))


func test_a_game_s_choice_is_asked_too_and_may_take_the_item_away() -> void:
	_world.bag.add_choice(
		&"eat",
		"Eat",
		func(item: WgItem) -> void: _world.bag.remove(item.id, _world.bag.count(item.id)),
		"",
		&"toss"
	)
	var screen := _open()
	_press("ui_down")
	for left: Array in [
		[["Potion 0", "Potion 2", "Potion 3", "Potion 4", "Cancel"], &"potion_2"],
		[["Potion 0", "Potion 3", "Potion 4", "Cancel"], &"potion_3"],
	]:
		_press("ui_accept")
		_waited(screen)
		_press("ui_accept")
		await get_tree().process_frame
		assert_array(screen.shown_lines()).is_equal(left[0])
		assert_str(screen.selected()).is_equal(left[1])
		assert_int(screen.choice).is_equal(-1)
	assert_str((_node(screen, "Compact/Name") as Label).text).is_equal("Potion 3")
	# An item the engine offers nothing for.
	_press("ui_right")
	_press("ui_accept")
	_waited(screen)
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.bag.has(&"bell")).is_false()
	assert_array(screen.shown_lines()).is_equal(["Cancel"])
	assert_str(screen.selected()).is_empty()


func test_while_asking_the_screen_is_shaded_as_its_info_is() -> void:
	var screen := _open()
	_press("ui_accept")
	assert_bool(_node(screen, "CompactShade").visible).is_true()
	assert_bool(_node(screen, "WideShade").visible).is_false()
	_waited(screen)
	_press("ui_cancel")
	await get_tree().process_frame
	assert_bool(_node(screen, "CompactShade").visible).is_false()
	_press("ui_focus_next")
	_press("ui_accept")
	assert_bool(_node(screen, "WideShade").visible).is_true()
	assert_bool(_node(screen, "CompactShade").visible).is_false()


func test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing() -> void:
	var services := _world.services
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	# Its keys' font too, and the overlay of the language shown.
	look.fonts = {
		"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16},
		"20": {"file": "Small.ttf", "size": 11, "line": 13}
	}
	TranslationServer.set_locale("fr")
	WgStudioBagScreen._prepare(services)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	var screen := _open()
	_press("ui_focus_next")
	assert_dict(look.built).is_equal(built)
	screen.close()
	TranslationServer.set_locale("en")


func test_the_search_bar_shows_while_searching() -> void:
	var screen := _open()
	screen._start_search()
	assert_bool(_node(screen, "SearchBar").visible).is_true()
	assert_str((_node(screen, "Pocket/Name") as Label).text).is_equal("Searching...")
	# A letter typed: the buttons show what it finds.
	screen._type("b")
	var names := (
		_buttons(screen)
		. filter(func(button: Variant) -> bool: return button != null)
		. map(func(button: Array) -> String: return button[1])
	)
	assert_bool(names.has("Bell")).is_true()
	screen._end_search(&"")
	assert_bool(_node(screen, "SearchBar").visible).is_false()


func test_the_key_buttons_say_what_each_key_does_in_the_mode() -> void:
	var words := func(screen: WgStudioBagScreen) -> Array:
		return range(4).map(
			func(at: int) -> String:
				return (screen.get_node("Keys/Key%d" % at).get_child(1) as Label).text
		)
	var screen := _open()
	assert_array(words.call(screen)).is_equal([": action", ": info", ": sort", ": quit"])
	assert_that(_node(screen, "Keys/Key3").position).is_equal(Vector2(243, 5))
	_press("ui_cancel")
	var hold := _open({"mode": &"hold"})
	assert_array(words.call(hold)).is_equal([": give", ": info", ": sort", ": cancel"])
	_press("ui_cancel")
	var plant := _open({"mode": &"plant"})
	assert_array(words.call(plant)).is_equal([": plant", ": info", ": sort", ": cancel"])
	_press("ui_cancel")
	# In a battle (feature 33): used, or cancelled.
	var battle := _open({"mode": &"battle"})
	assert_array(words.call(battle)).is_equal([": use", ": info", ": sort", ": cancel"])


func test_selling_its_price_ends_at_140_of_the_compact_info_and_its_key_says_sell() -> void:
	(_world.items.item(&"potion_0") as WgItem).price = 300
	# Letters 6 apart, their ink 5: "$150" 23 wide.
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % path] = _bitmap_font()
	var screen := _open({"mode": &"sell"})
	var price := _node(screen, "Compact/Price") as Label
	assert_bool(price.visible).is_true()
	assert_str(price.text).is_equal("$150")
	# Its right at 140; its top as the reference sets a text 13 high at y 1
	# (2 above, the font's 3 between its size and its ascent below).
	assert_that(price.position).is_equal(Vector2(140 - 23, 1 - 2 + 3))
	var palette_color := (screen.get("_frame") as _Frame).color_pair(10)[0]
	assert_that(price.get_theme_color(&"font_color")).is_equal(palette_color)
	assert_object(price.get_node_or_null("Shadow10")).is_not_null()
	assert_str((screen.get_node("Keys/Key0").get_child(1) as Label).text).is_equal(": sell")
	assert_str((screen.get_node("Keys/Key3").get_child(1) as Label).text).is_equal(": cancel")
	_press("ui_cancel")
	# Not selling: no price.
	var shown := _open()
	assert_bool(_node(shown, "Compact/Price").visible).is_false()


func test_with_the_pc_its_keys_say_what_confirm_does_and_the_counts_are_the_pc_s() -> void:
	_world.pc.add(&"potion_0", 7)
	var expected := {
		&"deposit": [": store", ": info", ": sort", ": cancel"],
		&"withdraw": [": take out", ": info", ": cancel"],
		&"toss_stored": [": toss", ": info", ": cancel"],
	}
	for mode: StringName in expected:
		var screen := _open({"mode": mode})
		var words := []
		for at in 4:
			var key := screen.get_node("Keys/Key%d" % at) as Control
			if key.visible:
				words.append((key.get_child(1) as Label).text)
		assert_array(words).is_equal(expected[mode])
		var count := (_node(screen, "Compact/Count") as Label).text
		assert_str(count).is_equal(_Frame.figures(1 if mode == &"deposit" else 7))
		screen.close()


func _bitmap_font() -> FontFile:
	var font := FontFile.new()
	font.fixed_size = 13
	var size := Vector2i(13, 0)
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	font.set_texture_image(0, size, 0, Image.create(8, 16, false, Image.FORMAT_RGBA8))
	for code in range(32, 127):
		font.set_glyph_advance(0, 13, code, Vector2(6, 0))
		font.set_glyph_offset(0, size, code, Vector2(-1, -10))
		font.set_glyph_size(0, size, code, Vector2(7, 12))
		font.set_glyph_uv_rect(0, size, code, Rect2(0, 0, 7, 12))
		font.set_glyph_texture_idx(0, size, code, 0)
	return font


func test_opened_by_name_alone_it_is_the_engine_s_bag_drawn_as_studio_s() -> void:
	var screen := _open()
	assert_object(screen).is_instanceof(WgBagScreen)
	assert_str(screen.selected()).is_equal("potion_0")


func test_a_game_that_never_declared_the_look_gets_it_declared() -> void:
	var Registry := preload("res://addons/wildgrass/core/config/config_registry.gd")
	var Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
	var registry: Object = Registry.new(Paths.new(false), _world.logger)
	assert_bool(registry.call(&"is_registered", &"look")).is_false()
	_world.services.config = registry
	var screen := _open()
	assert_bool(registry.call(&"is_registered", &"look")).is_true()
	assert_str(screen.look.interface_folder).is_equal(_folder)
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return line.contains("unknown config"))
		)
		. is_empty()
	)


## The choices shown, a disabled one in brackets.
func _choices(screen: WgStudioBagScreen) -> Array:
	var shown := []
	for at in 9:
		var label := screen.get_node_or_null("Choices/Choice%d" % at) as Label
		if label != null:
			shown.append(label.text)
	return shown


func test_an_item_s_choices_in_button_windows_its_question_on_the_bottom_line() -> void:
	(_world.items.item(&"potion_0") as WgItem).usable = true
	# Its name a label, as an imported game's: shown in words.
	(_world.items.item(&"potion_0") as WgItem).name = "wg.bag.toss"
	var screen := _open()
	_press("ui_accept")
	assert_bool(_world.dialogue.is_open()).is_false()
	var line := _node(screen, "Line")
	assert_bool(line.visible).is_true()
	assert_that(line.position).is_equal(Vector2(0, 217))
	assert_str((line.get_node("Text") as Label).text).is_equal("Toss is selected.")
	# The line covers the first three key buttons.
	(
		assert_array(
			range(4).map(func(at: int) -> bool: return _node(screen, "Keys/Key%d" % at).visible)
		)
		. is_equal([false, false, false, true])
	)
	assert_array(_choices(screen)).is_equal(["Register", "Toss", "Cancel"])
	var choices := _node(screen, "Choices")
	# Against x 306, its rows' bottom at y 200, 16 a row and 6 more.
	assert_float(choices.position.x + choices.size.x).is_equal(306.0)
	assert_float(choices.position.y).is_equal(200.0 - 16 * 3)
	assert_float(choices.size.y).is_equal(16.0 * 3 + 6)
	assert_that(_node(screen, "Choices/Cursor").position).is_equal(Vector2(8, 3))
	_waited(screen)
	_press("ui_up")
	assert_that(_node(screen, "Choices/Cursor").position).is_equal(Vector2(8, 35))
	_waited(screen, true)
	_press("ui_down")
	_waited(screen, true)
	_press("ui_down")
	assert_int(screen.choice).is_equal(1)
	# Toss: one only, asked in the message box, as the reference.
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_node(screen, "Choices").visible).is_false()
	assert_bool(line.visible).is_false()
	assert_bool(_world.dialogue.is_open()).is_true()


func test_cancel_answers_as_the_question_says_and_the_keys_come_back() -> void:
	(_world.items.item(&"potion_0") as WgItem).usable = true
	var screen := _open()
	_press("ui_accept")
	_waited(screen)
	_press("ui_accept")
	await get_tree().process_frame
	_waited(screen)
	# Register: where, the four keys and Favourite; cancel registers nothing.
	assert_array(_choices(screen)).is_equal(["↑", "←", "↓", "→", "Favourite"])
	assert_str((_node(screen, "Line/Text") as Label).text).is_equal("Register Potion 0 where?")
	_press("ui_cancel")
	await get_tree().process_frame
	assert_array(_world.bag.registered()).is_empty()
	assert_bool(_node(screen, "Choices").visible).is_false()
	(
		assert_array(
			range(4).map(func(at: int) -> bool: return _node(screen, "Keys/Key%d" % at).visible)
		)
		. is_equal([true, true, true, true])
	)
	# The sort's, cancel its last.
	_press("ui_focus_prev")
	assert_array(_choices(screen)).is_equal(
		["By Name", "By Number", "Favourites first", "Search", "Cancel"]
	)
	_waited(screen)
	_press("ui_cancel")
	await get_tree().process_frame
	assert_bool(screen.is_closed()).is_false()
	assert_int(screen.choice).is_equal(-1)


func test_each_text_stands_in_its_box_as_the_reference_gives_it() -> void:
	_world.bag.add(&"potion")
	var screen := _open()
	# No font here: a text's top 2 above its box, and half what its box
	# has more than the font's 13 (its ascent taken as its size).
	var places := {
		"Compact/Count": Vector2(41, -1),
		"Compact/Name": Vector2(36, 14),
		"Wide/Count": Vector2(41, -1),
		"Wide/Name": Vector2(34, 15),
		"Wide/Description": Vector2(3, 36),
		"SearchBar/Letters": Vector2(29, -1),
		"Line/Text": Vector2(5, 4),
		"Keys/Key0": Vector2(3, 5),
	}
	for path: String in places:
		assert_that(_node(screen, path).position).override_failure_message(path).is_equal(
			places[path]
		)
	assert_that((_node(screen, "Keys/Key0").get_child(1) as Control).position).is_equal(
		Vector2(17, 1)
	)
	# The pocket's name and the keys' words written in their shadows too.
	for written: Node in [_node(screen, "Pocket/Name"), _node(screen, "Keys/Key0").get_child(1)]:
		for shadow: String in ["Shadow10", "Shadow01"]:
			(
				assert_str((written.get_node(shadow) as Label).text)
				. override_failure_message(shadow)
				. is_equal((written as Label).text)
			)
	assert_str((_node(screen, "Pocket/Name") as Label).text).is_not_empty()


func test_a_key_button_clicked_presses_its_key_released_on_it_shown_pressed_meanwhile() -> void:
	var screen := _open()
	_world.screens.advance(1.0)
	var info := _node(screen, "Keys/Key1")
	var quit := _node(screen, "Keys/Key3")
	var wide := _world.services.bag.info()
	Mouse.down_on(info)
	assert_float(_region(screen, "Keys/Key1").position.y).is_equal(20.0)
	assert_str(_world.services.bag.info()).is_equal(wide)
	# Let go off it: nothing, shown back.
	Mouse.up_on(info, Vector2(-30, 5))
	assert_float(_region(screen, "Keys/Key1").position.y).is_equal(0.0)
	assert_str(_world.services.bag.info()).is_equal(wide)
	# The right button presses nothing.
	Mouse.press_on(info, Vector2.INF, MOUSE_BUTTON_RIGHT)
	assert_float(_region(screen, "Keys/Key1").position.y).is_equal(0.0)
	assert_str(_world.services.bag.info()).is_equal(wide)
	# X, the info key.
	Mouse.press_on(info)
	assert_str(_world.services.bag.info()).is_not_equal(wide)
	assert_float(_region(screen, "Keys/Key1").position.y).is_equal(0.0)
	# A screen over the bag: its keys are not the bag's.
	_world.screens.register(&"over", _world.sandbox.scene("over.tscn", RecordingScreen))
	var over := _world.screens.open(&"over") as RecordingScreen
	_world.screens.advance(1.0)
	Mouse.press_on(quit)
	assert_array(over.inputs).is_empty()
	assert_float(_region(screen, "Keys/Key3").position.y).is_equal(0.0)
	over.close()
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_false()
	Mouse.press_on(quit)
	# The bag closes, as at its cancel key.
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()
