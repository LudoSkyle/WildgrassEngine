extends GdUnitTestSuite

# The moves of Generations 8 and 9 reading what happened in the turn or the
# battle: Last Respects, Lash Out, Burning Jealousy, Alluring Voice,
# Fishious Rend, Make It Rain (`newer_procedures.gd`).

const Newer := preload("res://tests/support/newer_battle.gd")
const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _newer: Newer


func before_test() -> void:
	_newer = Newer.new(self)


func after_test() -> void:
	_newer.free_all()


func _mon(known: Array = [&"splash"], more := {}) -> WgPokemon:
	return _newer.world.make(&"plainmon", known, 50, more)


# --- Last Respects ------------------------------------------------------------


func test_last_respects_adds_its_power_for_each_time_its_party_fainted() -> void:
	var respects := _newer.move(&"last_respects", &"normal", 50)
	var battle := _newer.battle([_mon([&"last_respects"]), _mon(), _mon()], [_mon(), _mon()])
	var party: Array = battle.sides[0]
	assert_int(Newer.power(battle, respects)).is_equal(50)
	battle.hurt(party[1], party[1].hp)
	battle.hurt(battle.sides[1][1], battle.sides[1][1].hp)
	assert_int(Newer.power(battle, respects)).is_equal(100)
	battle.hurt(party[2], 1)
	assert_int(Newer.power(battle, respects)).is_equal(100)
	# Revived, then fainted again: it counts twice.
	party[1].hp = 5
	battle.hurt(party[1], 5)
	assert_int(Newer.power(battle, respects)).is_equal(150)
	# Another trainer's of its side does not count.
	party[1].trainer_index = 1
	assert_int(Newer.power(battle, respects)).is_equal(50)


func test_last_respects_goes_up_to_101_times_its_power() -> void:
	var respects := _newer.move(&"last_respects", &"normal", 50)
	var battle := _newer.battle([_mon([&"last_respects"]), _mon()], [_mon()])
	for _time in 150:
		(battle.sides[0][1] as WgBattler).damage_taken.append({"ko": true})
	assert_int(Newer.power(battle, respects)).is_equal(50 * 101)


# --- Stats changed this turn --------------------------------------------------


func test_lash_out_doubles_when_a_stat_of_its_user_fell_this_turn() -> void:
	var lash := _newer.move(&"lash_out", &"normal", 75)
	var battle := _newer.duel([&"lash_out"])
	var own: WgBattler = battle.sides[0][0]
	battle.turn = 3
	assert_int(Newer.power(battle, lash)).is_equal(75)
	Statuses.change_stage(battle, own, &"defense", 1)
	assert_int(Newer.power(battle, lash)).is_equal(75)
	Statuses.change_stage(battle, own, &"speed", -1)
	assert_int(Newer.power(battle, lash)).is_equal(150)
	# Another risen since: the fall still counts.
	Statuses.change_stage(battle, own, &"attack", 1)
	assert_int(Newer.power(battle, lash)).is_equal(150)
	battle.turn = 4
	assert_int(Newer.power(battle, lash)).is_equal(75)


func test_a_stage_kept_from_changing_does_not_count() -> void:
	var battle := _newer.duel([&"splash"])
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"attack"] = -6
	own.stages[&"defense"] = 6
	Statuses.change_stage(battle, own, &"attack", -1)
	Statuses.change_stage(battle, own, &"defense", 1)
	assert_int(own.lowered_on).is_equal(-1)
	assert_int(own.raised_on).is_equal(-1)


func test_a_pokemon_leaving_the_field_forgets_its_stats_changed() -> void:
	var battle := _newer.battle([_mon(), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	Statuses.change_stage(battle, own, &"attack", 1)
	Statuses.change_stage(battle, own, &"defense", -1)
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_int(own.lowered_on).is_equal(-1)
	assert_int(own.raised_on).is_equal(-1)


func test_burning_jealousy_and_alluring_voice_touch_only_those_risen_this_turn() -> void:
	for case: Array in [[&"burning_jealousy", &"burn"], [&"alluring_voice", &"confusion"]]:
		var used := _newer.move(case[0], &"normal", 10)
		var battle := _newer.battle([_mon(), _mon()], [_mon(), _mon()], true)
		battle.turn = 2
		var risen: WgBattler = battle.sides[1][0]
		var other: WgBattler = battle.sides[1][1]
		Statuses.change_stage(battle, risen, &"attack", 1)
		# Another fallen since: the rise still counts.
		Statuses.change_stage(battle, risen, &"speed", -1)
		Statuses.change_stage(battle, other, &"speed", -1)
		Newer.play(battle, used, [risen, other])
		assert_bool(_has(risen, case[1])).is_true()
		assert_bool(_has(other, case[1])).is_false()
		assert_int(other.hp).is_less(other.max_hp)


func test_a_rise_of_the_turn_before_does_not_count_nor_one_behind_a_doll() -> void:
	var used := _newer.move(&"burning_jealousy", &"normal", 10)
	var battle := _newer.duel([&"burning_jealousy"])
	var foe: WgBattler = battle.sides[1][0]
	Statuses.change_stage(battle, foe, &"attack", 1)
	battle.turn += 1
	Newer.play(battle, used, [foe])
	assert_bool(_has(foe, &"burn")).is_false()
	Statuses.change_stage(battle, foe, &"attack", 1)
	foe.add_effect(Substitute.new(battle, foe))
	Newer.play(battle, used, [foe])
	assert_bool(_has(foe, &"burn")).is_false()


static func _has(battler: WgBattler, status: StringName) -> bool:
	return battler.status == status or battler.effect(status) != null


# --- Fishious Rend ------------------------------------------------------------


func test_fishious_rend_doubles_on_a_target_that_has_not_acted() -> void:
	var rend := _newer.move(&"fishious_rend", &"normal", 40)
	for own_first: bool in [true, false]:
		var battle := _newer.duel([&"fishious_rend"])
		var foe: WgBattler = battle.sides[1][0]
		if not own_first:
			(battle.sides[0][0] as WgBattler).set_basis(&"speed", 1)
		foe.acted = false
		var doubled := Newer.damage(battle, rend)
		foe.acted = true
		var plain := Newer.damage(battle, rend)
		assert_int(doubled).is_greater(plain)
		assert_array(Newer.lost(Newer.turn(battle), foe)).is_equal(
			[doubled if own_first else plain]
		)


func test_fishious_rend_doubles_on_a_target_sent_out_this_turn_having_acted_before() -> void:
	var rend := _newer.move(&"fishious_rend", &"normal", 40)
	var battle := _newer.battle([_mon(), _mon()], [_mon([&"fishious_rend"])])
	var back: WgBattler = battle.sides[0][1]
	# It acted on its last turn out.
	back.acted = true
	var foe: WgBattler = battle.sides[1][0]
	back.acted = false
	var doubled := Newer.procedure(battle, rend).damage_of(battle, foe, back, rend, false)
	back.acted = true
	battle.choose(WgBattleChoice.switch_to(1))
	assert_array(Newer.lost(battle.play_turn(), back)).is_equal([doubled])


# --- Make It Rain -------------------------------------------------------------


func test_make_it_rain_scatters_coins_for_each_target_and_lowers_its_user_s_stat() -> void:
	var rain := _newer.move(
		&"make_it_rain", &"steel", 10, {"stat_changes": [{"stat": &"special_attack", "stages": -1}]}
	)
	var battle := _newer.battle([_mon(), _mon()], [_mon(), _mon()], true)
	var own: WgBattler = battle.sides[0][0]
	var keys := World.keys(Newer.play(battle, rain, battle.sides[1]))
	assert_int(battle.coins).is_equal(50 * 5 * 2)
	assert_int(keys.count("wg.battle.pay_day.scattered")).is_equal(1)
	assert_int(own.stages[&"special_attack"]).is_equal(-1)
	assert_int(battle.sides[1][0].stages[&"special_attack"]).is_equal(0)


func test_make_it_rain_of_a_foe_or_an_ally_trainer_scatters_nothing() -> void:
	var rain := _newer.move(&"make_it_rain", &"steel", 10)
	var battle := _newer.battle([_mon(), _mon()], [_mon(), _mon()], true)
	Newer.play(battle, rain, battle.sides[0], battle.sides[1][0])
	battle.sides[0][1].trainer_index = 1
	var keys := World.keys(Newer.play(battle, rain, battle.sides[1], battle.sides[0][1]))
	assert_int(battle.coins).is_equal(0)
	assert_array(keys).not_contains(["wg.battle.pay_day.scattered"])
