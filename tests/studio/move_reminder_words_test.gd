extends GdUnitTestSuite

# Studio's words for the move reminder (feature 29), as map 3's Move
# Reminder says them: `can_move_reminder_be_called?` asked of the Pokémon
# chosen in the party menu (variable 43), then `move_reminder` on it.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const TeachTest := preload("res://tests/party/teach_test.gd")

## Variable 44 set to 1 if a move was learnt, else 2.
const ASKED := "var learnt := await move_reminder()\nset_gv(44, 1 if learnt else 2)"

var _world: World


func before_test() -> void:
	_world = World.new(self)
	TeachTest.add_pichu(_world)
	_world.screens.register(
		&"move_reminder", "res://addons/wildgrass/party/move_reminder_screen.tscn"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Pichu at `level`, knowing tackle; an egg if `egg`.
func _pichu(level := 10, egg := false) -> WgPokemon:
	var made := _world.pokemon.make(&"pichu", level, {"nature": &"hardy"})
	made.moves.assign([WgMoveSlot.of(&"tackle", 5)])
	made.learnt_moves.clear()
	made.steps_left = 100 if egg else 0
	_world.party.add(made)
	return made


## The reminder open, or null.
func _reminder() -> WgMoveReminderScreen:
	for _frame in 30:
		await await_idle_frame()
		var top := _world.screens.top()
		if top is WgMoveReminderScreen:
			return top
	return null


func test_the_reminder_is_called_for_the_pokemon_chosen_in_the_party_menu() -> void:
	_pichu(2)
	_pichu(10)
	_world.story.set_value(&"variable_43", 1)
	var run := func() -> void: await _world.run_script(ASKED)
	run.call()
	var screen := await _reminder()
	assert_object(screen.pokemon).is_same(_world.party.at(1))
	assert_array(screen.moves).is_equal([&"growl", &"cut", &"spark"])
	_world.press("ui_cancel")
	for _frame in 10:
		await await_idle_frame()
	assert_int(_world.story.value(&"variable_44")).is_equal(2)


func test_never_chosen_it_is_the_first_a_pokemon_given_or_a_mode_too() -> void:
	var first := _pichu(2)
	var second := _pichu(10)
	var run := func() -> void: await _world.run_script("await maitre_capacites()")
	run.call()
	assert_object((await _reminder()).pokemon).is_same(first)
	_world.press("ui_cancel")
	for _frame in 5:
		await await_idle_frame()
	var given := func() -> void: await _world.run_script("await move_reminder(actors.at(1), 2)")
	given.call()
	var screen := await _reminder()
	assert_object(screen.pokemon).is_same(second)
	assert_array(screen.moves).is_equal([&"growl", &"cut", &"spark", &"zap", &"glow", &"kiss"])
	_world.press("ui_cancel")
	for _frame in 5:
		await await_idle_frame()


func test_a_move_learnt_answers_true() -> void:
	_pichu(10)
	_world.story.set_value(&"variable_43", 0)
	var run := func() -> void: await _world.run_script(ASKED)
	run.call()
	await _reminder()
	_world.press("ui_accept")
	for _frame in 120:
		await await_idle_frame()
		var box := _world.dialogue.box
		if box != null and box.visible:
			box.advance(10.0)
			_world.press("ui_accept")
		if _world.story.has_value(&"variable_44"):
			break
	assert_int(_world.story.value(&"variable_44")).is_equal(1)
	assert_bool(_world.party.at(0).knows(&"growl")).is_true()


func test_no_pokemon_there_is_logged_and_false() -> void:
	_world.story.set_value(&"variable_43", 3)
	await _world.run_script(ASKED)
	assert_int(_world.story.value(&"variable_44")).is_equal(2)
	assert_array(_world.logged_lines("move_reminder: no Pokémon")).has_size(1)


func test_it_can_be_called_for_a_pokemon_chosen_with_a_move_to_remind() -> void:
	var event := _world.event_at(Vector2i(2, 2))
	assert_bool(_world.holds("can_move_reminder_be_called()", event)).is_false()
	_pichu(1).moves.append(WgMoveSlot.of(&"growl", 5))
	_pichu(10)
	_pichu(10, true)
	for spec: Array in [[-1, false], [0, false], [1, true], [2, false], [3, false]]:
		_world.story.set_value(&"variable_43", spec[0])
		assert_bool(_world.holds("can_move_reminder_be_called()", event)).is_equal(spec[1])
	# At level 1 knowing tackle and growl, nothing by level; from an egg or
	# by evolving, two.
	_world.story.set_value(&"variable_43", 0)
	assert_bool(_world.holds("maitre_capacites_appelable(1)", event)).is_true()
	assert_bool(_world.holds("not maitre_capacites_appelable()", event)).is_true()
