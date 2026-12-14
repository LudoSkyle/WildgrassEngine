extends GdUnitTestSuite

# A battle message's speaker in Studio's look (feature 33): the reference's
# name window, Studio's `message` skin at the message window's left above
# it, the name in font 0 and its shadow.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)
	Image.create(48, 48, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "skins/message.png"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _choosing() -> WgStudioBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	return screen


func test_a_speaker_s_name_window_is_the_reference_s_above_the_message_window() -> void:
	var screen := _choosing()
	var line := WgBattleEvent.message("[speaker=Palbolsky]Listen!")
	line.what = &"held"
	var playing := func() -> void: await screen._play([line])
	playing.call()
	for _step in 5:
		screen.advance(0.1)
	var window := screen.get_node(screen.speaker) as PanelContainer
	var written := screen.get_node(screen.speaker_name) as Label
	assert_bool(window.visible).is_true()
	assert_object(window.position).is_equal(WgStudioBattleScreen.SPEAKER_AT)
	assert_str(window.theme_type_variation).is_equal("StudioName")
	assert_object(window.get_theme_stylebox(&"panel")).is_instanceof(StyleBoxTexture)
	assert_object(written.label_settings).is_null()
	assert_float(written.custom_minimum_size.y).is_equal(16.0)
	assert_int(written.vertical_alignment).is_equal(VERTICAL_ALIGNMENT_CENTER)
	assert_str(written.text).is_equal("Palbolsky")
	assert_str((written.get_node(^"Shadow10") as Label).text).is_equal("Palbolsky")
	assert_str((screen.get_node(screen.message) as Label).text).is_equal("Listen!")
	_world.press("ui_accept")
	screen.advance(0.1)
	assert_bool(window.visible).is_false()
