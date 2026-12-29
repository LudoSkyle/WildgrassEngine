extends GdUnitTestSuite

# The experience by generation (feature 54): who gains, how much, and a
# Pokémon caught.

const World := preload("res://tests/support/battle_world.gd")
const Generation := preload("res://tests/support/generation.gd")
const BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# A level-10 foe gives 1000, over 7.
	var form: WgSpeciesForm = _world.species.find(&"flamon").forms[0]
	form.base_experience = 100
	form.effort.assign({&"attack": 2})
	form.catch_rate = 45


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _holder(species: StringName) -> WgPokemon:
	var made := _world.make(species)
	made.held_item = &"exp_share"
	return made


## A battle of `generation` started against a level-10 Flamon.
func _battle(generation: int, own: Array, kind := &"wild") -> WgBattle:
	Generation.follow(_world, generation)
	var battle := _world.battle(own, [_world.make(&"flamon", [&"splash"], 10)], 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## Each share of the foe's experience: `[species, amount]`.
func _shares(battle: WgBattle) -> Array:
	return BattleExperience.experience_shares(battle, battle.sides[1][0]).map(
		func(share: Array) -> Array: return [share[0].pokemon.species, share[1]]
	)


func _knock_out(battle: WgBattle) -> Array[String]:
	battle.sides[1][0].hp = 1
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	return World.keys(events)


func test_split_among_those_that_met_the_foe_half_to_the_exp_share_s_holders() -> void:
	for generation: int in [4, 5]:
		var battle := _battle(
			generation, [_world.make(&"plainmon"), _world.make(&"aquamon"), _world.make(&"leafmon")]
		)
		# In the bag, the Exp. Share does nothing.
		battle.setup.exp_share = true
		assert_array(_shares(battle)).is_equal([[&"plainmon", 142]])
		battle.setup.exp_share = false
		# Aquamon met it in an earlier turn.
		(battle.sides[0][1] as WgBattler).met.append(battle.sides[1][0])
		assert_array(_shares(battle)).is_equal([[&"plainmon", 71], [&"aquamon", 71]])
		battle = _battle(
			generation, [_world.make(&"plainmon"), _holder(&"aquamon"), _world.make(&"leafmon")]
		)
		assert_array(_shares(battle)).is_equal([[&"plainmon", 71], [&"aquamon", 71]])
		# Two that fought, two holders, one of them both.
		battle = _battle(
			generation, [_holder(&"plainmon"), _world.make(&"aquamon"), _holder(&"leafmon")]
		)
		(battle.sides[0][1] as WgBattler).met.append(battle.sides[1][0])
		assert_array(_shares(battle)).is_equal(
			[[&"plainmon", 70], [&"aquamon", 35], [&"leafmon", 35]]
		)


func test_split_one_at_the_level_limit_takes_its_part() -> void:
	var limit := _world.make(&"mudmon", [&"tackle"], 100)
	var battle := _battle(5, [_world.make(&"plainmon"), limit])
	(battle.sides[0][1] as WgBattler).met.append(battle.sides[1][0])
	assert_array(_shares(battle)).is_equal([[&"plainmon", 71]])


func test_whole_to_each_that_met_it_half_to_the_others_with_the_exp_share_in_the_bag() -> void:
	for generation: int in [6, 7]:
		var battle := _battle(
			generation, [_world.make(&"plainmon"), _world.make(&"aquamon"), _holder(&"leafmon")]
		)
		(battle.sides[0][1] as WgBattler).met.append(battle.sides[1][0])
		assert_array(_shares(battle)).is_equal([[&"plainmon", 142], [&"aquamon", 142]])
		battle.setup.exp_share = true
		assert_array(_shares(battle)).is_equal(
			[[&"plainmon", 142], [&"aquamon", 142], [&"leafmon", 71]]
		)
		# The item's words, from the item.
		var said := _knock_out(battle)
		assert_int(said.count("wg.battle.gained.shared")).is_equal(1)
		assert_array(said).not_contains(["wg.battle.gained.team"])


func test_half_to_the_others_with_no_item_told_in_one_line() -> void:
	for generation: int in [8, 9]:
		var bench := _world.make(&"aquamon")
		var battle := _battle(generation, [_world.make(&"plainmon"), bench])
		assert_array(_shares(battle)).is_equal([[&"plainmon", 142], [&"aquamon", 71]])
		var said := _knock_out(battle)
		assert_int(said.count("wg.battle.gained")).is_equal(1)
		assert_int(said.count("wg.battle.gained.team")).is_equal(1)
		assert_array(said).not_contains(["wg.battle.gained.shared"])
		assert_int(bench.evs[&"attack"]).is_equal(2)


func test_the_evs_go_to_those_that_gain() -> void:
	for case: Array in [[5, 0], [6, 0], [8, 2]]:
		var bench := _world.make(&"aquamon")
		var fighter := _world.make(&"plainmon")
		_knock_out(_battle(case[0], [fighter, bench]))
		assert_array([case[0], fighter.evs[&"attack"], int(bench.evs.get(&"attack", 0))]).is_equal(
			[case[0], 2, case[1]]
		)


func test_the_strict_sharing_s_flag_wins_over_the_generation() -> void:
	var battle := _battle(
		8, [_world.make(&"plainmon"), _world.make(&"aquamon"), _holder(&"leafmon")]
	)
	battle.setup.hard_experience = true
	assert_array(_shares(battle)).is_equal([[&"plainmon", 71], [&"leafmon", 35]])


func test_a_trainer_s_foe_gives_half_more_up_to_the_sixth() -> void:
	for case: Array in [[4, 214], [6, 214], [7, 142], [9, 142]]:
		var battle := _battle(case[0], [_world.make(&"plainmon")], &"trainer")
		assert_array(_shares(battle)).is_equal([[&"plainmon", case[1]]])


func test_a_fond_one_and_one_late_to_evolve_gain_more_from_the_sixth() -> void:
	for case: Array in [[5, 142, 142], [6, 171, 171]]:
		var fond := _world.make(&"plainmon")
		fond.friendship = 201
		assert_int(_shares(_battle(case[0], [fond]))[0][1]).is_equal(case[1])
		var battle := _battle(case[0], [_world.make(&"plainmon")])
		battle.setup.evolves = func(_pokemon: WgPokemon) -> bool: return true
		assert_int(_shares(battle)[0][1]).is_equal(case[2])


func test_the_scaled_formula_by_generation_the_flag_turning_it_on_too() -> void:
	var scaled: Array[bool] = []
	for generation: int in range(4, 10):
		Generation.follow(_world, generation)
		var setup := WgBattleSetup.new()
		_world.battles.experience_rules(setup)
		scaled.append(setup.scaled_experience)
	assert_array(scaled).is_equal([false, true, false, true, true, true])
	Generation.follow(_world, 6)
	_world.battles.config().scaled_experience_flag = "scaled"
	_world.story.set_flag(&"scaled")
	var flagged := WgBattleSetup.new()
	_world.battles.experience_rules(flagged)
	assert_bool(flagged.scaled_experience).is_true()


func test_scaled_each_sharing_divides_by_5() -> void:
	# 1000 × ((2 × 10 + 10) / (10 + 50 + 10)) ^ 2.5 = 120.
	for case: Array in [[5, 12, 12], [7, 24, 0], [8, 24, 12]]:
		var battle := _battle(case[0], [_world.make(&"plainmon"), _holder(&"aquamon")])
		_world.battles.experience_rules(battle.setup)
		var expected := [[&"plainmon", case[1]]]
		if case[2] > 0:
			expected.append([&"aquamon", case[2]])
		assert_array(_shares(battle)).is_equal(expected)


func _give_master_balls() -> void:
	var ball := WgItem.new()
	ball.id = &"master_ball"
	ball.kind = &"ball"
	ball.battle_usable = true
	ball.data = {"catch_rate": 255.0, "always": true}
	_world.items.register(ball)
	_world.bag.add(&"master_ball", 5)


func test_one_caught_gives_from_the_sixth_only() -> void:
	_give_master_balls()
	for case: Array in [[5, 0, 0], [6, 142, 2]]:
		var own := _world.make(&"plainmon")
		var before := own.experience
		var battle := _battle(case[0], [own])
		battle.choose(WgBattleChoice.use_item(&"master_ball"))
		assert_str(battle.result).is_equal("caught")
		assert_array([own.experience - before, int(own.evs.get(&"attack", 0))]).is_equal(
			[case[1], case[2]]
		)


## The `battle_experience` hook, for the foe caught only: 50 to each.
func _fifty_if_caught(shares: Array, battle: WgBattle, foe: WgBattler) -> Array:
	if foe != battle.caught:
		return shares
	return shares.map(func(share: Array) -> Array: return [share[0], 50, false])


func test_the_battle_experience_hook_is_asked_for_one_caught() -> void:
	_give_master_balls()
	_world.hooks.add(&"battle_experience", &"test", _fifty_if_caught)
	var own := _world.make(&"plainmon")
	var before := own.experience
	var battle := _battle(6, [own])
	battle.choose(WgBattleChoice.use_item(&"master_ball"))
	assert_str(battle.result).is_equal("caught")
	assert_int(own.experience - before).is_equal(50)
