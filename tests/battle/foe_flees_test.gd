extends GdUnitTestSuite

# A wild foe that runs away (feature 33, `WgBattleSetup.foe_flees`), as the
# reference's roaming Pokémon: it runs as soon as nothing holds it in, after
# the moves of priority above −7, by speed against those of −7; the battle
# ends `foe_fled`. Held, it thinks at level 3.

const World := preload("res://tests/support/battle_world.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world._move(&"last_word", &"normal", WgMove.Category.PHYSICAL, 40, {"priority": -7})


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _battle(own_level: int, foe_level: int, seed := 1, kind := &"wild") -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"tackle", &"last_word"], own_level)],
		[_world.make(&"flamon", [&"tackle"], foe_level)],
		seed,
		kind
	)
	battle.setup.foe_flees = true
	battle.start()
	return battle


func test_a_foe_that_runs_away_flees_after_the_player_s_move_the_battle_over() -> void:
	# Faster, it still waits for Tackle, of priority 0.
	var battle := _battle(10, 90)
	battle.choose(WgBattleChoice.use(0))
	var keys := World.keys(battle.play_turn())
	assert_array(keys).is_equal(["wg.battle.used", "wg.battle.fled.wild"])
	assert_str(battle.result).is_equal("foe_fled")
	assert_bool(battle.is_over()).is_true()
	assert_int(battle.active(1).hp).is_less(battle.active(1).max_hp)


func test_against_a_move_of_priority_minus_7_the_faster_goes_first() -> void:
	var slower := _battle(30, 40)
	slower.choose(WgBattleChoice.use(1))
	assert_array(World.keys(slower.play_turn())).is_equal(["wg.battle.fled.wild"])
	var faster := _battle(40, 30)
	faster.choose(WgBattleChoice.use(1))
	assert_array(World.keys(faster.play_turn())).is_equal(["wg.battle.used", "wg.battle.fled.wild"])
	assert_str(faster.result).is_equal("foe_fled")


func test_held_it_fights_thinking_at_level_3_and_does_not_run_once_held() -> void:
	var battle := _battle(50, 50)
	var foe := battle.active(1)
	assert_int(BattleAi.level_of(battle, foe)).is_equal(BattleAi.FLEEING_LEVEL)
	assert_str(BattleAi.choose(battle, foe).kind).is_equal("run")
	foe.add_effect(Held.new(battle.active(0)))
	assert_str(BattleAi.choose(battle, foe).kind).is_equal("move")
	# Held by the time its turn comes: nothing said, the battle goes on.
	var said := battle.events.size()
	BattleAi.run_away(battle, foe)
	assert_int(battle.events.size()).is_equal(said)
	assert_bool(battle.is_over()).is_false()


func test_only_a_wild_foe_runs_and_only_when_its_battle_says_so() -> void:
	var trainer := _battle(50, 50, 1, &"trainer")
	assert_str(BattleAi.choose(trainer, trainer.active(1)).kind).is_equal("move")
	BattleAi.run_away(trainer, trainer.active(1))
	assert_bool(trainer.is_over()).is_false()
	var wild := _battle(50, 50)
	BattleAi.run_away(wild, wild.active(0))
	assert_bool(wild.is_over()).is_false()
	wild.setup.foe_flees = false
	assert_int(BattleAi.level_of(wild, wild.active(1))).is_equal(0)
	assert_str(BattleAi.choose(wild, wild.active(1)).kind).is_equal("move")
	BattleAi.run_away(wild, wild.active(1))
	assert_bool(wild.is_over()).is_false()
