extends GdUnitTestSuite

# Keys held on a screen go again: after a delay, then at a steady pace
# (feature 4, the dialogue config's `repeating`).

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	for action: String in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		Input.action_release(action)
	for screen in _world.screens.stack():
		screen.close()
	_world.root.free()
	_world.cleanup()


## Presses `action` and keeps it held, as a player does.
func _hold(action: String) -> void:
	Input.action_press(action)
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _menu() -> WgMenuScreen:
	return _world.menu.open() as WgMenuScreen


func test_a_held_key_goes_again_after_the_delay_then_at_its_pace_until_released() -> void:
	var menu := _menu()
	assert_array(_world.menu.entries()).is_equal([&"bag", &"options", &"save", &"exit"])
	_hold("ui_down")
	assert_that(menu.selected()).is_equal(&"options")
	_world.dialogue.repeat_keys(0.3)
	assert_that(menu.selected()).is_equal(&"options")
	_world.dialogue.repeat_keys(0.06)
	assert_that(menu.selected()).is_equal(&"save")
	_world.dialogue.repeat_keys(0.08)
	assert_that(menu.selected()).is_equal(&"save")
	_world.dialogue.repeat_keys(0.04)
	assert_that(menu.selected()).is_equal(&"exit")
	Input.action_release("ui_down")
	_world.dialogue.repeat_keys(1.0)
	assert_that(menu.selected()).is_equal(&"exit")


func test_a_key_held_before_the_screen_opened_or_on_another_screen_does_not_go_again() -> void:
	Input.action_press("ui_down")
	var menu := _menu()
	_world.dialogue.repeat_keys(1.0)
	assert_that(menu.selected()).is_equal(&"bag")
	Input.action_release("ui_down")
	_hold("ui_down")
	var options := _world.screens.open(&"options")
	_world.dialogue.repeat_keys(1.0)
	options.close()
	_world.dialogue.repeat_keys(1.0)
	assert_that(menu.selected()).is_equal(&"options")


func test_a_screen_keeps_a_key_from_repeating_the_bag_its_pockets() -> void:
	_world.bag.add(&"potion")
	var bag := _world.screens.open(&"bag", {"pocket": &"items"}) as WgBagScreen
	_hold("ui_right")
	var turned := bag.pocket
	_world.dialogue.repeat_keys(1.0)
	_world.dialogue.repeat_keys(1.0)
	assert_that(bag.pocket).is_equal(turned)


func test_a_screen_may_pace_a_held_key_its_own_way_the_others_at_the_config_s() -> void:
	_world.screens.register(&"paced", "res://tests/support/paced_screen.tscn")
	var paced := _world.screens.open(&"paced")
	var taken: Array[String] = paced.get("taken")
	_hold("ui_down")
	_world.dialogue.repeat_keys(0.19)
	assert_int(taken.size()).is_equal(1)
	_world.dialogue.repeat_keys(0.02)
	assert_int(taken.size()).is_equal(2)
	_world.dialogue.repeat_keys(0.05)
	assert_int(taken.size()).is_equal(3)
	Input.action_release("ui_down")
	_hold("ui_up")
	_world.dialogue.repeat_keys(0.3)
	assert_int(taken.size()).is_equal(4)
	_world.dialogue.repeat_keys(0.06)
	_world.dialogue.repeat_keys(0.08)
	assert_array(taken).is_equal(["down", "down", "down", "up", "up"])


func test_the_config_says_which_keys_repeat_and_refuses_what_it_cannot_use() -> void:
	_world.sandbox.write_json(
		"config/dialogue.json",
		{
			"repeating": ["up", "jump"],
			"repeat_delay": -1,
			"repeat_interval": 0,
			"colors": ["#ff0000", "red-ish", 3]
		}
	)
	var config := _world.dialogue.config()
	assert_array(config.repeating).is_equal(["up"])
	# Numbered colors: one that is not a color, white.
	assert_array(config.colors).is_equal(["#ff0000", "#ffffff", "#ffffff"])
	assert_float(config.repeat_delay).is_equal(0.35)
	assert_float(config.repeat_interval).is_equal(0.11)
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"WARN dialogue.json: repeating: unknown key 'jump'",
				"WARN dialogue.json: repeat_delay cannot be negative, got -1.0; using 0.35",
				"WARN dialogue.json: repeat_interval must be positive, got 0.0; using 0.11",
				'WARN dialogue.json: colors: "red-ish" is not a color; white in its place',
				"WARN dialogue.json: colors: 3.0 is not a color; white in its place",
			]
		)
	)
	var menu := _menu()
	_hold("ui_down")
	_world.dialogue.repeat_keys(1.0)
	assert_that(menu.selected()).is_equal(&"options")
