extends GdUnitTestSuite

# Learning a move (feature 29): a form's moves by level and by evolution,
# the party's `teach` with every answer, the `move_teaching` screen's keys,
# and growing a level teaching that level's moves.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _result := [null]


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	var species := WgSpecies.new()
	species.id = &"pichu"
	species.name = "Pichu"
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 20,
			&"attack": 40,
			&"defense": 15,
			&"speed": 60,
			&"special_attack": 35,
			&"special_defense": 35
		}
	)
	form.abilities.assign([&"static"])
	form.female_rate = -1.0
	(
		form
		. moves
		. assign(
			[
				{"move": &"tackle", "how": &"level", "level": 1},
				{"move": &"growl", "how": &"level", "level": 1},
				{"move": &"cut", "how": &"level", "level": 2},
				{"move": &"spark", "how": &"level", "level": 3},
				{"move": &"surf", "how": &"tm", "level": 0},
				{"move": &"zap", "how": &"level", "level": 11},
				{"move": &"zap", "how": &"level", "level": 11},
				{"move": &"glow", "how": &"evolution", "level": 0},
				{"move": &"kiss", "how": &"egg", "level": 0},
			]
		)
	)
	species.forms.append(form)
	_world.species.register(species)
	for id: StringName in [
		&"tackle", &"growl", &"cut", &"spark", &"surf", &"zap", &"glow", &"kiss"
	]:
		var move := WgMove.new()
		move.id = id
		move.name = String(id).capitalize()
		move.pp = 10 + id.length()
		move.power = 40
		move.accuracy = 100
		move.type = &"electric"
		move.description = "%s's words." % id
		_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.screens.register(
		&"move_teaching", "res://addons/wildgrass/party/move_teaching_screen.tscn"
	)
	_world.screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _pichu(moves: Array) -> WgPokemon:
	var made := _world.pokemon.make(&"pichu", 10, {"nature": &"hardy"})
	made.moves.clear()
	for id: StringName in moves:
		made.moves.append(WgMoveSlot.of(id, 5))
	_world.party.add(made)
	return made


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The message under way, every page of it, written at once and read up
## to its last page; its lines joined.
func _said() -> String:
	for _frame in 3:
		await await_idle_frame()
	var box := _world.dialogue.box
	box.set_process(false)
	var pages: Array[String] = []
	for _turn in 20:
		box.advance(10.0)
		if box.state == WgMessageBox.State.PAGE_WRITTEN:
			pages.append(box.shown_text())
			_press("ui_accept")
			await await_idle_frame()
		elif (
			box.state
			in [
				WgMessageBox.State.WRITTEN,
				WgMessageBox.State.CHOOSING,
				WgMessageBox.State.WAITING_KEY
			]
		):
			pages.append(box.shown_text())
			break
	return " ".join(pages).replace("\n", " ")


## The move teaching screen open, once it waits for the player.
func _screen() -> WgMoveTeachingScreen:
	var found: WgMoveTeachingScreen = null
	for _frame in 60:
		await await_idle_frame()
		var open := _world.screens.stack().filter(
			func(each: WgScreen) -> bool: return each is WgMoveTeachingScreen
		)
		found = open[0] if not open.is_empty() else null
		if found != null and found.choosing and not _world.dialogue.is_busy():
			break
	return found


## Answers the question shown: Yes, or No.
func _answer(yes: bool) -> void:
	await _said()
	if not yes:
		_press("ui_down")
	_press("ui_accept")
	await await_idle_frame()


func _read() -> void:
	await _said()
	_press("ui_accept")
	await await_idle_frame()


func _teach(pokemon: WgPokemon, move: StringName) -> void:
	_result[0] = await _world.party.teach(pokemon, move)


func _names(pokemon: WgPokemon) -> Array:
	return pokemon.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move)


func test_a_form_s_moves_at_a_level_by_evolution_and_by_tm() -> void:
	var form := _world.species.find(&"pichu").forms[0]
	assert_array(form.moves_at(1)).is_equal([&"tackle", &"growl"])
	assert_array(form.moves_at(11)).is_equal([&"zap"])
	assert_array(form.moves_at(4)).is_empty()
	assert_array(form.evolution_moves()).is_equal([&"glow"])
	(
		assert_array(
			[form.learns_by_tm(&"surf"), form.learns_by_tm(&"zap"), form.learns_by_tm(&"kiss")]
		)
		. is_equal([true, false, false])
	)


func test_with_a_place_left_it_learns_at_once_and_says_so() -> void:
	var pichu := _pichu([&"tackle"])
	_teach(pichu, &"cut")
	assert_str(await _said()).is_equal("Pichu learned Cut!")
	assert_array(_names(pichu)).is_equal([&"tackle", &"cut"])
	assert_int(pichu.moves[1].pp).is_equal(13)
	assert_bool(&"cut" in pichu.learnt_moves).is_true()
	await _read()
	assert_bool(_result[0]).is_true()


func test_a_move_it_knows_or_unknown_is_not_taught_nothing_said() -> void:
	var pichu := _pichu([&"tackle"])
	assert_bool(await _world.party.teach(pichu, &"tackle")).is_false()
	assert_bool(await _world.party.teach(pichu, &"nothing")).is_false()
	assert_bool(_world.dialogue.is_busy()).is_false()


func test_four_moves_not_replaced_then_given_up_it_does_not_learn() -> void:
	var pichu := _pichu([&"tackle", &"growl", &"cut", &"spark"])
	_teach(pichu, &"surf")
	assert_str(await _said()).is_equal(
		(
			"Pichu wants to learn the move Surf. However, Pichu already "
			+ "knows four moves. Should a move be deleted and replaced "
			+ "with Surf?"
		)
	)
	await _answer(false)
	assert_str(await _said()).is_equal("Give up on learning the move Surf?")
	await _answer(true)
	assert_str(await _said()).is_equal("Pichu did not learn Surf.")
	await _read()
	assert_array([_result[0], _names(pichu)]).is_equal(
		[false, [&"tackle", &"growl", &"cut", &"spark"]]
	)


func test_a_move_chosen_and_forgotten_the_new_one_takes_its_place() -> void:
	var pichu := _pichu([&"tackle", &"growl", &"cut", &"spark"])
	_teach(pichu, &"surf")
	await _answer(true)
	assert_str(await _said()).is_equal("Which move should be forgotten?")
	await _read()
	var screen := await _screen()
	# From the new move: down to the first, right, down: the fourth.
	for key: String in ["ui_down", "ui_right", "ui_down"]:
		_press(key)
	assert_int(screen.cursor).is_equal(3)
	_press("ui_accept")
	await await_idle_frame()
	await await_idle_frame()
	assert_int(screen.marked).is_equal(3)
	assert_str(await _said()).is_equal("You're good with having it forget Spark?")
	await _answer(true)
	assert_str(await _said()).is_equal(
		"1, 2, and... ... ... Ta-da! Pichu forgot how to use Spark. And... Pichu learned Surf!"
	)
	await _read()
	assert_bool(&"surf" in pichu.learnt_moves).is_true()
	(
		assert_array(
			[
				_result[0],
				_names(pichu),
				pichu.moves[3].pp,
				not is_instance_valid(screen) or screen.is_closed()
			]
		)
		. is_equal([true, [&"tackle", &"growl", &"cut", &"surf"], 14, true])
	)


func test_not_forgotten_back_to_choosing_cancel_asks_to_give_up_no_chooses_again() -> void:
	var pichu := _pichu([&"tackle", &"growl", &"cut", &"spark"])
	_teach(pichu, &"surf")
	await _answer(true)
	await _read()
	var screen := await _screen()
	_press("ui_down")
	_press("ui_accept")
	await await_idle_frame()
	await _answer(false)
	await _screen()
	assert_int(screen.marked).is_equal(-1)
	_press("ui_cancel")
	await await_idle_frame()
	assert_str(await _said()).is_equal("Give up on learning the move Surf?")
	await _answer(false)
	await _screen()
	# The new move confirmed gives up too.
	_press("ui_up")
	_press("ui_accept")
	await await_idle_frame()
	assert_str(await _said()).is_equal("Give up on learning the move Surf?")
	await _answer(true)
	await _read()
	assert_array([_result[0], not is_instance_valid(screen) or screen.is_closed()]).is_equal(
		[false, true]
	)


func test_a_move_kept_by_the_config_is_refused_with_the_buzzer() -> void:
	(_world.config.get_config(&"party") as WgPartyConfig).kept_moves.assign(["cut"])
	var pichu := _pichu([&"cut", &"growl"])
	pichu.moves.append(WgMoveSlot.of(&"tackle", 5))
	pichu.moves.append(WgMoveSlot.of(&"spark", 5))
	_teach(pichu, &"surf")
	await _answer(true)
	await _read()
	var screen := await _screen()
	_press("ui_down")
	_press("ui_accept")
	await await_idle_frame()
	await _screen()
	assert_array([screen.marked, screen.choosing, _world.dialogue.is_busy()]).is_equal(
		[-1, true, false]
	)
	_press("ui_right")
	_press("ui_accept")
	await await_idle_frame()
	await _answer(true)
	await _read()
	assert_array(_names(pichu)).is_equal([&"cut", &"surf", &"tackle", &"spark"])


func test_the_screen_shows_the_moves_the_one_under_the_cursor_and_moves_as_the_reference() -> void:
	var pichu := _pichu([&"tackle", &"growl", &"cut"])
	var screen := (
		_world.screens.open(&"move_teaching", {"pokemon": pichu, "move": &"surf"})
		as WgMoveTeachingScreen
	)
	(
		assert_array(
			[
				(screen.get_node("Panel/Rows/New/Name") as Label).text,
				(screen.get_node("Panel/Rows/Info/Description") as Label).text,
				(screen.get_node("Panel/Rows/Known/Move1/Name") as Label).text,
				(screen.get_node("Panel/Rows/Known/Move3/Name") as Label).text,
				(screen.get_node("Panel/Rows/Known/Move0/Pp") as Label).text
			]
		)
		. is_equal(["Surf", "surf's words.", "Growl", "", "5/5 PP"])
	)
	# Keys do nothing until it waits for a choice.
	_press("ui_down")
	assert_int(screen.cursor).is_equal(WgMoveTeachingScreen.NEW)
	screen.choosing = true
	var visited := []
	for key: String in [
		"ui_up",
		"ui_down",
		"ui_right",
		"ui_right",
		"ui_down",
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_up",
		"ui_left"
	]:
		_press(key)
		visited.append(screen.cursor)
	# The fourth is not there: right from the third stays.
	assert_array(visited).is_equal([4, 0, 1, 1, 1, 0, 1, 4, 4, 4])
	_press("ui_down")
	_press("ui_down")
	(
		assert_array(
			[screen.cursor, (screen.get_node("Panel/Rows/Info/Description") as Label).text]
		)
		. is_equal([2, "cut's words."])
	)
	# The new move confirmed answers -1, a known one its index.
	var answers := []
	for path: Array in [["ui_up", "ui_up"], ["ui_down", "ui_right"]]:
		var waiting := func() -> void: answers.append(await screen.choose())
		waiting.call()
		for key: String in path:
			_press(key)
		_press("ui_accept")
	assert_array(answers).is_equal([-1, 1])
	screen.close()
	(
		assert_bool(
			(
				_world
				. screens
				. open(&"move_teaching", {"pokemon": pichu, "move": &"nothing"})
				. is_closed()
			)
		)
		. is_true()
	)


func test_growing_a_level_teaches_that_level_s_moves() -> void:
	var pichu := _pichu([&"tackle"])
	var grow := func() -> void: _result[0] = await _world.party.grow(pichu)
	grow.call()
	await _read()
	_world.screens.top().close()
	await await_idle_frame()
	assert_str(await _said()).is_equal("Pichu learned Zap!")
	await _read()
	assert_array([_result[0], _names(pichu)]).is_equal([1, [&"tackle", &"zap"]])


func test_studio_s_screen_where_the_reference_places_each_part_the_marked_one_green() -> void:
	var folder := _world.sandbox.root + "interface/"
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	DirAccess.make_dir_recursive_absolute(folder + "skill_learn")
	var plain := Image.create(4, 2, false, Image.FORMAT_RGBA8)
	plain.fill(Color.WHITE)
	plain.set_pixel(0, 0, Color(1, 1, 1, 0))
	plain.save_png(folder + "skill_learn/move_selector.png")
	var pichu := _pichu([&"tackle", &"growl", &"cut"])
	_world.screens.register(
		&"move_teaching", "res://addons/wildgrass/studio/look/studio_move_teaching_screen.tscn"
	)
	var screen := (
		_world.screens.open(&"move_teaching", {"pokemon": pichu, "move": &"surf"})
		as WgMoveTeachingScreen
	)
	assert_object(screen).is_instanceof(WgStudioMoveTeachingScreen)
	var at := func(path: String) -> Vector2: return (screen.get_node(path) as Control).position
	(
		assert_array(
			[
				at.call("Frame"),
				at.call("Info/Type"),
				at.call("Info/Category"),
				at.call("New/Selector"),
				at.call("New/Type"),
				at.call("Known/Move1/Selector"),
				at.call("Known/Move2/Type")
			]
		)
		. is_equal(
			[
				Vector2(3, 8),
				Vector2(175, 17),
				Vector2(175, 33),
				Vector2(96, 131),
				Vector2(190, 135),
				Vector2(166, 156),
				Vector2(28, 190)
			]
		)
	)
	var words := func(path: String) -> String: return (screen.get_node(path) as Label).text
	(
		assert_array(
			[
				words.call("Known/Move0/Pp"),
				words.call("New/Pp"),
				words.call("Info/Power"),
				words.call("New/Label")
			]
		)
		. is_equal(["5 / 5", "14 / 14", "40", "New Move!"])
	)
	assert_bool((screen.get_node("Known/Move3") as CanvasItem).visible).is_false()
	# The cursor's selector, the marked one's green.
	(
		assert_array(
			[
				(screen.get_node("New/Selector") as CanvasItem).visible,
				(screen.get_node("Known/Move0/Selector") as CanvasItem).visible
			]
		)
		. is_equal([true, false])
	)
	screen.choosing = true
	_press("ui_down")
	(
		assert_array(
			[
				(screen.get_node("New/Selector") as CanvasItem).visible,
				(screen.get_node("Known/Move0/Selector") as CanvasItem).visible
			]
		)
		. is_equal([false, true])
	)
	_press("ui_up")
	screen.mark(1)
	var marked := screen.get_node("Known/Move1/Selector") as TextureRect
	assert_bool(marked.visible).is_true()
	var green := marked.texture.get_image()
	assert_array([green.get_pixel(1, 1), green.get_pixel(0, 0).a]).is_equal(
		[Color8(0, 200, 0), 0.0]
	)
	screen.mark(-1)
	assert_object(marked.texture.get_image().get_pixel(1, 1)).is_equal(Color.WHITE)
	assert_bool(marked.visible).is_false()
	# "New Move!" blinks.
	var label := screen.get_node("New/Label") as CanvasItem
	screen._process(0.6)
	assert_bool(label.visible).is_false()
	screen._process(0.5)
	assert_bool(label.visible).is_true()
	screen.close()
