extends GdUnitTestSuite

# Disable (design 39, batch 1): its target's last move tried refused for
# 4 turns, or "But it failed!".

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started wild battle: the player's plainmon knowing Disable and Tackle,
## faster, against one knowing `foe_moves`.
func _battle(foe_moves: Array = [&"tackle"]) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"disable", &"tackle"])],
		[_world.make(&"plainmon", foe_moves)],
		1
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	return battle


## A turn: the player's move `slot` chosen.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return World.keys(events)


func test_disable_refuses_its_target_s_last_move_tried_and_fails_if_none() -> void:
	var battle := _battle()
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.used", "wg.battle.failed"])
	assert_object(foe.effect(&"disable")).is_null()
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.disabled.wild", "wg.battle.is_disabled.wild"])
	assert_str(foe.effect(&"disable").get(&"move_id")).is_equal("tackle")
	assert_array(battle.usable_moves(foe)).is_empty()


func test_disable_reads_a_move_that_failed_and_fails_on_a_target_already_disabled() -> void:
	var battle := _battle([&"tackle", &"growl"])
	var foe: WgBattler = battle.sides[1][0]
	foe.remember(_world.moves.find(&"growl"), 0, false)
	assert_array(_turn(battle)).contains(["wg.battle.disabled.wild"])
	assert_str(foe.effect(&"disable").get(&"move_id")).is_equal("growl")
	foe.remember(_world.moves.find(&"tackle"), battle.turn, true)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.disabled.wild"])
	assert_str(foe.effect(&"disable").get(&"move_id")).is_equal("growl")


func test_disable_fails_on_a_last_move_its_target_does_not_know_struggle_among_them() -> void:
	var battle := _battle([&"growl"])
	var foe: WgBattler = battle.sides[1][0]
	for last: WgMove in [battle.struggle(), _world.moves.find(&"water_gun")]:
		foe.history.clear()
		foe.remember(last, 0, true)
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.failed"])
		assert_object(foe.effect(&"disable")).is_null()
