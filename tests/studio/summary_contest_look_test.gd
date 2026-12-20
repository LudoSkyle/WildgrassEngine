extends GdUnitTestSuite

# Studio's summary's contest and ribbons pages (feature 27, step 5): drawn
# as the reference draws them; pictures made by the test, their sizes
# Studio's; a bitmap font whose letters' advances and ink the test knows.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const Contest := preload("res://addons/wildgrass/studio/look/studio_summary_contest.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

var _world: World
var _folder := ""
var _words := Translation.new()


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["summary/memo", 320, 214],
		["summary/stats", 320, 214],
		["summary/moves", 320, 214],
		["summary/contest", 320, 428],
		["summary/ribbons", 320, 214],
		["summary/ribbon_selector", 40, 40],
		["summary/title_ribbon_selector", 40, 40],
		["summary/move_selector", 133, 34],
		["contest/star", 7, 7],
		["contest/hearts", 7, 21],
		["conditions", 32, 84],
		["types", 32, 266],
	]:
		_picture(picture[0], Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8))
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	Image.create(32, 3, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "skins/_colors.png"
	)
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": _folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	_world.sandbox.write_json(
		"config/summary.json", {"contest_page": true, "ribbons_page": true, "max_condition": 200}
	)
	_world.screens.set_scene(
		&"summary", "res://addons/wildgrass/studio/look/studio_summary_screen.tscn"
	)
	_words.locale = "en"
	for pair: Array in [
		["species.pichu", "Pichu"],
		["move.cut", "Cut"],
		["move.cut.contest", "Shows off."],
		["move.growl", "Growl"],
		["ribbon.champion", "Champion Ribbon"],
		["ribbon.champion.text", "For beating the Champion."],
		["ribbon.champion.title", "the Champion"],
		["ribbon.effort", "Effort Ribbon"],
		["ribbon.effort.text", "For hard work."]
	]:
		_words.add_message(pair[0], pair[1])
	TranslationServer.add_translation(_words)
	var species := WgSpecies.new()
	species.id = &"pichu"
	species.name = "species.pichu"
	var form := WgSpeciesForm.new()
	form.abilities.assign([&"static", &"static", &"static"])
	form.types.assign([&"electric"])
	form.growth_rate = WgExperience.Growth.NORMAL
	species.forms.append(form)
	_world.species.register(species)
	for row: Array in [[&"cut", &"cute", 4, 1], [&"growl", &"", 8, 0]]:
		var move := WgMove.new()
		move.id = row[0]
		move.name = "move.%s" % row[0]
		move.contest_description = "move.%s.contest" % row[0]
		move.contest_condition = row[1]
		move.appeal = row[2]
		move.jam = row[3]
		move.pp = 30
		_world.moves.register(move)
	for row: Array in [[&"champion", "ribbon.champion.title"], [&"effort", ""]]:
		var ribbon := WgRibbon.new()
		ribbon.id = row[0]
		ribbon.name = "ribbon.%s" % row[0]
		ribbon.description = "ribbon.%s.text" % row[0]
		ribbon.title = row[1]
		ribbon.picture = ImageTexture.create_from_image(
			Image.create(32, 30 if row[0] == &"champion" else 28, false, Image.FORMAT_RGBA8)
		)
		_world.services.ribbons.register(ribbon)


func after_test() -> void:
	StudioWords.remove()
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


func _picture(picture_name: String, image: Image) -> void:
	var path := _folder + "%s.png" % picture_name
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)


func _made(options := {}) -> WgPokemon:
	var made := _world.pokemon.make(
		&"pichu", 10, {"moves": options.get("moves", [&"cut", &"growl"])}
	)
	made.conditions.assign(options.get("conditions", {}))
	made.ribbons.assign(options.get("ribbons", []))
	return made


func _open(shown: WgPokemon, page: StringName) -> WgStudioSummaryScreen:
	var screen := (
		_world.screens.open(&"summary", {"pokemon": shown, "list": [shown]})
		as WgStudioSummaryScreen
	)
	# Letters the test measures: each 6 wide, its ink 5 from its start.
	var fonts := screen.look.fonts_folder.path_join(str(screen.look.fonts["0"]["file"]))
	screen.look.built["font %s 13" % fonts] = _bitmap_font()
	screen._show_pokemon()
	while screen.page_shown != page:
		_press("ui_left")
	return screen


func _bitmap_font() -> FontFile:
	var font := FontFile.new()
	font.fixed_size = 13
	var size := Vector2i(13, 0)
	# Its ascent its size: a page built after it came stands as without it.
	font.set_cache_ascent(0, 13, 13.0)
	font.set_cache_descent(0, 13, 3.0)
	font.set_texture_image(0, size, 0, Image.create(8, 16, false, Image.FORMAT_RGBA8))
	for code in range(32, 127):
		var advance := 3 if code == 32 else 6
		font.set_glyph_advance(0, 13, code, Vector2(advance, 0))
		font.set_glyph_offset(0, size, code, Vector2(-1, -10))
		font.set_glyph_size(0, size, code, Vector2(7, 12))
		font.set_glyph_uv_rect(0, size, code, Rect2(0, 0, 7, 12))
		font.set_glyph_texture_idx(0, size, code, 0)
	return font


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	# Any crossfade over: the key reaches the screen, one it starts ends.
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)
	_world.screens.advance(1.0)


func _node(screen: Node, path: String) -> Control:
	return screen.get_node(path) as Control


func _text(screen: Node, path: String) -> String:
	return (screen.get_node(path) as Label).text


func _region(screen: Node, path: String) -> Rect2:
	return ((screen.get_node(path) as TextureRect).texture as AtlasTexture).region


func _shown(screen: Node, paths: Array) -> Array:
	return paths.map(func(path: String) -> bool: return _node(screen, path).visible)


func _keys(screen: Node) -> Array:
	return range(4).map(
		func(at: int) -> String:
			return (
				_text(screen, "Keys/Key%d/Word" % at)
				if _node(screen, "Keys/Key%d" % at).visible
				else ""
			)
	)


func _numbered(path: String, count: int) -> Array:
	return range(count).map(func(at: int) -> String: return path % at)


func test_contest_shows_the_conditions_half_its_labels_and_the_sheen_s_stars() -> void:
	var screen := _open(_made({"conditions": {&"sheen": 17}}), &"contest")
	assert_that(_region(screen, "Contest/Picture")).is_equal(Rect2(0, 0, 320, 214))
	assert_that(_node(screen, "Contest/Picture").size).is_equal(Vector2(320, 214))
	assert_array(_shown(screen, ["Contest/Conditions", "Contest/Info"])).is_equal([true, false])
	var labels := []
	for at in 5:
		var path := "Contest/Conditions/Condition%d" % at
		labels.append([_node(screen, path).position, _region(screen, path)])
	assert_array(labels).is_equal(
		[
			[Vector2(194, 21), Rect2(0, 14, 32, 14)],
			[Vector2(243, 44), Rect2(0, 28, 32, 14)],
			[Vector2(232, 99), Rect2(0, 42, 32, 14)],
			[Vector2(157, 99), Rect2(0, 56, 32, 14)],
			[Vector2(146, 44), Rect2(0, 70, 32, 14)]
		]
	)
	# "Sheen" right-aligned at 154: 30 of advances, its ink 29.
	assert_str(_text(screen, "Contest/Conditions/Sheen")).is_equal("Sheen")
	assert_float(_node(screen, "Contest/Conditions/Sheen").position.x).is_equal(154.0 - 29)
	# A star every 16 of sheen, a part of 16 counting whole: 17 is two.
	var stars := _numbered("Contest/Conditions/Star%d", 16)
	assert_array(_shown(screen, stars)).is_equal(
		[true, true] + range(14).map(func(_at: int) -> bool: return false)
	)
	(
		assert_array(
			[
				_node(screen, stars[0]).position,
				_node(screen, stars[1]).position,
				_node(screen, stars[15]).position
			]
		)
		. is_equal([Vector2(162, 120), Vector2(171, 120), Vector2(297, 120)])
	)
	screen.close()
	var full := _open(_made({"conditions": {&"sheen": 255}}), &"contest")
	assert_array(_shown(full, stars)).is_equal(range(16).map(func(_at: int) -> bool: return true))
	full.close()
	var none := _open(_made(), &"contest")
	assert_array(_shown(none, stars)).is_equal(range(16).map(func(_at: int) -> bool: return false))


func test_the_shape_reaches_each_condition_as_far_as_its_value_goes_to_the_config_s_most() -> void:
	var conditions := {&"cool": 100, &"beautiful": 0, &"cute": 200, &"clever": 300, &"tough": -5}
	var screen := _open(_made({"conditions": conditions}), &"contest")
	var shape := _node(screen, "Contest/Conditions/Shape") as Contest.ConditionShape
	assert_array(Array(shape.corners)).is_equal(
		[
			Vector2(210.5, 53.5),
			Vector2(213.5, 69.5),
			Vector2(229.5, 95.5),
			Vector2(192.5, 95.5),
			Vector2(207.5, 69.5)
		]
	)
	assert_that(shape.size).is_equal(Vector2(320, 214))
	# A most of nothing: every corner at nothing.
	assert_array(Array(Contest.shape_corners(conditions, 0))).is_equal(Contest.SHAPE_LEAST)


func test_the_shape_s_outline_runs_a_pixel_outside_its_edges() -> void:
	var square := PackedVector2Array(
		[Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10)]
	)
	assert_array(Array(Contest.ConditionShape.outline_of(square, 1.0))).is_equal(
		[Vector2(-1, -1), Vector2(11, -1), Vector2(11, 11), Vector2(-1, 11)]
	)
	# Its edges kept parallel at a pointed corner: the corner moves further.
	var point := Contest.ConditionShape.outline_of(
		PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(5, 10)]), 1.0
	)
	assert_float(point[2].y).is_greater(11.0)
	assert_float(point[2].x).is_equal_approx(5.0, 0.0001)


func test_picking_on_contest_shows_the_move_s_half_condition_hearts_and_text() -> void:
	var screen := _open(_made(), &"contest")
	_press("ui_accept")
	assert_that(_region(screen, "Contest/Picture")).is_equal(Rect2(0, 214, 320, 214))
	assert_array(_shown(screen, ["Contest/Conditions", "Contest/Info"])).is_equal([false, true])
	(
		assert_array(
			[
				_text(screen, "Contest/Info/ConditionWord"),
				_text(screen, "Contest/Info/AppealWord"),
				_text(screen, "Contest/Info/JamWord"),
				_text(screen, "Contest/Info/Description")
			]
		)
		. is_equal(["Condition", "Appeal", "Jamming", "Shows off."])
	)
	# The reference's box at (114, 67): its text a pixel up, as every box's.
	assert_that(_node(screen, "Contest/Info/Description").position).is_equal(Vector2(114, 66))
	var appeal := _numbered("Contest/Info/Appeal%d", 8)
	var jam := _numbered("Contest/Info/Jam%d", 8)
	assert_array(_shown(screen, appeal)).is_equal(
		[true, true, true, true, false, false, false, false]
	)
	assert_array(_shown(screen, jam)).is_equal(
		[true, false, false, false, false, false, false, false]
	)
	(
		assert_array(
			[
				_node(screen, appeal[0]).position,
				_node(screen, appeal[7]).position,
				_node(screen, jam[0]).position,
				_region(screen, appeal[0]),
				_region(screen, jam[0])
			]
		)
		. is_equal(
			[
				Vector2(300, 40),
				Vector2(230, 40),
				Vector2(300, 57),
				Rect2(0, 7, 7, 7),
				Rect2(0, 14, 7, 7)
			]
		)
	)
	assert_that(_node(screen, "Contest/Info/Condition").position).is_equal(Vector2(275, 21))
	assert_that(_region(screen, "Contest/Info/Condition")).is_equal(Rect2(0, 42, 32, 14))
	# A move of no condition: no cell; every heart of the most appeal.
	_press("ui_right")
	assert_bool(_node(screen, "Contest/Info/Condition").visible).is_false()
	assert_array(_shown(screen, appeal)).is_equal(range(8).map(func(_at: int) -> bool: return true))
	assert_array(_keys(screen)).is_equal([": switch", "", "", ": cancel"])


# Feature 45: picking on Contest, a move takes the pointer as on Moves.
func test_picking_on_contest_a_move_takes_the_pointer() -> void:
	var screen := _open(_made(), &"contest")
	_press("ui_accept")
	Mouse.move_onto(screen.get_node("Contest/Move1") as Control)
	assert_int(screen.move_cursor).is_equal(1)


func test_long_texts_break_at_their_box_s_width_the_move_s_195_the_ribbon_s_294() -> void:
	# Each "aaaa" counts 24, each space 5: six of them and "aaa" 192.
	var line := " ".join(["aaaa", "aaaa", "aaaa", "aaaa", "aaaa", "aaaa"])
	_words.add_message("move.cut.contest", line + " aaa aa")
	# Nine and "aaaaa" 291.
	_words.add_message("ribbon.effort.text", line + " aaaa aaaa aaaa aaaaa aa")
	var screen := _open(_made(), &"contest")
	_press("ui_accept")
	assert_str(_text(screen, "Contest/Info/Description")).is_equal(line + " aaa\naa")
	screen = _open(_made({"ribbons": [&"effort"] as Array[StringName]}), &"ribbons")
	_press("ui_accept")
	assert_str(_text(screen, "Ribbons/Description")).is_equal(line + " aaaa aaaa aaaa aaaaa\naa")


func test_contest_lists_the_moves_with_their_condition_and_the_cursor_s_selector() -> void:
	var screen := _open(_made(), &"contest")
	(
		assert_array(
			[
				_node(screen, "Contest/Move0").position,
				_node(screen, "Contest/Move1").position,
				_text(screen, "Contest/Move0/Name"),
				_text(screen, "Contest/Move0/PpWord"),
				_text(screen, "Contest/Move1/Pp")
			]
		)
		. is_equal([Vector2(28, 138), Vector2(174, 138), "Cut", "PP", "30 / 30"])
	)
	assert_array(_shown(screen, _numbered("Contest/Move%d", 4))).is_equal(
		[true, true, false, false]
	)
	assert_that(_node(screen, "Contest/Move0/Condition").position).is_equal(Vector2(0, 2))
	assert_that(_region(screen, "Contest/Move0/Condition")).is_equal(Rect2(0, 42, 32, 14))
	assert_object((_node(screen, "Contest/Move1/Condition") as TextureRect).texture).is_null()
	assert_array(_shown(screen, ["Contest/Move0/Selector", "Contest/Move1/Selector"])).is_equal(
		[true, false]
	)
	assert_array(_keys(screen)).is_equal([": select", ": moves", ": ribbons", ": quit"])


func test_the_conditions_sheet_is_the_language_s_first() -> void:
	var red := Image.create(32, 84, false, Image.FORMAT_RGBA8)
	red.fill(Color(1, 0, 0, 1))
	_picture("conditions_en", red)
	var screen := _open(_made(), &"contest")
	var cell := (_node(screen, "Contest/Conditions/Condition0") as TextureRect).texture
	assert_that((cell as AtlasTexture).atlas.get_image().get_pixel(0, 0)).is_equal(Color(1, 0, 0))


func test_no_ribbon_says_so_centred_and_names_no_select_key() -> void:
	var screen := _open(_made(), &"ribbons")
	assert_bool(_node(screen, "Ribbons/None").visible).is_true()
	assert_str(_text(screen, "Ribbons/None")).is_equal("No ribbons to display.")
	# 22 letters and a space each 6 wide... its ink 3 short of its advances.
	assert_float(_node(screen, "Ribbons/None").position.x).is_equal(
		110 + floorf((200 - Text.width_of(screen.look, "No ribbons to display.")) / 2.0)
	)
	assert_array(_shown(screen, _numbered("Ribbons/Ribbon%d", 12))).is_equal(
		range(12).map(func(_at: int) -> bool: return false)
	)
	assert_array(_keys(screen)).is_equal(["", ": contest", ": memo", ": quit"])


func test_the_ribbons_stand_four_a_row_the_picked_one_and_the_title_s_framed() -> void:
	var ribbons: Array[StringName] = []
	for at in 13:
		ribbons.append(&"champion" if at == 1 else &"effort")
	var pichu := _made({"ribbons": ribbons})
	pichu.title_ribbon = &"champion"
	var screen := _open(pichu, &"ribbons")
	var places := _numbered("Ribbons/Ribbon%d", 12)
	(
		assert_array(
			[
				_node(screen, places[0]).position,
				_node(screen, places[1]).position,
				_node(screen, places[4]).position,
				_node(screen, places[11]).position
			]
		)
		. is_equal([Vector2(120, 17), Vector2(165, 17), Vector2(120, 56), Vector2(255, 95)])
	)
	assert_array(_shown(screen, places)).is_equal(
		range(12).map(func(_at: int) -> bool: return true)
	)
	assert_bool(_node(screen, "Ribbons/None").visible).is_false()
	assert_that(_node(screen, places[1] + "/Picture").size).is_equal(Vector2(32, 30))
	(
		assert_array(
			_shown(screen, [places[0] + "/Selector", places[0] + "/Title", places[1] + "/Title"])
		)
		. is_equal([false, false, true])
	)
	assert_array([_text(screen, "Ribbons/Name"), _text(screen, "Ribbons/Title")]).is_equal(["", ""])
	assert_array(_keys(screen)).is_equal([": select", ": contest", ": memo", ": quit"])
	_press("ui_accept")
	_press("ui_right")
	assert_array(_shown(screen, [places[0] + "/Selector", places[1] + "/Selector"])).is_equal(
		[false, true]
	)
	(
		assert_array(
			[
				_text(screen, "Ribbons/Name"),
				_text(screen, "Ribbons/Description"),
				_text(screen, "Ribbons/Title")
			]
		)
		. is_equal(["Champion Ribbon", "For beating the Champion.", "Title: Pichu the Champion"])
	)
	(
		assert_array(
			[
				_node(screen, "Ribbons/Name").position,
				_node(screen, "Ribbons/Description").position,
				_node(screen, "Ribbons/Title").position
			]
		)
		. is_equal([Vector2(13, 137), Vector2(13, 153), Vector2(13, 185)])
	)
	assert_array(_keys(screen)).is_equal([": title", "", "", ": cancel"])
	_press("ui_left")
	assert_array(_keys(screen)).is_equal(["", "", "", ": cancel"])
	assert_str(_text(screen, "Ribbons/Title")).is_equal("Title: No associated title")
	# Two rows down: the rows shown move on a row, the thirteenth shown.
	_press("ui_down")
	_press("ui_down")
	assert_int(screen.ribbon_offset).is_equal(4)
	assert_array(_shown(screen, places)).is_equal(
		range(12).map(func(at: int) -> bool: return at < 9)
	)
	assert_bool(_node(screen, places[4] + "/Selector").visible).is_true()


func test_contest_and_ribbons_nodes_are_made_once_then_only_filled() -> void:
	var pichu := _made({"ribbons": [&"champion", &"effort"]})
	var screen := _open(pichu, &"ribbons")
	_press("ui_left")
	var count := _count(screen)
	for action: String in [
		"ui_accept", "ui_right", "ui_cancel", "ui_right", "ui_accept", "ui_right", "ui_accept"
	]:
		_press(action)
		assert_int(_count(screen)).override_failure_message(action).is_equal(count)


func _count(node: Node) -> int:
	var total := 1
	for child: Node in node.get_children():
		total += _count(child)
	return total
