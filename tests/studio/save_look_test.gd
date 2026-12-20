extends GdUnitTestSuite

# Studio's save and load screens (feature 27, step 8): the engine's screens
# drawn as the reference draws them; pictures made by the test, their sizes
# Studio's, and a bitmap font whose letters' advances and ink the test
# knows: each 6 wide, its ink 5 from its start; a space 3.

const BagSortTest := preload("res://tests/bag/bag_screen_sort_test.gd")
const World := preload("res://tests/support/walking_world.gd")
const Cards := preload("res://addons/wildgrass/studio/look/studio_save_cards.gd")
const Mouse := preload("res://tests/support/mouse.gd")
## Where the cards beside the middle one show on the 320 pixels: the left
## one's right end, the right one's left end.
const LEFT_SLICE := Vector2(220, 20)
const RIGHT_SLICE := Vector2(10, 20)

var _world: World
var _words := Translation.new()
var _chosen: Array = []
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_chosen = []
	var folder := _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["load/box_main", 226, 124],
		["load/box_new", 226, 26],
		# A pixel taller than the free slot's, to tell them apart.
		["load/box_corrupted", 226, 27],
		["load/cursor_main", 234, 262],
		["load/cursor_corrupted_new", 234, 66],
		["load/frame_load", 320, 28],
		["load/frame_save", 320, 28],
	]:
		var path := folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
	palette.save_png(_world.sandbox.root + "skins/_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var font_path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % font_path] = _bitmap_font()
	_world.screens.set_scene(
		&"save_slots", "res://addons/wildgrass/studio/look/studio_save_slots_screen.tscn"
	)
	_world.screens.set_scene(&"save", "res://addons/wildgrass/studio/look/studio_save_screen.tscn")
	_words.locale = "en"
	for pair: Array in [
		["wg.slots.card_title", "Save {slot}"],
		["wg.slots.damaged_title", "Corrupted Save File"],
		["wg.slots.new_game", "New game"],
		["wg.slots.badges", "Badges:"],
		["wg.slots.pokedex", "Pokédex:"],
		["wg.slots.time", "Time:"],
		["wg.slots.key_quit", ": quit"],
		["wg.save.key_save", "SAVE"],
		["wg.save.line_question", "Would you like to save the game?"],
		["wg.save.line_overwrite", "Write over this save?"],
		["wg.save.saved", "The game was saved."],
		["wg.yes", "Yes"],
		["wg.no", "No"],
		["zone.harbour", "Harbour"],
	]:
		_words.add_message(pair[0], pair[1])
	TranslationServer.add_translation(_words)
	var species := WgSpecies.new()
	species.id = &"pichu"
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
	# Two drawings of 32 × 32; an egg's one.
	form.pictures[&"icon"] = ImageTexture.create_from_image(
		Image.create(64, 32, false, Image.FORMAT_RGBA8)
	)
	form.pictures[&"egg_icon"] = ImageTexture.create_from_image(
		Image.create(32, 32, false, Image.FORMAT_RGBA8)
	)
	species.forms.append(form)
	_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var zone := WgZone.new()
	zone.id = &"harbour"
	zone.name = "zone.harbour"
	_world.zones.register(zone)
	_world.map().zone = &"harbour"
	# The player's sheet: 4 × 4 cells of 32 × 48.
	_sheet = ImageTexture.create_from_image(Image.create(128, 192, false, Image.FORMAT_RGBA8))
	_sheet.take_over_path("res://tests/studio/save_look_player.png")
	var player := WgWalker.new()
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	sprite.sheet = _sheet
	player.add_child(sprite)
	_world.maps.current.entities_node().add_child(player)
	player.set_process(false)
	_world.maps.traveller = player


func after_test() -> void:
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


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


## A game written in `slot`: Ethan, 13 minutes played, a Pichu at half its
## HP.
func _game(slot: int, minutes := 13) -> void:
	_world.trainer.boy_name = "Ethan"
	if _world.party.size() == 0:
		var pichu := _world.pokemon.make(&"pichu", 5, {"shiny": false})
		pichu.hp = pichu.max_hp() / 2
		_world.party.add(pichu)
	_world.clock.restore({"seconds": minutes * 60.0})
	_world.save.write(slot)


func _damaged(slot: int) -> void:
	DirAccess.make_dir_recursive_absolute(_world.save.path_of(slot).get_base_dir())
	var file := FileAccess.open(_world.save.path_of(slot), FileAccess.WRITE)
	file.store_string("nope")
	file.close()


## The load screen, as at the game's start: no game played.
func _load(args := {}) -> WgStudioSaveSlotsScreen:
	_world.save.reset()
	var screen := _world.screens.open(&"save_slots", args) as WgStudioSaveSlotsScreen
	screen.chosen.connect(
		func(slot: int, action: StringName) -> void: _chosen.append([slot, action])
	)
	return screen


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


## A text's top as the reference places it in a box 16 high at `y`: font
## 0's size 13 and ascent 10.
func _top(y: float) -> float:
	return y - 2 + 1 + 13 - 10


func _shown(screen: Node, paths: Array) -> Array:
	return paths.map(func(path: String) -> bool: return _node(screen, path).visible)


func test_a_game_s_card_stands_in_the_middle_as_the_reference_draws_it() -> void:
	_game(1)
	var screen := _load()
	assert_vector(_node(screen, "Background").position).is_equal(Vector2(-16, -16))
	assert_vector(_node(screen, "Header").position).is_equal(Vector2.ZERO)
	assert_vector(_node(screen, "Header").size).is_equal(Vector2(320, 28))
	# Five cards 240 apart, the middle one at (47, 51): the game's, then a
	# new game's; none past either end.
	for at in 5:
		assert_vector(_node(screen, "Card%d" % at).position).is_equal(Vector2(-193 + 240 * at, 51))
	assert_array(_shown(screen, ["Card0", "Card1", "Card2", "Card3", "Card4"])).is_equal(
		[false, true, true, false, false]
	)
	assert_vector(_node(screen, "Card1/Box").size).is_equal(Vector2(226, 124))
	# "Save 1" inks 32: 97 in; "Ethan" 29 centred on 45.
	assert_str(_text(screen, "Card1/Title")).is_equal("Save 1")
	assert_vector(_node(screen, "Card1/Title").position).is_equal(Vector2(97, _top(1)))
	assert_str(_text(screen, "Card1/Name")).is_equal("Ethan")
	assert_vector(_node(screen, "Card1/Name").position).is_equal(Vector2(30, _top(63)))
	assert_str(_text(screen, "Card1/Place")).is_equal("Harbour")
	assert_vector(_node(screen, "Card1/Place").position).is_equal(Vector2(91, _top(19)))
	# Words at x 91, values ending at 216, a line every 16 from 35.
	var rows := [["Badges", "0", 35], ["Pokedex", "1", 51], ["Time", "00:13", 67]]
	for row: Array in rows:
		assert_vector(_node(screen, "Card1/%sWord" % row[0]).position).is_equal(
			Vector2(91, _top(row[2]))
		)
		assert_str(_text(screen, "Card1/" + row[0])).is_equal(row[1])
	var said := rows.map(func(row: Array) -> String: return _text(screen, "Card1/%sWord" % row[0]))
	assert_array(said).is_equal(["Badges:", "Pokédex:", "Time:"])
	# "0" inks 5, "00:13" 29.
	assert_float(_node(screen, "Card1/Badges").position.x).is_equal(211.0)
	assert_float(_node(screen, "Card1/Time").position.x).is_equal(187.0)
	# The sheet's first cell, its bottom's middle at (44, 62).
	assert_that(_region(screen, "Card1/Player")).is_equal(Rect2(0, 0, 32, 48))
	assert_vector(_node(screen, "Card1/Player").position).is_equal(Vector2(28, 14))
	# The party's first icon's middle at (24, 99); the five others empty.
	assert_vector(_node(screen, "Card1/Icon0").position).is_equal(Vector2(8, 83))
	assert_array(_shown(screen, ["Card1/Icon0", "Card1/Icon1", "Card1/Icon5"])).is_equal(
		[true, false, false]
	)
	# The cursor's frame round the middle card alone, its first drawing.
	assert_vector(_node(screen, "Card1/Cursor").position).is_equal(Vector2(-4, -4))
	assert_that(_region(screen, "Card1/Cursor")).is_equal(Rect2(0, 0, 234, 131))
	assert_bool(_node(screen, "Card2/Cursor").visible).is_false()
	# The free slot's card: its box and words, nothing of a game.
	assert_vector(_node(screen, "Card2/Box").size).is_equal(Vector2(226, 26))
	assert_str(_text(screen, "Card2/Note")).is_equal("New game")
	assert_vector(_node(screen, "Card2/Note").position).is_equal(Vector2(91, _top(4)))
	assert_array(_shown(screen, ["Card2/Title", "Card2/Name", "Card2/Icon0"])).is_equal(
		[false, false, false]
	)
	# The quit key alone.
	assert_array(_shown(screen, ["Keys/Key0", "Keys/Key1", "Keys/Key2", "Keys/Key3"])).is_equal(
		[false, false, false, true]
	)
	assert_str(_text(screen, "Keys/Key3/Word")).is_equal(": quit")


func test_the_cursor_blinks_and_the_icon_moves_as_its_hp_says() -> void:
	_game(1)
	# About half its HP: each drawing about (10 + 30) / 60 s.
	var step := WgPartyPlace.icon_step(_world.party.all()[0])
	assert_float(step).is_between(0.66, 0.7)
	var screen := _load()
	assert_that(_region(screen, "Card1/Icon0")).is_equal(Rect2(0, 0, 32, 32))
	screen.cards.advance(step - 0.01)
	assert_float(_region(screen, "Card1/Icon0").position.x).is_equal(0.0)
	screen.cards.advance(0.02)
	assert_float(_region(screen, "Card1/Icon0").position.x).is_equal(32.0)
	screen = _load()
	screen.cards.advance(0.49)
	assert_float(_region(screen, "Card1/Cursor").position.y).is_equal(0.0)
	screen.cards.advance(0.02)
	assert_float(_region(screen, "Card1/Cursor").position.y).is_equal(131.0)
	screen.cards.advance(0.5)
	assert_float(_region(screen, "Card1/Cursor").position.y).is_equal(0.0)


func test_left_and_right_slide_the_cards_round_keys_waiting_meanwhile() -> void:
	_game(1)
	_game(2, 29)
	var screen := _load()
	assert_str(_text(screen, "Card1/Title")).is_equal("Save 1")
	_press("ui_right")
	assert_int(screen.cursor).is_equal(1)
	# Sliding: no cursor, the cards a card along in 0.1 s; keys wait.
	assert_bool(_node(screen, "Card1/Cursor").visible).is_false()
	screen.cards.advance(0.05)
	assert_float(_node(screen, "Card1").position.x).is_equal(47.0 - 120)
	_press("ui_right")
	assert_int(screen.cursor).is_equal(1)
	screen.cards.advance(0.05)
	assert_vector(_node(screen, "Card1").position).is_equal(Vector2(47, 51))
	assert_str(_text(screen, "Card1/Title")).is_equal("Save 2")
	assert_str(_text(screen, "Card1/Time")).is_equal("00:29")
	assert_str(_text(screen, "Card0/Title")).is_equal("Save 1")
	assert_bool(_node(screen, "Card1/Cursor").visible).is_true()
	# From the new game's card, right goes round to the first; left back.
	_press("ui_right")
	screen.cards.advance(0.1)
	assert_str(_text(screen, "Card1/Note")).is_equal("New game")
	assert_that(_region(screen, "Card1/Cursor")).is_equal(Rect2(0, 0, 234, 33))
	_press("ui_right")
	screen.cards.advance(0.1)
	assert_int(screen.cursor).is_equal(0)
	_press("ui_left")
	screen.cards.advance(0.1)
	assert_int(screen.cursor).is_equal(2)


func test_confirm_plays_a_game_at_once_and_starts_one_on_a_free_or_damaged_card() -> void:
	_game(1)
	_damaged(2)
	var played: Array[int] = []
	var play := func(slot: int) -> bool:
		played.append(slot)
		return true
	var screen := _load({"continue": play})
	_press("ui_accept")
	for _frame in 30:
		if not _chosen.is_empty():
			break
		await get_tree().process_frame
	assert_array(_chosen).is_equal([[1, &"continue"]])
	assert_array(played).is_equal([1])
	assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()
	# A damaged file's card: a new game there, asking nothing.
	_chosen.clear()
	screen = _load()
	assert_str(_text(screen, "Card2/Note")).is_equal("Corrupted Save File")
	assert_vector(_node(screen, "Card2/Box").size).is_equal(Vector2(226, 27))
	_press("ui_right")
	screen.cards.advance(0.1)
	_press("ui_accept")
	await get_tree().process_frame
	assert_array(_chosen).is_equal([[2, &"new_game"]])
	assert_int(_world.save.slot).is_equal(2)
	# The free slot's card after them.
	_chosen.clear()
	screen = _load()
	for _step in 2:
		_press("ui_right")
		screen.cards.advance(0.1)
	assert_str(_text(screen, "Card1/Note")).is_equal("New game")
	_press("ui_accept")
	await get_tree().process_frame
	assert_array(_chosen).is_equal([[3, &"new_game"]])


func test_cards_show_each_game_up_to_the_last_then_a_free_one_within_the_maximum() -> void:
	_game(1)
	_game(3)
	# Slot 2 between them: a free slot's card (the reference calls it
	# damaged).
	assert_array(Cards.card_slots(_world.save)).is_equal([1, 2, 3, 4])
	(_world.config.get_config(&"save") as WgSaveConfig).slots = 3
	assert_array(Cards.card_slots(_world.save)).is_equal([1, 2, 3])
	_world.save.erase(3)
	assert_array(Cards.card_slots(_world.save)).is_equal([1, 2])
	_world.save.erase(1)
	assert_array(Cards.card_slots(_world.save)).is_equal([1])


func test_a_card_draws_from_an_old_summary_a_lost_species_and_a_lost_sheet() -> void:
	_world.save.write(1)
	var file := (
		JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1))) as Dictionary
	)
	file["summary"] = {
		"seconds": 59.0,
		"party": [{"species": "missingno"}, "nope", {}],
		"character": "res://tests/studio/no_such_sheet.png",
	}
	var written := FileAccess.open(_world.save.path_of(1), FileAccess.WRITE)
	written.store_string(JSON.stringify(file))
	written.close()
	var screen := _load()
	assert_str(_text(screen, "Card1/Title")).is_equal("Save 1")
	assert_array([_text(screen, "Card1/Name"), _text(screen, "Card1/Place")]).is_equal(["", ""])
	var values := ["Card1/Badges", "Card1/Pokedex", "Card1/Time"].map(
		func(path: String) -> String: return _text(screen, path)
	)
	assert_array(values).is_equal(["0", "0", "00:00"])
	var parts := ["Card1/Player", "Card1/Icon0", "Card1/Icon1", "Card1/Icon2"]
	assert_array(_shown(screen, parts)).is_equal([false, false, false, false])
	screen.cards.advance(1.0)


## Answers the question on the bottom line, its wait over: yes, or no by
## the cancel key.
func _answer(screen: WgStudioSaveScreen, yes: bool) -> void:
	screen._process(1.0)
	_press("ui_accept" if yes else "ui_cancel")
	await get_tree().process_frame


func _line(screen: WgStudioSaveScreen) -> String:
	return _text(screen, "Line/Text") if _node(screen, "Line").visible else ""


func test_save_asks_on_the_bottom_line_then_writes_the_middle_file_and_says_so() -> void:
	_game(1)
	_world.save.new_game(1)
	_world.clock.restore({"seconds": 1800.0})
	var screen := _world.screens.open(&"save") as WgStudioSaveScreen
	screen.done.connect(func(saved: bool) -> void: _chosen.append(saved))
	await get_tree().process_frame
	assert_vector(_node(screen, "Header").size).is_equal(Vector2(320, 28))
	# The file as written, not the game as it is now.
	assert_str(_text(screen, "Card1/Time")).is_equal("00:13")
	assert_array(_shown(screen, ["Keys/Key0", "Keys/Key3"])).is_equal([true, true])
	assert_str(_text(screen, "Keys/Key0/Word")).is_equal("SAVE")
	# The game may be written only in its own file: left and right refused.
	_press("ui_right")
	assert_bool(screen.cards.is_moving()).is_false()
	_press("ui_accept")
	await get_tree().process_frame
	# Asked on the bottom line, over the keys; Yes and No against the right,
	# above it.
	assert_str(_line(screen)).is_equal("Would you like to save the game?")
	assert_array(_shown(screen, ["Keys/Key0", "Choices"])).is_equal([false, true])
	var choices := _node(screen, "Choices")
	assert_vector(choices.position + choices.size).is_equal(Vector2(318, 215))
	await _answer(screen, true)
	# A game in the file: asked again before writing over it.
	assert_str(_line(screen)).is_equal("Write over this save?")
	assert_float(float(_world.save.summary(1)["seconds"])).is_equal(780.0)
	await _answer(screen, true)
	assert_float(float(_world.save.summary(1)["seconds"])).is_equal(1800.0)
	# Said a second, then closed.
	assert_str(_line(screen)).is_equal("The game was saved.")
	assert_bool(_node(screen, "Choices").visible).is_false()
	screen._process(0.9)
	await get_tree().process_frame
	assert_array(_chosen).is_empty()
	screen._process(0.2)
	await get_tree().process_frame
	assert_array(_chosen).is_equal([true])
	_world.screens.advance(1.0)
	assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()


func test_no_to_either_question_or_cancel_on_the_cards_writes_none() -> void:
	_game(1)
	_world.save.new_game(1)
	for no_at: int in [0, 1]:
		var screen := _world.screens.open(&"save") as WgStudioSaveScreen
		screen.done.connect(func(saved: bool) -> void: _chosen.append(saved))
		await get_tree().process_frame
		_world.clock.restore({"seconds": 3600.0})
		_press("ui_accept")
		await get_tree().process_frame
		if no_at == 1:
			await _answer(screen, true)
		await _answer(screen, false)
		assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()
	var screen := _world.screens.open(&"save") as WgStudioSaveScreen
	await get_tree().process_frame
	_press("ui_cancel")
	await get_tree().process_frame
	assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()
	assert_array(_chosen).is_equal([false, false])
	assert_float(float(_world.save.summary(1)["seconds"])).is_equal(780.0)


func test_a_game_that_cannot_be_written_says_so_until_a_key() -> void:
	_world.save.add_part(
		&"bad",
		func() -> Dictionary: return {"at": Vector2.ONE},
		func(_state: Dictionary) -> void: pass,
		func() -> void: pass
	)
	var screen := _world.screens.open(&"save") as WgStudioSaveScreen
	screen.done.connect(func(saved: bool) -> void: _chosen.append(saved))
	await get_tree().process_frame
	_press("ui_accept")
	await get_tree().process_frame
	await _answer(screen, true)
	assert_str(_line(screen)).is_equal("The game could not be saved.")
	screen._process(5.0)
	await get_tree().process_frame
	assert_array(_chosen).is_empty()
	_press("ui_accept")
	await get_tree().process_frame
	assert_array(_chosen).is_equal([false])


func test_cancel_plays_the_decision_sound_on_the_save_and_load_screens() -> void:
	_game(1)
	_world.save.new_game(1)
	var sounds := BagSortTest.Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	var loud := [0]
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: loud[0] += 0 if event.has_meta(&"quiet") else 1
	)
	var screen: WgScreen = _world.screens.open(&"save")
	await get_tree().process_frame
	_press("ui_cancel")
	await get_tree().process_frame
	assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()
	assert_array([sounds.played, loud[0]]).is_equal([[&"confirm"], 0])
	sounds.played.clear()
	screen = _load()
	await get_tree().process_frame
	_press("ui_cancel")
	await get_tree().process_frame
	assert_array([_chosen, sounds.played, loud[0]]).is_equal([[[0, &"cancel"]], [&"confirm"], 0])


func test_save_moves_along_the_files_when_any_may_be_written() -> void:
	_world.sandbox.write_json("config/save.json", {"save_anywhere": true})
	_game(1)
	_world.save.new_game(1)
	var screen := _world.screens.open(&"save") as WgStudioSaveScreen
	await get_tree().process_frame
	_press("ui_right")
	screen.cards.advance(0.1)
	assert_str(_text(screen, "Card1/Note")).is_equal("New game")
	_press("ui_accept")
	await get_tree().process_frame
	await _answer(screen, true)
	# A free file: nothing to write over, not asked again.
	assert_str(_line(screen)).is_equal("The game was saved.")
	assert_bool(_world.save.has(2)).is_true()
	assert_int(_world.save.slot).is_equal(2)


func test_a_card_s_colors_its_party_s_icons_and_hours_played() -> void:
	var fainted := _world.pokemon.make(&"pichu", 5, {"shiny": false})
	fainted.hp = 0
	var egg := _world.pokemon.make(&"pichu", 1, {"shiny": false})
	egg.steps_left = 100
	var healthy := _world.pokemon.make(&"pichu", 5, {"shiny": false})
	for pokemon: WgPokemon in [healthy, fainted, egg]:
		_world.party.add(pokemon)
	_game(1, 62)
	var screen := _load()
	assert_str(_text(screen, "Card1/Time")).is_equal("01:02")
	# Colors 9 (the name), 26 (the words and values), 10 (a free slot's).
	var colors := ["Card1/Name", "Card1/BadgesWord", "Card1/Time", "Card2/Note"].map(
		func(path: String) -> int:
			return roundi(_node(screen, path).get_theme_color(&"font_color").r * 32.0)
	)
	assert_array(colors).is_equal([9, 26, 26, 10])
	# Icons 35 apart; the fainted one still, the egg's its own picture.
	assert_vector(_node(screen, "Card1/Icon1").position).is_equal(Vector2(43, 83))
	assert_vector(_node(screen, "Card1/Icon2").position).is_equal(Vector2(78, 83))
	var egg_icon := (_node(screen, "Card1/Icon2") as TextureRect).texture as AtlasTexture
	assert_int(egg_icon.atlas.get_width()).is_equal(32)
	screen.cards.advance(1.3)
	assert_float(_region(screen, "Card1/Icon0").position.x).is_equal(32.0)
	assert_float(_region(screen, "Card1/Icon1").position.x).is_equal(0.0)


func test_a_lone_card_stays_and_the_load_screen_shows_no_slot_past_a_free_one() -> void:
	var screen := _load()
	assert_str(_text(screen, "Card1/Note")).is_equal("New game")
	_press("ui_right")
	assert_bool(screen.cards.is_moving()).is_false()
	(_world.config.get_config(&"save") as WgSaveConfig).slots = 5
	_game(1)
	screen = _load()
	assert_array(_shown(screen, ["Card1", "Card2", "Card3"])).is_equal([true, true, false])


func test_save_starts_on_the_game_s_file_keys_waiting_while_the_cards_slide() -> void:
	_world.sandbox.write_json("config/save.json", {"save_anywhere": true})
	_game(1)
	_game(2, 29)
	_world.save.new_game(2)
	var screen := _world.screens.open(&"save") as WgStudioSaveScreen
	await get_tree().process_frame
	assert_str(_text(screen, "Card1/Title")).is_equal("Save 2")
	_press("ui_left")
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(is_instance_valid(screen) and not screen.is_closed()).is_true()
	screen.cards.advance(0.1)
	assert_str(_text(screen, "Card1/Title")).is_equal("Save 1")


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


func _sounds() -> BagSortTest.Sounds:
	var sounds := BagSortTest.Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	return sounds


func test_over_a_card_nothing_a_click_slides_the_row_to_it_or_plays_the_middle_one() -> void:
	assert_dict(Cards.pointer_act(1, false)).is_equal({"step": 0, "confirm": false})
	assert_dict(Cards.pointer_act(-1, true)).is_equal({"step": -1, "confirm": false})
	assert_dict(Cards.pointer_act(0, true)).is_equal({"step": 0, "confirm": true})
	_game(1)
	_game(2, 29)
	var sounds := _sounds()
	var played: Array[int] = []
	var play := func(slot: int) -> bool:
		played.append(slot)
		return true
	var screen := _load({"continue": play})
	_world.screens.advance(1.0)
	await get_tree().process_frame
	# The cards beside the middle one show a slice on the screen.
	Mouse.move_onto(_node(screen, "Card2"), RIGHT_SLICE)
	assert_array([screen.cursor, screen.cards.is_moving(), sounds.played]).is_equal([0, false, []])
	# A card two along, the free slot's: the row slides two cards, keys and
	# clicks waiting meanwhile.
	screen._click_card(2)
	assert_array([screen.cursor, screen.cards.is_moving(), sounds.played]).is_equal(
		[2, true, [&"cursor"]]
	)
	Mouse.press_on(_node(screen, "Card1"))
	assert_int(screen.cursor).is_equal(2)
	screen.cards.advance(0.1)
	assert_str(_text(screen, "Card1/Note")).is_equal("New game")
	# Past the last card, none: nothing.
	screen._click_card(1)
	assert_int(screen.cursor).is_equal(2)
	Mouse.press_on(_node(screen, "Card0"), LEFT_SLICE)
	screen.cards.advance(0.1)
	assert_int(screen.cursor).is_equal(1)
	# The wheel slides the row as left and right.
	assert_bool(_button(MOUSE_BUTTON_WHEEL_UP)).is_true()
	screen.cards.advance(0.1)
	assert_int(screen.cursor).is_equal(0)
	screen._click_card(-1)
	assert_int(screen.cursor).is_equal(0)
	Mouse.press_on(_node(screen, "Card2"), RIGHT_SLICE)
	screen.cards.advance(0.1)
	assert_int(screen.cursor).is_equal(1)
	Mouse.press_on(_node(screen, "Card0"), LEFT_SLICE)
	screen.cards.advance(0.1)
	assert_int(screen.cursor).is_equal(0)
	sounds.played.clear()
	Mouse.press_on(_node(screen, "Card1"))
	for _frame in 30:
		if not _chosen.is_empty():
			break
		await get_tree().process_frame
	assert_array([_chosen, played, sounds.played]).is_equal([[[1, &"continue"]], [1], [&"confirm"]])


func test_the_right_button_leaves_the_load_screen() -> void:
	_game(1)
	var screen := _load()
	_world.screens.advance(1.0)
	assert_bool(_button(MOUSE_BUTTON_RIGHT)).is_true()
	assert_array(_chosen).is_equal([[0, &"cancel"]])
	screen._click_card(0)
	assert_array(_chosen).is_equal([[0, &"cancel"]])


func test_save_s_cards_take_the_pointer_the_row_kept_to_the_game_s_file() -> void:
	_game(1)
	_game(2)
	_world.save.new_game(1)
	var sounds := _sounds()
	var screen := _world.screens.open(&"save") as WgStudioSaveScreen
	_world.screens.advance(1.0)
	await get_tree().process_frame
	# The game's file only: a click on another card buzzes, the wheel too.
	Mouse.move_onto(_node(screen, "Card2"), RIGHT_SLICE)
	Mouse.press_on(_node(screen, "Card2"), RIGHT_SLICE)
	assert_array([screen.cards.is_moving(), sounds.played]).is_equal([false, [&"buzzer"]])
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_true()
	assert_bool(screen.cards.is_moving()).is_false()
	sounds.played.clear()
	Mouse.press_on(_node(screen, "Card1"))
	await get_tree().process_frame
	assert_str(_line(screen)).is_equal("Would you like to save the game?")
	assert_array(sounds.played).is_equal([&"confirm"])
	# Asked, the cards do nothing.
	screen._click_card(0)
	screen._click_card(1)
	assert_array([sounds.played, screen.cards.is_moving()]).is_equal([[&"confirm"], false])
	await _answer(screen, false)
	assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()


func test_save_anywhere_a_click_slides_to_a_file_and_writes_it() -> void:
	_world.sandbox.write_json("config/save.json", {"save_anywhere": true})
	_game(1)
	_world.save.new_game(1)
	var sounds := _sounds()
	var screen := _world.screens.open(&"save") as WgStudioSaveScreen
	_world.screens.advance(1.0)
	await get_tree().process_frame
	# Before the first card, none: nothing.
	screen._click_card(-1)
	assert_bool(screen.cards.is_moving()).is_false()
	Mouse.press_on(_node(screen, "Card2"), RIGHT_SLICE)
	assert_array([screen.cards.is_moving(), sounds.played]).is_equal([true, [&"cursor"]])
	Mouse.press_on(_node(screen, "Card1"))
	assert_array(sounds.played).is_equal([&"cursor"])
	screen.cards.advance(0.1)
	assert_bool(_button(MOUSE_BUTTON_WHEEL_UP)).is_true()
	screen.cards.advance(0.1)
	assert_int(screen.cards.index).is_equal(0)
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_true()
	screen.cards.advance(0.1)
	assert_str(_text(screen, "Card1/Note")).is_equal("New game")
	Mouse.press_on(_node(screen, "Card1"))
	await get_tree().process_frame
	await _answer(screen, true)
	assert_bool(_world.save.has(2)).is_true()


## A click on key button `at` of `screen`, any crossfade over first.
func _click_key(screen: Node, at: int) -> void:
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Keys/Key%d" % at) as Control)


func test_a_click_on_quit_s_key_button_leaves_the_load_screen() -> void:
	_game(1)
	var screen := _load()
	_click_key(screen, 3)
	assert_array(_chosen).is_equal([[0, &"cancel"]])
