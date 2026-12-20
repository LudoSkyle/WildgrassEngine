extends GdUnitTestSuite

# The pointer on a screen (feature 44): a control wired calls its screen on
# a move over it and on a left click; the right button and the wheel are
# the top screen's cancel, up and down, if it takes them.

const Log := preload("res://addons/wildgrass/core/log/log.gd")
const ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")

const ACTIONS := {"cancel": "ui_cancel", "up": "ui_up", "down": "ui_down"}

var _sandbox: Sandbox
var _layer: Node
var _screens: ScreenRegistry


func before_test() -> void:
	_sandbox = Sandbox.new()
	_layer = auto_free(Node.new())
	add_child(_layer)
	var logger := Log.new()
	logger.echo = false
	_screens = ScreenRegistry.new(logger, _layer)


func after_test() -> void:
	_screens.stop()
	_sandbox.cleanup()


static func press(button: MouseButton, pressed := true) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


static func move(by: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.relative = by
	return event


func test_a_control_wired_calls_on_a_move_over_it_and_on_a_left_click() -> void:
	var control: Control = auto_free(Control.new())
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var calls: Array[String] = []
	Pointer.listen(
		control, func() -> void: calls.append("point"), func() -> void: calls.append("click")
	)
	assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	control.gui_input.emit(move(Vector2(3, 0)))
	# Still: a row brought under the pointer by a key is not chosen.
	control.gui_input.emit(move(Vector2.ZERO))
	control.gui_input.emit(press(MOUSE_BUTTON_LEFT))
	control.gui_input.emit(press(MOUSE_BUTTON_LEFT, false))
	control.gui_input.emit(press(MOUSE_BUTTON_RIGHT))
	control.gui_input.emit(InputEventKey.new())
	assert_array(calls).is_equal(["point", "click"])


func test_the_right_button_and_the_wheel_are_cancel_up_and_down() -> void:
	var keys := []
	for given: InputEvent in [
		press(MOUSE_BUTTON_RIGHT),
		press(MOUSE_BUTTON_WHEEL_UP),
		press(MOUSE_BUTTON_WHEEL_DOWN),
		press(MOUSE_BUTTON_RIGHT, false),
		press(MOUSE_BUTTON_LEFT),
		press(MOUSE_BUTTON_MIDDLE),
		move(Vector2.ONE),
	]:
		keys.append(Pointer.key_of(given))
	assert_array(keys).is_equal(["cancel", "up", "down", "", "", "", ""])


func test_the_top_screen_gets_them_as_its_keys_only_if_it_takes_them() -> void:
	var path := _sandbox.scene("s.tscn", RecordingScreen)
	_screens.register(&"a", path)
	_screens.register(&"b", path)
	var bottom := _screens.open(&"a") as RecordingScreen
	bottom.pointer_keys = true
	var top := _screens.open(&"b") as RecordingScreen
	# The top one does not take them: none given, the one beneath neither.
	assert_bool(_screens.handle_pointer_key(press(MOUSE_BUTTON_RIGHT), ACTIONS)).is_false()
	assert_array(top.inputs).is_empty()
	assert_array(bottom.inputs).is_empty()
	top.pointer_keys = true
	for given: InputEvent in [
		press(MOUSE_BUTTON_RIGHT), press(MOUSE_BUTTON_WHEEL_UP), press(MOUSE_BUTTON_WHEEL_DOWN)
	]:
		assert_bool(_screens.handle_pointer_key(given, ACTIONS)).is_true()
	assert_bool(_screens.handle_pointer_key(press(MOUSE_BUTTON_LEFT), ACTIONS)).is_false()
	var actions := []
	for event: InputEvent in top.inputs:
		actions.append([(event as InputEventAction).action, event.is_pressed()])
	assert_array(actions).is_equal([["ui_cancel", true], ["ui_up", true], ["ui_down", true]])
	assert_array(bottom.inputs).is_empty()


func test_the_engine_reads_them_before_godot_s_controls() -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	engine.screens.register(&"test_pointer", _sandbox.scene("p.tscn", RecordingScreen))
	var screen := engine.screens.open(&"test_pointer") as RecordingScreen
	screen.pointer_keys = true
	engine._input(press(MOUSE_BUTTON_WHEEL_DOWN))
	engine._input(press(MOUSE_BUTTON_LEFT))
	var actions := screen.inputs.map(
		func(event: InputEvent) -> String: return (event as InputEventAction).action
	)
	screen.close()
	assert_array(actions).is_equal([engine.dialogue.config().actions["down"]])


func test_a_click_taken_is_not_the_button_s_own_press_too() -> void:
	var button: Button = auto_free(Button.new())
	button.size = Vector2(40, 20)
	add_child(button)
	var clicks: Array[int] = []
	Pointer.listen(button, func() -> void: pass, func() -> void: clicks.append(1))
	var pressed: Array[int] = []
	button.pressed.connect(func() -> void: pressed.append(1))
	for down: bool in [true, false]:
		var click := press(MOUSE_BUTTON_LEFT, down)
		click.position = button.get_global_rect().get_center()
		click.global_position = click.position
		# Already in the picture's pixels, not the window's.
		get_viewport().push_input(click, true)
	assert_array(clicks).is_equal([1])
	assert_array(pressed).is_empty()


func test_a_control_wired_at_its_places_gives_the_pointer_s_place() -> void:
	var control: Control = auto_free(Control.new())
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var calls := []
	Pointer.listen_at(
		control,
		func(place: Vector2) -> void: calls.append(["point", place]),
		func(place: Vector2) -> void: calls.append(["click", place])
	)
	assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	var moved := move(Vector2(1, 0))
	moved.position = Vector2(12, 7)
	control.gui_input.emit(moved)
	var still := move(Vector2.ZERO)
	still.position = Vector2(2, 2)
	control.gui_input.emit(still)
	var pressed := press(MOUSE_BUTTON_LEFT)
	pressed.position = Vector2(12, 7)
	control.gui_input.emit(pressed)
	control.gui_input.emit(InputEventKey.new())
	assert_array(calls).is_equal([["point", Vector2(12, 7)], ["click", Vector2(12, 7)]])


func test_a_screen_read_as_a_whole_takes_a_click_anywhere_as_its_confirm_key() -> void:
	var services := WgServices.new()
	services.screens = _screens
	_screens.services = services
	_screens.register(&"a", _sandbox.scene("s.tscn", RecordingScreen))
	var screen := _screens.open(&"a") as RecordingScreen
	var part := Pointer.confirm_anywhere(screen)
	assert_str(part.name).is_equal("Pointer")
	assert_int(part.get_index()).is_equal(screen.get_child_count() - 1)
	assert_array([part.anchor_right, part.anchor_bottom, part.position]).is_equal(
		[1.0, 1.0, Vector2.ZERO]
	)
	part.gui_input.emit(press(MOUSE_BUTTON_RIGHT))
	assert_array(screen.inputs).is_empty()
	part.gui_input.emit(press(MOUSE_BUTTON_LEFT))
	# No `dialogue`: Godot's own confirm, marked as the pointer's.
	assert_int(screen.inputs.size()).is_equal(1)
	var given := screen.inputs[0] as InputEventAction
	assert_array([given.action, given.pressed, given.has_meta(&"pointer")]).is_equal(
		["ui_accept", true, true]
	)
	Pointer.press(screen, "cancel")
	assert_str((screen.inputs[1] as InputEventAction).action).is_equal("ui_cancel")
