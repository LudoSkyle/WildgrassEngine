extends GdUnitTestSuite

# A Safari battle on Studio's battle screen (feature 53): its buttons, the
# X button's word, the box between its messages; its pictures and words
# from a Studio project.

const World := preload("res://tests/support/battle_screen_world.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const StudioBattleConfig := preload("res://addons/wildgrass/studio/studio_battle_config.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const StudioBattleTexts := preload("res://addons/wildgrass/studio/studio_battle_texts.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)
	var ball := WgItem.new()
	ball.id = &"safari_ball"
	ball.kind = &"ball"
	ball.name = "Safari Ball"
	ball.battle_usable = true
	_world.items.register(ball)
	_world.bag.add(&"safari_ball", 5)


func after_test() -> void:
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


## Studio's screen on a wild battle's menu, a Safari one or not.
func _on_the_menu(safari := true) -> WgStudioBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var setup := WgBattleSetup.wild(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	setup.safari = safari
	var battle := _world.battles.create(setup)
	battle.seed_all(1)
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	_until(screen, &"menu")
	return screen


func _until(screen: WgBattleScreen, phase: StringName) -> void:
	for _step in 400:
		if screen.phase == phase:
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(phase)


## The sheet each button is cut from.
func _sheet(screen: WgStudioBattleScreen, index: int) -> Texture2D:
	return (
		((screen.get_node(screen.menu_labels[index]) as TextureRect).texture as AtlasTexture).atlas
	)


func _picture(picture_name: String) -> Texture2D:
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	return Look.picture(look, look.interface_folder, picture_name)


func test_the_buttons_are_the_safari_s_in_the_game_s_language() -> void:
	var screen := _on_the_menu()
	for index in 4:
		assert_object(_sheet(screen, index)).is_same(_picture("battle/actions_safari_en"))
		var cell := (screen.get_node(screen.menu_labels[index]) as TextureRect).texture
		assert_that((cell as AtlasTexture).region).is_equal(Rect2(72 * index, 0, 72, 27))
	screen.close()
	TranslationServer.set_locale("fr")
	assert_object(_sheet(_on_the_menu(), 1)).is_same(_picture("battle/actions_safari_fr"))


func test_any_other_battle_keeps_its_own() -> void:
	assert_object(_sheet(_on_the_menu(false), 0)).is_same(_picture("battle/actions_en"))


func test_the_x_button_says_the_ball_s_name() -> void:
	var screen := _on_the_menu()
	var word := screen.get_node(screen.menu).get_node(^"ButtonX/Word") as Label
	assert_str(word.text).is_equal("Safari Ball")


func test_the_box_goes_between_its_messages_once_the_wild_pokemon_is_there() -> void:
	var screen := _on_the_menu()
	assert_bool(screen._box_goes()).is_true()
	assert_object(screen._shown[0]).is_null()


func test_the_party_s_balls_show_as_it_chooses_and_go_once_it_has() -> void:
	var hurt := _world.make(&"plainmon", [&"tackle"], 30)
	hurt.hp = 0
	_world.add_party([hurt])
	var screen := _on_the_menu()
	var own := screen.get_node(^"PartyBalls/Own") as TextureRect
	var pictures := ["battle/ball_dead", "battle/ball_normal", "battle/ball_null"]
	for at in 3:
		var shown := own.get_child(at) as TextureRect
		assert_object(shown.texture).is_same(_picture(pictures[at]))
	assert_float(own.position.x).is_equal(0.0)
	_world.press("ui_right")
	_world.press("ui_accept")
	for _step in 4:
		screen.advance(0.1)
	assert_float(own.position.x).is_equal(-own.size.x)


func test_the_bait_is_thrown_and_the_pokemon_answers() -> void:
	var screen := _on_the_menu()
	screen.said.connect(func(text: String) -> void: _world.heard.append(text))
	screen.battle.safari.flee_stage = 6
	_world.press("ui_right")
	_world.press("ui_accept")
	for _step in 400:
		if screen.battle.is_over():
			break
		screen.advance(0.1)
	assert_str(screen.battle.result).is_equal("foe_fled")
	assert_str(_world.heard[0]).is_equal("You throw a bait at the wild Flamon!")


func test_a_studio_project_s_pictures_and_battle_mode_are_the_config_s() -> void:
	var graphics := _world.paths.resolve(&"graphics", "")
	assert_dict(StudioBattleConfig.safari(_world.paths)).is_equal(
		{
			"bait_picture": graphics + "ball/ball_s1.png",
			"mud_picture": graphics + "ball/ball_s2.png",
			"mode_variable": "variable_50",
			"mode_number": 5
		}
	)


func test_the_balls_left_line_takes_the_count() -> void:
	assert_dict(StudioBattleTexts.values()["wg.battle.safari.balls_left"]).is_equal(
		{"BALLS": "count"}
	)
