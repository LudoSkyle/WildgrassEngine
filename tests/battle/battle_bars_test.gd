extends GdUnitTestSuite

# The bars on the battle screen as the reference's shows them with its move
# animations off (feature 33, step 8): the foes' while the player chooses,
# the player's hidden, Y showing them; all gone once a move went through;
# one back when its Pokémon's HP changes or its experience grows. A
# double's box over the player's: double_screen_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_foe_s_bar_while_choosing_all_gone_after_a_move_one_back_with_its_hp() -> void:
	_world.add_party([_world.make(&"plainmon", [&"water_gun"], 50)])
	_world.species.find(&"flamon").forms[0].base_experience = 100
	var seen := {}
	var ended := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		var bars := func() -> Array: return [screen._bar(0).visible, screen._bar(1).visible]
		screen.said.connect(
			func(text: String) -> void:
				if not seen.has(text):
					seen[text] = bars.call()
		)
		screen.picked.connect(
			func(_index: int) -> void:
				if screen.phase != &"menu" or seen.has("menu"):
					return
				seen["menu"] = bars.call()
				var box := screen.get_node(screen.box) as CanvasItem
				# Y: the menu's box goes, the player's bar shows; Y again: back.
				_world.press("ui_focus_prev")
				seen["y"] = [box.visible] + bars.call()
				_world.press("ui_focus_prev")
				seen["y again"] = [box.visible] + bars.call()
		)
		# Once the foe fell, the player's bar shows as its experience grows.
		screen.ticked.connect(
			func(_seconds: float) -> void:
				if seen.has("The wild Flamon fainted!") and screen._bar(0).visible:
					ended.append(true)
		)
	var inputs: Array[String] = []
	for _at in 20:
		inputs.append("ui_accept")
	_world.inputs.assign(inputs)
	var foe := _world.make(&"flamon", [&"splash"], 50)
	assert_str(await _world.play(_world.wild(foe))).is_equal("won")
	# Choosing: the foe's bar, not the player's.
	assert_array(seen["menu"]).is_equal([false, true])
	assert_array(seen["y"]).is_equal([false, true, true])
	assert_array(seen["y again"]).is_equal([true, false, true])
	# The foe's Splash, first, went through: both gone as Plainmon's move
	# starts; its HP fell: the foe's bar shows.
	assert_array(seen["But nothing happened!"]).is_equal([false, true])
	assert_array(seen["Plainmon used Water Gun!"]).is_equal([false, false])
	assert_array(seen["It's super effective on the wild Flamon!"]).is_equal([false, true])
	# The experience gained: the player's bar back while its gauge fills.
	assert_bool(ended.is_empty()).is_false()


func test_a_bar_writes_the_game_s_words() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.start()
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var bar := screen._bar(0)
	bar.show_battler(battle.active(0, 0))
	assert_str((bar.get_node(bar.level_label) as Label).text).is_equal("Lv. 50")


func test_a_level_gained_shows_its_hp_then_not_as_it_is_once_the_turn_is_over() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.start()
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var own := battle.active(0, 0)
	screen._shown[0] = own
	screen._bar(0).show_battler(own)
	# Its level gained at 150 HP; the logic went on: hit later in the turn.
	var event := WgBattleEvent.of(&"level", own)
	event.from = 50
	event.to = 51
	event.values = {"before": [], "after": [], "hp": 150}
	own.hp = 120
	var playing := func() -> void: await screen._level(event)
	playing.call()
	assert_int(screen._bar(0).level).is_equal(51)
	assert_int(screen._bar(0).hp).is_equal(150)
