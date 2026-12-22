extends GdUnitTestSuite

const PartyScreenTest := preload("res://tests/party/party_screen_test.gd")

# Learning a move (feature 29): a form's moves by level and by evolution,
# the party's `teach` with every answer, the `move_teaching` screen's keys,
# and growing a level teaching that level's moves.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _result := [null]


func before_test() -> void:
	_world = World.new(self)
	add_pichu(_world)


## Pichu's species, its moves and a nature, in `world`: tackle and growl
## at level 1, cut at 2, spark at 3, zap at 11 (twice), surf by TM, glow by
## evolving, kiss from an egg; and the teaching's screens.
static func add_pichu(world: World) -> void:
	world.trainer.reset()
	world.pokemon.reset()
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
	world.species.register(species)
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
		world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	world.natures.register(nature)
	world.screens.register(
		&"move_teaching", "res://addons/wildgrass/party/move_teaching_screen.tscn"
	)
	world.screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")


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


func test_a_form_s_moves_at_a_level_by_evolution_and_in_some_ways() -> void:
	var form := _world.species.find(&"pichu").forms[0]
	assert_array(form.moves_at(1)).is_equal([&"tackle", &"growl"])
	assert_array(form.moves_at(11)).is_equal([&"zap"])
	assert_array(form.moves_at(4)).is_empty()
	assert_array(form.evolution_moves()).is_equal([&"glow"])
	var tm: Array[StringName] = [&"tm"]
	(
		assert_array([form.learns(&"surf", tm), form.learns(&"zap", tm), form.learns(&"kiss", tm)])
		. is_equal([true, false, false])
	)
	# In any way but from an egg; or in those given.
	(
		assert_array(
			[&"surf", &"zap", &"glow", &"kiss", &"fly"].map(
				func(move: StringName) -> bool: return form.learns(move)
			)
		)
		. is_equal([true, true, true, false, false])
	)
	var both: Array[StringName] = [&"egg", &"evolution"]
	(
		assert_array(
			[form.learns(&"kiss", both), form.learns(&"glow", both), form.learns(&"zap", both)]
		)
		. is_equal([true, true, false])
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


func test_a_move_kept_by_the_config_is_refused_with_the_buzzer_alone() -> void:
	(_world.config.get_config(&"party") as WgPartyConfig).kept_moves.assign(["cut"])
	var pichu := _pichu([&"cut", &"growl"])
	pichu.moves.append(WgMoveSlot.of(&"tackle", 5))
	pichu.moves.append(WgMoveSlot.of(&"spark", 5))
	_teach(pichu, &"surf")
	await _answer(true)
	await _read()
	var screen := await _screen()
	var sounds := PartyScreenTest.Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	screen.audio = sounds
	var loud: Array[String] = []
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void:
			if not event.has_meta(&"quiet"):
				loud.append(str((event as InputEventAction).action))
	)
	_press("ui_down")
	_press("ui_accept")
	await await_idle_frame()
	await _screen()
	assert_array([screen.marked, screen.choosing, _world.dialogue.is_busy()]).is_equal(
		[-1, true, false]
	)
	# The buzzer alone: the key taken quietly, no confirm sound with it.
	assert_array(sounds.played).is_equal([&"buzzer"])
	assert_array(loud).is_equal(["ui_down"])
	_press("ui_right")
	_press("ui_accept")
	await await_idle_frame()
	await _answer(true)
	await _read()
	assert_array(_names(pichu)).is_equal([&"cut", &"surf", &"tackle", &"spark"])


func test_by_default_no_move_is_kept_cut_is_forgotten_as_any() -> void:
	var pichu := _pichu([&"cut", &"growl", &"tackle", &"spark"])
	_teach(pichu, &"surf")
	await _answer(true)
	await _read()
	var screen := await _screen()
	_press("ui_down")
	assert_int(screen.cursor).is_equal(0)
	_press("ui_accept")
	await await_idle_frame()
	await await_idle_frame()
	assert_int(screen.marked).is_equal(0)
	assert_str(await _said()).is_equal("You're good with having it forget Cut?")
	await _answer(true)
	await _read()
	assert_array(_names(pichu)).is_equal([&"surf", &"growl", &"tackle", &"spark"])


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


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


## The audio service, what the screen plays recorded instead.
class Recorded:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func _recorded() -> Recorded:
	var audio := Recorded.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = audio
	return audio


# Feature 45: while it waits, the pointer moves the cursor on a move, a
# click chooses it; the wheel and the right button are keys.
func test_the_pointer_moves_the_cursor_on_a_move_a_click_chooses_it() -> void:
	var audio := _recorded()
	var pichu := _pichu([&"tackle", &"growl", &"cut"])
	var screen := (
		_world.screens.open(&"move_teaching", {"pokemon": pichu, "move": &"surf"})
		as WgMoveTeachingScreen
	)
	await get_tree().process_frame
	var row := func(at: int) -> Control:
		return screen.get_node("Panel/Rows/Known/Move%d" % at) as Control
	var fresh := screen.get_node("Panel/Rows/New") as Control
	# Not until it waits.
	Mouse.move_onto(row.call(1))
	assert_int(screen.cursor).is_equal(WgMoveTeachingScreen.NEW)
	var answers := []
	var waiting := func() -> void: answers.append(await screen.choose())
	waiting.call()
	Mouse.move_onto(row.call(1))
	Mouse.move_onto(row.call(1))
	assert_int(screen.cursor).is_equal(1)
	assert_str((screen.get_node("Panel/Rows/Info/Description") as Label).text).is_equal(
		"growl's words."
	)
	screen.point_at(3)
	assert_int(screen.cursor).is_equal(1)
	Mouse.move_onto(fresh)
	assert_int(screen.cursor).is_equal(WgMoveTeachingScreen.NEW)
	Mouse.press_on(row.call(2))
	assert_int(screen.cursor).is_equal(2)
	waiting.call()
	Mouse.press_on(fresh)
	waiting.call()
	screen.click_on(3)
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(screen.cursor).is_equal(0)
	_button(MOUSE_BUTTON_RIGHT)
	assert_array(answers).is_equal([2, -1, -1])
	assert_array(audio.played).is_equal([&"cursor", &"cursor", &"confirm", &"confirm"])
	screen.close()


func test_choosing_whom_to_teach_a_move_notes_who_can_learn_it() -> void:
	_pichu([&"surf"])
	_pichu([&"tackle"])
	_pichu([&"tackle"]).steps_left = 5
	var kinds := func(options: Dictionary) -> Array:
		_world.party.choose(options)
		var screen := _world.screens.top() as WgPartyScreen
		var shown := screen._places.map(
			func(place: WgPartyPlace) -> String: return String(place.note_kind)
		)
		screen.close()
		return shown
	assert_array(kinds.call({"move": &"surf"})).is_equal(["learned", "able", "unable"])
	assert_array(kinds.call({"move": &"kiss"})).is_equal(["unable", "unable", "unable"])
	assert_array(kinds.call({"move": &"kiss", "anyone": true})).is_equal(["able", "able", "unable"])
	assert_array(kinds.call({"move": &"surf", "anyone": true})).is_equal(
		["learned", "able", "unable"]
	)
	assert_array(kinds.call({})).is_equal(["", "", ""])
