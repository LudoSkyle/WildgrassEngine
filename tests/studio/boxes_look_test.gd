extends GdUnitTestSuite

# Studio's PC (feature 37): the engine's box screen drawn as the reference
# draws it; pictures made by the test, their sizes Studio's; keys simulated,
# time given by hand.

const World := preload("res://tests/support/boxes_screen_world.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	var folder := _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["team/win_txt", 241, 23],
		["team/select_button", 122, 22],
		["pc/frame", 320, 240],
		["pc/frame_split", 4, 190],
		["pc/win_modes", 160, 63],
		["pc/modes", 24, 70],
		["pc/slots", 188, 156],
		["pc/select", 34, 34],
		["pc/name_frame", 118, 29],
		["pc/arrow_frame_l", 8, 15],
		["pc/arrow_frame_r", 8, 15],
		["pc/arrow_blue", 14, 16],
		["pc/arrow_yellow", 14, 16],
		["pc/arrow_red", 14, 16],
		["pc/arrow_green", 14, 16],
		["pc/resume", 110, 205],
		["pc/party_pkmn", 86, 152],
		["pc/party_items", 86, 152],
		["pc/party_battle", 86, 152],
		["pc/txt_party_en", 64, 16],
		["pc/lv_en", 13, 8],
		["pc/f_1", 208, 215],
		["pc/f_2", 208, 215],
		["pc/t_1", 108, 17],
		["pc/t_2", 108, 17],
		["battlebar_gender", 21, 10],
		["shiny", 16, 16],
		["icon_pokerus_affected", 16, 16],
		["icon_pokerus_cured", 16, 16],
		["types", 32, 280],
	]:
		var path := folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	Image.create(16, 16, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "skins/cursor.png"
	)
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(_world.sandbox.root + "skins/_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	(
		_world
		. sandbox
		. write_json(
			"config/look.json",
			{
				"interface_folder": folder,
				"skins_folder": _world.sandbox.root + "skins/",
				"type_rows": {"electric": 4, "psychic": 13, "fairy": 18},
			}
		)
	)
	(
		_world
		. sandbox
		. write_json(
			"config/boxes.json",
			{
				"battle_boxes": 2,
				"actions":
				{
					"switch_view": World.VIEW_KEY,
					"switch_mode": World.MODE_KEY,
					"move_marked": World.MARKED_KEY,
					"previous_battle": World.PREVIOUS_KEY,
					"next_battle": World.NEXT_KEY,
					"details": World.DETAILS_KEY,
				},
			}
		)
	)
	_world.screens.set_scene(
		&"boxes", "res://addons/wildgrass/studio/look/studio_boxes_screen.tscn"
	)


func after_test() -> void:
	StudioWords.remove()
	_world.root.free()
	_world.cleanup()


## Opens the PC, its look finished at once (else the frames after).
func _open() -> WgStudioBoxesScreen:
	var screen := _world.open() as WgStudioBoxesScreen
	screen._finish_look()
	_world.screens.advance(1.0)
	return screen


## Presses `action`, the screen's movements over first.
func _press(screen: WgStudioBoxesScreen, action: String, times := 1) -> void:
	for _time in times:
		_still(screen)
		_world.press(action)


## Its hand, arrows and panel at rest.
func _still(screen: WgStudioBoxesScreen) -> void:
	for _step in 30:
		if not screen.is_moving():
			return
		screen._process(0.02)
		(screen.get_node("Details") as WgStudioBoxDetails)._process(0.02)


func _box_place(screen: WgStudioBoxesScreen, slot: int) -> WgStudioBoxPlace:
	return screen.get_node("Places").get_child(slot) as WgStudioBoxPlace


func _party_place(screen: WgStudioBoxesScreen, slot: int) -> WgStudioBoxPlace:
	return screen.get_node("Party").get_child(slot) as WgStudioBoxPlace


## True if `node` has `path`, shown.
func _shows(node: Node, path: String) -> bool:
	var found := node.get_node_or_null(path) as CanvasItem
	return found != null and found.visible


func _texture_of(screen: Node, path: String) -> Texture2D:
	return (screen.get_node(path) as TextureRect).texture


func _cell(screen: Node, path: String) -> Rect2:
	return (_texture_of(screen, path) as AtlasTexture).region


## The key buttons shown: each its word, "" when hidden.
func _keys(screen: WgStudioBoxesScreen) -> Array:
	var shown := []
	for at in 4:
		var button := screen.get_node("Keys/Key%d" % at) as CanvasItem
		shown.append((button.get_node("Word") as Label).text if button.visible else "")
	return shown


func _choice_color(screen: WgStudioBoxesScreen, at: int) -> Color:
	var written := screen.get_node("Choices/Choice%d" % at) as Label
	return written.get_theme_color(&"font_color")


## The choices' first wait gone by, as the reference waits before taking a
## key; `rest`: the rest after a move instead.
func _waited(screen: WgStudioBoxesScreen, rest := false) -> void:
	(screen.get("_frame") as _Frame).advance(_Frame.CHOICE_REST if rest else _Frame.CHOICE_WAIT)


func _palette(id: int) -> Color:
	return Image.load_from_file(_world.sandbox.root + "skins/_colors.png").get_pixel(id, 1)


func test_the_box_and_the_party_stand_where_the_reference_draws_them() -> void:
	_world.fill_party([&"eevee", &"pichu"])
	_world.stored(0, 7, &"ralts")
	var screen := _open()
	var box_place := _box_place(screen, 7) as WgStudioBoxPlace
	assert_object(box_place).is_not_null()
	assert_that(box_place.get_global_rect()).is_equal(Rect2(40, 86, 32, 32))
	assert_that(_party_place(screen, 1).position).is_equal(Vector2(272, 80))
	assert_that((screen.get_node("Wallpaper") as Control).position).is_equal(Vector2.ZERO)
	assert_object(_texture_of(screen, "Wallpaper")).is_not_null()
	assert_str(_texture_of(screen, "Wallpaper").resource_path).is_empty()
	assert_that(_texture_of(screen, "Wallpaper").get_size()).is_equal(Vector2(208, 215))
	assert_str((screen.get_node("BoxName") as Label).text).is_equal(_world.services.boxes.name(0))
	assert_that((screen.get_node("NameBack") as Control).position).is_equal(Vector2(20, 27))
	assert_that(_texture_of(screen, "NameBack").get_size()).is_equal(Vector2(108, 17))
	# The Pokémon view: the band's first row, the modes' rows 3 and 0.
	assert_that(_cell(screen, "Band")).is_equal(Rect2(0, 0, 160, 21))
	assert_that(_cell(screen, "View")).is_equal(Rect2(0, 30, 24, 10))
	assert_that(_cell(screen, "Mode")).is_equal(Rect2(0, 0, 24, 10))
	assert_that((screen.get_node("View") as Control).position).is_equal(Vector2(84, 5))
	assert_that((screen.get_node("Mode") as Control).position).is_equal(Vector2(25, 5))
	# Layered as the reference: the frame over the hand and the panel, the
	# key bar over all.
	var order := screen.get_children().map(func(child: Node) -> String: return child.name)
	assert_int(order.find("Frame")).is_greater(order.find("Hand"))
	assert_int(order.find("Hand")).is_greater(order.find("Details"))
	assert_int(order.find("Details")).is_greater(order.find("Places"))
	assert_int(order.find("Keys")).is_greater(order.find("FrameSplit"))


func test_the_hand_glides_bobs_and_takes_its_view_s_colour() -> void:
	_world.fill_party([&"eevee"])
	var screen := _open()
	assert_that(screen.hand_target).is_equal(Vector2(17, 42))
	var hand := screen.get_node("Hand") as TextureRect
	assert_that(hand.position).is_equal(Vector2(17, 42))
	_press(screen, "ui_right")
	assert_that(screen.hand_target).is_equal(Vector2(49, 42))
	assert_bool(screen.is_moving()).is_true()
	# Keys wait for the glide, quietly.
	_world.press("ui_right")
	assert_str(_world.where(screen)).is_equal("box 1")
	screen._process(0.05)
	assert_bool(screen.is_moving()).is_false()
	assert_that(hand.position).is_equal(Vector2(49, 42))
	# A second on, the hand is 5 pixels up, at the top of its bob.
	screen._process(0.45)
	assert_that(hand.position).is_equal(Vector2(49, 37))
	# Past the box's right edge, the party's place; then up to the name,
	# hidden.
	_press(screen, "ui_right", 5)
	assert_str(_world.where(screen)).is_equal("party 0")
	assert_that(screen.hand_target).is_equal(Vector2(233, 50))
	_press(screen, "ui_left")
	_press(screen, "ui_up")
	assert_str(_world.where(screen)).is_equal("name")
	assert_bool(hand.visible).is_false()
	var blue := hand.texture
	_press(screen, "ui_down")
	_press(screen, World.VIEW_KEY)
	assert_object(hand.texture).is_not_same(blue)
	assert_that(_cell(screen, "Band")).is_equal(Rect2(0, 21, 160, 21))
	assert_that(_cell(screen, "View")).is_equal(Rect2(0, 40, 24, 10))
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	assert_object(hand.texture).is_same(_Frame.find_picture(look, "pc/arrow_yellow", "en"))
	_world.choose_mode(screen, WgBoxesScreen.Mode.GROUPED)
	assert_that(_cell(screen, "Mode")).is_equal(Rect2(0, 20, 24, 10))
	assert_object(hand.texture).is_same(_Frame.find_picture(look, "pc/arrow_green", "en"))


func test_the_box_s_arrows_are_nudged_as_the_box_changes() -> void:
	_world.fill_party([&"eevee"])
	var screen := _open()
	_press(screen, "ui_up")
	_press(screen, "ui_right")
	assert_int(_world.services.boxes.current).is_equal(1)
	assert_bool(screen.is_moving()).is_true()
	var arrow := screen.get_node("Arrow1") as Control
	screen._process(0.05)
	assert_that(arrow.position).is_equal(Vector2(136, 29))
	screen._process(0.05)
	assert_that(arrow.position).is_equal(Vector2(134, 29))
	assert_bool(screen.is_moving()).is_false()
	_press(screen, "ui_left")
	screen._process(0.05)
	assert_that((screen.get_node("Arrow0") as Control).position).is_equal(Vector2(4, 29))


# Feature 45: the places, the name's frame, the box's arrows, the marks and
# the battle box's keys take the pointer, never while the hand glides.
func test_the_mouse_reaches_the_places_the_name_the_arrows_and_the_marks() -> void:
	_world.fill_party([&"eevee"])
	_world.boxes.config().battle_boxes = 3
	var sounds := _world.sounds()
	var screen := _open()
	_still(screen)
	Mouse.move_onto(_box_place(screen, 8))
	assert_str(_world.where(screen)).is_equal("box 8")
	assert_bool(screen.is_moving()).is_true()
	Mouse.move_onto(_box_place(screen, 9))
	assert_str(_world.where(screen)).is_equal("box 8")
	_still(screen)
	sounds.played.clear()
	Mouse.press_on(screen.get_node("Arrow1") as Control)
	assert_int(_world.services.boxes.current).is_equal(1)
	assert_array(sounds.played).is_equal([&"cursor"])
	_still(screen)
	Mouse.press_on(screen.get_node("Arrow0") as Control)
	assert_int(_world.services.boxes.current).is_equal(0)
	_still(screen)
	Mouse.move_onto(screen.get_node("NameFrame") as Control)
	assert_str(_world.where(screen)).is_equal("name")
	_still(screen)
	Mouse.press_on(screen.get_node("Mode") as Control)
	assert_int(screen.mode).is_equal(WgBoxesScreen.Mode.QUICK)
	Mouse.press_on(screen.get_node("View") as Control)
	Mouse.press_on(screen.get_node("View") as Control)
	assert_int(screen.view).is_equal(WgBoxesScreen.View.BATTLE)
	Mouse.press_on(screen.get_node("BattleKey1") as Control)
	assert_int(screen.battle).is_equal(1)
	Mouse.press_on(screen.get_node("BattleKey0") as Control)
	Mouse.press_on(screen.get_node("BattleKey0") as Control)
	assert_int(screen.battle).is_equal(2)
	_still(screen)
	Mouse.press_on(screen.get_node("NameFrame") as Control)
	assert_int(screen.choice).is_equal(0)


func test_the_key_bar_says_what_the_keys_do_there() -> void:
	_world.fill_party([&"eevee", &"pichu"])
	_world.stored(0, 0, &"ralts")
	var screen := _open()
	assert_array(_keys(screen)).is_equal([": Select", "", ": Details", ": Quit"])
	_press(screen, "ui_up")
	assert_array(_keys(screen)).is_equal([": Options", ": Previous", ": Next", ": Quit"])
	_press(screen, "ui_down")
	_still(screen)
	_world.choose_mode(screen, WgBoxesScreen.Mode.QUICK)
	assert_array(_keys(screen)).is_equal([": Select", "", ": Details", ": Quit"])
	_press(screen, "ui_accept")
	assert_array(_keys(screen)).is_equal([": Swap", "", ": Details", ": Clear"])
	_press(screen, "ui_cancel")
	_world.choose_mode(screen, WgBoxesScreen.Mode.GROUPED)
	assert_array(_keys(screen)).is_equal([": Select", ": Move", ": Details", ": Quit"])
	_world.choose_mode(screen, WgBoxesScreen.Mode.ONE)
	_press(screen, World.VIEW_KEY, 2)
	assert_array(_keys(screen)).is_equal([": Select", ": Previous", ": Next", ": Quit"])
	# The battle box's name between L and R, in place of "Party".
	assert_bool((screen.get_node("BattleTitle") as CanvasItem).visible).is_true()
	assert_bool((screen.get_node("PartyTitle") as CanvasItem).visible).is_false()
	assert_that((screen.get_node("BattleKey1") as Control).position).is_equal(Vector2(301, 38))


func test_impossible_choices_are_left_out_as_the_bag_s_and_the_party_s() -> void:
	_world.fill_party([&"eevee", &"pichu"])
	var screen := _open()
	_press(screen, "ui_right", 6)
	assert_str(_world.where(screen)).is_equal("party 0")
	_press(screen, "ui_accept")
	assert_int(screen.choice).is_equal(0)
	# Move, Give; no Take (no item), no Release (a party's).
	var shown: Array[String] = []
	for each: Node in screen.get_node("Choices").get_children():
		if each is Label and (each as Label).visible:
			shown.append((each as Label).text)
	assert_array(shown).is_equal(["Move", "Give"])
	assert_that(_choice_color(screen, 1)).is_equal(_palette(0))
	assert_array(_keys(screen)).is_equal(["", "", "", ": Cancel"])
	_waited(screen)
	_world.press("ui_cancel")
	await _world.settle()
	assert_int(screen.choice).is_equal(-1)
	assert_array(_keys(screen)).is_equal([": Select", "", ": Details", ": Quit"])


func test_removing_a_box_asks_no_or_yes_by_the_bottom_right() -> void:
	_world.fill_party([&"eevee"])
	var screen := _open()
	_world.services.boxes.add_box("")
	_press(screen, "ui_up")
	_press(screen, "ui_accept")
	_waited(screen)
	var options := screen.get_node("Choices") as Control
	assert_that(options.position + options.size).is_equal(Vector2(318, 216))
	_world.press("ui_up")
	_world.press("ui_accept")
	await _world.settle()
	_waited(screen)
	assert_str((screen.get_node("Choices/Choice0") as Label).text).is_equal("No")
	assert_str((screen.get_node("Choices/Choice1") as Label).text).is_equal("Yes")
	_world.press("ui_down")
	_world.press("ui_accept")
	await _world.settle()
	assert_int(_world.services.boxes.count()).is_equal(15)


func test_the_details_panel_slides_up_and_down_and_turns_its_last_line() -> void:
	_world.fill_party([&"eevee"])
	var pichu := _world.stored(0, 0, &"pichu", {"held": &"potion"})
	pichu.ability = &"static"
	_world.stored(0, 1, &"ralts")
	var screen := _open()
	var panel := screen.get_node("Details") as WgStudioBoxDetails
	assert_that(panel.position).is_equal(Vector2(210, 200))
	assert_bool(panel.visible).is_true()
	_press(screen, World.DETAILS_KEY)
	assert_bool(panel.is_sliding()).is_true()
	panel._process(0.1)
	assert_that(panel.position).is_equal(Vector2(210, 105))
	# Keys wait for the slide.
	_world.press("ui_right")
	assert_str(_world.where(screen)).is_equal("box 0")
	panel._process(0.1)
	assert_that(panel.position).is_equal(Vector2(210, 10))
	assert_str((panel.get_node("Number") as Label).text).is_equal("172")
	assert_str((panel.get_node("Species") as Label).text).is_equal("Pichu")
	assert_str((panel.get_node("Level") as Label).text).is_equal("10")
	assert_that((panel.get_node("LevelMark") as Control).position).is_equal(Vector2(62, 161))
	assert_bool((panel.get_node("LevelMark") as CanvasItem).visible).is_true()
	assert_that((panel.get_node("Type0") as Control).position).is_equal(Vector2(5, 172))
	assert_that(_cell(panel, "Type0")).is_equal(Rect2(0, 56, 32, 14))
	# Its front stands centred on (55, 142).
	var front := panel.get_node("Picture") as Control
	assert_that(front.position).is_equal(Vector2(23, 78))
	# The last line: the nature, 2 seconds on the ability, then the item.
	var lines := ["Nature", "Ability", "Item"].map(
		func(line: String) -> Label: return panel.get_node(line) as Label
	)
	(
		assert_array(lines.map(func(line: Label) -> bool: return line.visible))
		. is_equal([true, false, false])
	)
	assert_str((lines[0] as Label).text).is_equal("Hardy")
	panel._process(2.0)
	assert_bool((lines[1] as Label).visible).is_true()
	assert_str((lines[1] as Label).text).is_equal("Static")
	panel._process(2.0)
	assert_str((lines[2] as Label).text).is_equal("Potion")
	assert_bool((lines[2] as Label).visible).is_true()
	# Ralts' number, three digits.
	_press(screen, "ui_right")
	assert_str((panel.get_node("Number") as Label).text).is_equal("028")
	# Leaving the box, it slides down.
	_press(screen, "ui_up")
	assert_bool(panel.is_sliding()).is_true()
	_still(screen)
	assert_that(panel.position).is_equal(Vector2(210, 200))
	assert_bool(panel.is_processing()).is_false()


func test_an_egg_s_details_show_its_species_picture_and_name_only() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu", {"egg": 100})
	var screen := _open()
	var panel := screen.get_node("Details") as WgStudioBoxDetails
	_press(screen, World.DETAILS_KEY)
	_still(screen)
	assert_str((panel.get_node("Number") as Label).text).is_empty()
	assert_bool((panel.get_node("LevelMark") as CanvasItem).visible).is_false()
	assert_bool((panel.get_node("Nature") as CanvasItem).visible).is_false()
	assert_bool((panel.get_node("Shiny") as CanvasItem).visible).is_false()
	assert_str((panel.get_node("Name") as Label).text).is_not_empty()
	assert_bool(panel.is_processing()).is_false()


func test_the_item_view_fades_the_icons_greys_those_holding_nothing_and_shows_items() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu", {"held": &"potion"})
	_world.stored(0, 1, &"ralts")
	var potion := _world.items.item(&"potion")
	potion.icon = ImageTexture.create_from_image(Image.create(24, 24, false, Image.FORMAT_RGBA8))
	# Without Godot's threads, an icon not read yet is read at once.
	potion.icon_path = "res://not_imported/potion.png"
	_world.services.boxes.fetch = Callable()
	var screen := _open()
	var holding := _box_place(screen, 0)
	var empty_handed := _box_place(screen, 1)
	assert_bool(_shows(holding, "ItemIcon")).is_false()
	_press(screen, World.VIEW_KEY)
	assert_float((holding.get_node("Icon") as CanvasItem).modulate.a).is_equal_approx(
		128.0 / 255.0, 0.001
	)
	assert_object((holding.get_node("Icon") as CanvasItem).material).is_null()
	assert_object((empty_handed.get_node("Icon") as CanvasItem).material).is_not_null()
	assert_object(_texture_of(holding, "ItemIcon")).is_same(potion.icon)
	assert_bool(_shows(holding, "ItemIcon")).is_true()
	assert_bool(_shows(empty_handed, "ItemIcon")).is_false()
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	assert_object(_texture_of(screen, "PartySlots")).is_same(
		_Frame.find_picture(look, "pc/party_items", "en")
	)
	# Its item taken, the line asks where; put back, the line goes.
	_press(screen, "ui_accept")
	assert_bool(_shows(screen, "Line")).is_true()
	_press(screen, "ui_cancel")
	assert_bool(_shows(screen, "Line")).is_false()


func test_an_item_icon_not_read_yet_is_asked_of_the_threads_once_and_shown_once_read() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu", {"held": &"potion"})
	_world.stored(0, 1, &"ralts", {"held": &"potion"})
	var potion := _world.items.item(&"potion")
	potion.icon_path = "res://not_read_yet/potion.png"
	var asked: Array = []
	_world.services.boxes.fetch = func(path: String, done: Callable) -> bool:
		asked.append([path, done])
		return true
	var screen := _open()
	_press(screen, World.VIEW_KEY)
	var first := _box_place(screen, 0)
	var second := _box_place(screen, 1)
	assert_int(asked.size()).is_equal(1)
	assert_str(asked[0][0]).is_equal("res://not_read_yet/potion.png")
	assert_object(_texture_of(first, "ItemIcon")).is_null()
	var read := ImageTexture.create_from_image(Image.create(24, 24, false, Image.FORMAT_RGBA8))
	(asked[0][1] as Callable).call(read)
	assert_object(potion.icon).is_same(read)
	assert_object(_texture_of(first, "ItemIcon")).is_same(read)
	assert_object(_texture_of(second, "ItemIcon")).is_same(read)


func test_an_item_icon_read_already_or_the_threads_refuse_shows_at_once() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu", {"held": &"potion"})
	_world.stored(0, 1, &"ralts", {"held": &"oran_berry"})
	var potion := _world.items.item(&"potion")
	var berry := _world.items.item(&"oran_berry")
	var cached := ImageTexture.create_from_image(Image.create(24, 24, false, Image.FORMAT_RGBA8))
	cached.take_over_path("res://read_already/potion.png")
	potion.icon_path = "res://read_already/potion.png"
	potion.icon = cached
	berry.icon_path = "res://not_imported/berry.png"
	berry.icon = ImageTexture.create_from_image(Image.create(24, 24, false, Image.FORMAT_RGBA8))
	var asked: Array[String] = []
	_world.services.boxes.fetch = func(path: String, _done: Callable) -> bool:
		asked.append(path)
		return false
	var screen := _open()
	_press(screen, World.VIEW_KEY)
	assert_array(asked).contains_exactly(["res://not_imported/berry.png"])
	assert_object(_texture_of(_box_place(screen, 0), "ItemIcon")).is_same(cached)
	assert_object(_texture_of(_box_place(screen, 1), "ItemIcon")).is_same(berry.icon)


func test_an_item_icon_the_threads_cannot_read_is_read_at_once() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu", {"held": &"potion"})
	var potion := _world.items.item(&"potion")
	potion.icon_path = "res://not_read_yet/missing_potion.png"
	var missing: Array[String] = []
	potion.on_missing_icon = func(path: String) -> void: missing.append(path)
	var asked: Array[Callable] = []
	_world.services.boxes.fetch = func(_path: String, done: Callable) -> bool:
		asked.append(done)
		return true
	var screen := _open()
	_press(screen, World.VIEW_KEY)
	asked[0].call(null)
	assert_array(missing).contains_exactly(["res://not_read_yet/missing_potion.png"])
	assert_int(asked.size()).is_equal(1)
	assert_bool((_box_place(screen, 0).get_node("ItemIcon") as CanvasItem).visible).is_true()


func test_a_picked_pokemon_s_icon_rises_over_its_shadow_in_its_frame() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu")
	var screen := _open()
	var place := _box_place(screen, 0)
	assert_bool(_shows(place, "Select")).is_false()
	_world.choose_mode(screen, WgBoxesScreen.Mode.QUICK)
	_press(screen, "ui_accept")
	assert_bool((place.get_node("Select") as CanvasItem).visible).is_true()
	assert_that((place.get_node("Select") as Control).position).is_equal(Vector2(-1, -1))
	assert_int(place.get_node("Select").get_index()).is_equal(0)
	assert_float((place.get_node("Icon") as Control).position.y).is_equal(-4.0)
	assert_object(_texture_of(place, "Shadow")).is_same(_texture_of(place, "Icon"))
	_press(screen, "ui_accept")
	assert_bool(_shows(place, "Select")).is_false()
	assert_float((place.get_node("Icon") as Control).position.y).is_equal(0.0)


func test_the_first_opening_leaves_its_key_bar_texts_and_item_icons_to_the_frames_after() -> void:
	_world.fill_party([&"eevee"])
	var screen := _world.open() as WgStudioBoxesScreen
	var panel := screen.get_node("Details") as WgStudioBoxDetails
	assert_object(screen.get_node_or_null("Keys")).is_null()
	assert_bool(panel.has_texts()).is_false()
	var frames := 0
	while screen.get_node_or_null("Keys") == null and frames < 5:
		await get_tree().process_frame
		frames += 1
	assert_object(screen.get_node_or_null("Keys")).is_not_null()
	assert_bool(panel.has_texts()).is_false()
	assert_object(screen.get_node_or_null("Choices")).is_null()
	assert_bool((screen.get_node("Keys/Key3") as CanvasItem).visible).is_true()
	await get_tree().process_frame
	assert_bool(panel.has_texts()).is_true()
	assert_object(screen.get_node_or_null("Choices")).is_not_null()
	assert_object(_box_place(screen, 0).get_node_or_null("ItemIcon")).is_null()
	await get_tree().process_frame
	for place: WgStudioBoxPlace in [_box_place(screen, 29), _party_place(screen, 5)]:
		assert_bool(place.has_node("ItemIcon")).is_true()
		assert_bool(_shows(place, "ItemIcon")).is_false()


func test_a_question_asked_before_the_look_is_finished_finishes_it() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu")
	var screen := _world.open() as WgStudioBoxesScreen
	_world.screens.advance(1.0)
	assert_object(screen.get_node_or_null("Choices")).is_null()
	_press(screen, "ui_up")
	_press(screen, "ui_accept")
	assert_bool((screen.get_node("Choices") as CanvasItem).visible).is_true()
	assert_array(_keys(screen)).is_equal(["", "", "", ": Cancel"])


func test_a_line_said_before_the_look_is_finished_finishes_it() -> void:
	_world.fill_party([&"eevee"])
	var screen := _world.open() as WgStudioBoxesScreen
	_world.screens.advance(1.0)
	screen._ask("wg.pc.mode_grouped")
	assert_object(screen.get_node_or_null("Keys")).is_not_null()
	assert_object(screen.get_node_or_null("Choices")).is_not_null()


func test_its_look_reads_the_pc_s_sounds_as_the_game_starts() -> void:
	var sounds := _world.sounds()
	WgStudioBoxesScreen._prepare(_world.services)
	assert_array(sounds.prepared).is_equal([&"pc_on", &"pc_off", &"buzzer"])


func test_a_second_opening_builds_nothing_again() -> void:
	_world.fill_party([&"eevee"])
	var screen := _open()
	screen.keep_on_close = true
	_press(screen, World.DETAILS_KEY)
	var count := screen.find_children("*", "", true, false).size()
	_press(screen, "ui_cancel")
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()
	var again := _world.screens.reopen(screen) as WgStudioBoxesScreen
	assert_object(again).is_same(screen)
	# Reopened, the panel stands low at once, the hand on the first place.
	assert_that((screen.get_node("Details") as Control).position).is_equal(Vector2(210, 200))
	assert_that((screen.get_node("Hand") as Control).position).is_equal(Vector2(17, 42))
	assert_int(again.find_children("*", "", true, false).size()).is_equal(count)


func test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing() -> void:
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu", {"held": &"potion"})
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	WgStudioBoxesScreen._prepare(_world.services)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	var screen := _open()
	_press(screen, World.DETAILS_KEY)
	_still(screen)
	_press(screen, "ui_up")
	_press(screen, "ui_right")
	_press(screen, World.VIEW_KEY)
	assert_dict(look.built).is_equal(built)


func test_the_importer_copies_every_pc_picture() -> void:
	var source := _world.sandbox.root + "graphics/interface/pc/"
	DirAccess.make_dir_recursive_absolute(source)
	for picture: String in ["f_1", "t_16", "resume"]:
		Image.create(4, 4, false, Image.FORMAT_RGBA8).save_png(source + "%s.png" % picture)
	_world.sandbox.write("graphics/interface/pc/docu.txt", "not a picture")
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	var copied := Array(DirAccess.get_files_at(_world.sandbox.root + "game/interface/pc/"))
	assert_array(copied).contains(["f_1.png", "t_16.png", "resume.png", "select.png"])
	assert_array(copied).not_contains(["docu.txt"])


# As the reference's choices: up or down held goes again every 0.15 s from
# its first move; a press while resting moves nothing, without a sound.
func test_up_or_down_held_on_the_choices_goes_again_every_rest() -> void:
	var quiet: Array[bool] = []
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: quiet.append(event.has_meta(&"quiet"))
	)
	# A box's Pokémon holding an item, the party able: Move, Give, Take, Release.
	_world.fill_party([&"eevee"])
	_world.stored(0, 0, &"pichu", {"held": &"potion"})
	var screen := _open()
	assert_str(_world.where(screen)).is_equal("box 0")
	_press(screen, "ui_accept")
	quiet.clear()
	_world.press("ui_down")
	assert_int(screen.choice).is_equal(0)
	_waited(screen)
	Input.action_press("ui_down")
	_world.press("ui_down")
	assert_int(screen.choice).is_equal(1)
	# A hair over the rest: the pace is kept in single precision.
	var rest := _Frame.CHOICE_REST + 0.001
	_world.dialogue.repeat_keys(rest - 0.01)
	assert_int(screen.choice).is_equal(1)
	for step: int in [2, 3]:
		_world.dialogue.repeat_keys(0.01 if step == 2 else rest)
		assert_int(screen.choice).is_equal(step)
	Input.action_release("ui_down")
	_world.press("ui_up")
	assert_int(screen.choice).is_equal(3)
	assert_array(quiet).is_equal([true, false, false, false, true])
	_world.press("ui_cancel")


## A click on key button `at` of `screen`, any crossfade over first.
func _click_key(screen: Node, at: int) -> void:
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Keys/Key%d" % at) as Control)


func test_a_click_on_a_key_button_presses_its_key_the_arrows_on_the_box_s_name() -> void:
	_world.fill_party([&"eevee"])
	var screen := _open()
	_press(screen, "ui_up")
	_still(screen)
	assert_array(_keys(screen)).is_equal([": Options", ": Previous", ": Next", ": Quit"])
	var last := _world.services.boxes.name(_world.services.boxes.count() - 1)
	_click_key(screen, 1)
	_still(screen)
	assert_str((screen.get_node("BoxName") as Label).text).is_equal(last)
	_click_key(screen, 3)
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()
