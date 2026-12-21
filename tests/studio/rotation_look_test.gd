extends GdUnitTestSuite

# A rotation battle on Studio's look (feature 46): the three above the
# moves on the triple's target bars (`battle/target_bar_*_3v3`), the one
# whose moves show lit, the others as a target out of reach; a rotation
# chosen by the keys or a click and played through.

const World := preload("res://tests/support/battle_screen_world.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Motion := preload("res://addons/wildgrass/studio/look/studio_battle_motion.gd")
const BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const Choices := preload("res://addons/wildgrass/studio/look/studio_battle_choices.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _picture(picture_name: String) -> Texture2D:
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	return Look.picture(look, look.interface_folder, picture_name)


func _until(screen: WgBattleScreen, phase: StringName) -> void:
	for _step in 600:
		if screen.phase == phase:
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(phase)


## Red's Plainmon (knowing `front`), Leafmon and Birdmon (the first
## `count`) against Amy's three, in rotation, the screen opened and run
## until the menu.
func _opened(count := 3, front: Array = [&"tackle"]) -> WgStudioBattleScreen:
	var own := [
		_world.make(&"plainmon", front, 30),
		_world.make(&"leafmon", [&"tackle", &"splash"], 30),
		_world.make(&"birdmon", [&"tackle"], 30),
	]
	_world.add_party(own.slice(0, count))
	var foes := [
		_world.make(&"flamon", [&"splash"], 5),
		_world.make(&"aquamon", [&"splash"], 5),
		_world.make(&"icemon", [&"splash"], 5),
	]
	var battle := _world.battle(_world.party.all(), foes)
	var amy := WgTrainer.new()
	amy.name = "Amy"
	battle.setup.kind = &"trainer"
	battle.setup.rotation = true
	battle.setup.trainers.assign([amy])
	battle.setup.trainer_bags.assign([{}])
	battle.config.critical_rates.assign([0])
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	_until(screen, &"menu")
	return screen


## The moves open, their panel come to its place.
func _moves(screen: WgStudioBattleScreen) -> void:
	_world.press("ui_accept")
	_until(screen, &"moves")
	screen.advance(Motion.SLIDE)


func _bars(screen: WgStudioBattleScreen) -> Array[TextureRect]:
	var found: Array[TextureRect] = []
	for path in screen.rotation_labels:
		found.append(screen.get_node(path) as TextureRect)
	return found


## Each bar's icon: lit (true) or as a target out of reach (false), in
## the row's order.
func _lit(screen: WgStudioBattleScreen) -> Array:
	return _bars(screen).map(func(bar: TextureRect) -> bool: return _alpha(bar) == 1.0)


static func _alpha(bar: TextureRect) -> float:
	return (bar.get_node(^"Icon") as CanvasItem).modulate.a


func test_the_three_show_above_the_moves_on_the_triple_s_target_bars() -> void:
	var screen := _opened()
	assert_bool((screen.get_node(screen.rotation_row) as CanvasItem).visible).is_false()
	_moves(screen)
	assert_bool((screen.get_node(screen.rotation_row) as CanvasItem).visible).is_true()
	var bars := _bars(screen)
	(
		assert_array(bars.map(func(bar: TextureRect) -> Vector2: return bar.global_position))
		. is_equal([Vector2(3, 48), Vector2(108, 48), Vector2(213, 48)])
	)
	var named: Array = bars.map(
		func(bar: TextureRect) -> String: return (bar.get_node(^"Name") as Label).text
	)
	var three: Array = [1, 0, 2].map(
		func(at: int) -> String: return (screen.battle.sides[0][at] as WgBattler).name()
	)
	assert_array(named).is_equal(three)
	for bar in bars:
		assert_object(bar.texture).is_same(_picture("battle/target_bar_player_3v3"))
		assert_that((bar.get_node(^"Icon") as Control).position).is_equal(Vector2(6, 0))
		assert_that((bar.get_node(^"Name") as Control).position).is_equal(Vector2(8, 34))
		assert_bool((bar.get_node(^"Efficiency") as CanvasItem).visible).is_false()
	# The front's moves show: its icon lit, the others' as out of reach.
	assert_array(_lit(screen)).is_equal([false, true, false])
	assert_float(_alpha(bars[0])).is_equal_approx(Choices.UNREACHED, 0.001)
	assert_that(bars[0].size).is_equal(Vector2(104, 72))


func test_left_lights_the_left_one_its_moves_shown_and_the_rotation_played() -> void:
	var screen := _opened()
	var battle := screen.battle
	var leaf: WgBattler = battle.sides[0][1]
	_moves(screen)
	_world.press("ui_left")
	assert_object(screen._choosing).is_same(leaf)
	assert_array(_lit(screen)).is_equal([true, false, false])
	# Leafmon's two moves on their buttons.
	assert_bool((screen.get_node(screen.move_labels[1]) as CanvasItem).visible).is_true()
	_world.press("ui_accept")
	_until(screen, &"menu")
	assert_object(battle.active(0)).is_same(leaf)
	assert_object(screen._shown[0]).is_same(leaf)
	# The moves again: the new front's lit, in the middle.
	_moves(screen)
	assert_array(_lit(screen)).is_equal([false, true, false])
	assert_str((_bars(screen)[1].get_node(^"Name") as Label).text).is_equal(leaf.name())


func test_a_click_on_a_bar_shows_that_one_s_moves() -> void:
	var screen := _opened()
	_moves(screen)
	Mouse.press_on(_bars(screen)[2])
	assert_object(screen._choosing).is_same(screen.battle.sides[0][2])
	assert_array(_lit(screen)).is_equal([false, false, true])


func test_a_place_of_the_ring_with_none_shows_no_bar() -> void:
	var screen := _opened(2)
	_moves(screen)
	var shown: Array = _bars(screen).map(func(bar: TextureRect) -> bool: return bar.visible)
	assert_array(shown).is_equal([true, true, false])


func test_lost_amy_s_three_go_back_at_the_end_the_player_s_staying() -> void:
	var screen := _opened()
	var battle := screen.battle
	_world.fake_audio.played.clear()
	BattleTrainer.finish(battle, &"lost")
	await screen._play(battle._take_events())
	assert_int(_world.fake_audio.played.count("play recall")).is_equal(3)
	for slot: int in [1, 3, 5]:
		assert_bool(screen._picture(slot).visible).override_failure_message(str(slot)).is_false()
		assert_object(screen._shown[slot]).is_null()
	for slot: int in [0, 2, 4]:
		assert_bool(screen._picture(slot).visible).is_true()


func test_won_none_goes_back_at_the_end_the_player_s_three_still_out() -> void:
	var screen := _opened()
	for foe: WgBattler in screen.battle.sides[1]:
		foe.hp = 0
	_world.fake_audio.played.clear()
	BattleTrainer.finish(screen.battle, &"won")
	await screen._play(screen.battle._take_events())
	assert_int(_world.fake_audio.played.count("play recall")).is_equal(0)
	for slot: int in [0, 2, 4]:
		assert_bool(screen._picture(slot).visible).override_failure_message(str(slot)).is_true()
		assert_object(screen._shown[slot]).is_not_null()


func test_left_and_right_turn_the_row_from_every_move_of_the_column() -> void:
	var screen := _opened(3, [&"tackle", &"splash", &"pound", &"quick_attack"])
	var three := screen.battle.ring(0)
	_moves(screen)
	for row in 4:
		for way: Array in [["ui_left", 1], ["ui_right", 2]]:
			screen._move_at = row
			_world.press(way[0])
			assert_object(screen._choosing).override_failure_message("%s %s" % [row, way]).is_same(
				three[way[1]]
			)
			# Back to the front's moves: the other way.
			_world.press("ui_right" if way[0] == "ui_left" else "ui_left")
			assert_object(screen._choosing).is_same(three[0])
	# Up and down stay in the column.
	screen._move_at = 0
	_world.press("ui_down")
	assert_int(screen._move_at).is_equal(1)
	assert_object(screen._choosing).is_same(three[0])
