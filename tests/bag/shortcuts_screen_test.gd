extends GdUnitTestSuite

signal used_up

const World := preload("res://tests/support/walking_world.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _player: WgWalker
var _sounds: Sounds
var _used: Array[StringName] = []


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 5), WgPlayerInput.new())
	_world.maps.traveller = _player
	_sounds = Sounds.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = _sounds
	_used = []
	var bicycle := _item(&"bicycle", "Bicycle", &"key_items")
	bicycle.consumed = false
	bicycle.usable = true
	_item(&"repel", "Repel", &"items").usable = true
	_item(&"potion", "Potion", &"medicine").usable = true
	_world.items.add_use(
		&"bicycle",
		func(id: StringName) -> bool:
			_used.append(id)
			return true
	)
	_world.items.add_use(
		&"repel",
		func(id: StringName) -> bool:
			_used.append(id)
			return true
	)


func after_test() -> void:
	for action: String in ["ui_focus_prev", "ui_cancel", "ui_up"]:
		Input.action_release(action)
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, item_name: String, pocket: StringName) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.name = item_name
	item.pocket = pocket
	_world.items.register(item)
	return item


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Presses `action` on the map, as the player does.
func _press_on_map(action: String) -> void:
	Input.action_press(action)
	_player.advance(0.0)
	Input.action_release(action)


func _open() -> WgShortcutsScreen:
	_press_on_map("ui_focus_prev")
	return _world.screens.top() as WgShortcutsScreen


func _rows(screen: WgShortcutsScreen) -> Array:
	var rows := []
	for row: Node in screen.get_node("Panel/Rows").get_children():
		rows.append(
			[
				(row.get_node("Key") as Label).text,
				(row.get_node("Name") as Label).text,
				(row.get_node("Count") as Label).text
			]
		)
	return rows


func test_the_shortcuts_key_shows_the_four_keys_items_from_the_top() -> void:
	_world.bag.add(&"bicycle")
	_world.bag.add(&"repel", 3)
	_world.bag.register(&"bicycle", &"right")
	_world.bag.register(&"repel", &"up")
	_world.bag.register(&"potion")
	var screen := _open()
	assert_object(screen).is_not_null()
	assert_array(_rows(screen)).is_equal(
		[["↑", "Repel", "×3"], ["←", "None", ""], ["↓", "None", ""], ["→", "Bicycle", ""]]
	)
	# It follows the bag.
	_world.bag.add(&"repel")
	assert_str((screen.get_node("Panel/Rows/Up/Count") as Label).text).is_equal("×4")
	_world.bag.register(&"potion", &"left")
	assert_str((screen.get_node("Panel/Rows/Left/Name") as Label).text).is_equal("Potion")


func test_a_direction_uses_its_key_s_item_and_closes() -> void:
	_world.bag.add(&"repel", 3)
	_world.bag.register(&"repel", &"down")
	var screen := _open()
	_press("ui_down")
	assert_array(_used).is_equal([&"repel"])
	assert_int(_world.bag.count(&"repel")).is_equal(2)
	assert_bool(screen.is_closed()).is_true()


func test_an_empty_key_an_item_not_held_or_without_a_use_is_refused_with_the_buzzer_alone() -> void:
	_world.bag.add(&"potion")
	_world.bag.register(&"repel", &"up")
	_world.bag.register(&"potion", &"left")
	var screen := _open()
	# The key's own sound goes through the engine's audio: counted apart.
	var loud := [0]
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: loud[0] += 0 if event.has_meta(&"quiet") else 1
	)
	_press("ui_up")
	_press("ui_left")
	_press("ui_right")
	assert_array([_sounds.played, loud[0]]).is_equal([[&"buzzer", &"buzzer", &"buzzer"], 0])
	assert_array(_used).is_empty()
	assert_bool(screen.is_closed()).is_false()


func test_a_direction_held_does_not_go_again() -> void:
	_open()
	Input.action_press("ui_up")
	_press("ui_up")
	_world.dialogue.repeat_keys(1.0)
	_world.dialogue.repeat_keys(1.0)
	assert_array(_sounds.played).is_equal([&"buzzer"])


func test_a_use_refused_leaves_it_open_and_keys_wait_meanwhile() -> void:
	_world.items.add_use(
		&"repel",
		func(_id: StringName) -> bool:
			await used_up
			return false
	)
	_world.bag.add(&"repel")
	_world.bag.register(&"repel", &"up")
	var screen := _open()
	_press("ui_up")
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()
	used_up.emit()
	assert_int(_world.bag.count(&"repel")).is_equal(1)
	assert_bool(screen.is_closed()).is_false()
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_cancel_or_the_shortcuts_key_closes_it_without_opening_it_again() -> void:
	var screen := _open()
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	await get_tree().process_frame
	screen = _open()
	# The key that closes it, then the player in the same frame.
	Input.action_press("ui_focus_prev")
	_press("ui_focus_prev")
	_player.advance(0.0)
	Input.action_release("ui_focus_prev")
	assert_bool(screen.is_closed()).is_true()
	assert_object(_world.screens.top()).is_null()
	await get_tree().process_frame
	var listeners := _world.bag.registered_changed.get_connections().size()
	_open().close()
	assert_int(_world.bag.registered_changed.get_connections().size()).is_equal(listeners)


func test_it_does_not_open_while_the_menu_is_shut_a_warp_runs_a_screen_is_open_or_the_bag_locked(
) -> void:
	_world.menu.enabled = false
	assert_object(_open()).is_null()
	_world.menu.enabled = true
	_world.story.set_flag(&"bag_locked")
	assert_object(_open()).is_null()
	_world.story.clear_flag(&"bag_locked")
	_world.maps.is_changing = true
	assert_object(_open()).is_null()
	_world.maps.is_changing = false
	_world.screens.open(&"bag")
	assert_object(_world.menu.open_shortcuts()).is_null()


func test_a_bag_that_does_not_register_has_no_shortcuts() -> void:
	_world.sandbox.write_json("config/bag.json", {"register": false})
	assert_object(_open()).is_null()
	assert_object(_world.screens.top()).is_null()


func test_an_empty_shortcuts_action_is_no_key_and_logs_nothing() -> void:
	_world.sandbox.write_json("config/movement.json", {"actions": {"shortcuts": ""}})
	assert_object(_open()).is_null()
	assert_array(_world.logged).is_empty()


func test_opened_by_name_alone_it_uses_the_engine_s_services() -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	assert_str(engine.screens.scene_path(&"shortcuts")).is_equal(
		"res://addons/wildgrass/bag/shortcuts_screen.tscn"
	)
	var screen := engine.screens.open(&"shortcuts") as WgShortcutsScreen
	assert_object(screen.bag).is_same(engine.bag)
	assert_object(screen.dialogue).is_same(engine.dialogue)
	assert_object(screen.texts).is_same(engine.texts)
	assert_str(screen.close_action).is_empty()
	screen.close()


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


# Feature 45: a click on a key's row uses its item; the wheel is no
# shortcut; the right button closes.
func test_a_click_on_a_row_uses_its_item_the_wheel_nothing_the_right_button_closes() -> void:
	_world.bag.add(&"bicycle")
	_world.bag.register(&"bicycle", &"right")
	_world.bag.add(&"repel")
	_world.bag.register(&"repel", &"down")
	var screen := _open()
	await get_tree().process_frame
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_true()
	assert_array(_used).is_empty()
	Mouse.move_onto(screen.get_node("Panel/Rows/Down") as Control)
	assert_array(_used).is_empty()
	Mouse.press_on(screen.get_node("Panel/Rows/Right") as Control)
	await get_tree().process_frame
	assert_array(_used).is_equal([&"bicycle"])
	assert_bool(is_instance_valid(screen) and not screen.is_closed()).is_false()
	screen = _open()
	_button(MOUSE_BUTTON_RIGHT)
	assert_bool(is_instance_valid(screen) and not screen.is_closed()).is_false()
