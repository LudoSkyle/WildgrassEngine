extends GdUnitTestSuite

# Studio's words the Cycling Road's forced bike reads (feature 22): Studio's
# keys, the message box shown, the player's appearance set, a sheet shown by
# a route's step.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioKeys := preload("res://addons/wildgrass/studio/studio_keys.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	for action: StringName in [&"ui_up", &"ui_cancel", &"ui_accept", &"ui_focus_next"]:
		Input.action_release(action)
	_world.root.free()
	_world.cleanup()


func test_studio_s_buttons_read_on_their_actions_as_studio_s_keys_give_them() -> void:
	var keys := func() -> Array:
		return [
			_world.holds('input.press(&"UP")', null),
			_world.holds('input.press(&"DOWN")', null),
			_world.holds('input.press(&"B")', null),
			_world.holds('input.press(&"A")', null),
		]
	assert_array(keys.call()).is_equal([false, false, false, false])
	Input.action_press(&"ui_up")
	assert_bool(_world.holds('input.trigger(&"UP")', null)).is_true()
	assert_array(keys.call()).is_equal([true, false, false, false])
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(_world.holds('input.trigger(&"UP")', null)).is_false()
	assert_bool(_world.holds('input.press(&"UP")', null)).is_true()
	Input.action_release(&"ui_up")
	Input.action_press(&"ui_cancel")
	Input.action_press(&"ui_accept")
	assert_array(keys.call()).is_equal([false, false, true, true])
	assert_bool(_world.holds('input.press(&"b")', null)).is_true()
	Input.action_release(&"ui_cancel")
	assert_bool(_world.holds('input.press(&"A") and not input.press(&"B")', null)).is_true()
	Input.action_press(&"ui_focus_next")
	assert_bool(_world.holds('input.press(&"X") and not input.press(&"Y")', null)).is_true()
	# START, SELECT, L3, R3 and HOME on their own actions, once Studio's keys
	# are in the input map.
	var done := StudioKeys.add_to_input_map()
	Input.action_press(&"button_start")
	(
		assert_bool(_world.holds('input.press(&"START") and not input.press(&"SELECT")', null))
		. is_true()
	)
	Input.action_release(&"button_start")
	for button: String in ["select", "l3", "r3", "home"]:
		Input.action_press("button_" + button)
		assert_bool(_world.holds('input.press(&"%s")' % button.to_upper(), null)).is_true()
		Input.action_release("button_" + button)
	StudioKeys.remove(done)
	# A name that is no button: never held, said once.
	assert_bool(_world.holds('input.press(&"Z") or input.trigger(&"Z")', null)).is_false()
	assert_array(_world.logged_lines("not handled yet: Studio's button Z")).has_size(1)


func test_message_window_showing_while_a_message_s_box_is_open() -> void:
	assert_bool(_world.holds("game_temp.message_window_showing", null)).is_false()
	_world.dialogue.say("Hi.")
	assert_bool(_world.holds("game_temp.message_window_showing", null)).is_true()
	_world.dialogue.close()
	assert_bool(_world.holds("game_temp.message_window_showing", null)).is_false()


## Sheets of the game's characters: `names`, each a blank 64 × 64.
func _sheets(names: Array[String]) -> void:
	var folder := _world.sandbox.root + "graphics/characters/"
	DirAccess.make_dir_recursive_absolute(folder)
	for name in names:
		Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(folder + name + ".png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")


func test_charset_base_is_the_player_s_appearance_set_none_on_another() -> void:
	_sheets(["player_m_walk"])
	var event := _world.event_at(Vector2i(2, 3), 4)
	assert_bool(_world.holds('gp.charset_base == ""', event)).is_true()
	await _world.run_script('gp.set_appearance_set("player")', event)
	assert_bool(_world.holds('gp.charset_base == "player"', event)).is_true()
	assert_bool(_world.holds('ge(4).charset_base == ""', event)).is_true()


func test_set_appearance_of_the_player_s_own_look_changes_nothing_another_sheet_shown() -> void:
	_sheets(
		["player_m_walk", "player_m_cycle_roll", "player_f_cycle_stop", "rival_m_walk", "biker"]
	)
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script('gp.set_appearance_set("player")', event)
	var player := _world.player
	var routes := _world.events.routes
	routes.run_step_script(
		player,
		'set_appearance("%s_%s_cycle_roll" % [gp.charset_base, "f" if gs(Sw.Gender) else "m"])'
	)
	routes.run_step_script(player, 'set_appearance("player_f_cycle_stop")')
	assert_bool(_world.player_look.graphic_set).is_false()
	# Another look's sheet is shown as any other.
	routes.run_step_script(player, 'set_appearance("rival_m_walk")')
	assert_bool(_world.player_look.graphic_set).is_true()
	routes.run_step_script(player, 'set_appearance("biker")')
	assert_bool(_world.player_look.graphic_set).is_true()
	assert_vector(_world.player_look.graphic.get_size()).is_equal(Vector2(64, 64))
	# On an event, as a route's Change Graphic; an empty name hides it.
	event.facing = Vector2i.LEFT
	routes.run_step_script(event, 'set_appearance("biker")')
	var sprite := event.get_node("Sprite") as WgCharacterSprite
	assert_object(sprite.sheet).is_not_null()
	assert_that(event.facing).is_equal(Vector2i.LEFT)
	routes.run_step_script(event, 'set_appearance("")')
	assert_object(sprite.sheet).is_null()
