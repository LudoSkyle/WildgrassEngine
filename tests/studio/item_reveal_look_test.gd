extends GdUnitTestSuite

# Studio's item reveal (design 43): a key item received shows in a window of
# the player's message frame, across the middle, above the message box,
# fading in and out; pictures made by the test.

const World := preload("res://tests/support/walking_world.gd")
const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var skins := _world.sandbox.root + "skins/"
	DirAccess.make_dir_recursive_absolute(skins)
	for skin_name: String in ["message", "m_3"]:
		Image.create(24, 24, false, Image.FORMAT_RGBA8).save_png(skins + skin_name + ".png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json", {"skins_folder": skins, "frames": [{"skin": "message", "name": "X"}]}
	)
	_world.screens.set_scene(
		&"item_reveal", "res://addons/wildgrass/studio/look/studio_item_reveal.tscn"
	)
	var bell := WgItem.new()
	bell.id = &"bell"
	bell.pocket = &"key_items"
	bell.icon = ImageTexture.create_from_image(Image.create(32, 32, false, Image.FORMAT_RGBA8))
	_world.items.register(bell)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


## The message box's frame, `top` pixels down the screen.
func _frame_at(top: float) -> Control:
	_world.dialogue.say("You got the Bell!")
	var box := _world.dialogue.box
	box.set_process(false)
	var frame := box.get_node(box.frame) as Control
	frame.global_position = Vector2(0, top)
	return frame


func _open() -> WgStudioItemReveal:
	var reveal := (
		_world.screens.open(
			&"item_reveal", {"item": _world.items.item(&"bell"), "forward": _world.dialogue.box}
		)
		as WgStudioItemReveal
	)
	reveal.set_process(false)
	return reveal


func _window_texture(reveal: WgStudioItemReveal) -> Texture2D:
	var box := (reveal.get_node("Panel") as Panel).get_theme_stylebox(&"panel") as StyleBoxTexture
	return box.texture if box != null else null


func test_its_window_stands_across_the_middle_just_above_the_message_box() -> void:
	var frame := _frame_at(0.0)
	var screen := frame.get_viewport_rect().size
	frame.global_position.y = screen.y - 60.0
	var reveal := _open()
	var panel := reveal.get_node("Panel") as Panel
	var icon := reveal.get_node("Panel/Icon") as TextureRect
	assert_vector(panel.size).is_equal(Vector2(48, 48))
	assert_vector(panel.position).is_equal(
		Vector2(floorf((screen.x - 48) / 2.0), frame.global_position.y - 2 - 48)
	)
	assert_object(icon.texture).is_same(_world.items.item(&"bell").icon)
	assert_object(Rect2(icon.position, icon.size)).is_equal(Rect2(8, 8, 32, 32))


func test_below_a_box_in_the_top_half_in_the_middle_without_one() -> void:
	var frame := _frame_at(4.0)
	var screen := frame.get_viewport_rect().size
	var reveal := _open()
	assert_float((reveal.get_node("Panel") as Panel).position.y).is_equal(
		frame.global_position.y + frame.size.y + 2
	)
	reveal.close()
	frame.hide()
	reveal = _open()
	assert_float((reveal.get_node("Panel") as Panel).position.y).is_equal(
		floorf((screen.y - 48) / 2.0)
	)


func test_its_window_is_the_player_s_message_frame_else_the_look_s_first() -> void:
	_frame_at(200.0)
	var reveal := _open()
	assert_object(_window_texture(reveal)).is_same(_Look.skin(_look(), "message"))
	reveal.close()
	_world.dialogue.style = "m_3"
	reveal = _open()
	assert_object(_window_texture(reveal)).is_same(_Look.skin(_look(), "m_3"))


func test_it_fades_in_and_out_in_a_fifth_of_a_second_its_message_going_on() -> void:
	_frame_at(200.0)
	var reveal := _open()
	var panel := reveal.get_node("Panel") as Panel
	assert_float(panel.modulate.a).is_equal(0.0)
	reveal.advance(0.1)
	assert_float(panel.modulate.a).is_equal_approx(0.5, 0.001)
	reveal.advance(0.1)
	assert_float(panel.modulate.a).is_equal(1.0)
	reveal.close()
	# Closed at once: off the screens, its picture fading after.
	assert_object(_world.screens.top()).is_not_same(reveal)
	reveal.advance(0.1)
	assert_bool(reveal.is_queued_for_deletion()).is_false()
	reveal.advance(0.1)
	assert_bool(reveal.is_queued_for_deletion()).is_true()
