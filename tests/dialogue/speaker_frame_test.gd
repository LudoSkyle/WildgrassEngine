extends GdUnitTestSuite

# The speaker's window: the frame the player picked, unless one is given.

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A theme with a speaker's window in each of `styles`.
static func _theme(styles: Array[String]) -> Theme:
	var theme := Theme.new()
	for style in styles:
		var type := StringName("MessageSpeaker_" + style)
		theme.set_type_variation(type, &"PanelContainer")
		theme.set_stylebox(&"panel", type, StyleBoxFlat.new())
	return theme


## Alix says a line with `options`; the variation of the name's window.
func _named(options := {}) -> String:
	var dialogue := _world.dialogue
	dialogue.say("Hi.", options.merged({"speaker": "Alix"}))
	var box := dialogue.box
	box.set_process(false)
	box.theme = _theme(["gold", "plain"])
	box._dress()
	var worn := String((box.get_node("Speaker") as Control).theme_type_variation)
	dialogue.close()
	return worn


func test_the_speaker_s_window_follows_the_player_s_frame_a_message_s_own_wins() -> void:
	_world.dialogue.style = "gold"
	assert_str(_named()).is_equal("MessageSpeaker_gold")
	# The message's own frame is not the name's.
	assert_str(_named({"style": "sign"})).is_equal("MessageSpeaker_gold")
	assert_str(_named({"speaker_style": "plain"})).is_equal("MessageSpeaker_plain")
	assert_str(_named()).is_equal("MessageSpeaker_gold")


func test_a_frame_the_theme_has_no_speaker_s_window_for_leaves_the_scene_s() -> void:
	var scene := _named()
	assert_str(scene).not_contains("MessageSpeaker_")
	_world.dialogue.style = "dark"
	assert_str(_named()).is_equal(scene)
	# One a message gives is worn all the same: a box may dress it itself.
	assert_str(_named({"speaker_style": "own"})).is_equal("MessageSpeaker_own")


func test_the_config_s_frame_wins_over_the_player_s() -> void:
	_world.sandbox.write_json("config/dialogue.json", {"speaker_style": "plain"})
	_world.dialogue.style = "gold"
	assert_str(_named()).is_equal("MessageSpeaker_plain")
	assert_str(_named({"speaker_style": "gold"})).is_equal("MessageSpeaker_gold")
