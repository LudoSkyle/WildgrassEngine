extends GdUnitTestSuite

# The `display` config's vsync, pointer picture and mouse off.

const Display := preload("res://addons/wildgrass/core/display/display.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")

var _sandbox: Sandbox
var _root: Node
var _display: Display
var _modes: Array = []


func before_test() -> void:
	_sandbox = Sandbox.new()
	_root = auto_free(Node.new())
	add_child(_root)
	_display = Display.new()
	_modes = []
	_display.set_mouse_mode = func(mode: Input.MouseMode) -> void: _modes.append(mode)


func after_test() -> void:
	_sandbox.cleanup()


func _config(data: Dictionary) -> WgDisplayConfig:
	var config := WgDisplayConfig.new()
	assert_array(config.load_data(data, "display.json")).is_empty()
	return config


## A 10 × 17 picture, a plain PNG file.
func _picture() -> String:
	var image := Image.create(10, 17, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var path := _sandbox.root + "mouse.png"
	image.save_png(path)
	return path


func _move(at: Vector2) -> void:
	var moved := InputEventMouseMotion.new()
	moved.position = at
	moved.global_position = at
	get_viewport().push_input(moved, true)


func test_vsync_off_turns_the_window_s_off_and_on_leaves_godot_s() -> void:
	var modes: Array = []
	var display := Display.new()
	display.set_vsync = func(mode: DisplayServer.VSyncMode) -> void: modes.append(mode)
	var window: Window = auto_free(Window.new())
	display.apply(_config({}), window)
	assert_array(modes).is_empty()
	display.apply(_config({"vsync": false}), window)
	assert_array(modes).is_equal([DisplayServer.VSYNC_DISABLED])


func test_a_pointer_picture_follows_the_pointer_over_everything_the_system_s_hidden() -> void:
	var pointer := _display.show_pointer(_config({"pointer": _picture()}), _root) as CanvasLayer
	assert_array(_modes).is_equal([Input.MOUSE_MODE_HIDDEN])
	# Added once the frame ends, last: it reads the events first.
	assert_object(pointer.get_parent()).is_null()
	await get_tree().process_frame
	assert_object(pointer.get_parent()).is_same(_root)
	assert_int(pointer.layer).is_equal(128)
	var sprite := pointer.get_child(0) as Sprite2D
	assert_that(sprite.texture.get_size()).is_equal(Vector2(10, 17))
	assert_bool(sprite.centered).is_false()
	# Shown from the pointer's first move, its corner on the tip.
	assert_bool(sprite.visible).is_false()
	_move(Vector2(40, 30))
	assert_bool(sprite.visible).is_true()
	assert_that(sprite.position).is_equal(Vector2(40, 30))
	# Off the window, hidden; back, shown.
	pointer.notification(NOTIFICATION_WM_MOUSE_EXIT)
	assert_bool(sprite.visible).is_false()
	pointer.notification(NOTIFICATION_WM_MOUSE_ENTER)
	assert_bool(sprite.visible).is_true()


func test_the_mouse_off_reaches_nothing_on_screen_and_shows_no_pointer() -> void:
	var button: Button = auto_free(Button.new())
	button.size = Vector2(40, 20)
	add_child(button)
	var reached: Array[String] = []
	button.gui_input.connect(func(event: InputEvent) -> void: reached.append(event.get_class()))
	var pointer := _display.show_pointer(_config({"pointer_off": true}), _root)
	await get_tree().process_frame
	assert_array(_modes).is_equal([Input.MOUSE_MODE_HIDDEN])
	var sprite := pointer.get_child(0) as Sprite2D
	_move(Vector2(10, 10))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(10, 10)
	click.global_position = click.position
	get_viewport().push_input(click, true)
	assert_array(reached).is_empty()
	pointer.notification(NOTIFICATION_WM_MOUSE_ENTER)
	assert_bool(sprite.visible).is_false()
	# Gone, the button hears the pointer again.
	pointer.free()
	_move(Vector2(10, 10))
	assert_array(reached).is_equal(["InputEventMouseMotion"])


func test_with_no_pointer_nothing_is_added_and_the_system_s_stays() -> void:
	assert_object(_display.show_pointer(_config({}), _root)).is_null()
	await get_tree().process_frame
	assert_int(_root.get_child_count()).is_equal(0)
	assert_array(_modes).is_empty()


func test_a_pointer_picture_that_is_not_there_is_said_and_the_system_s_kept() -> void:
	var config := WgDisplayConfig.new()
	var problems := config.load_data({"pointer": _sandbox.root + "none.png"}, "display.json")
	assert_array(problems).is_equal(
		["display.json: pointer: no picture at %snone.png; the system's shown" % _sandbox.root]
	)
	assert_str(config.pointer).is_empty()
