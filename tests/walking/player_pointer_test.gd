extends GdUnitTestSuite

# The pointer on the map (feature 44): a click on the player opens the
# menu, pushed through the viewport as Godot sends it.

const World := preload("res://tests/support/walking_world.gd")
const PlayerPointer := preload("res://addons/wildgrass/walking/player_pointer.gd")

var _world: World
var _player: WgWalker
## The left presses no node below took, in order.
var _untaken: Array[Vector2] = []


func before_test() -> void:
	_world = World.new(self)
	# The engine's screens stand on a CanvasLayer, which takes no click.
	(_world.screen_layer as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.map({}, Vector2i(12, 12))
	# A drawing 32 pixels square, centred on the walker.
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var texture := ImageTexture.create_from_image(Image.create(32, 32, false, Image.FORMAT_RGBA8))
	for animation_name: String in ["idle_down", "walk_down", "walk_right", "idle_right"]:
		frames.add_animation(animation_name)
		frames.add_frame(animation_name, texture)
	_player = _world.walker(Vector2i(5, 5), WgPlayerInput.new(), frames)
	_world.maps.traveller = _player
	await get_tree().process_frame


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_untaken.append(button.position)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _sprite() -> AnimatedSprite2D:
	return _player.get_node("Sprite") as AnimatedSprite2D


## `button` pressed at `at` from the drawing's middle, in the viewport's
## pixels, then let go; true if a screen opened, closed then.
func _click(at := Vector2.ZERO, button := MOUSE_BUTTON_LEFT) -> bool:
	var point := _sprite().get_global_transform_with_canvas() * (_sprite().offset + at)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		event.position = point
		event.global_position = point
		get_viewport().push_input(event, true)
	var top := _world.screens.top()
	if top != null:
		top.close()
	return top is WgMenuScreen


func test_a_click_on_the_player_opens_the_menu_elsewhere_nothing() -> void:
	assert_bool(_click()).is_true()
	# Its drawing's corners, the cell it is drawn in.
	assert_bool(_click(Vector2(-15, -15))).is_true()
	assert_bool(_click(Vector2(15, 15))).is_true()
	# Taken: no other node reads it.
	assert_array(_untaken).is_empty()
	# Past them, or another button: nothing, the player not moved.
	var cell := _player.position
	assert_bool(_click(Vector2(17, 0))).is_false()
	assert_int(_untaken.size()).is_equal(1)
	assert_bool(_click(Vector2(0, -17))).is_false()
	assert_bool(_click(Vector2.ZERO, MOUSE_BUTTON_RIGHT)).is_false()
	assert_vector(_player.position).is_equal(cell)
	# A drawing raised by its offset, as a walker's.
	_sprite().offset = Vector2(0, -16)
	assert_bool(_click(Vector2(0, -15))).is_true()
	# A drawing not centred: its corner at the walker.
	_sprite().centered = false
	assert_bool(_click(Vector2(1, 1))).is_true()
	assert_bool(_click(Vector2(-1, -1))).is_false()
	# A button let go on it, pressed elsewhere: nothing.
	var release := _press_at()
	release.position = _centre() + Vector2(16, 16)
	release.pressed = false
	assert_bool(PlayerPointer.click(release, _player)).is_false()


func test_a_click_on_the_player_waits_as_the_menu_key_does() -> void:
	# Mid-step: not before the step ends.
	assert_bool(_player.step(Vector2i.RIGHT)).is_true()
	_player.advance(0.01)
	assert_bool(_click()).is_false()
	_player.advance(1.0)
	# Held by an interaction or a list.
	var hold := _world.walkers.occupy(_player, self)
	assert_bool(_click()).is_false()
	_world.walkers.release(_player, hold)
	# A warp running.
	_world.maps.is_changing = true
	assert_bool(_click()).is_false()
	_world.maps.is_changing = false
	# The menu shut, or a screen open.
	_world.menu.enabled = false
	assert_bool(_click()).is_false()
	_world.menu.enabled = true
	# No menu service: nothing.
	_world.walkers.menu = null
	assert_bool(PlayerPointer.click(_press_at(), _player)).is_false()
	_world.walkers.menu = _world.menu
	var open := _world.menu.open()
	assert_bool(PlayerPointer.click(_press_at(), _player)).is_false()
	open.close()
	assert_bool(_click()).is_true()


func test_no_drawing_hidden_or_no_frame_no_click() -> void:
	_sprite().hide()
	assert_bool(PlayerPointer.is_on(_player, _centre())).is_false()
	_sprite().show()
	_sprite().animation = &"missing"
	assert_bool(PlayerPointer.is_on(_player, _centre())).is_false()
	_sprite().animation = &"idle_down"
	_sprite().sprite_frames.set_frame(&"idle_down", 0, null)
	assert_bool(PlayerPointer.is_on(_player, _centre())).is_false()
	_sprite().sprite_frames = null
	assert_bool(PlayerPointer.is_on(_player, _centre())).is_false()
	_player.sprite = ^"None"
	assert_bool(PlayerPointer.is_on(_player, _centre())).is_false()


func _centre() -> Vector2:
	return _sprite().get_global_transform_with_canvas() * _sprite().offset


func _press_at() -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = _centre()
	return event
