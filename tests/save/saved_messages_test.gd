extends GdUnitTestSuite

# The save's `messages` part (feature 21): the lists' messages where and as
# they were, as the reference's system keeps its text options and its skin;
# their font until changed is not kept.

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _file(slot: int) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(slot)))


func _show_as(place: String, frame: bool, style: String, font: String) -> void:
	var events := _world.events
	events.message_place = place
	events.message_frame = frame
	events.message_style = style
	events.message_font = font


func _messages() -> Array:
	var events := _world.events
	return [events.message_place, events.message_frame, events.message_style]


func test_a_game_loaded_shows_its_messages_where_and_as_saved_but_not_its_font() -> void:
	_show_as("top", false, "m_22", "5")
	_world.save.write(1)
	assert_that(_file(1)["parts"]["messages"]).is_equal(
		{"place": "top", "frame": false, "style": "m_22"}
	)
	_world.save.new_game(2)
	assert_array(_messages()).is_equal(["bottom", true, ""])
	_show_as("middle", true, "m_3", "5")
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_array(_messages()).is_equal(["top", false, "m_22"])
	assert_str(_world.events.message_font).is_empty()
	assert_that(_world.events.message_options()).is_equal({"place": "top", "style": "transparent"})


func test_a_save_without_them_or_with_a_place_not_known_gives_the_bottom() -> void:
	_show_as("top", false, "m_22", "")
	_world.sandbox.write_json("saves/saves/game-1.json", {"format": 1, "parts": {}})
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_array(_messages()).is_equal(["bottom", true, ""])
	(
		_world
		. sandbox
		. write_json(
			"saves/saves/game-2.json",
			{"format": 1, "parts": {"messages": {"place": "left", "style": "m_4"}}},
		)
	)
	assert_bool(await _world.save.load_game(2)).is_true()
	assert_array(_messages()).is_equal(["bottom", true, "m_4"])


func test_a_new_game_or_a_reset_puts_them_back_at_the_bottom_with_the_player_s_frame() -> void:
	_show_as("top", false, "m_22", "")
	_world.save.new_game(1)
	assert_array(_messages()).is_equal(["bottom", true, ""])
	_show_as("middle", false, "m_3", "")
	_world.save.reset()
	assert_array(_messages()).is_equal(["bottom", true, ""])
