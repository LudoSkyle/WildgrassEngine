extends GdUnitTestSuite

# A Pokémon's summary asked to choose a move for an item (feature 26, step
# 3): Moves only, the cursor on a move the item helps, the question and
# cancel as keys, a refused move said, the move chosen; keys simulated.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _words := Translation.new()


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_world.screens.register(&"summary", "res://addons/wildgrass/party/summary_screen.tscn")
	_words.locale = "en"
	for pair: Array in [
		["species.pichu", "Pichu"],
		["move.cut", "Cut"],
		["move.growl", "Growl"],
		["move.tackle", "Tackle"],
		["ask.pp", "Restore PP to which move?"],
		["say.no", "It won't have any effect."]
	]:
		_words.add_message(pair[0], pair[1])
	TranslationServer.add_translation(_words)
	var species := WgSpecies.new()
	species.id = &"pichu"
	species.number = 172
	species.name = "species.pichu"
	var form := WgSpeciesForm.new()
	form.abilities.assign([&"static", &"static", &"static"])
	form.growth_rate = WgExperience.Growth.NORMAL
	species.forms.append(form)
	_world.species.register(species)
	for id: StringName in [&"cut", &"growl", &"tackle"]:
		var move := WgMove.new()
		move.id = id
		move.name = "move.%s" % id
		move.pp = 30
		_world.moves.register(move)
	_world.sandbox.write_json("config/summary.json", {"contest_page": true, "ribbons_page": true})


func after_test() -> void:
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


func _made(moves: Array[StringName] = [&"cut", &"growl", &"tackle"]) -> WgPokemon:
	return _world.pokemon.make(&"pichu", 10, {"moves": moves})


## The summary choosing a move of `shown`, `can` the moves helped.
func _choosing(shown: WgPokemon, can := Callable(), args := {}) -> WgSummaryScreen:
	var given := {
		"pokemon": shown,
		"list": [shown, _made()],
		"choose_move": "ask.pp",
		"move_can": can,
		"refused": "say.no"
	}
	given.merge(args, true)
	return _world.screens.open(&"summary", given) as WgSummaryScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _keys(screen: WgSummaryScreen) -> String:
	return (screen.get_node("Keys") as Label).text


## The page's texts shown, in the order written.
func _texts(screen: WgSummaryScreen) -> Array[String]:
	var shown: Array[String] = []
	for child in screen.get_node("Page").get_children():
		if child is Label and (child as Label).visible:
			shown.append((child as Label).text)
	return shown


## The moves' names as written, the one under the cursor marked.
func _moves(screen: WgSummaryScreen) -> Array[String]:
	var shown: Array[String] = []
	for text in _texts(screen):
		if text.trim_prefix("> ") in ["Cut", "Growl", "Tackle"]:
			shown.append(text)
	return shown


func _write() -> void:
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)


func _settle() -> void:
	for _frame in 3:
		await get_tree().process_frame


func test_it_shows_moves_alone_the_pokemon_alone_the_question_and_cancel() -> void:
	var pichu := _made()
	var screen := _choosing(pichu)
	assert_bool(screen.choosing_move).is_true()
	assert_array(screen.pages).is_equal([&"moves"])
	assert_str(screen.page_shown).is_equal(&"moves")
	assert_array(screen.list).is_equal([pichu])
	assert_str(_keys(screen)).is_equal("Restore PP to which move?  Cancel: cancel")
	assert_array(_moves(screen)).is_equal(["> Cut", "Growl", "Tackle"])
	# Left and right move the cursor, not the page; up and down move it two
	# places, not to another Pokémon.
	_press("ui_right")
	assert_array(_moves(screen)).is_equal(["Cut", "> Growl", "Tackle"])
	_press("ui_left")
	_press("ui_left")
	assert_int(screen.move_cursor).is_equal(2)
	_press("ui_up")
	assert_int(screen.move_cursor).is_equal(0)
	_press("ui_down")
	assert_int(screen.move_cursor).is_equal(2)
	assert_str(screen.page_shown).is_equal(&"moves")
	assert_object(screen.pokemon).is_same(pichu)
	assert_bool(_world.screens.handle_input(InputEventKey.new())).is_false()


func test_confirm_closes_with_the_move_under_the_cursor_none_swapped() -> void:
	var pichu := _made()
	var screen := _choosing(pichu)
	_press("ui_right")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_int(screen.chosen_move).is_equal(1)
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"cut", &"growl", &"tackle"])
	)


func test_cancel_closes_with_no_move() -> void:
	var screen := _choosing(_made())
	_press("ui_right")
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	assert_int(screen.chosen_move).is_equal(-1)


func test_the_cursor_opens_on_the_first_move_the_item_helps() -> void:
	var can := func(at: int) -> bool: return at >= 1
	assert_int(_choosing(_made(), can).move_cursor).is_equal(1)
	var none := func(_at: int) -> bool: return false
	assert_int(_choosing(_made(), none).move_cursor).is_equal(0)


func test_a_move_the_item_cannot_help_is_said_and_the_summary_stays() -> void:
	var asked: Array[int] = []
	var can := func(at: int) -> bool:
		asked.append(at)
		return at == 1
	var screen := _choosing(_made(), can)
	asked.clear()
	_press("ui_left")
	_press("ui_accept")
	await _settle()
	_write()
	assert_array(asked).is_equal([0])
	assert_str(_world.dialogue.box.shown_text()).is_equal("It won't have any effect.")
	# The confirm that closes the line does not reach the summary.
	_press("ui_accept")
	await _settle()
	assert_bool(screen.is_closed()).is_false()
	assert_int(screen.chosen_move).is_equal(-1)
	_press("ui_right")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_int(screen.chosen_move).is_equal(1)


func test_without_a_move_confirm_refuses() -> void:
	var asked: Array[int] = []
	var can := func(at: int) -> bool:
		asked.append(at)
		return true
	var screen := _choosing(_made([]), can)
	_press("ui_left")
	_press("ui_accept")
	await _settle()
	_write()
	assert_array(asked).is_empty()
	assert_str(_world.dialogue.box.shown_text()).is_equal("It won't have any effect.")
	assert_bool(screen.is_closed()).is_false()


func test_the_moves_given_are_shown_the_pokemon_s_own_untouched() -> void:
	var pichu := _made([&"cut"])
	var slot := WgMoveSlot.new()
	slot.move = &"tackle"
	slot.pp = 4
	slot.max_pp = 35
	var screen := _choosing(pichu, Callable(), {"moves": [slot]})
	assert_array(_moves(screen)).is_equal(["> Tackle"])
	assert_array(_texts(screen)).contains(["PP 4/35"])
	assert_object(screen.pokemon).is_not_same(pichu)
	assert_object(screen.pokemon.maker).is_same(pichu.maker)
	assert_object(screen.pokemon.moves[0]).is_same(slot)
	assert_str(pichu.moves[0].move).is_equal(&"cut")
	_press("ui_accept")
	assert_int(screen.chosen_move).is_equal(0)


func test_any_move_is_taken_unless_said() -> void:
	var screen := _choosing(_made())
	assert_bool(screen.can_help(2)).is_true()
	_press("ui_up")
	_press("ui_accept")
	assert_int(screen.chosen_move).is_equal(2)


# Feature 45: choosing a move for an item, a click chooses the move under
# the pointer, or says that the item can't help it.
func test_a_click_chooses_the_move_under_the_pointer_or_says_no() -> void:
	var shown := _made()
	var screen := _choosing(shown, func(at: int) -> bool: return at != 1)
	await get_tree().process_frame
	var place := func(at: int) -> Control:
		return screen.get_node("Page/MovePointer%d" % at) as Control
	Mouse.press_on(place.call(1))
	assert_int(screen.move_cursor).is_equal(1)
	assert_bool(screen.is_closed()).is_false()
	assert_bool(_world.dialogue.is_busy()).is_true()
	_world.dialogue.close()
	Mouse.press_on(place.call(2))
	assert_array([screen.chosen_move, screen.is_closed()]).is_equal([2, true])
