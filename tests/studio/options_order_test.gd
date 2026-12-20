extends GdUnitTestSuite

## Studio's options' order as the import writes it (MNU-026, MNU-095).

const StudioProject := preload("res://tests/studio/support/studio_project.gd")


func test_studio_s_order_keeps_a_language_it_names_once_and_none_given_leaves_the_engine_s(
) -> void:
	var given := StudioProject.Studio.options_config({"order": ["language", "volume"]})
	assert_array(given["order"]).is_equal(
		["menu_style", "language", "music_volume", "effects_volume", "cries_volume", "controls"]
	)
	assert_bool(StudioProject.Studio.options_config({}).has("order")).is_false()
	assert_bool(StudioProject.Studio.options_config({"order": "nope"}).has("order")).is_false()


func test_studio_s_order_gets_the_menu_style_after_the_message_frame_else_before_the_language(
) -> void:
	var framed := StudioProject.Studio.options_config(
		{"order": ["message_speed", "message_frame", "battle_style"]}
	)
	assert_array(framed["order"]).is_equal(
		["message_speed", "message_frame", "menu_style", "battle_style", "language", "controls"]
	)
	var unframed := StudioProject.Studio.options_config({"order": ["battle_style"]})
	assert_array(unframed["order"]).is_equal(["battle_style", "menu_style", "language", "controls"])
	var first := StudioProject.Studio.options_config({"order": ["message_frame", "battle_style"]})
	assert_array(first["order"]).is_equal(
		["message_frame", "menu_style", "battle_style", "language", "controls"]
	)
	var named := StudioProject.Studio.options_config(
		{"order": ["menu_style", "message_frame", "language"]}
	)
	assert_array(named["order"]).is_equal(["menu_style", "message_frame", "language", "controls"])
