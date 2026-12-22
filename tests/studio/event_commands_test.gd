extends GdUnitTestSuite

# RPG Maker's commands of a Studio event written as the engine's (feature 10
# quater), those of lot 13: the timer, items, encounters, a button input,
# the player's transparency, the menu and the save screen.

const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")

var _events := StudioEvents.new("")


func before_test() -> void:
	_events = StudioEvents.new("")


func _built(code: int, parameters: Array) -> WgEventCommand:
	var made := _events.build_commands([{"code": code, "indent": 0, "parameters": parameters}])
	return made[0]


func test_control_timer_starts_on_its_seconds_or_stops() -> void:
	var started := _built(124, [0, 95]) as WgEventTimer
	assert_array([started.start, started.seconds]).is_equal([true, 95])
	var stopped := _built(124, [1, 95]) as WgEventTimer
	assert_array([stopped.start, stopped.seconds]).is_equal([false, 0])
	assert_dict(_events.raw_counts).is_empty()


func test_change_items_gives_or_takes_its_item_by_number_an_amount_or_a_variable() -> void:
	var given := _built(126, [4, 0, 0, 3]) as WgEventChangeItems
	assert_array([given.item, given.take, given.by_variable, given.amount]).is_equal(
		[&"item_4", false, false, 3]
	)
	var taken := _built(126, [17, 1, 1, 9]) as WgEventChangeItems
	assert_array([taken.item, taken.take, taken.by_variable, taken.variable]).is_equal(
		[&"item_17", true, true, 9]
	)


func test_change_encounter_forbids_on_0_and_allows_on_1() -> void:
	assert_bool((_built(136, [0]) as WgEventEncounters).allowed).is_false()
	assert_bool((_built(136, [1]) as WgEventEncounters).allowed).is_true()


func test_button_input_listens_to_studio_s_buttons_by_their_numbers() -> void:
	var asked := _built(105, [7]) as WgEventButtonInput
	assert_int(asked.variable).is_equal(7)
	(
		assert_dict(asked.buttons)
		. is_equal(
			{
				&"ui_accept": 13,
				&"ui_cancel": 12,
				&"ui_focus_next": 14,
				&"ui_focus_prev": 15,
				&"button_l": 17,
				&"button_r": 18,
				&"ui_up": 8,
				&"ui_down": 2,
				&"ui_left": 4,
				&"ui_right": 6,
				&"button_l2": 16,
				&"button_r2": 25,
			}
		)
	)
	assert_array(asked.buttons.keys().slice(0, 2)).is_equal([&"ui_accept", &"ui_cancel"])


func test_the_transparent_flag_the_menu_and_the_save_screen_are_the_engine_s() -> void:
	assert_bool((_built(208, [0]) as WgEventPlayerTransparent).on).is_true()
	assert_bool((_built(208, [1]) as WgEventPlayerTransparent).on).is_false()
	assert_object(_built(351, [])).is_instanceof(WgEventOpenMenu)
	assert_object(_built(352, [])).is_instanceof(WgEventOpenSave)
	assert_dict(_events.raw_counts).is_empty()


func test_game_over_stays_raw_counted() -> void:
	assert_int((_built(353, []) as WgEventRaw).code).is_equal(353)
	assert_dict(_events.raw_counts).is_equal({"Game Over": 1})
