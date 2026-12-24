extends "res://tests/support/ability_suite.gd"

# The abilities by generation (feature 54): each in the generations around
# its change.

const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Generation := preload("res://tests/support/generation.gd")


## A battle by the rules of `generation`.
func _by(generation: int, own: Array, foe: Array, kind := &"wild") -> WgBattle:
	Generation.follow(_world, generation)
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.active(0).stages[&"speed"] = 6
	return battle


## The words and banners as the player's `index` comes in.
func _come(battle: WgBattle, index: int) -> Array[String]:
	battle.events.clear()
	battle._switch(battle.active(0), battle.sides[0][index])
	return _told(battle.events)


func test_snow_warning_brings_snow_in_the_ninth() -> void:
	for case: Array in [[0, "hail"], [4, "hail"], [8, "hail"], [9, "snow"]]:
		var battle := _by(case[0], [_mon(&"snow_warning")], [_mon()])
		assert_str(battle.weather.name).is_equal(case[1])
	var sun := _by(9, [_mon(&"drought")], [_mon()])
	assert_str(sun.weather.name).is_equal("sunny")


func test_protean_and_libero_act_once_each_time_they_come_in_in_the_ninth() -> void:
	for ability: StringName in [&"protean", &"libero"]:
		for case: Array in [[0, false], [8, false], [9, true]]:
			var battle := _by(
				case[0], [_mon(ability, [&"tackle", &"water_gun", &"ember"]), _mon()], [_mon()]
			)
			var own := battle.active(0)
			# Of the move's type alone already: not counted.
			assert_array(_turn(battle)).not_contains(["wg.battle.protean"])
			assert_array(_turn(battle, 1)).contains(["wg.battle.protean"])
			var said := _turn(battle, 2)
			assert_bool("wg.battle.protean" in said).is_equal(not case[1])
			assert_array(own.types).is_equal([&"water"] if case[1] else [&"fire"])
			_come(battle, 1)
			_come(battle, 0)
			assert_array(_turn(battle, 2)).contains(["wg.battle.protean"])


func test_battle_bond_raises_three_stats_once_a_battle_in_the_ninth() -> void:
	for case: Array in [[0, false], [8, false], [9, true]]:
		var battle := _by(
			case[0],
			[_mon(&"battle_bond", [&"tackle"], &"schoolmon"), _mon()],
			[_mon(), _mon(), _mon()],
			&"trainer"
		)
		var own := battle.active(0)
		own.stages[&"speed"] = 5
		battle.active(1).hp = 1
		var said := _turn(battle)
		assert_int(said.count("ability 0 battle_bond")).is_equal(1)
		assert_int(own.form).is_equal(0 if case[1] else 1)
		var after := [own.stages[&"attack"], own.stages[&"special_attack"], own.stages[&"speed"]]
		assert_array(after).is_equal([1, 1, 6] if case[1] else [0, 0, 5])
		assert_int(own.stages[&"defense"]).is_equal(0)
		# Never again, once it left and came back.
		_come(battle, 1)
		_come(battle, 0)
		battle.active(1).hp = 1
		assert_array(_turn(battle)).not_contains(["ability 0 battle_bond"])


func test_battle_bond_in_the_ninth_needs_its_own_knock_out_and_a_battle_going_on() -> void:
	var battle := _by(9, [_mon(&"battle_bond", [&"tackle"])], [_mon()])
	var own := battle.active(0)
	var foe := battle.active(1)
	var bond := BattleField.ability_of(battle, own)
	bond.on_post_damage_death(battle, foe, 10, foe, null)
	bond.on_post_damage_death(battle, own, 10, own, null)
	foe.hp = 0
	bond.on_post_damage_death(battle, foe, 10, own, null)
	assert_int(own.stages[&"attack"]).is_equal(0)
	assert_array(own.abilities_used).is_empty()


func test_the_sword_and_the_shield_act_each_time_in_the_eighth() -> void:
	var stats := {&"intrepid_sword": &"attack", &"dauntless_shield": &"defense"}
	for ability: StringName in stats:
		for case: Array in [[0, 0], [7, 0], [8, 1], [9, 0]]:
			var battle := _by(case[0], [_mon(ability), _mon()], [_mon()])
			var own := battle.active(0)
			assert_int(own.stages[stats[ability]]).is_equal(1)
			_come(battle, 1)
			_come(battle, 0)
			assert_int(own.stages[stats[ability]]).is_equal(case[1])
	# Supersweet Syrup stays once a battle.
	var syrup := _by(8, [_mon(&"supersweet_syrup"), _mon()], [_mon()])
	_come(syrup, 1)
	assert_array(_come(syrup, 0)).not_contains(["ability 0 supersweet_syrup"])


func test_transistor_is_stronger_in_the_eighth() -> void:
	for case: Array in [[0, 1.3], [7, 1.3], [8, 1.5], [9, 1.3]]:
		var battle := _by(case[0], [_mon(&"transistor")], [_mon()])
		var own := battle.active(0)
		var shock := _world.moves.find(&"thunder_shock")
		assert_float(_power(battle, own, battle.active(1), shock)).is_equal(case[1])
		own.ability = &"steelworker"
		var head := _world.moves.find(&"iron_head")
		assert_float(_power(battle, own, battle.active(1), head)).is_equal(1.5)


func test_disguise_costs_nothing_in_the_seventh() -> void:
	for case: Array in [[0, true], [7, false], [8, true], [9, true]]:
		var battle := _by(
			case[0], [_mon(&"", [&"tackle"])], [_mon(&"disguise", [&"splash"], &"schoolmon")]
		)
		var foe := battle.active(1)
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.disguise"])
		assert_int(foe.form).is_equal(1)
		assert_int(foe.max_hp - foe.hp).is_equal(foe.max_hp / 8 if case[1] else 0)


func test_moody_leaves_accuracy_and_evasion_out_from_the_eighth() -> void:
	for case: Array in [[0, true], [4, true], [7, true], [8, false], [9, false]]:
		var battle := _by(case[0], [_mon(&"moody")], [_mon()])
		var own := battle.active(0)
		var moody := BattleField.ability_of(battle, own)
		var moved := {}
		for draw in 60:
			for stat in WgBattler.STAGED:
				own.stages[stat] = 0
			moody.on_end_turn_event(battle)
			for stat in WgBattler.STAGED:
				if own.stages[stat] != 0:
					moved[stat] = true
		assert_int(moved.size()).is_equal(7 if case[1] else 5)
		assert_bool(moved.has(&"accuracy") and moved.has(&"evasion")).is_equal(case[1])


func test_intimidate_frightens_four_abilities_up_to_the_seventh() -> void:
	for ability: StringName in [&"inner_focus", &"oblivious", &"own_tempo", &"scrappy"]:
		for case: Array in [[0, 0], [4, -1], [7, -1], [8, 0], [9, 0]]:
			var battle := _by(case[0], [_mon(&"intimidate")], [_mon(ability)])
			assert_int(battle.active(1).stages[&"attack"]).is_equal(case[1])
	var dog := _by(4, [_mon(&"intimidate")], [_mon(&"guard_dog")])
	assert_int(dog.active(1).stages[&"attack"]).is_equal(1)


func test_rattled_gains_speed_from_intimidate_from_the_eighth() -> void:
	for case: Array in [[0, 1], [5, 0], [7, 0], [8, 1], [9, 1]]:
		var battle := _by(case[0], [_mon(&"intimidate")], [_mon(&"rattled")])
		assert_int(battle.active(1).stages[&"attack"]).is_equal(-1)
		assert_int(battle.active(1).stages[&"speed"]).is_equal(case[1])


func test_gale_wings_acts_at_any_hp_in_the_sixth() -> void:
	for case: Array in [[0, 0], [6, 1], [7, 0], [9, 0]]:
		var battle := _by(case[0], [_mon(&"gale_wings")], [_mon()])
		var own := battle.active(0)
		var wing := _world.moves.find(&"wing_attack")
		assert_int(BattleField.priority_of(battle, own, wing)).is_equal(1)
		own.hp = 1
		assert_int(BattleField.priority_of(battle, own, wing)).is_equal(case[1])
		var tackle := _world.moves.find(&"tackle")
		assert_int(BattleField.priority_of(battle, own, tackle)).is_equal(0)


func test_prankster_reaches_a_dark_type_up_to_the_sixth() -> void:
	for case: Array in [[0, true], [4, false], [6, false], [7, true], [9, true]]:
		var battle := _by(case[0], [_mon(&"prankster", [&"growl"])], [_mon()])
		battle.active(1).types.assign([&"dark"])
		var said := _turn(battle)
		assert_bool("wg.battle.no_effect.wild" in said).is_equal(case[1])
		assert_int(battle.active(1).stages[&"attack"]).is_equal(0 if case[1] else -1)


func test_parental_bond_s_second_blow_is_half_as_hard_in_the_sixth() -> void:
	for case: Array in [[0, 0.25], [6, 0.5], [7, 0.25], [9, 0.25]]:
		var battle := _by(case[0], [_mon(&"parental_bond", [&"tackle"])], [_mon()])
		var foe := battle.active(1)
		foe.max_hp = 999
		foe.hp = 999
		var events := battle.choose(WgBattleChoice.use(0))
		events.append_array(battle.play_turn())
		var lost: Array[int] = []
		for event in events:
			if event.kind == &"hp" and event.battler == foe:
				lost.append(event.from - event.to)
		assert_int(lost.size()).is_equal(2)
		assert_float(float(lost[1]) / lost[0]).is_equal_approx(case[1], 0.06)
