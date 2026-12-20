extends GdUnitTestSuite

# The pointer on the message box (feature 45): hover on the choices, the
# right button and the wheel as keys, a click on the number.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _sounds: Sounds


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func before_test() -> void:
	_world = World.new(self)
	_sounds = Sounds.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = _sounds


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _box() -> WgMessageBox:
	var box := _world.dialogue.box
	box.set_process(false)
	return box


## Asks; the returned array holds the answer once `ask()` returned.
func _ask(choices: Array, options := {}) -> Array:
	var answer := [&"none"]
	var ask := func() -> void: answer[0] = await _world.dialogue.ask("Pick?", choices, options)
	ask.call()
	_box().advance(10.0)
	return answer


## Asks a number; the returned array holds it once given (null: cancelled).
func _ask_number() -> Array:
	var answer := [&"none"]
	var ask := func() -> void:
		answer[0] = await _world.dialogue.ask_number("How many?", {"min": 1, "max": 9})
	ask.call()
	_box().advance(10.0)
	return answer


func _said(text: String, options := {}) -> Array:
	var done := [false]
	var say := func() -> void:
		await _world.dialogue.say(text, options)
		done[0] = true
	say.call()
	_box().advance(10.0)
	return done


func _buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child: Node in _box().get_node("Choices").get_children():
		buttons.append(child as Button)
	return buttons


func _selected() -> int:
	return _buttons().find_custom(func(button: Button) -> bool: return button.button_pressed)


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


func test_hover_selects_the_choice_under_it_a_click_answers_it_once() -> void:
	var answer := _ask(["A", "B", "C"])
	await get_tree().process_frame
	Mouse.move_onto(_buttons()[2])
	assert_int(_selected()).is_equal(2)
	assert_array(_sounds.played).is_equal([&"cursor"])
	Mouse.move_onto(_buttons()[2])
	assert_array(_sounds.played).is_equal([&"cursor"])
	Mouse.press_on(_buttons()[1])
	assert_that(answer[0]).is_equal(1)


func test_the_wheel_goes_round_the_choices_the_right_button_is_the_cancel_answer() -> void:
	var answer := _ask(["A", "B", "C"], {"cancel": 2})
	assert_bool(_button(MOUSE_BUTTON_WHEEL_UP)).is_true()
	assert_int(_selected()).is_equal(2)
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(_selected()).is_equal(1)
	_button(MOUSE_BUTTON_RIGHT)
	assert_that(answer[0]).is_equal(2)


func test_with_no_cancel_answer_the_right_button_answers_nothing() -> void:
	var answer := _ask(["A", "B"], {"cancel": -1})
	_button(MOUSE_BUTTON_RIGHT)
	assert_that(answer[0]).is_equal(&"none")
	assert_int(_box().state).is_equal(WgMessageBox.State.CHOOSING)


func test_hover_while_writing_selects_nothing() -> void:
	var answer := [&"none"]
	var ask := func() -> void: answer[0] = await _world.dialogue.ask("Pick?", ["A", "B"])
	ask.call()
	var box := _box()
	assert_int(box.state).is_equal(WgMessageBox.State.WRITING)
	box._open_choices()
	Mouse.move_onto(_buttons()[1])
	assert_int(_selected()).is_equal(0)
	assert_array(_sounds.played).is_empty()


func test_the_wheel_changes_a_number_a_click_on_the_box_gives_it() -> void:
	var answer := _ask_number()
	_button(MOUSE_BUTTON_WHEEL_UP)
	_button(MOUSE_BUTTON_WHEEL_UP)
	Mouse.press_on(_box().get_node("Frame") as Control)
	assert_that(answer[0]).is_equal(3)
	assert_array(_sounds.played).contains([&"confirm"])


func test_a_click_on_the_number_gives_it_the_right_button_cancels_it() -> void:
	var given := _ask_number()
	Mouse.press_on(_box().get_node("Number") as Control)
	assert_that(given[0]).is_equal(1)
	var cancelled := _ask_number()
	_button(MOUSE_BUTTON_RIGHT)
	assert_that(cancelled[0]).is_null()


func test_the_wheel_never_walks_away_from_a_message_nor_the_right_button_ends_it() -> void:
	var player := WgWalker.new()
	player.facing = Vector2i.UP
	_world.maps.traveller = player
	var done := _said("A sign.", {"walk_away": true})
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	_button(MOUSE_BUTTON_RIGHT)
	assert_bool(done[0]).is_false()
	assert_bool(_world.dialogue.is_open()).is_true()
	player.free()


func test_held_the_pointer_s_keys_go_to_the_screen_beneath_if_it_takes_them() -> void:
	_said("Saving...", {"hold": true})
	assert_int(_box().state).is_equal(WgMessageBox.State.HELD)
	assert_int(_world.screens.stack().size()).is_equal(1)
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_false()
	_world.dialogue.close()
	var menu := _world.screens.open(&"menu") as WgMenuScreen
	var first := menu.selected()
	_said("Saving...", {"hold": true})
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_true()
	assert_str(menu.selected()).is_not_equal(first)


func test_a_left_click_goes_on_once_another_button_never() -> void:
	var done := [false]
	var say := func() -> void:
		await _world.dialogue.say("Hello there.")
		done[0] = true
	say.call()
	var frame := _box().get_node("Frame") as Control
	Mouse.press_on(frame)
	assert_int(_box().state).is_equal(WgMessageBox.State.WRITTEN)
	Mouse.press_on(frame, Vector2.INF, MOUSE_BUTTON_MIDDLE)
	assert_bool(done[0]).is_false()
	Mouse.press_on(frame)
	assert_bool(done[0]).is_true()


func test_a_choice_brought_under_a_still_pointer_is_not_selected() -> void:
	_ask(["A", "B"])
	await get_tree().process_frame
	var still := InputEventMouseMotion.new()
	var button := _buttons()[1]
	Mouse._send(button.get_viewport(), still, button.get_global_rect().get_center())
	assert_int(_selected()).is_equal(0)
