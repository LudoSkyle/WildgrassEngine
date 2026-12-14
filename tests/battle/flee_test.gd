extends GdUnitTestSuite

# Running away (feature 33), as the reference's: refused in a trainer's
# battle or when not allowed; always with a Ghost or when faster (stages not
# counted); else `rand(256) < A × 32 / (B / 4) + 30 × tries`.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _battle(own: WgPokemon, foe: WgPokemon, seed := 1, kind := &"wild") -> WgBattle:
	var battle := _world.battle([own], [foe], seed, kind)
	battle.start()
	return battle


func test_the_faster_always_gets_away_and_its_stages_do_not_count() -> void:
	# 122 against 120: the formula alone would give 130 of 256.
	for seed in 40:
		var battle := _battle(
			_world.make(&"plainmon", [&"tackle"], 51), _world.make(&"flamon"), seed
		)
		battle.sides[0][0].stages[&"speed"] = -6
		# The escape's sound, then its words.
		assert_array(World.said(battle.choose(WgBattleChoice.run()))).is_equal(
			["sound escape", "wg.battle.got_away"]
		)
		assert_str(battle.result).is_equal("fled")
		assert_bool(battle.is_over()).is_true()
		assert_str(battle.needs()["kind"]).is_equal("none")


func test_after_enough_tries_the_slower_always_gets_away() -> void:
	# Level 25: speed 62. 62 × 32 / 30 = 66 of 256, + 30 a try: past 255 at 7.
	for seed in 40:
		var battle := _battle(
			_world.make(&"plainmon", [&"growl"], 25), _world.make(&"flamon", [&"growl"]), seed
		)
		battle.flee_tries = 7
		battle.choose(WgBattleChoice.run())
		assert_str(battle.result).is_equal("fled")


func test_a_ghost_always_gets_away() -> void:
	var battle := _battle(
		_world.make(&"spookmon", [&"tackle"], 5), _world.make(&"flamon", [&"tackle"], 100)
	)
	assert_array(World.keys(battle.choose(WgBattleChoice.run()))).is_equal(["wg.battle.got_away"])


func test_at_the_same_speed_one_in_two_then_more_each_try() -> void:
	# 120 × 32 / (120 / 4) = 128 of 256, then 158, 188…
	var first := 0
	var second := 0
	for seed in 400:
		var battle := _battle(_world.make(&"plainmon"), _world.make(&"flamon"), seed)
		battle.choose(WgBattleChoice.run())
		if battle.is_over():
			first += 1
			continue
		assert_int(battle.flee_tries).is_equal(1)
		battle.play_turn()
		battle.choose(WgBattleChoice.run())
		if battle.is_over():
			second += 1
	# 200 of 400, then 158 / 256 of the 200 left: 123.
	assert_int(first).is_between(170, 230)
	assert_int(second).is_between(95, 150)


func test_a_failed_escape_leaves_the_turn_to_the_foe() -> void:
	var battle := _battle(
		_world.make(&"plainmon", [&"tackle"], 5), _world.make(&"flamon", [&"tackle"], 100)
	)
	assert_array(World.keys(battle.choose(WgBattleChoice.run()))).is_equal(["wg.battle.no_escape"])
	assert_bool(battle.has_chosen()).is_true()
	var keys := World.keys(battle.play_turn())
	assert_array(keys).contains(["wg.battle.used.wild"])
	assert_array(keys).not_contains(["wg.battle.used"])
	assert_bool(battle.has_chosen()).is_false()


func test_the_tries_count_again_once_the_player_attacks() -> void:
	var battle := _battle(
		_world.make(&"plainmon", [&"growl"], 5), _world.make(&"flamon", [&"growl"], 100)
	)
	battle.choose(WgBattleChoice.run())
	battle.play_turn()
	battle.choose(WgBattleChoice.run())
	battle.play_turn()
	assert_int(battle.flee_tries).is_equal(2)
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(battle.flee_tries).is_equal(0)


func test_no_running_from_a_trainer_nor_when_not_allowed() -> void:
	var battle := _battle(
		_world.make(&"plainmon", [&"tackle"], 100), _world.make(&"flamon"), 1, &"trainer"
	)
	assert_array(World.keys(battle.choose(WgBattleChoice.run()))).is_equal(["wg.battle.no_running"])
	assert_bool(battle.has_chosen()).is_false()
	assert_bool(battle.is_over()).is_false()
	var held := _battle(_world.make(&"spookmon", [&"tackle"], 100), _world.make(&"flamon"))
	held.setup.can_flee = false
	assert_array(World.keys(held.choose(WgBattleChoice.run()))).is_equal(
		["wg.battle.cannot_escape"]
	)
	assert_bool(held.has_chosen()).is_false()
