extends GdUnitTestSuite

# A rotation battle on the battle screen, the engine's look (feature 46):
# each side's three at the triple's places, those at the back darker, their
# compact bars; a rotation sliding the three along the ring; the names of
# the three above the moves, the keys and the pointer going through them, a
# move chosen from another's moves a rotation. The logic:
# rotation_battle_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")
const ScreenRotation := preload("res://addons/wildgrass/battle/battle_screen_rotation.gd")
const BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Plainmon (Tackle), Leafmon (Tackle, Splash) and Birdmon (Splash) against
## Amy's Flamon, Aquamon and Icemon, in rotation; the screen on the menu.
func _on_the_menu() -> WgBattleScreen:
	(
		_world
		. add_party(
			[
				_world.make(&"plainmon", [&"tackle"], 30),
				_world.make(&"leafmon", [&"tackle", &"splash"], 30),
				_world.make(&"birdmon", [&"splash"], 30),
			]
		)
	)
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
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	screen.run()
	_until(screen, &"menu")
	return screen


func _until(screen: WgBattleScreen, phase: StringName) -> void:
	for _step in 600:
		if screen.phase == phase:
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(phase)


static func _species(screen: WgBattleScreen, slots: Array) -> Array[String]:
	var found: Array[String] = []
	for slot: int in slots:
		var battler := screen._shown[slot]
		found.append(String(battler.pokemon.species) if battler != null else "")
	return found


func test_each_side_s_three_stand_at_the_triple_s_places_the_back_darker() -> void:
	var screen := _on_the_menu()
	var anchors := screen.triple_anchors
	assert_array(_species(screen, [0, 2, 4])).is_equal(["plainmon", "leafmon", "birdmon"])
	assert_array(_species(screen, [1, 3, 5])).is_equal(["flamon", "aquamon", "icemon"])
	# The front in the middle; the player's left on the left, the foe's on
	# the right, as each trainer sees them.
	var at := [anchors[2], anchors[0], anchors[4], anchors[3], anchors[5], anchors[1]]
	for slot in 6:
		var picture := screen._picture([0, 2, 4, 1, 3, 5][slot])
		assert_bool(picture.visible).is_true()
		assert_vector(picture.position).is_equal(at[slot])
	for slot: int in [0, 1]:
		assert_object(screen._picture(slot).self_modulate).is_equal(Color.WHITE)
	for slot: int in [2, 3, 4, 5]:
		assert_object(screen._picture(slot).self_modulate).is_equal(screen.rotation_back_tint)
		assert_object(screen._bar(slot).modulate).is_equal(screen.rotation_back_tint)
	assert_vector(screen._bar(2).position).is_equal(screen.triple_bars[0])
	assert_vector(screen._bar(0).size).is_equal(WgBattleBar.COMPACT)
	assert_bool(screen._box_goes()).is_true()


func test_a_rotation_slides_the_three_along_the_ring() -> void:
	var screen := _on_the_menu()
	var plain := screen._shown[0]
	var leaf := screen._shown[2]
	var event := WgBattleEvent.of(&"rotate", leaf)
	event.what = &"left"
	event.values = {"gone": plain}
	var events: Array[WgBattleEvent] = [event]
	var done := [false]
	var playing := func() -> void:
		await screen._play(events)
		done[0] = true
	playing.call()
	screen.advance(ScreenRotation.SLIDE / 2.0)
	# Halfway, Leafmon between the left and the middle.
	var halfway := screen._picture(2).position
	assert_vector(halfway).is_equal(screen.triple_anchors[0].lerp(screen.triple_anchors[2], 0.5))
	for _step in 10:
		screen.advance(0.1)
	assert_bool(done[0]).is_true()
	assert_array(_species(screen, [0, 2, 4])).is_equal(["leafmon", "birdmon", "plainmon"])
	assert_vector(screen._picture(0).position).is_equal(screen.triple_anchors[2])
	assert_object(screen._picture(0).self_modulate).is_equal(Color.WHITE)
	assert_object(screen._picture(4).self_modulate).is_equal(screen.rotation_back_tint)
	assert_object(screen._bar(0).battler).is_same(leaf)


func _texts(screen: WgBattleScreen, paths: Array[NodePath]) -> Array[String]:
	var found: Array[String] = []
	for path in paths:
		found.append((screen.get_node(path) as Label).text)
	return found


## FIGHT chosen: the moves shown.
func _fight(screen: WgBattleScreen) -> void:
	_world.press("ui_accept")
	_until(screen, &"moves")


func test_the_names_of_the_three_show_above_the_moves_the_front_s_lit() -> void:
	var screen := _on_the_menu()
	_fight(screen)
	assert_bool((screen.get_node(screen.rotation_row) as CanvasItem).visible).is_true()
	assert_array(_texts(screen, screen.rotation_labels)).is_equal(
		["Leafmon", "Plainmon", "Birdmon"]
	)
	var lit := screen.get_node(screen.rotation_labels[1]) as CanvasItem
	assert_object(lit.modulate).is_equal(Color.WHITE)
	var dim := screen.get_node(screen.rotation_labels[0]) as CanvasItem
	assert_object(dim.modulate).is_equal(screen.unreachable)


func test_left_past_the_moves_shows_the_left_one_s_and_its_move_is_a_rotation() -> void:
	var screen := _on_the_menu()
	_fight(screen)
	var leaf := screen._shown[2]
	_world.press("ui_left")
	assert_object(screen._choosing).is_same(leaf)
	assert_str((screen.get_node(screen.move_labels[1]) as Label).text).is_equal("Splash")
	var lit := screen.get_node(screen.rotation_labels[0]) as CanvasItem
	assert_object(lit.modulate).is_equal(Color.WHITE)
	_world.press("ui_accept")
	for _step in 200:
		screen.advance(0.1)
		if screen.battle.turn >= 1:
			break
	assert_object(screen.battle.active(0)).is_same(leaf)


func test_right_past_the_last_move_goes_round_to_the_right_one_then_the_left_one() -> void:
	var screen := _on_the_menu()
	_fight(screen)
	_world.press("ui_right")
	assert_object(screen._choosing).is_same(screen._shown[4])
	_world.press("ui_right")
	assert_object(screen._choosing).is_same(screen._shown[2])


func test_a_click_on_a_name_shows_its_moves_and_cancel_brings_the_front_s_back() -> void:
	var screen := _on_the_menu()
	_fight(screen)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	(screen.get_node(screen.rotation_labels[2]) as Control).gui_input.emit(click)
	assert_object(screen._choosing).is_same(screen._shown[4])
	_world.press("ui_cancel")
	_until(screen, &"menu")
	assert_bool((screen.get_node(screen.rotation_row) as CanvasItem).visible).is_false()
	_fight(screen)
	assert_object(screen._choosing).is_same(screen._shown[0])
	var lit := screen.get_node(screen.rotation_labels[1]) as CanvasItem
	assert_object(lit.modulate).is_equal(Color.WHITE)


func test_out_of_a_rotation_battle_no_names_show_above_the_moves() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"splash"], 5)])
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	screen.run()
	_until(screen, &"menu")
	_fight(screen)
	assert_bool((screen.get_node(screen.rotation_row) as CanvasItem).visible).is_false()
	_world.press("ui_left")
	assert_object(screen._choosing).is_same(screen._shown[0])


func test_lost_amy_s_three_go_back_at_the_end_the_player_s_staying() -> void:
	var screen := _on_the_menu()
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
	var screen := _on_the_menu()
	for foe: WgBattler in screen.battle.sides[1]:
		foe.hp = 0
	_world.fake_audio.played.clear()
	BattleTrainer.finish(screen.battle, &"won")
	await screen._play(screen.battle._take_events())
	assert_int(_world.fake_audio.played.count("play recall")).is_equal(0)
	for slot: int in [0, 2, 4]:
		assert_bool(screen._picture(slot).visible).override_failure_message(str(slot)).is_true()
		assert_object(screen._shown[slot]).is_not_null()


func test_four_moves_left_and_right_leave_the_grid_only_past_its_columns() -> void:
	var screen := _on_the_menu()
	var three := screen.battle.ring(0)
	var front := three[0]
	for id: StringName in [&"splash", &"pound", &"quick_attack"]:
		front.moves.append(WgMoveSlot.of(id, 10))
	_fight(screen)
	# [move, key, the one whose moves show after, the move then]
	var cases := [
		[0, "ui_left", 1, -1],
		[2, "ui_left", 1, -1],
		[1, "ui_left", 0, 0],
		[3, "ui_left", 0, 2],
		[1, "ui_right", 2, -1],
		[3, "ui_right", 2, -1],
		[0, "ui_right", 0, 1],
		[2, "ui_right", 0, 3],
	]
	for case: Array in cases:
		screen._choosing = front
		screen._ring_at = 0
		screen._move_at = case[0]
		_world.press(case[1])
		assert_object(screen._choosing).override_failure_message(str(case)).is_same(three[case[2]])
		if case[3] >= 0:
			assert_int(screen._move_at).override_failure_message(str(case)).is_equal(case[3])
