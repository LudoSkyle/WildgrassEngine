extends GdUnitTestSuite

# The choices of Studio's message box (feature 27): their words and colour.

const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	var skins := _world.sandbox.root + "graphics/windowskins/"
	DirAccess.make_dir_recursive_absolute(skins)
	for pair: Array in [["message", 40, 40], ["pause2", 20, 24], ["cursor", 16, 16]]:
		Image.create(pair[1], pair[2], false, Image.FORMAT_RGBA8).save_png(skins + pair[0] + ".png")
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)


func after_test() -> void:
	Input.action_release("ui_down")
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func _ask_studio(choices: Array, answer: Array) -> void:
	answer[0] = await _world.dialogue.ask("Which?", choices)


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


# Studio's choices are written by a Label over each button: in the colour
# their words give, the disabled one grey whatever its words, the tags read.
func test_the_box_s_choices_are_written_in_the_colour_their_words_give() -> void:
	var answer: Array = [null]
	_ask_studio(
		[
			"[color=#3050c8]Fantastic![/color]",
			"Nametag [lb]fly]",
			{"text": "[color=#3050c8]No[/color]", "disabled": true}
		],
		answer
	)
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	var written: Array = []
	for button: Node in box.get_node("Choices").find_children("*", "Button", true, false):
		var label := button.get_child(0) as Label
		written.append([label.text, label.get_theme_color(&"font_color")])
		assert_that((button as Button).get_theme_color(&"font_color")).is_equal(Color.TRANSPARENT)
	var plain: Color = written[1][1]
	assert_array(written).is_equal(
		[
			["Fantastic!", Color("3050c8")],
			["Nametag [fly]", plain],
			["No", WgStudioMessageBox.DISABLED_COLOR]
		]
	)
	assert_that(plain).is_not_equal(Color("3050c8"))
	_press("ui_cancel")


# The reference puts a question's choices at the screen's top left while
# its switch 26 is on.
func test_studio_s_choices_stand_on_top_while_switch_26_is_on() -> void:
	_studio = StudioProject.install(_world)
	var dialogue := _world.config.get_config(&"dialogue") as WgDialogueConfig
	assert_array([dialogue.choices_on_top, dialogue.letters_per_second]).is_equal(
		["switch_26", 60.0]
	)


# As the reference's window of choices: down held goes again every 0.15 s
# from its first move, no longer delay first; a press while resting moves
# nothing, without a sound.
func test_up_or_down_held_on_the_box_s_choices_goes_again_every_rest() -> void:
	var quiet: Array[bool] = []
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: quiet.append(event.has_meta(&"quiet"))
	)
	var moved: Array[int] = []
	_world.dialogue.choice_moved.connect(func(index: int) -> void: moved.append(index))
	var answer: Array = [null]
	_ask_studio(["One", "Two", "Three", "Four"], answer)
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.set_process(false)
	box.advance(10.0)
	Input.action_press("ui_down")
	_press("ui_down")
	_press("ui_down")
	assert_array(moved).is_equal([1])
	# A hair over the rest: the pace is kept in single precision.
	var rest: float = WgStudioMessageBox._Pace.REST + 0.001
	_world.dialogue.repeat_keys(rest - 0.01)
	assert_array(moved).is_equal([1])
	for step: int in [2, 3]:
		_world.dialogue.repeat_keys(0.01 if step == 2 else rest)
		assert_array(moved).is_equal(range(1, step + 1))
	assert_array(quiet).is_equal([false, true, false, false])
	_press("ui_cancel")


# The pointer reaches Studio's choices through the words written over them
# (feature 45): hover selects, a click answers.
func test_the_mouse_reaches_studio_s_choices_through_their_words() -> void:
	var answer: Array = [null]
	_ask_studio(["One", "Two", "Three"], answer)
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.set_process(false)
	box.advance(10.0)
	await get_tree().process_frame
	var buttons := box.get_node("Choices").find_children("*", "Button", true, false)
	var words := (buttons[2] as Button).get_child(0) as Label
	Mouse.move_onto(words)
	assert_bool((buttons[2] as Button).button_pressed).is_true()
	Mouse.press_on(words)
	assert_that(answer[0]).is_equal(2)
