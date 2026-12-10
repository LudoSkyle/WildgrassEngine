extends GdUnitTestSuite

# Studio's party balls on its battle screen (feature 33, step 9): each
# side's window and six balls as the reference's, sliding in with the
# battle's first words and at each choice, out once chosen.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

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


## The screen opened on a battle of a fine Plainmon, a poisoned one and a
## fainted one against a Flamon; a trainer's if `trainer`.
func _opened(trainer := false) -> WgBattleScreen:
	var party := [
		_world.make(&"plainmon", [&"tackle"], 30),
		_world.make(&"plainmon", [&"tackle"], 30),
		_world.make(&"plainmon", [&"tackle"], 30)
	]
	party[1].status = &"poison"
	party[2].hp = 0
	_world.add_party(party)
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	if trainer:
		battle.setup.trainers.append(WgTrainer.new())
	return _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen


func _window(screen: WgBattleScreen, side: String) -> TextureRect:
	return screen.get_node(^"PartyBalls").get_node(side) as TextureRect


func test_the_player_s_come_with_the_first_words_in_a_wild_battle_too_and_go_once_chosen() -> void:
	var screen := _opened()
	var own := _window(screen, "Own")
	var foe := _window(screen, "Foe")
	assert_object(own.texture).is_same(_picture("battle/ball_win_actor"))
	assert_int(screen.get_node(^"PartyBalls").get_index()).is_less(
		screen._node(screen.box).get_index()
	)
	# From the left edge, a whole pixel at a time; none of the engine's
	# circles.
	assert_object(screen.get_node(^"PartyBalls").get_node_or_null(^"Circles")).is_null()
	assert_float(own.position.x).is_equal(-93.0)
	assert_float(foe.position.x).is_equal(320.0)
	screen.advance(0.1)
	assert_that(own.position).is_equal(Vector2(-46, 173))
	screen.advance(0.1)
	assert_that(own.position).is_equal(Vector2(0, 173))
	# Choosing as they are in: they stay.
	ScreenTrainer.balls(screen, true)
	screen.advance(0.05)
	assert_float(own.position.x).is_equal(0.0)
	# A wild foe's never.
	assert_float(foe.position.x).is_equal(320.0)
	var balls := own.get_children().map(
		func(ball: TextureRect) -> Array: return [ball.position, ball.texture]
	)
	(
		assert_array(balls)
		. is_equal(
			[
				[Vector2(3, -3), _picture("battle/ball_normal")],
				[Vector2(17, -3), _picture("battle/ball_sick")],
				[Vector2(31, -3), _picture("battle/ball_dead")],
				[Vector2(45, -3), _picture("battle/ball_null")],
				[Vector2(59, -3), _picture("battle/ball_null")],
				[Vector2(73, -3), _picture("battle/ball_null")],
			]
		)
	)
	# Chosen: out the way it came.
	ScreenTrainer.balls(screen, false)
	screen.advance(0.1)
	assert_float(own.position.x).is_equal(-46.0)
	screen.advance(0.1)
	assert_float(own.position.x).is_equal(-93.0)
	# Choosing again: in again, its balls as they are now.
	screen.battle.sides[0][0].status = &"burn"
	ScreenTrainer.balls(screen, true)
	screen.advance(0.2)
	assert_float(own.position.x).is_equal(0.0)
	assert_object((own.get_child(0) as TextureRect).texture).is_same(_picture("battle/ball_sick"))
	assert_float(foe.position.x).is_equal(320.0)


func test_a_trainer_s_come_from_the_right_with_the_player_s() -> void:
	var screen := _opened(true)
	var foe := _window(screen, "Foe")
	assert_object(foe.texture).is_same(_picture("battle/ball_win_enemy"))
	assert_float(foe.position.x).is_equal(320.0)
	screen.advance(0.1)
	assert_that(foe.position).is_equal(Vector2(273, 48))
	screen.advance(0.1)
	assert_that(foe.position).is_equal(Vector2(227, 48))
	assert_that((foe.get_child(1) as TextureRect).position).is_equal(Vector2(21, -3))
	assert_object((foe.get_child(0) as TextureRect).texture).is_same(_picture("battle/ball_normal"))
	ScreenTrainer.balls(screen, false)
	screen.advance(0.2)
	assert_float(foe.position.x).is_equal(320.0)
