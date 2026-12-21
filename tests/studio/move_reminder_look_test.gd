extends GdUnitTestSuite

# Studio's move reminder (feature 29): the engine's move reminder drawn as
# the reference draws it; pictures made by the test, their sizes Studio's; a
# bitmap font whose letters' advances and ink the test knows.

const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

## The moves Pichu learns by level, in order, then from an egg.
const LEVEL_MOVES: Array[StringName] = [&"cut", &"growl", &"tackle", &"spark", &"zap", &"glow"]

var _world: World
var _folder := ""
var _words := Translation.new()
## Three drawings side by side, 24 × 20 each.
var _icon := ImageTexture.create_from_image(Image.create(72, 20, false, Image.FORMAT_RGBA8))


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
		["team/win_txt", 241, 23],
		["summary/remind", 320, 214],
		["summary/remind_selector", 139, 34],
		["types", 32, 266],
		["skill_categories", 32, 42],
		["battlebar_gender", 21, 10],
	]:
		_picture(picture[0], Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8))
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
		&"move_reminder", "res://addons/wildgrass/studio/look/studio_move_reminder_screen.tscn"
	)
	_words.locale = "en"
	for pair: Array in [["species.pichu", "Pichu"], ["nature.lonely", "Lonely"]]:
		_words.add_message(pair[0], pair[1])
	TranslationServer.add_translation(_words)
	var species := WgSpecies.new()
	species.id = &"pichu"
	species.name = "species.pichu"
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 40,
			&"attack": 40,
			&"defense": 40,
			&"speed": 40,
			&"special_attack": 40,
			&"special_defense": 40
		}
	)
	form.abilities.assign([&"static"])
	form.types.assign([&"electric"])
	form.female_rate = 0.0
	form.pictures[&"icon"] = _icon
	var learnt: Array[Dictionary] = []
	for at in LEVEL_MOVES.size() - 1:
		learnt.append({"move": LEVEL_MOVES[at], "how": &"level", "level": at + 1})
	learnt.append({"move": &"glow", "how": &"egg", "level": 0})
	form.moves.assign(learnt)
	species.forms.append(form)
	_world.species.register(species)
	var types: Array[StringName] = [&"electric", &"fairy", &"poison"]
	for at in LEVEL_MOVES.size():
		var move := WgMove.new()
		move.id = LEVEL_MOVES[at]
		move.name = String(LEVEL_MOVES[at]).capitalize()
		move.description = "%s's words." % move.name
		move.type = types[at % 3]
		move.category = at % 3
		move.power = 0 if at == 1 else 40 + at
		move.accuracy = 0 if at == 1 else 90 + at
		move.pp = 10 + at
		_world.moves.register(move)
	# Lonely: Attack raised, Defense lowered.
	var nature := WgNature.new()
	nature.id = &"lonely"
	nature.name = "nature.lonely"
	nature.stats.assign({&"attack": 110, &"defense": 90})
	_world.natures.register(nature)


func after_test() -> void:
	StudioWords.remove()
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


func _picture(picture_name: String, image: Image) -> void:
	var path := _folder + "%s.png" % picture_name
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)


## Pichu at `level`, knowing `known`; its reminder open in `mode`.
func _open(level := 10, known: Array = [], mode := 0) -> WgStudioMoveReminderScreen:
	var made := _world.pokemon.make(&"pichu", level, {"nature": &"lonely"})
	made.gender = WgPokemon.Gender.FEMALE
	made.moves.clear()
	for id: StringName in known:
		made.moves.append(WgMoveSlot.of(id, 5))
	_world.party.add(made)
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var fonts := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % fonts] = _bitmap_font()
	var screen := (
		_world.screens.open(&"move_reminder", {"pokemon": made, "mode": mode})
		as WgStudioMoveReminderScreen
	)
	return screen


## Letters each 6 wide, their ink 5 from their start; a space 3.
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


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)


func _node(screen: Node, path: String) -> Control:
	return screen.get_node(path) as Control


func _text(screen: Node, path: String) -> String:
	return (screen.get_node(path) as Label).text


func _region(screen: Node, path: String) -> Rect2:
	return ((screen.get_node(path) as TextureRect).texture as AtlasTexture).region


func _fill(screen: Node, path: String) -> Color:
	return (screen.get_node(path) as Label).get_theme_color(&"font_color")


## Studio's color `id` in the test's palette, as saved.
func _color(id: int) -> Color:
	return Image.load_from_file(_world.sandbox.root + "skins/_colors.png").get_pixel(id, 1)


## Where a right-aligned text ends: its start and its ink's width.
func _right_edge(screen: WgStudioMoveReminderScreen, path: String) -> float:
	return _node(screen, path).position.x + Text.width_of(screen.look, _text(screen, path))


func _keys(screen: Node) -> Array:
	return range(4).map(
		func(at: int) -> String:
			return (
				_text(screen, "Keys/Key%d/Word" % at)
				if _node(screen, "Keys/Key%d" % at).visible
				else ""
			)
	)


func _selected(screen: Node) -> Array:
	return range(5).filter(
		func(at: int) -> bool:
			return (
				_node(screen, "Rows/Move%d" % at).visible
				and _node(screen, "Rows/Move%d/Selector" % at).visible
			)
	)


func _names(screen: Node) -> Array:
	return range(5).map(
		func(at: int) -> String:
			return (
				_text(screen, "Rows/Move%d/Name" % at)
				if _node(screen, "Rows/Move%d" % at).visible
				else ""
			)
	)


func _click(screen: Node, at: int, pressed: bool, where := Vector2(10, 10)) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.position = where
	_node(screen, "Keys/Key%d" % at).gui_input.emit(click)


func test_the_picture_lies_over_the_background_under_the_top_and_the_keys() -> void:
	var screen := _open()
	var order := screen.get_children().map(func(child: Node) -> String: return child.name)
	assert_array(order.slice(0, 2)).is_equal(["Background", "Picture"])
	assert_bool(order.find("Keys") > order.find("Rows")).is_true()
	assert_bool(order.find("Line") > order.find("Keys")).is_true()
	assert_array([_node(screen, "Picture").position, _node(screen, "Picture").size]).is_equal(
		[Vector2.ZERO, Vector2(320, 214)]
	)
	assert_float(screen.crossfade * 60.0).is_equal_approx(16.0, 0.001)
	screen.close()


func test_the_keys_are_select_next_previous_and_quit_on_confirm_down_up_cancel() -> void:
	var screen := _open()
	assert_array(_keys(screen)).is_equal(
		[
			TranslationServer.translate("wg.summary.button_select"),
			TranslationServer.translate("wg.summary.button_next"),
			TranslationServer.translate("wg.reminder.button_previous"),
			TranslationServer.translate("wg.summary.button_quit")
		]
	)
	var cells := range(4).map(func(at: int) -> Rect2: return _region(screen, "Keys/Key%d/Key" % at))
	# `pokedex/key_short`: ten cells a row, each 16 square.
	assert_array(cells).is_equal(
		[Rect2(32, 0, 16, 16), Rect2(96, 64, 16, 16), Rect2(80, 64, 16, 16), Rect2(48, 32, 16, 16)]
	)
	screen.close()


func test_the_top_shows_its_name_gender_level_and_icon_as_the_reference() -> void:
	var screen := _open(12)
	assert_str(_text(screen, "Top/Name")).is_equal("Pichu")
	assert_array([_node(screen, "Top/Name").position.x, _fill(screen, "Top/Name")]).is_equal(
		[11.0, _color(9)]
	)
	# The gender's mark beside the name's ink: 13 + its width; a female's
	# third of the sheet.
	var name_width := Text.width_of(screen.look, "Pichu")
	assert_float(_node(screen, "Top/Gender").position.x).is_equal(13.0 + name_width)
	assert_float(_node(screen, "Top/Gender").position.y).is_equal(10.0)
	(
		assert_float(
			_node(screen, "Top/LevelWord").position.y - _node(screen, "Top/Name").position.y
		)
		. is_equal(14.0)
	)
	assert_object(_region(screen, "Top/Gender")).is_equal(Rect2(14, 0, 7, 10))
	var word := _text(screen, "Top/LevelWord")
	assert_str(word).is_equal(TranslationServer.translate("wg.summary.level"))
	assert_array([_fill(screen, "Top/LevelWord"), _fill(screen, "Top/Level")]).is_equal(
		[_color(9), _color(11)]
	)
	assert_str(_text(screen, "Top/Level")).is_equal("12")
	assert_float(_node(screen, "Top/Level").position.x).is_equal(
		14.0 + Text.width_of(screen.look, word)
	)
	# The icon's middle at (94, 20); its drawings going round, one every
	# (10 + lost HP's 60) / 60 seconds: full, a sixth of a second.
	var icon := _node(screen, "Top/Icon")
	assert_array([icon.position, icon.size]).is_equal([Vector2(82, 10), Vector2(24, 20)])
	assert_object(_region(screen, "Top/Icon")).is_equal(Rect2(0, 0, 24, 20))
	screen._process(10.0 / 60.0 - 0.001)
	assert_object(_region(screen, "Top/Icon")).is_equal(Rect2(0, 0, 24, 20))
	screen._process(0.002)
	assert_object(_region(screen, "Top/Icon")).is_equal(Rect2(24, 0, 24, 20))
	screen._process(2 * 10.0 / 60.0)
	assert_object(_region(screen, "Top/Icon")).is_equal(Rect2(0, 0, 24, 20))
	screen.close()


func test_an_asleep_pokemon_s_icon_stands_still() -> void:
	var screen := _open()
	screen.pokemon.status = &"sleep"
	screen.refresh()
	screen._process(1.0)
	assert_object(_region(screen, "Top/Icon")).is_equal(Rect2(0, 0, 24, 20))
	screen.close()


func test_the_stats_on_the_reference_s_grid_the_nature_s_coloured_hp_never() -> void:
	var screen := _open()
	var pokemon := screen.pokemon
	assert_str(_text(screen, "Top/Nature")).is_equal(
		_world.texts.label("wg.summary.nature", {"nature": "Lonely"})
	)
	var nature_at := _node(screen, "Top/Nature").position
	assert_float(nature_at.x).is_equal(114.0)
	# Line and column each: lines 16 apart from the nature's.
	var places: Dictionary = {
		&"hp": Vector2(114, 16),
		&"attack": Vector2(114, 32),
		&"defense": Vector2(114, 48),
		&"special_attack": Vector2(211, 16),
		&"special_defense": Vector2(211, 32),
		&"speed": Vector2(211, 48)
	}
	for stat: StringName in places:
		var at := _node(screen, "Top/" + String(stat)).position
		assert_object(at - Vector2(0, nature_at.y)).is_equal(places[stat])
		var number := "Top/%sNumber" % stat
		assert_float(_right_edge(screen, number)).is_equal(places[stat].x + 95.0)
		assert_object(_fill(screen, number)).is_equal(_color(1))
	assert_str(_text(screen, "Top/hpNumber")).is_equal("%d / %d" % [pokemon.hp, pokemon.max_hp()])
	assert_str(_text(screen, "Top/attackNumber")).is_equal(str(pokemon.stat(&"attack")))
	(
		assert_array(
			[
				_fill(screen, "Top/hp"),
				_fill(screen, "Top/attack"),
				_fill(screen, "Top/defense"),
				_fill(screen, "Top/speed")
			]
		)
		. is_equal([_color(0), _color(22), _color(23), _color(0)])
	)
	screen.close()


func test_a_nature_naming_hp_leaves_its_word_uncoloured_as_the_reference_s_five() -> void:
	var odd := WgNature.new()
	odd.id = &"odd"
	odd.number = 77
	odd.stats.assign({&"hp": 110, &"speed": 90})
	_world.natures.register(odd)
	var screen := _open()
	screen.pokemon.nature = 77
	screen.refresh()
	assert_array([_fill(screen, "Top/hp"), _fill(screen, "Top/speed")]).is_equal(
		[_color(0), _color(23)]
	)
	screen.close()


func test_five_rows_32_apart_from_12_42_each_its_selector_type_name_and_pp() -> void:
	var screen := _open(10, [], 2)
	assert_array(_names(screen)).is_equal(["Cut", "Growl", "Tackle", "Spark", "Zap"])
	for at in 5:
		var row := "Rows/Move%d" % at
		assert_object(_node(screen, row).position).is_equal(Vector2(12, 42 + 32 * at))
		assert_object(_node(screen, row + "/Selector").position).is_equal(Vector2(-2, 0))
		assert_object(_node(screen, row + "/Type").position).is_equal(Vector2(0, 17))
		assert_float(_node(screen, row + "/Name").position.x).is_equal(2.0)
		assert_float(_node(screen, row + "/PpWord").position.x).is_equal(34.0)
	# The PP: the move's, centred by its ink in 60 from 34: "11" inks 11,
	# 24.5 in, rounded down.
	assert_str(_text(screen, "Rows/Move1/Pp")).is_equal("11")
	assert_float(_node(screen, "Rows/Move1/Pp").position.x).is_equal(34.0 + 24)
	(
		assert_float(
			(
				_node(screen, "Rows/Move1/PpWord").position.y
				- _node(screen, "Rows/Move1/Name").position.y
			)
		)
		. is_equal(16.0)
	)
	assert_str(_text(screen, "Rows/Move1/PpWord")).is_equal(
		TranslationServer.translate("wg.summary.pp")
	)
	assert_object(_fill(screen, "Rows/Move1/Pp")).is_equal(_color(1))
	assert_array(_selected(screen)).is_equal([0])
	screen.close()


func test_the_move_under_the_cursor_shows_its_details_71_lower_than_the_summary_s() -> void:
	var screen := _open()
	# The summary's grid, its lines 71 lower than the nature's.
	var top := _node(screen, "Top/Nature").position.y
	var words: Array[Vector2] = []
	for word: String in ["Type", "Category", "Power", "Accuracy"]:
		words.append(_node(screen, "Words/" + word).position - Vector2(0, top))
	assert_array(words).is_equal(
		[Vector2(114, 71), Vector2(114, 87), Vector2(211, 71), Vector2(211, 87)]
	)
	assert_float(_node(screen, "Info/Description").position.y - top).is_equal(103.0)
	assert_array([_text(screen, "Info/Power"), _text(screen, "Info/Accuracy")]).is_equal(
		["40", "90"]
	)
	assert_float(_right_edge(screen, "Info/Power")).is_equal(306.0)
	assert_str(_text(screen, "Info/Description")).is_equal("Cut's words.")
	assert_float(_node(screen, "Info/Description").position.x).is_equal(114.0)
	assert_object(_node(screen, "Info/Type").position).is_equal(Vector2(175, 92))
	assert_object(_node(screen, "Info/Category").position).is_equal(Vector2(175, 108))
	# Growl: no power, no accuracy; a special move's category the second.
	_press("ui_down")
	var none := TranslationServer.translate("wg.summary.none")
	assert_array([_text(screen, "Info/Power"), _text(screen, "Info/Accuracy")]).is_equal(
		[none, none]
	)
	assert_object(_region(screen, "Info/Category")).is_equal(Rect2(0, 14, 32, 14))
	assert_array(_selected(screen)).is_equal([1])
	screen.close()


func test_six_moves_the_list_follows_the_cursor_in_its_middle_but_at_its_ends() -> void:
	var screen := _open(10, [], 1)
	assert_int(screen.moves.size()).is_equal(6)
	for _step in 3:
		_press("ui_down")
	# The fourth: the list one down, the cursor in its middle.
	var lower := ["Growl", "Tackle", "Spark", "Zap", "Glow"]
	assert_array([_names(screen), _selected(screen)]).is_equal([lower, [2]])
	_press("ui_down")
	_press("ui_down")
	# The last: the list at its end, the cursor on its last row.
	assert_array([_names(screen), _selected(screen)]).is_equal([lower, [4]])
	# Round to the first, and back to the last.
	_press("ui_down")
	assert_array([_names(screen), _selected(screen)]).is_equal(
		[["Cut", "Growl", "Tackle", "Spark", "Zap"], [0]]
	)
	_press("ui_up")
	assert_array([_names(screen), _selected(screen)]).is_equal([lower, [4]])
	screen.close()


# Feature 45: a row takes the pointer by its selector's place, the list
# following the cursor as the keys make it.
func test_the_mouse_moves_the_cursor_where_the_list_stays_its_edges_step_it() -> void:
	var screen := _open(10, [], 1)
	_world.screens.advance(1.0)
	Mouse.move_onto(_node(screen, "Rows/Move3"))
	assert_array([screen.cursor, screen.offset, _selected(screen)]).is_equal([0, 0, [0]])
	Mouse.move_onto(_node(screen, "Rows/Move2"))
	assert_array([screen.cursor, screen.offset, _selected(screen)]).is_equal([2, 0, [2]])
	var bottom := _node(screen, "Rows/Move4") as Control
	Mouse.move_onto(bottom, Vector2(4, bottom.size.y - 1))
	(screen.get_node("PointerEdges") as Edges).advance(Edges.STEP_SECONDS)
	assert_array([screen.cursor, screen.offset, _selected(screen)]).is_equal([3, 1, [2]])
	screen.close()


func test_five_moves_the_list_stands_still() -> void:
	var screen := _open()
	for at in 4:
		_press("ui_down")
		assert_array(_selected(screen)).is_equal([at + 1])
	assert_array(_names(screen)).is_equal(["Cut", "Growl", "Tackle", "Spark", "Zap"])
	screen.close()


func test_with_no_move_to_remind_nothing_shows_but_the_words() -> void:
	var screen := _open(3, [&"cut", &"growl", &"tackle"])
	assert_array(_names(screen)).is_equal(["", "", "", "", ""])
	(
		assert_array(
			["Power", "Accuracy", "Description", "Type", "Category"].map(
				func(path: String) -> bool: return _node(screen, "Info/" + path).visible
			)
		)
		. is_equal([false, false, false, false, false])
	)
	assert_bool(_node(screen, "Words/Type").visible).is_true()
	_press("ui_down")
	assert_array(_selected(screen)).is_empty()
	screen.close()


func test_left_alone_it_asks_on_the_bottom_line_the_three_first_keys_hidden() -> void:
	var screen := _open()
	screen._process(3.0)
	assert_bool(_node(screen, "Line").visible).is_false()
	screen._process(0.02)
	var line := _node(screen, "Line")
	assert_array([line.visible, line.position]).is_equal([true, Vector2(0, 217)])
	assert_str(_text(screen, "Line/Text")).is_equal(
		_world.texts.label("wg.reminder.which", {"pokemon": "Pichu"})
	)
	(
		assert_array(_world.logged.filter(func(l: String) -> bool: return l.contains("no value")))
		. is_empty()
	)
	assert_array(_keys(screen)).is_equal(
		["", "", "", TranslationServer.translate("wg.summary.button_quit")]
	)
	_press("ui_down")
	assert_bool(line.visible).is_false()
	assert_bool(_node(screen, "Keys/Key0").visible).is_true()
	# Asked again, the mouse moving takes it away too.
	screen._process(3.1)
	assert_bool(line.visible).is_true()
	_world.screens.handle_input(InputEventMouseMotion.new())
	assert_array([line.visible, screen.idle]).is_equal([false, 0.0])
	screen.close()


func test_a_key_clicked_shows_pressed_released_on_it_does_its_key_s_action() -> void:
	var screen := _open(10, [], 1)
	_world.screens.advance(1.0)
	_click(screen, 1, true)
	assert_float(_region(screen, "Keys/Key1").position.y).is_equal(20.0)
	_click(screen, 1, false)
	assert_float(_region(screen, "Keys/Key1").position.y).is_equal(0.0)
	assert_array([screen.cursor, _selected(screen)]).is_equal([1, [1]])
	_click(screen, 2, true)
	_click(screen, 2, false)
	_click(screen, 2, true)
	_click(screen, 2, false)
	# The list follows as the keys': round to the last.
	assert_array([screen.cursor, _selected(screen)]).is_equal([5, [4]])
	# Released off the key: nothing.
	_click(screen, 2, true)
	_click(screen, 2, false, Vector2(-5, 10))
	assert_int(screen.cursor).is_equal(5)
	_click(screen, 3, true)
	_click(screen, 3, false)
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()


func test_confirm_clicked_teaches_the_move_under_the_cursor() -> void:
	var screen := _open()
	_world.screens.advance(1.0)
	_click(screen, 0, true)
	_click(screen, 0, false)
	assert_bool(screen.teaching).is_true()
	# Teaching, the keys do nothing.
	_click(screen, 3, true)
	_click(screen, 3, false)
	assert_bool(screen.is_closed()).is_false()
