extends GdUnitTestSuite

# Studio's quests' banner (design 43): the window style in the player's
# message frame, Studio's colours; pictures made by the test.

const World := preload("res://tests/support/walking_world.gd")
const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var skins := _world.sandbox.root + "skins/"
	DirAccess.make_dir_recursive_absolute(skins)
	for skin: String in ["message", "m_3"]:
		Image.create(24, 24, false, Image.FORMAT_RGBA8).save_png(skins + skin + ".png")
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(skins + "_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json", {"skins_folder": skins, "frames": [{"skin": "message", "name": "X"}]}
	)
	_world.sandbox.write_json("config/quest_banner.json", {"style": "window"})
	_world.screens.set_scene(
		&"quest_banner", "res://addons/wildgrass/studio/look/studio_quest_banner.tscn"
	)
	for id: StringName in [&"bell", &"race", &"tower"]:
		var quest := WgQuest.new()
		quest.id = id
		quest.name = "The %s" % id
		var objective := WgQuestObjective.new()
		objective.kind = &"custom"
		quest.objectives = [objective]
		_world.quests.register(quest)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _banner() -> WgStudioQuestBanner:
	var banner := _world.services.quest_informer.banner as WgStudioQuestBanner
	banner.set_process(false)
	return banner


func _window() -> Control:
	return _banner().get_child(0) as Control


func _red(written: Label) -> int:
	return roundi(written.get_theme_color(&"font_color").r * 32.0)


func test_a_window_of_the_player_s_frame_the_words_in_colour_13_the_name_in_0() -> void:
	_world.map()
	_world.quests.start(&"bell")
	var window := _window() as Panel
	var box := window.get_theme_stylebox(&"panel") as StyleBoxTexture
	assert_object(box.texture).is_same(_Look.skin(_look(), "message"))
	var words := window.get_node("Words") as Label
	var named := window.get_node("Name") as Label
	assert_array([words.text, named.text]).is_equal(
		[_world.texts.label("wg.quests.window_started"), "The bell"]
	)
	assert_array([_red(words), _red(named)]).is_equal([13, 0])
	# No font here: no ink, so 160 wide, each row centred across it, 16
	# pixels a row.
	assert_vector(window.size).is_equal(Vector2(160, 40))
	assert_array([words.position.x, named.position.x]).is_equal([80.0, 80.0])
	assert_float(named.position.y - words.position.y).is_equal(16.0)
	assert_float(window.position.x).is_equal(roundf((_banner().size.x - 160) / 2.0))


func test_in_a_frame_with_a_message_kit_its_window_takes_the_skin_the_kit_names() -> void:
	_look().message_kits = {"kit": {"windows": "m_3"}}
	_world.dialogue.style = "kit"
	_world.map()
	_world.quests.start(&"bell")
	var box := _window().get_theme_stylebox(&"panel") as StyleBoxTexture
	assert_object(box.texture).is_same(_Look.skin(_look(), "m_3"))


func test_finished_in_colour_13_failed_in_12_in_the_frame_picked() -> void:
	_world.dialogue.style = "m_3"
	_world.map()
	_world.quests.start(&"bell")
	_world.quests.add(&"bell", 0)
	_world.quests.start(&"race")
	_world.quests.fail(&"race")
	var told: Array = []
	for _shown in 4:
		var window := _window() as Panel
		var box := window.get_theme_stylebox(&"panel") as StyleBoxTexture
		assert_object(box.texture).is_same(_Look.skin(_look(), "m_3"))
		var words := window.get_node("Words") as Label
		told.append([words.text, _red(words)])
		for _tick in 180:
			_banner().advance(WgQuestBanner.TICK)
	(
		assert_array(told)
		. is_equal(
			[
				[_world.texts.label("wg.quests.window_started"), 13],
				[_world.texts.label("wg.quests.window_finished"), 13],
				[_world.texts.label("wg.quests.window_started"), 13],
				[_world.texts.label("wg.quests.window_failed"), 12],
			]
		)
	)


func test_in_the_lines_style_the_reference_s_banner() -> void:
	_world.sandbox.write_json("config/quest_banner.json", {"style": "lines"})
	_world.map()
	_world.quests.start(&"bell")
	var line := _banner().get_child(0)
	assert_str((line.get_child(1) as Label).text).is_equal(_world.texts.label("wg.quests.started"))
	assert_object(line.get_node_or_null("Words")).is_null()
