extends GdUnitTestSuite

# The move reminder (feature 29): the moves a Pokémon may be reminded of,
# the party's `remind` and the `move_reminder` screen's keys, list and
# question.

const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const TeachTest := preload("res://tests/party/teach_test.gd")
const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _result := [null]


func before_test() -> void:
	_world = World.new(self)
	TeachTest.add_pichu(_world)
	_world.screens.register(
		&"move_reminder", "res://addons/wildgrass/party/move_reminder_screen.tscn"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Pichu at level 10, knowing `moves`, having learnt `learnt`.
func _pichu(moves: Array, learnt: Array[StringName] = []) -> WgPokemon:
	var made := _world.pokemon.make(&"pichu", 10, {"nature": &"hardy"})
	made.moves.clear()
	for id: StringName in moves:
		made.moves.append(WgMoveSlot.of(id, 5))
	made.learnt_moves.assign(learnt)
	_world.party.add(made)
	return made


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The message under way, read up to its last page; its lines joined.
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


func _remind(pokemon: WgPokemon, mode := 0) -> void:
	_result[0] = await _world.party.remind(pokemon, mode)


## The reminder open.
func _screen() -> WgMoveReminderScreen:
	for _frame in 30:
		await await_idle_frame()
		var open := _world.screens.stack().filter(
			func(each: WgScreen) -> bool: return each is WgMoveReminderScreen
		)
		if not open.is_empty() and not _world.dialogue.is_busy():
			return open[0]
	return null


## True once `screen` closed: freed then.
func _gone(screen: Variant) -> bool:
	return not is_instance_valid(screen) or (screen as WgScreen).is_closed()


func _row(screen: WgMoveReminderScreen, at: int) -> String:
	return (screen.get_node("Panel/Rows/List/Move%d/Name" % at) as Label).text


func _rows(screen: WgMoveReminderScreen) -> Array:
	return range(WgMoveReminderScreen.SHOWN).map(func(at: int) -> String: return _row(screen, at))


func test_a_form_s_moves_learnt_in_some_ways_up_to_a_level_once_in_order() -> void:
	var form := _world.species.find(&"pichu").forms[0]
	var level: Array[StringName] = [&"level"]
	assert_array(form.learnable(level, 2)).is_equal([&"tackle", &"growl", &"cut"])
	assert_array(form.learnable(level)).is_equal([&"tackle", &"growl", &"cut", &"spark", &"zap"])
	assert_array(form.learnable(level, 0)).is_empty()
	# None given: any way but from an egg; the level only bounds the level's.
	assert_array(form.learnable([], 1)).is_equal([&"tackle", &"growl", &"surf", &"glow"])
	var both: Array[StringName] = [&"egg", &"evolution"]
	assert_array(form.learnable(both, 1)).is_equal([&"glow", &"kiss"])


func test_the_moves_reminded_by_level_then_learnt_then_from_an_egg_or_evolving() -> void:
	var learnt: Array[StringName] = [&"surf", &"tackle", &"cut"]
	var pichu := _pichu([&"tackle"], learnt)
	assert_array(pichu.remindable_moves()).is_equal([&"growl", &"cut", &"spark", &"surf"])
	assert_array(pichu.remindable_moves(1)).is_equal(
		[&"growl", &"cut", &"spark", &"surf", &"glow", &"kiss"]
	)
	assert_array(pichu.remindable_moves(2)).is_equal(
		[&"growl", &"cut", &"spark", &"zap", &"surf", &"glow", &"kiss"]
	)
	pichu.level = 11
	assert_array(pichu.remindable_moves()).is_equal([&"growl", &"cut", &"spark", &"zap", &"surf"])
	var unbound := WgPokemon.new()
	unbound.learnt_moves.assign([&"surf"])
	assert_array(unbound.remindable_moves(2)).is_equal([&"surf"])


func test_the_screen_shows_the_pokemon_and_the_moves_the_first_s_details() -> void:
	var pichu := _pichu([&"tackle"])
	_remind(pichu)
	var screen := await _screen()
	assert_array(screen.moves).is_equal([&"growl", &"cut", &"spark"])
	assert_str((screen.get_node("Panel/Rows/Name") as Label).text).is_equal("Pichu")
	assert_str((screen.get_node("Panel/Rows/Level") as Label).text).is_equal("Lv. 10")
	assert_array(_rows(screen)).is_equal(["Growl", "Cut", "Spark", "", ""])
	assert_str((screen.get_node("Panel/Rows/List/Move0/Pp") as Label).text).is_equal("15 PP")
	var info := "Panel/Rows/Info/"
	assert_str((screen.get_node(info + "Power") as Label).text).is_equal("Power 40")
	assert_str((screen.get_node(info + "Description") as Label).text).is_equal("growl's words.")
	_press("ui_up")
	assert_int(screen.cursor).is_equal(2)
	# Three moves: all shown, the cursor on the last.
	assert_array([screen.offset, _rows(screen)]).is_equal([0, ["Growl", "Cut", "Spark", "", ""]])
	assert_str((screen.get_node(info + "Description") as Label).text).is_equal("spark's words.")
	_press("ui_down")
	assert_int(screen.cursor).is_equal(0)
	_press("ui_cancel")
	await await_idle_frame()
	assert_bool(_result[0]).is_false()
	assert_bool(_gone(screen)).is_true()


func test_five_shown_at_a_time_the_cursor_in_their_middle_but_at_the_ends() -> void:
	var pichu := _pichu([&"tackle"], [&"surf"])
	_remind(pichu, 2)
	var screen := await _screen()
	assert_int(screen.moves.size()).is_equal(7)
	var offsets: Array[int] = []
	for _press_down in 7:
		offsets.append(screen.offset)
		_press("ui_down")
	assert_array(offsets).is_equal([0, 0, 0, 1, 2, 2, 2])
	assert_array([screen.cursor, screen.offset]).is_equal([0, 0])
	_press("ui_up")
	assert_array([screen.cursor, screen.offset]).is_equal([6, 2])
	assert_array(_rows(screen)).is_equal(["Spark", "Zap", "Surf", "Glow", "Kiss"])
	var cursor_row := screen.get_node("Panel/Rows/List/Move4") as CanvasItem
	assert_that(cursor_row.modulate).is_not_equal(Color.WHITE)
	_press("ui_cancel")


func test_a_move_chosen_and_learnt_closes_it_true() -> void:
	var pichu := _pichu([&"tackle"])
	_remind(pichu)
	var screen := await _screen()
	_press("ui_down")
	_press("ui_accept")
	assert_str(await _said()).is_equal("Pichu learned Cut!")
	await _read()
	await await_idle_frame()
	assert_array([_result[0], _gone(screen)]).is_equal([true, true])
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tackle", &"cut"])
	)


func test_four_moves_all_shown_the_keys_waiting_while_one_is_taught() -> void:
	var pichu := _pichu([&"tackle"], [&"surf"])
	_remind(pichu)
	var screen := await _screen()
	_press("ui_up")
	assert_array([screen.cursor, screen.offset, _rows(screen)]).is_equal(
		[3, 0, ["Growl", "Cut", "Spark", "Surf", ""]]
	)
	_press("ui_accept")
	assert_bool(screen.teaching).is_true()
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	assert_bool(screen._on_input(down)).is_true()
	assert_int(screen.cursor).is_equal(3)
	assert_str(await _said()).is_equal("Pichu learned Surf!")
	await _read()
	await await_idle_frame()
	assert_bool(_result[0]).is_true()


func test_a_move_given_up_leaves_it_open_its_keys_back_after() -> void:
	var pichu := _pichu([&"tackle", &"growl", &"cut", &"spark"], [&"surf"])
	_remind(pichu)
	var screen := await _screen()
	assert_array(screen.moves).is_equal([&"surf"])
	_press("ui_accept")
	assert_bool(screen.teaching).is_true()
	await _answer(false)
	# While it is taught, the reminder's keys wait.
	var cursor := screen.cursor
	await _answer(true)
	assert_str(await _said()).is_equal("Pichu did not learn Surf.")
	await _read()
	await await_idle_frame()
	assert_array([screen.teaching, screen.is_closed(), screen.cursor]).is_equal(
		[false, false, cursor]
	)
	_press("ui_cancel")
	await await_idle_frame()
	assert_bool(_result[0]).is_false()


func test_with_no_move_to_remind_confirm_only_buzzes() -> void:
	var pichu := _pichu([&"tackle", &"growl", &"cut", &"spark"])
	_remind(pichu)
	var screen := await _screen()
	assert_array(screen.moves).is_empty()
	assert_array(_rows(screen)).is_equal(["", "", "", "", ""])
	_press("ui_accept")
	_press("ui_down")
	await await_idle_frame()
	assert_array([screen.teaching, screen.is_closed(), screen.cursor]).is_equal([false, false, 0])
	_press("ui_cancel")


func test_left_alone_three_seconds_it_asks_which_move_until_a_key() -> void:
	var pichu := _pichu([&"tackle"])
	_remind(pichu)
	var screen := await _screen()
	screen.set_process(false)
	var help := screen.get_node("Panel/Rows/Help") as Label
	screen._process(2.99)
	assert_bool(help.visible).is_false()
	screen._process(0.02)
	assert_bool(screen.is_asking()).is_true()
	assert_str(help.text).is_equal("Which move should Pichu learn?")
	(
		assert_array(_world.logged.filter(func(l: String) -> bool: return l.contains("no value")))
		. is_empty()
	)
	screen._process(10.0)
	assert_bool(help.visible).is_true()
	_press("ui_down")
	assert_array([help.visible, screen.idle, screen.cursor]).is_equal([false, 0.0, 1])
	screen._process(2.0)
	screen.teaching = true
	screen._process(5.0)
	assert_bool(help.visible).is_false()
	screen.teaching = false
	_press("ui_cancel")


func test_with_no_reminder_to_open_it_is_logged_and_false() -> void:
	_world.screens.register(&"move_reminder", "")
	var pichu := _pichu([&"tackle"])
	assert_bool(await _world.party.remind(pichu)).is_false()
	assert_bool(await _world.party.remind(null)).is_false()
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("no move reminder to open")
			)
		)
		. has_size(2)
	)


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


# Feature 45: the pointer moves the cursor on a row where the list stays,
# its edges step it slowly; a click teaches the move; the wheel and the
# right button are keys.
func test_the_pointer_moves_the_cursor_on_a_row_a_click_teaches_it() -> void:
	var audio := _recorded()
	var pichu := _pichu([&"tackle"], [&"surf"])
	_remind(pichu, 2)
	var screen := await _screen()
	var row := func(at: int) -> Control:
		return screen.get_node("Panel/Rows/List/Move%d" % at) as Control
	# Row 3 would move the list under the pointer: nothing.
	Mouse.move_onto(row.call(3))
	assert_array([screen.cursor, screen.offset]).is_equal([0, 0])
	# On the first move, resting at the list's top edge: no going round.
	Mouse.move_onto(row.call(0), Vector2(4, 1))
	(screen.get_node("PointerEdges") as Edges).advance(Edges.STEP_SECONDS)
	assert_array([screen.cursor, screen.offset]).is_equal([0, 0])
	Mouse.move_onto(row.call(1))
	assert_array([screen.cursor, screen.offset]).is_equal([1, 0])
	# The row now under the cursor's move: nothing, no sound again.
	Mouse.move_onto(row.call(1), Vector2(4, 4))
	Mouse.move_onto(row.call(2))
	assert_array([screen.cursor, screen.offset]).is_equal([2, 0])
	assert_array(audio.played).is_equal([&"cursor", &"cursor"])
	# Resting at the list's bottom edge: a step at a time.
	var bottom := row.call(4) as Control
	Mouse.move_onto(bottom, Vector2(4, bottom.size.y - 1))
	var edges := screen.get_node("PointerEdges") as Edges
	for step in 3:
		edges.advance(Edges.STEP_SECONDS)
	assert_array([screen.cursor, screen.offset]).is_equal([5, 2])
	Mouse.move_onto(row.call(1))
	_button(MOUSE_BUTTON_WHEEL_UP)
	assert_int(screen.cursor).is_equal(4)
	screen.teaching = true
	screen.point_at(4)
	screen.click_on(0)
	assert_int(screen.cursor).is_equal(4)
	screen.teaching = false
	Mouse.press_on(row.call(0))
	assert_int(screen.cursor).is_equal(2)
	assert_bool(screen.teaching).is_true()
	assert_str(await _said()).is_equal("Pichu learned Spark!")
	await _read()
	await await_idle_frame()
	assert_array([_result[0], _gone(screen)]).is_equal([true, true])


func test_past_the_moves_the_pointer_does_nothing_the_right_button_closes() -> void:
	var pichu := _pichu([&"tackle"], [&"surf"])
	_remind(pichu)
	var screen := await _screen()
	Mouse.move_onto(screen.get_node("Panel/Rows/List/Move2") as Control)
	assert_int(screen.cursor).is_equal(2)
	screen.point_at(4)
	screen.click_on(4)
	assert_bool(screen.teaching).is_false()
	assert_int(screen.cursor).is_equal(2)
	_button(MOUSE_BUTTON_RIGHT)
	assert_bool(_gone(screen)).is_true()
