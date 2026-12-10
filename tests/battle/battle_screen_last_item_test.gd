extends GdUnitTestSuite

# The last item used on the battle screen (feature 33, step 9), as the
# reference's X on the menu: shown over the player's bars, used again or
# taken away; the buzzer without one.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## An X Attack in the bag, `count` of it, the last used.
func _x_attack(count: int) -> WgItem:
	var item := WgItem.new()
	item.id = &"x_attack"
	item.kind = &"stat_boost"
	item.name = "X Attack"
	item.description = "Raises the Attack."
	item.battle_usable = true
	item.data = {"stat": &"attack"}
	item.icon = ImageTexture.create_from_image(Image.create(24, 24, false, Image.FORMAT_RGBA8))
	_world.items.register(item)
	if count > 0:
		_world.bag.add(item.id, count)
	_world.bag.set_last_battle_item(item.id)
	return item


## The screen on the menu of Plainmon; without `panel`, the scene's last
## item's panel taken away.
func _on_the_menu(panel := true) -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	var shown := screen.get_node(screen.last_item) as Control
	if not panel:
		shown.free()
	screen.run()
	if panel:
		# Unseen as the battle begins.
		screen.advance(0.05)
		assert_bool(shown.visible).is_false()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	_world.fake_audio.played.clear()
	return screen


func _written(screen: WgBattleScreen) -> Array:
	var panel := screen.get_node(screen.last_item)
	return ["Name", "Count", "Text"].map(
		func(part: String) -> String: return (panel.get_node(part) as Label).text
	)


func test_its_key_on_the_menu_shows_the_last_item_over_the_player_s_bars() -> void:
	var item := _x_attack(4)
	var screen := _on_the_menu()
	var panel := screen.get_node(screen.last_item) as Control
	assert_int(panel.get_index()).is_greater(screen._node(screen.box).get_index())
	var own_bar := screen._bar(0)
	assert_bool(own_bar.visible).is_false()
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"last_item")
	assert_array(_world.fake_audio.played).is_equal(["play confirm"])
	assert_bool(screen._node(screen.box).visible).is_false()
	assert_bool(own_bar.visible).is_true()
	assert_array(_written(screen)).is_equal(["X Attack", "4", "Raises the Attack."])
	assert_object((panel.get_node(^"Icon") as TextureRect).texture).is_same(item.icon)
	# It fades in in 0.1 s, the keys waiting for it.
	screen.advance(0.05)
	assert_float(panel.modulate.a).is_equal_approx(0.5, 0.001)
	_world.press("ui_cancel")
	_world.press("ui_accept")
	assert_str(screen.phase).is_equal(&"last_item")
	assert_array(_world.fake_audio.played).is_equal(["play confirm"])
	screen.advance(0.05)
	_world.press("ui_cancel")
	assert_str(screen.phase).is_equal(&"menu")
	assert_array(_world.fake_audio.played).is_equal(["play confirm", "play cancel"])
	assert_bool(screen._node(screen.box).visible).is_true()
	assert_bool(own_bar.visible).is_false()
	# It fades out in 0.1 s, the menu waiting for it.
	screen.advance(0.05)
	assert_float(panel.modulate.a).is_equal_approx(0.5, 0.001)
	_world.press("ui_accept")
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"menu")
	screen.advance(0.05)
	assert_bool(panel.visible).is_false()
	assert_int(_world.bag.count(&"x_attack")).is_equal(4)


func test_confirm_or_its_key_again_uses_it_on_the_pokemon_choosing() -> void:
	_x_attack(2)
	var screen := _on_the_menu()
	var own: WgBattler = screen.battle.sides[0][0]
	for key: String in ["ui_accept", "ui_focus_next"]:
		_world.press("ui_focus_next")
		screen.advance(0.1)
		_world.fake_audio.played.clear()
		_world.press(key)
		assert_array(_world.fake_audio.played).is_equal(["play confirm"])
		for _step in 400:
			screen.advance(0.1)
			if screen.phase == &"menu":
				break
		assert_str(screen.phase).is_equal(&"menu")
	assert_int(_world.bag.count(&"x_attack")).is_equal(0)
	assert_int(own.stages[&"attack"]).is_equal(2)
	# None left: the buzzer.
	_world.fake_audio.played.clear()
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"menu")
	assert_array(_world.fake_audio.played).is_equal(["play buzzer"])


func test_none_kept_no_panel_or_the_bars_shown_its_key_does_nothing() -> void:
	var screen := _on_the_menu()
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"menu")
	assert_array(_world.fake_audio.played).is_equal(["play buzzer"])
	_x_attack(1)
	# The player's bars shown: Confirm takes them away.
	_world.press(screen.battle.config.bars_action)
	_world.fake_audio.played.clear()
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"menu")
	assert_array(_world.fake_audio.played).is_empty()
	_world.root.free()
	_world.cleanup()
	_world = World.new(self)
	_x_attack(1)
	screen = _on_the_menu(false)
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"menu")
	assert_array(_world.fake_audio.played).is_equal(["play buzzer"])
	screen.battle.config.description_action = ""
	_world.fake_audio.played.clear()
	_world.press("ui_focus_next")
	assert_array(_world.fake_audio.played).is_empty()


func test_in_a_double_it_goes_on_the_pokemon_choosing() -> void:
	_x_attack(1)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	_world.add_party([_world.make(&"aquamon", [&"tackle"], 30)])
	var foes := [_world.make(&"flamon", [&"tackle"], 5), _world.make(&"birdmon", [&"tackle"], 5)]
	var battle := _world.battle(_world.party.all(), foes)
	battle.setup.double = true
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	# The first's Tackle on the first foe, then the second's turn.
	for key: String in ["ui_accept", "ui_accept", "ui_accept"]:
		_world.press(key)
		screen.advance(0.1)
	assert_object(screen._choosing).is_same(battle.sides[0][1])
	_world.press("ui_focus_next")
	screen.advance(0.1)
	_world.press("ui_accept")
	for _step in 400:
		screen.advance(0.1)
		if screen.phase == &"menu":
			break
	var attack := func(own: WgBattler) -> int: return own.stages[&"attack"]
	assert_array(battle.sides[0].slice(0, 2).map(attack)).is_equal([0, 1])
