extends GdUnitTestSuite

# Studio's summary screen (feature 27): the engine's summary screen drawn as
# the reference draws it; pictures made by the test, their sizes Studio's; a
# bitmap font whose letters' advances and ink the test knows.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

var _world: World
var _folder := ""
var _words := Translation.new()
var _egg_front := ImageTexture.create_from_image(Image.create(40, 40, false, Image.FORMAT_RGBA8))
var _front: Texture2D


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
		["summary/arrow_up", 9, 9],
		["summary/arrow_down", 9, 9],
		["exp_bar", 75, 4],
		["bar_exp", 73, 4],
		["menu_pokemon_hp", 67, 30],
		["team/hpbars", 53, 16],
		["types", 32, 266],
		["skill_categories", 32, 42],
		["shiny", 9, 9],
		["icon_pokerus_affected", 12, 12],
		["icon_pokerus_cured", 12, 12],
		["battlebar_gender", 21, 10],
		["statutsen", 25, 100],
		["team/win_txt", 241, 23],
	]:
		_picture(picture[0], Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8))
	# The selector: a red frame, its middle clear.
	var selector := Image.create(133, 34, false, Image.FORMAT_RGBA8)
	selector.fill_rect(Rect2i(0, 0, 133, 2), Color(1, 0, 0, 1))
	_picture("summary/move_selector", selector)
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
		&"summary", "res://addons/wildgrass/studio/look/studio_summary_screen.tscn"
	)
	_words.locale = "en"
	for pair: Array in [
		["species.pichu", "Pichu"],
		["species.nidoranm", "Nidoran"],
		["nature.lonely", "Lonely"],
		["nature.hardy", "Hardy"],
		["ability.static", "Static"],
		["ability.static.text", "May paralyze."],
		["move.cut", "Cut"],
		["move.cut.text", "Cuts."],
		["move.growl", "Growl"],
		["move.growl.text", "Growls."],
		["move.tackle", "Tackle"],
		["move.tackle.text", "Hits."],
		["item.potion", "Potion"],
		["item.poke_ball", "Poke Ball"],
		["ask.pp", "Restore PP to which move?"]
	]:
		_words.add_message(pair[0], pair[1])
	TranslationServer.add_translation(_words)
	_front = ImageTexture.create_from_image(Image.create(64, 48, false, Image.FORMAT_RGBA8))
	for pair: Array in [[&"pichu", [&"electric", &"fairy"]], [&"nidoranm", [&"poison"]]]:
		var species := WgSpecies.new()
		species.id = pair[0]
		species.name = "species.%s" % pair[0]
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
		form.abilities.assign([&"static", &"static", &"static"])
		form.types.assign(pair[1])
		form.growth_rate = WgExperience.Growth.NORMAL
		form.female_rate = -1.0 if pair[0] == &"pichu" else 0.0
		form.front_offset_y = 5
		form.pictures[&"front"] = _front
		form.pictures[&"egg_front"] = _egg_front
		species.forms.append(form)
		_world.species.register(species)
	for pair: Array in [
		[&"cut", &"electric", WgMove.Category.PHYSICAL, 50, 95],
		[&"growl", &"fairy", WgMove.Category.STATUS, 0, 0],
		[&"tackle", &"poison", WgMove.Category.SPECIAL, 40, 100]
	]:
		var move := WgMove.new()
		move.id = pair[0]
		move.name = "move.%s" % pair[0]
		move.description = "move.%s.text" % pair[0]
		move.type = pair[1]
		move.category = pair[2]
		move.power = pair[3]
		move.accuracy = pair[4]
		move.pp = 30
		_world.moves.register(move)
	var ability := WgAbility.new()
	ability.id = &"static"
	ability.name = "ability.static"
	ability.description = "ability.static.text"
	_world.abilities.register(ability)
	# Lonely: Attack raised, Defense lowered; Hardy: neither.
	for pair: Array in [[&"lonely", {&"attack": 110, &"defense": 90}, 1], [&"hardy", {}, 2]]:
		var nature := WgNature.new()
		nature.id = pair[0]
		nature.number = pair[2]
		nature.name = "nature.%s" % pair[0]
		nature.stats.assign(pair[1])
		_world.natures.register(nature)
	for id: StringName in [&"potion", &"poke_ball"]:
		var item := WgItem.new()
		item.id = id
		item.name = "item.%s" % id
		item.icon = ImageTexture.create_from_image(Image.create(32, 32, false, Image.FORMAT_RGBA8))
		_world.items.register(item)


func after_test() -> void:
	StudioWords.remove()
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


func _picture(picture_name: String, image: Image) -> void:
	var path := _folder + "%s.png" % picture_name
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)


func _made(id: StringName, options := {}) -> WgPokemon:
	var made := _world.pokemon.make(
		id,
		10,
		{
			"moves": options.get("moves", [&"cut", &"growl", &"tackle"]),
			"nature": options.get("nature", &"lonely"),
			"ball": &"poke_ball"
		}
	)
	made.trainer_name = "Alex"
	made.trainer_id = 1234567
	made.held_item = options.get("held", &"")
	made.steps_left = options.get("egg", 0)
	made.pokerus = options.get("pokerus", 0)
	made.status = options.get("status", &"")
	made.set_shiny(options.get("shiny", false))
	return made


func _open(shown: WgPokemon, list: Array = [], measured := true) -> WgStudioSummaryScreen:
	var screen := (
		_world.screens.open(
			&"summary", {"pokemon": shown, "list": list if not list.is_empty() else [shown]}
		)
		as WgStudioSummaryScreen
	)
	# Letters the test measures: each 6 wide, its ink 5 from its start; a
	# "1" inked from its second pixel, 3 wide; a space 3, its cache far off
	# as a real font's.
	if measured:
		var fonts := screen.look.fonts_folder.path_join(str(screen.look.fonts["0"]["file"]))
		screen.look.built["font %s 13" % fonts] = _bitmap_font()
	screen._show_pokemon()
	return screen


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


func _fill(screen: Node, path: String) -> Color:
	return (screen.get_node(path) as Label).get_theme_color(&"font_color")


## Studio's color `id` in the test's palette, as saved.
func _color(id: int) -> Color:
	return Image.load_from_file(_world.sandbox.root + "skins/_colors.png").get_pixel(id, 1)


## Where a right-aligned text ends: its start and its ink's width.
func _right_edge(screen: WgStudioSummaryScreen, path: String) -> float:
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


func _key_cells(screen: Node) -> Array:
	return range(4).map(func(at: int) -> Rect2: return _region(screen, "Keys/Key%d/Key" % at))


func test_the_page_s_picture_lies_over_the_background_under_the_top_and_the_keys() -> void:
	var screen := _open(_made(&"pichu"))
	var order := screen.get_children().map(func(child: Node) -> String: return child.name)
	assert_array(order).is_equal(
		["Background", "Memo", "Stats", "Moves", "Contest", "Ribbons", "Top", "Keys"]
	)
	(
		assert_array(
			["Memo", "Stats", "Moves"].map(
				func(page: String) -> bool: return _node(screen, page).visible
			)
		)
		. is_equal([true, false, false])
	)
	assert_that(_node(screen, "Memo/Picture").size).is_equal(Vector2(320, 214))
	_press("ui_right")
	(
		assert_array(
			["Memo", "Stats", "Moves"].map(
				func(page: String) -> bool: return _node(screen, page).visible
			)
		)
		. is_equal([false, true, false])
	)
	assert_that(_node(screen, "Keys").position).is_equal(Vector2(0, 214))


func test_the_top_shows_its_name_gender_ball_held_item_and_front_picture_as_the_reference() -> void:
	var pichu := _made(&"pichu", {"held": &"potion"})
	pichu.gender = WgPokemon.Gender.FEMALE
	var screen := _open(pichu)
	assert_str(_text(screen, "Top/Name")).is_equal("Pichu")
	assert_that(_fill(screen, "Top/Name")).is_equal(_color(9))
	# The gender's mark right after the name's ink: 13 + 5 letters (29 wide).
	assert_that(_node(screen, "Top/Gender").position).is_equal(Vector2(42, 10))
	assert_that(_region(screen, "Top/Gender")).is_equal(Rect2(14, 0, 7, 10))
	assert_that(_node(screen, "Top/Ball").position).is_equal(Vector2(81, 0))
	assert_object((_node(screen, "Top/Ball") as TextureRect).texture).is_same(
		_world.items.item(&"poke_ball").icon
	)
	assert_object((_node(screen, "Top/Held") as TextureRect).texture).is_same(
		_world.items.item(&"potion").icon
	)
	assert_that(_node(screen, "Top/Held").position).is_equal(Vector2(78, 90))
	# Its bottom's middle at (55, 119), raised by the form's offset.
	assert_that(_node(screen, "Top/Picture").position).is_equal(Vector2(55 - 32, 119 - 48 - 5))
	assert_bool(_node(screen, "Top/Shiny").visible).is_false()
	assert_bool(_node(screen, "Top/Pokerus").visible).is_false()
	assert_bool(_node(screen, "Top/Status").visible).is_false()


func test_the_top_marks_a_shiny_pokerus_and_a_status() -> void:
	var screen := _open(_made(&"pichu", {"shiny": true, "pokerus": 0x13, "status": &"burn"}))
	assert_bool(_node(screen, "Top/Shiny").visible).is_true()
	assert_that(_node(screen, "Top/Shiny").position).is_equal(Vector2(11, 27))
	assert_bool(_node(screen, "Top/Pokerus").visible).is_true()
	assert_object((_node(screen, "Top/Pokerus") as TextureRect).texture).is_same(
		screen._frame.picture("icon_pokerus_affected")
	)
	assert_that(_region(screen, "Top/Status")).is_equal(Rect2(0, 30, 25, 10))
	assert_that(_node(screen, "Top/Status").position).is_equal(Vector2(10, 108))
	# Cured: the other mark.
	var cured := _made(&"pichu", {"pokerus": 0x10})
	screen.close()
	screen = _open(cured)
	assert_object((_node(screen, "Top/Pokerus") as TextureRect).texture).is_same(
		screen._frame.picture("icon_pokerus_cured")
	)


func test_an_egg_shows_its_name_ball_and_memo_only_its_picture_lower() -> void:
	var screen := _open(
		_made(
			&"pichu",
			{"egg": 100, "shiny": true, "pokerus": 0x13, "status": &"burn", "held": &"potion"}
		)
	)
	for path: String in [
		"Top/Gender",
		"Top/Held",
		"Top/Shiny",
		"Top/Pokerus",
		"Top/Status",
		"Memo/Dex",
		"Memo/LevelNumber",
		"Memo/Type1",
		"Memo/TrainerName",
		"Memo/ItemName",
		"Memo/Exp",
		"Memo/ExpBar"
	]:
		assert_bool(_node(screen, path).visible).override_failure_message(path).is_false()
	for path: String in ["Top/Ball", "Memo/Name", "Memo/Species", "Memo/Text"]:
		assert_bool(_node(screen, path).visible).override_failure_message(path).is_true()
	assert_object((_node(screen, "Top/Picture") as TextureRect).texture).is_same(_egg_front)
	assert_float(_node(screen, "Top/Picture").position.y).is_equal(119.0 - 40 - 33)
	# No page but Memo, nor its keys.
	_press("ui_right")
	assert_bool(_node(screen, "Memo").visible).is_true()
	assert_array(_keys(screen)).is_equal(["", "", "", ": quit"])


func test_a_species_whose_name_says_its_gender_shows_no_mark() -> void:
	var screen := _open(_made(&"nidoranm"))
	assert_bool(_node(screen, "Top/Gender").visible).is_false()


func test_memo_writes_its_values_on_the_reference_s_grid() -> void:
	var pichu := _made(&"pichu", {"held": &"potion"})
	var screen := _open(pichu)
	# Words left in their columns, values right: column 0 ends at 209,
	# column 1 at 306, the trainer's name's box at 206.
	assert_float(_node(screen, "Memo/Name").position.x).is_equal(114.0)
	assert_float(_node(screen, "Memo/Id").position.x).is_equal(211.0)
	for path: String in [
		"Memo/Species",
		"Memo/LevelNumber",
		"Memo/IdNumber",
		"Memo/ExperienceNumber",
		"Memo/ToNextNumber",
		"Memo/ItemName"
	]:
		assert_float(_right_edge(screen, path)).override_failure_message(path).is_equal(306.0)
	assert_float(_right_edge(screen, "Memo/DexNumber")).is_equal(209.0)
	assert_float(_right_edge(screen, "Memo/TrainerName")).is_equal(206.0)
	(
		assert_array(
			["Memo/Species", "Memo/IdNumber", "Memo/ItemName", "Memo/DexNumber"].map(
				func(path: String) -> Color: return _fill(screen, path)
			)
		)
		. is_equal([_color(1), _color(1), _color(1), _color(1)])
	)
	(
		assert_array(
			[
				_text(screen, "Memo/Species"),
				_text(screen, "Memo/IdNumber"),
				_text(screen, "Memo/ItemName"),
				_text(screen, "Memo/LevelNumber")
			]
		)
		. is_equal(["Pichu", "34567", "Potion", "10"])
	)
	# The level's word 2 pixels left of the level.
	assert_float(_right_edge(screen, "Memo/Level")).is_equal(
		_node(screen, "Memo/LevelNumber").position.x - 2
	)
	# The lines' boxes 16 apart from y 19: the 7th (Item) at 115.
	assert_that(_node(screen, "Memo/Item").position.y).is_equal(
		_node(screen, "Memo/Name").position.y + 6 * 16
	)
	assert_str(_text(screen, "Memo/Exp")).is_equal("EXP")
	assert_that(_fill(screen, "Memo/Exp")).is_equal(_color(20))


func test_a_shiny_s_dex_number_is_in_color_2() -> void:
	var screen := _open(_made(&"pichu", {"shiny": true}))
	assert_that(_fill(screen, "Memo/DexNumber")).is_equal(_color(2))


func test_each_type_is_its_row_of_the_types_sheet_a_missing_second_one_hidden() -> void:
	var screen := _open(_made(&"pichu"))
	# Studio's numbers: electric 4, fairy 18; 14 high a row.
	assert_that(_region(screen, "Memo/Type1")).is_equal(Rect2(0, 56, 32, 14))
	assert_that(_region(screen, "Memo/Type2")).is_equal(Rect2(0, 252, 32, 14))
	(
		assert_array([_node(screen, "Memo/Type1").position, _node(screen, "Memo/Type2").position])
		. is_equal([Vector2(241, 53), Vector2(275, 53)])
	)
	screen.close()
	screen = _open(_made(&"nidoranm"))
	assert_that(_region(screen, "Memo/Type1")).is_equal(Rect2(0, 112, 32, 14))
	assert_bool(_node(screen, "Memo/Type2").visible).is_false()


func test_the_types_sheet_is_the_language_s_first() -> void:
	_picture("types_fr", Image.create(30, 266, false, Image.FORMAT_RGBA8))
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	assert_int(WgStudioSummaryScreen.types_sheet(look, "fr").get_width()).is_equal(30)
	assert_int(WgStudioSummaryScreen.types_sheet(look, "de").get_width()).is_equal(32)


func test_the_experience_bar_is_cut_to_the_level_s_progress_a_pixel_at_least() -> void:
	var pichu := _made(&"pichu")
	var start := WgExperience.total(WgExperience.Growth.NORMAL, 10)
	var span := WgExperience.total(WgExperience.Growth.NORMAL, 11) - start
	pichu.experience = start + span / 2
	var screen := _open(pichu)
	assert_that(_node(screen, "Memo/ExpBar").position).is_equal(Vector2(30, 129))
	assert_that(_node(screen, "Memo/ExpBar/Back").position).is_equal(Vector2(1, 1))
	assert_that(_region(screen, "Memo/ExpBar/Back")).is_equal(Rect2(0, 0, 73, 2))
	assert_that(_region(screen, "Memo/ExpBar/Back/Fill")).is_equal(
		Rect2(0, 2, ceili(73 * screen.level_progress()), 2)
	)
	pichu.experience = start + 1
	screen._show_pokemon()
	assert_float(_region(screen, "Memo/ExpBar/Back/Fill").size.x).is_equal(1.0)
	pichu.experience = start
	screen._show_pokemon()
	assert_bool(_node(screen, "Memo/ExpBar/Back/Fill").visible).is_false()


func test_stats_colour_the_raised_and_lowered_stats_and_point_arrows_at_them() -> void:
	var screen := _open(_made(&"pichu"))
	_press("ui_right")
	(
		assert_array(
			["attack", "defense", "special_attack", "speed"].map(
				func(stat: String) -> Color: return _fill(screen, "Stats/" + stat)
			)
		)
		. is_equal([_color(3), _color(2), _color(0), _color(0)])
	)
	# 2 right of the widest stat's word ("Defense": 7 letters, 41 inked), 4
	# (up) and 3 (down) below its line's box.
	assert_that(_node(screen, "Stats/ArrowUp").position).is_equal(
		Vector2(114 + 41 + 2, 19 + 2 * 16 + 4)
	)
	assert_that(_node(screen, "Stats/ArrowDown").position).is_equal(
		Vector2(114 + 41 + 2, 19 + 3 * 16 + 3)
	)
	# The next Pokémon's neutral nature: no arrow left.
	screen.close()
	screen = _open(_made(&"pichu"), [_made(&"pichu"), _made(&"pichu", {"nature": &"hardy"})])
	_press("ui_right")
	_press("ui_down")
	_press("ui_down")
	assert_bool(_node(screen, "Stats/ArrowUp").visible).is_false()
	assert_bool(_node(screen, "Stats/ArrowDown").visible).is_false()
	assert_that(_fill(screen, "Stats/attack")).is_equal(_color(0))


func test_the_arrows_stand_a_pixel_off_from_0_55_to_0_95_of_each_second() -> void:
	var screen := _open(_made(&"pichu"))
	_press("ui_right")
	var up := _node(screen, "Stats/ArrowUp").position.y
	var down := _node(screen, "Stats/ArrowDown").position.y
	var seen: Array = []
	for clock: float in [0.0, 0.54, 0.56, 0.94, 0.96, 1.6]:
		screen._arrow_clock = clock
		screen._process(0.0)
		seen.append(
			[
				_node(screen, "Stats/ArrowUp").position.y - up,
				_node(screen, "Stats/ArrowDown").position.y - down
			]
		)
	assert_array(seen).is_equal(
		[[0.0, 0.0], [0.0, 0.0], [-1.0, 1.0], [-1.0, 1.0], [0.0, 0.0], [-1.0, 1.0]]
	)
	# A Pokémon shown starts them again.
	screen._arrow_clock = 0.7
	screen._show_pokemon()
	assert_float(screen._arrow_clock).is_equal(0.0)


func test_stats_write_values_evs_ivs_and_the_ability_as_the_reference() -> void:
	var pichu := _made(&"pichu")
	pichu.evs[&"speed"] = 12
	pichu.ivs[&"hp"] = 7
	var screen := _open(pichu)
	_press("ui_right")
	assert_str(_text(screen, "Stats/HpNumber")).is_equal("%d / %d" % [pichu.hp, pichu.max_hp()])
	for path: String in ["Stats/HpNumber", "Stats/speedNumber"]:
		assert_float(_right_edge(screen, path)).override_failure_message(path).is_equal(209.0)
	assert_array([_text(screen, "Stats/Ev6"), _text(screen, "Stats/Iv1")]).is_equal(
		["EV: 12", "IV: 7"]
	)
	(
		assert_array([_node(screen, "Stats/Ev6").position.x, _node(screen, "Stats/Iv1").position.x])
		. is_equal([216.0, 260.0])
	)
	# "Ability: ": 8 letters and a space, counted whole.
	assert_str(_text(screen, "Stats/Ability")).is_equal("Ability: ")
	assert_float(_node(screen, "Stats/AbilityName").position.x).is_equal(13.0 + 8 * 6 + 3)
	assert_array([_text(screen, "Stats/AbilityName"), _text(screen, "Stats/AbilityText")]).is_equal(
		["Static", "May paralyze."]
	)
	assert_that(_fill(screen, "Stats/AbilityName")).is_equal(_color(1))


func test_the_hp_bar_is_cut_to_the_hp_left_in_its_third_s_row() -> void:
	var pichu := _made(&"pichu")
	var screen := _open(pichu)
	_press("ui_right")
	assert_that(_node(screen, "Stats/HpFrame").position).is_equal(Vector2(11, 128))
	assert_that(_region(screen, "Stats/HpFrame")).is_equal(Rect2(0, 0, 67, 6))
	assert_that(_node(screen, "Stats/HpBar").position).is_equal(Vector2(25, 129))
	assert_that(_region(screen, "Stats/HpBar")).is_equal(Rect2(0, 0, 53, 4))
	assert_that(_region(screen, "Stats/HpBar/Fill")).is_equal(Rect2(0, 12, 52, 4))
	pichu.hp = 1
	screen._show_pokemon()
	assert_that(_region(screen, "Stats/HpBar/Fill")).is_equal(
		Rect2(0, 4, ceili(52.0 / pichu.max_hp()), 4)
	)


func test_moves_stand_at_their_corners_the_cursor_s_selected_the_held_one_green() -> void:
	var screen := _open(_made(&"pichu"))
	_press("ui_right")
	_press("ui_right")
	(
		assert_array(
			range(4).map(
				func(at: int) -> Vector2: return _node(screen, "Moves/Move%d" % at).position
			)
		)
		. is_equal([Vector2(28, 138), Vector2(174, 138), Vector2(28, 170), Vector2(174, 170)])
	)
	(
		assert_array(
			range(4).map(func(at: int) -> bool: return _node(screen, "Moves/Move%d" % at).visible)
		)
		. is_equal([true, true, true, false])
	)
	assert_that(_node(screen, "Moves/Move0/Selector").position).is_equal(Vector2(-8, 0))
	(
		assert_array(
			range(3).map(
				func(at: int) -> bool: return _node(screen, "Moves/Move%d/Selector" % at).visible
			)
		)
		. is_equal([true, false, false])
	)
	# Picked, held, then the cursor on another: both marked, the held one green.
	_press("ui_accept")
	_press("ui_accept")
	_press("ui_right")
	(
		assert_array(
			range(3).map(
				func(at: int) -> bool: return _node(screen, "Moves/Move%d/Selector" % at).visible
			)
		)
		. is_equal([true, true, false])
	)
	var held := (_node(screen, "Moves/Move0/Selector") as TextureRect).texture.get_image()
	assert_that(held.get_pixel(5, 0)).is_equal(Color8(0, 200, 0))
	assert_float(held.get_pixel(5, 10).a).is_equal(0.0)
	assert_object((_node(screen, "Moves/Move1/Selector") as TextureRect).texture).is_same(
		screen._frame.picture("summary/move_selector")
	)


# Feature 45: while picking, a move takes the pointer by its selector's
# size, shown or not; a click holds it.
func test_picking_a_move_takes_the_pointer_at_its_selector_s_place() -> void:
	var screen := _open(_made(&"pichu"))
	_press("ui_right")
	_press("ui_right")
	_press("ui_accept")
	Mouse.move_onto(_node(screen, "Moves/Move2"))
	assert_int(screen.move_cursor).is_equal(2)
	Mouse.press_on(_node(screen, "Moves/Move1"))
	assert_array([screen.move_cursor, screen.move_held]).is_equal([1, 1])


func test_a_move_shows_its_type_name_and_pp_centred_by_its_ink() -> void:
	var pichu := _made(&"pichu")
	pichu.moves[1].pp = 11
	pichu.moves[1].max_pp = 40
	var screen := _open(pichu)
	_press("ui_left")
	assert_that(_region(screen, "Moves/Move0/Type")).is_equal(Rect2(0, 56, 32, 14))
	assert_that(_node(screen, "Moves/Move0/Type").position).is_equal(Vector2(0, 2))
	(
		assert_array(
			[
				_text(screen, "Moves/Move0/Name"),
				_text(screen, "Moves/Move0/PpWord"),
				_text(screen, "Moves/Move1/Pp")
			]
		)
		. is_equal(["Cut", "PP", "11 / 40"])
	)
	assert_that(_fill(screen, "Moves/Move1/Pp")).is_equal(_color(1))
	# "11 / 40": 36 of advances, inked from the first's second pixel to the
	# last's fifth: 34 wide; centred in 100 from 34: 33 in.
	assert_float(_node(screen, "Moves/Move1/Pp").position.x).is_equal(34.0 + 33)
	# "30 / 30" inks 35: 32.5 in, rounded down.
	assert_str(_text(screen, "Moves/Move0/Pp")).is_equal("30 / 30")
	assert_float(_node(screen, "Moves/Move0/Pp").position.x).is_equal(34.0 + 32)


func test_the_move_under_the_cursor_shows_its_type_category_power_accuracy_and_text() -> void:
	var screen := _open(_made(&"pichu"))
	_press("ui_left")
	(
		assert_array(
			[
				_text(screen, "Moves/Power"),
				_text(screen, "Moves/Accuracy"),
				_text(screen, "Moves/Description")
			]
		)
		. is_equal(["50", "95", "Cuts."])
	)
	assert_float(_right_edge(screen, "Moves/Power")).is_equal(306.0)
	assert_that(_node(screen, "Moves/MoveType").position).is_equal(Vector2(175, 21))
	assert_that(_node(screen, "Moves/Category").position).is_equal(Vector2(175, 37))
	assert_that(_region(screen, "Moves/Category")).is_equal(Rect2(0, 0, 32, 14))
	assert_float(_node(screen, "Moves/Description").position.x).is_equal(114.0)
	_press("ui_accept")
	_press("ui_right")
	assert_array([_text(screen, "Moves/Power"), _text(screen, "Moves/Accuracy")]).is_equal(
		["---", "---"]
	)
	assert_that(_region(screen, "Moves/Category")).is_equal(Rect2(0, 28, 32, 14))
	assert_that(_region(screen, "Moves/MoveType")).is_equal(Rect2(0, 252, 32, 14))


func test_long_texts_break_at_their_box_s_width_memo_320_ability_294_move_195() -> void:
	# Each "aaaa" counts 24, each space 5: six of them and "aaa" 192.
	var line := " ".join(["aaaa", "aaaa", "aaaa", "aaaa", "aaaa", "aaaa"])
	_words.add_message("move.cut.text", line + " aaa aa")
	# Nine and "aaaaa" 291.
	_words.add_message("ability.static.text", line + " aaaa aaaa aaaa aaaaa aa")
	# Ten and "aaaaa" 320, the whole width.
	_words.add_message("met", line + " aaaa aaaa aaaa aaaa aaaaa aa")
	var screen := _open(_made(&"pichu"))
	screen.texts_used["met"] = "met"
	_press("ui_right")
	assert_str(_text(screen, "Stats/AbilityText")).is_equal(line + " aaaa aaaa aaaa aaaaa\naa")
	_press("ui_left")
	assert_str(_text(screen, "Memo/Text")).is_equal(line + " aaaa aaaa aaaa aaaa aaaaa\naa")
	_press("ui_left")
	assert_str(_text(screen, "Moves/Description")).is_equal(line + " aaa\naa")
	_words.erase_message("met")


func test_the_keys_say_what_each_does_on_each_page_and_while_picking() -> void:
	var screen := _open(_made(&"pichu"), [_made(&"pichu"), _made(&"nidoranm")])
	var down := Rect2(96, 64, 16, 16)
	var left := Rect2(48, 64, 16, 16)
	var right := Rect2(64, 64, 16, 16)
	var confirm := Rect2(32, 0, 16, 16)
	var cancel := Rect2(48, 32, 16, 16)
	assert_array(_keys(screen)).is_equal([": next", ": moves", ": stats", ": quit"])
	assert_array(_key_cells(screen)).is_equal([down, left, right, cancel])
	_press("ui_right")
	assert_array(_keys(screen)).is_equal([": next", ": memo", ": moves", ": quit"])
	_press("ui_right")
	assert_array(_keys(screen)).is_equal([": select", ": stats", ": memo", ": quit"])
	assert_array(_key_cells(screen)).is_equal([confirm, left, right, cancel])
	_press("ui_accept")
	assert_array(_keys(screen)).is_equal([": switch", "", "", ": cancel"])
	assert_array([_key_cells(screen)[0], _key_cells(screen)[3]]).is_equal([confirm, cancel])
	_press("ui_accept")
	assert_array(_keys(screen)).is_equal([": confirm", "", "", ": cancel"])
	_press("ui_cancel")
	_press("ui_cancel")
	assert_array(_keys(screen)).is_equal([": select", ": stats", ": memo", ": quit"])


func test_a_lone_pokemon_has_no_next_key_and_one_without_moves_no_select_key() -> void:
	var screen := _open(_made(&"pichu", {"moves": []}))
	assert_str(_keys(screen)[0]).is_empty()
	_press("ui_left")
	assert_str(_keys(screen)[0]).is_empty()
	assert_str(_keys(screen)[3]).is_equal(": quit")


func test_a_hidden_key_stays_hidden_when_the_bottom_line_goes_and_keys_change_under_it() -> void:
	var screen := _open(_made(&"pichu"))
	screen._frame.add_asking(screen)
	screen._frame.show_line("Hello")
	screen._frame.set_keys(
		["wg.summary.button_next", "wg.summary.button_memo", null, "wg.summary.button_quit"]
	)
	(
		assert_array(
			range(4).map(func(at: int) -> bool: return _node(screen, "Keys/Key%d" % at).visible)
		)
		. is_equal([false, false, false, true])
	)
	screen._frame.show_line("")
	(
		assert_array(
			range(4).map(func(at: int) -> bool: return _node(screen, "Keys/Key%d" % at).visible)
		)
		. is_equal([true, true, false, true])
	)


func test_choosing_a_move_asks_on_the_bottom_line_over_the_keys_cancel_alone() -> void:
	var pichu := _made(&"pichu")
	var screen := (
		_world.screens.open(&"summary", {"pokemon": pichu, "choose_move": "ask.pp"})
		as WgStudioSummaryScreen
	)
	var order := screen.get_children().map(func(child: Node) -> String: return child.name)
	assert_array(order.slice(-3)).is_equal(["Top", "Keys", "Line"])
	assert_bool(_node(screen, "Moves").visible).is_true()
	assert_bool(_node(screen, "Line").visible).is_true()
	assert_that(_node(screen, "Line").position).is_equal(Vector2(0, 217))
	assert_str(_text(screen, "Line/Text")).is_equal("Restore PP to which move?")
	assert_array(_keys(screen)).is_equal(["", "", "", ": cancel"])


func test_a_page_s_nodes_are_made_when_it_first_shows_then_only_filled() -> void:
	var list := [_made(&"pichu"), _made(&"nidoranm"), _made(&"pichu", {"egg": 100})]
	var screen := _open(list[0], list)
	assert_int(_node(screen, "Stats").get_child_count()).is_equal(1)
	assert_int(_node(screen, "Moves").get_child_count()).is_equal(1)
	_press("ui_right")
	_press("ui_right")
	_press("ui_right")
	var count := _count(screen)
	for action: String in [
		"ui_right",
		"ui_right",
		"ui_accept",
		"ui_right",
		"ui_accept",
		"ui_cancel",
		"ui_cancel",
		"ui_down",
		"ui_left",
		"ui_down",
		"ui_down"
	]:
		_press(action)
		assert_int(_count(screen)).override_failure_message(action).is_equal(count)


func _count(node: Node) -> int:
	var total := 1
	for child: Node in node.get_children():
		total += _count(child)
	return total


func test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing() -> void:
	var services := _world.services
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	look.fonts = {
		"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16},
		"20": {"file": "Small.ttf", "size": 11, "line": 13}
	}
	TranslationServer.set_locale("fr")
	WgStudioSummaryScreen._prepare(services)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	var screen := _open(_made(&"pichu"), [_made(&"pichu"), _made(&"pichu")], false)
	for action: String in ["ui_right", "ui_right", "ui_accept", "ui_accept", "ui_right", "ui_down"]:
		_press(action)
	assert_dict(look.built).is_equal(built)
	screen.close()
	TranslationServer.set_locale("en")


## A click on key button `at` of `screen`, any crossfade over first.
func _click_key(screen: Node, at: int) -> void:
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Keys/Key%d" % at) as Control)


func test_a_click_on_a_page_s_key_button_turns_to_that_page() -> void:
	var screen := _open(_made(&"pichu"), [_made(&"pichu"), _made(&"nidoranm")])
	_click_key(screen, 2)
	_world.screens.advance(1.0)
	assert_array(_keys(screen)).is_equal([": next", ": memo", ": moves", ": quit"])
	_click_key(screen, 1)
	_world.screens.advance(1.0)
	assert_array(_keys(screen)).is_equal([": next", ": moves", ": stats", ": quit"])
