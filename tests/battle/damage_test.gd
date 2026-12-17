extends GdUnitTestSuite

# A move's damage (feature 33), the reference's formula and its rounding at
# each step. Every Pokémon here is level 50 with every stat at 120; a move
# of 40 power without bonus does 19 at a random factor of 100 %:
# 50 × 2 / 5 + 2 = 22; × 40 = 880; × 120 / 50 = 2112; / 120 = 17; + 2 = 19.

const World := preload("res://tests/support/battle_world.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _pair(user: StringName, target: StringName) -> WgBattle:
	return _world.battle([_world.make(user)], [_world.make(target)])


func _damage(battle: WgBattle, move: StringName, critical := false) -> int:
	return BattleFormulas.damage(
		battle, battle.sides[0][0], battle.sides[1][0], _world.moves.find(move), critical
	)


func test_a_plain_hit_follows_the_formula_and_the_random_factor() -> void:
	var battle := _pair(&"flamon", &"plainmon")
	assert_int(_damage(battle, &"tackle")).is_equal(19)
	battle.config.random_max = 85
	battle.config.random_min = 85
	# 19 × 85 / 100 = 16.15.
	assert_int(_damage(battle, &"tackle")).is_equal(16)


func test_the_random_factor_is_drawn_from_85_to_100() -> void:
	var battle := _pair(&"flamon", &"plainmon")
	battle.config.random_min = 85
	var seen := {}
	for _try in 400:
		seen[_damage(battle, &"tackle")] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([16, 17, 18, 19])


func test_same_type_hits_half_again_and_types_multiply_one_at_a_time() -> void:
	# A Normal move from a Normal: 19 × 1.5 = 28.
	assert_int(_damage(_pair(&"plainmon", &"flamon"), &"tackle")).is_equal(28)
	# A Fire move from a Fire on Grass: 28 × 2 = 56.
	assert_int(_damage(_pair(&"flamon", &"leafmon"), &"ember")).is_equal(56)
	# On Water then Grass: 19 × 0.5 = 9, × 2 = 18, as the reference rounds
	# each type (both at once would give 19).
	assert_int(_damage(_pair(&"plainmon", &"reedmon"), &"ember")).is_equal(18)
	assert_int(_damage(_pair(&"plainmon", &"bushmon"), &"ember")).is_equal(19)


func test_a_critical_hit_is_half_again_and_ignores_the_stages_against_its_user() -> void:
	var battle := _pair(&"flamon", &"plainmon")
	assert_int(_damage(battle, &"tackle", true)).is_equal(28)
	var user: WgBattler = battle.sides[0][0]
	var target: WgBattler = battle.sides[1][0]
	# Attack −1: 120 × 2/3 = 80, 880 × 80 / 50 = 1408, / 120 = 11, + 2 = 13.
	user.stages[&"attack"] = -1
	assert_int(_damage(battle, &"tackle")).is_equal(13)
	assert_int(_damage(battle, &"tackle", true)).is_equal(28)
	user.stages[&"attack"] = 0
	target.stages[&"defense"] = 1
	assert_int(_damage(battle, &"tackle")).is_equal(13)
	assert_int(_damage(battle, &"tackle", true)).is_equal(28)
	# Its own raised attack counts: 37, then 55.
	target.stages[&"defense"] = 0
	user.stages[&"attack"] = 2
	assert_int(_damage(battle, &"tackle")).is_equal(37)
	assert_int(_damage(battle, &"tackle", true)).is_equal(55)


func test_a_burn_halves_physical_damage_but_with_guts_or_facade() -> void:
	# A Water: a Fire cannot be burnt.
	var battle := _pair(&"aquamon", &"plainmon")
	assert_bool(BattleStatuses.give_status(battle, battle.sides[0][0], &"burn")).is_true()
	# 17 × 0.5 = 8, + 2 = 10.
	assert_int(_damage(battle, &"tackle")).is_equal(10)
	assert_int(_damage(battle, &"facade")).is_equal(19)
	assert_int(_damage(battle, &"thunder_shock")).is_equal(19)
	# Guts: no halving, and its Attack × 1.5.
	battle.sides[0][0].ability = &"guts"
	assert_int(_damage(battle, &"tackle")).is_equal(28)


func test_damage_is_at_most_the_target_s_hp() -> void:
	var battle := _pair(&"flamon", &"plainmon")
	battle.sides[1][0].hp = 5
	assert_int(_damage(battle, &"tackle")).is_equal(5)


func test_the_stages_as_the_reference_counts_them() -> void:
	(
		assert_array(
			[
				BattleFormulas.stage_factor(-6),
				BattleFormulas.stage_factor(-1),
				BattleFormulas.stage_factor(0),
				BattleFormulas.stage_factor(2),
				BattleFormulas.stage_factor(6)
			]
		)
		. is_equal([0.25, 2.0 / 3.0, 1.0, 2.0, 4.0])
	)
	(
		assert_array(
			[
				BattleFormulas.accuracy_factor(-6),
				BattleFormulas.accuracy_factor(-1),
				BattleFormulas.accuracy_factor(3),
				BattleFormulas.accuracy_factor(6)
			]
		)
		. is_equal([1.0 / 3.0, 0.75, 2.0, 3.0])
	)


func test_critical_hits_by_stage() -> void:
	var battle := _pair(&"flamon", &"plainmon")
	var user: WgBattler = battle.sides[0][0]
	var target: WgBattler = battle.sides[1][0]
	var counts := {}
	for move_id: StringName in [&"tackle", &"slash"]:
		var move := _world.moves.find(move_id)
		var count := 0
		for _try in 16000:
			if BattleFormulas.is_critical(battle, user, target, move):
				count += 1
		counts[move_id] = count
	# Stage 1: 1 in 24, 667 of 16 000; stage 2: 1 in 8, 2000.
	assert_int(counts[&"tackle"]).is_between(550, 790)
	assert_int(counts[&"slash"]).is_between(1800, 2200)
	var never := _world.moves.find(&"tackle").duplicate() as WgMove
	never.critical_rate = 0
	var always := _world.moves.find(&"tackle").duplicate() as WgMove
	always.critical_rate = 4
	var said := []
	for _try in 200:
		said.append(
			[
				BattleFormulas.is_critical(battle, user, target, never),
				BattleFormulas.is_critical(battle, user, target, always)
			]
		)
	assert_bool(said.all(func(pair: Array) -> bool: return pair == [false, true])).is_true()


func test_accuracy_and_evasion_are_one_stage_bounded() -> void:
	var battle := _pair(&"flamon", &"plainmon")
	var user: WgBattler = battle.sides[0][0]
	var target: WgBattler = battle.sides[1][0]
	var move := _world.moves.find(&"tackle").duplicate() as WgMove
	move.accuracy = 30
	# +6 and −6 make one stage of +6, bounded: 30 × 3 = 90 %. The reference
	# multiplies them apart: 30 × 3 × 3, always.
	user.stages[&"accuracy"] = 6
	target.stages[&"evasion"] = -6
	var hit := 0
	for _try in 4000:
		if BattleFormulas.hits(battle, BattleFormulas.chance_of_hit(battle, user, target, move)):
			hit += 1
	assert_int(hit).is_between(3500, 3700)
	# A move of 0 accuracy never misses, nor one on its own user.
	move.accuracy = 0
	target.stages[&"evasion"] = 6
	user.stages[&"accuracy"] = -6
	var always := true
	for _try in 200:
		always = (
			always
			and BattleFormulas.hits(
				battle, BattleFormulas.chance_of_hit(battle, user, target, move)
			)
		)
	move.accuracy = 1
	for _try in 200:
		always = (
			always
			and BattleFormulas.hits(battle, BattleFormulas.chance_of_hit(battle, user, user, move))
		)
	assert_bool(always).is_true()


func test_the_config_s_defaults_are_the_main_games_where_the_wikis_agree() -> void:
	var config := WgBattleConfig.new()
	assert_array(config.critical_rates).is_equal([0, 4167, 12500, 50000, 100000])
	assert_array([config.sleep_min, config.sleep_max, config.confusion_chance]).is_equal([2, 4, 33])
	var blows := {}
	for count in config.multi_hit_counts:
		blows[count] = blows.get(count, 0) + 1
	assert_dict(blows).is_equal({2: 7, 3: 7, 4: 3, 5: 3})
	assert_bool(config.fang_apart).is_true()
	assert_float(config.sport_factor).is_equal_approx(1.0 / 3.0, 0.0001)
	assert_float(config.terrain_boost).is_equal(1.3)


func test_no_critical_rates_is_reported_and_the_main_games_used() -> void:
	var own := WgBattleConfig.new()
	own.critical_rates.assign([])
	var config := WgBattleConfig.new()
	assert_int(config.take_from(own, WgBattleConfig.new()).size()).is_equal(1)
	assert_array(config.critical_rates).is_equal([0, 4167, 12500, 50000, 100000])
