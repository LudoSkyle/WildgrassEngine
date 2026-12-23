extends "res://tests/support/ability_suite.gd"

# The later games' abilities near a built one: Libero, Mind's Eye, Lingering
# Aroma, Gorilla Tactics and Armor Tail.

const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

# --- Types and accuracy ----------------------------------------------------------

## The abilities keeping a foe's move of priority 1 or more off their side.
const FIRST_STOPPERS: Array[StringName] = [&"armor_tail", &"queenly_majesty", &"dazzling"]


func test_libero_takes_the_type_of_its_move_as_protean() -> void:
	var battle := _battle([_mon(&"libero", [&"water_gun"])], [_mon()])
	assert_array(_turn(battle)).contains(["ability 0 libero", "wg.battle.protean"])
	assert_array(battle.active(0).types).is_equal([&"water"])


func test_mind_s_eye_hits_ghosts_past_the_evasion() -> void:
	var battle := _battle([_mon(&"mind_s_eye")], [_mon()])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.set_types([&"ghost"])
	for type: StringName in [&"normal", &"fighting"]:
		assert_array(BattleFormulas.type_factors(battle, type, foe, own)).is_equal([1.0])
		assert_array(BattleFormulas.type_factors(battle, type, foe)).is_equal([0.0])
	foe.stages[&"evasion"] = 6
	var tackle := _change(&"tackle", {"accuracy": 100})
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, tackle)).is_equal(100.0)


func test_mind_s_eye_keeps_its_accuracy_but_from_itself_or_a_mold_breaker() -> void:
	var battle := _battle([_mon()], [_mon(&"mind_s_eye")])
	var own := battle.active(0)
	var foe := battle.active(1)
	assert_bool(BattleStatuses.change_stage(battle, foe, &"accuracy", -1, own)).is_false()
	assert_array(_told(battle.events)).is_equal(
		["ability 1 mind_s_eye", "wg.battle.accuracy_not_lowered.wild"]
	)
	assert_bool(BattleStatuses.change_stage(battle, foe, &"accuracy", -1, foe)).is_true()
	own.ability = &"mold_breaker"
	assert_bool(BattleStatuses.change_stage(battle, foe, &"accuracy", -1, own)).is_true()


# --- Lingering Aroma --------------------------------------------------------------


func test_lingering_aroma_spreads_to_who_touches_it_with_its_own_words() -> void:
	var battle := _battle([_mon(&"guts", [&"jab"])], [_mon(&"lingering_aroma")])
	var told := _turn(battle)
	assert_str(battle.active(0).ability).is_equal("lingering_aroma")
	assert_array(told).contains(["wg.battle.lingering_aroma"])
	assert_array(told).not_contains(["wg.battle.mummy"])


func test_mummy_and_lingering_aroma_leave_each_other() -> void:
	for own: StringName in [&"mummy", &"lingering_aroma"]:
		var foe := &"mummy" if own == &"lingering_aroma" else &"lingering_aroma"
		var battle := _battle([_mon(own, [&"jab"])], [_mon(foe)])
		_turn(battle)
		assert_str(battle.active(0).ability).is_equal(own)


# --- Gorilla Tactics ----------------------------------------------------------------


func test_gorilla_tactics_raises_its_attack_even_with_a_choice_band() -> void:
	var battle := _battle([_mon(&"gorilla_tactics")], [_mon()])
	var own := battle.active(0)
	var plain := BattleFormulas.stat_of(battle, battle.active(1), &"attack")
	assert_int(BattleFormulas.stat_of(battle, own, &"attack")).is_equal(floori(plain * 1.5))
	assert_int(BattleFormulas.stat_of(battle, own, &"special_attack")).is_equal(
		BattleFormulas.stat_of(battle, battle.active(1), &"special_attack")
	)
	own.held_item = &"choice_band"
	assert_int(BattleFormulas.stat_of(battle, own, &"attack")).is_between(
		floori(plain * 2.25) - 1, floori(plain * 2.25)
	)


func test_gorilla_tactics_holds_it_to_its_first_move() -> void:
	var battle := _battle(
		[_mon(&"gorilla_tactics", [&"splash", &"tackle"])], [_mon(&"", [&"tackle"])]
	)
	assert_array(battle.usable_moves(battle.active(0))).is_equal([0, 1])
	_turn(battle)
	assert_array(battle.usable_moves(battle.active(0))).is_equal([0])
	assert_array(_told(battle.choose(WgBattleChoice.use(1)))).is_equal(
		["ability 0 gorilla_tactics", "wg.battle.cannot_use"]
	)
	assert_array(battle.usable_moves(battle.active(1))).is_equal([0])


func test_gorilla_tactics_come_since_the_choice_makes_the_move_fail() -> void:
	var battle := _battle([_mon(&"", [&"splash", &"tackle"])], [_mon()])
	_turn(battle)
	battle.choose(WgBattleChoice.use(1))
	battle.active(0).ability = &"gorilla_tactics"
	var told := _told(battle.play_turn())
	assert_array(told).contains(["wg.battle.used", "wg.battle.failed"])
	assert_int(battle.active(1).hp).is_equal(battle.active(1).max_hp)


# --- Armor Tail ---------------------------------------------------------------------


func test_armor_tail_and_its_kin_stop_a_foe_s_move_going_first() -> void:
	for ability in FIRST_STOPPERS:
		var battle := _battle([_mon(&"", [&"swift_jab", &"jab"])], [_mon(ability)])
		var foe := battle.active(1)
		var banner := "ability 1 %s" % ability
		assert_array(_turn(battle)).contains([banner, "wg.battle.cannot_use"])
		assert_int(foe.hp).is_equal(foe.max_hp)
		assert_array(_turn(battle, 1)).not_contains([banner])
		assert_int(foe.hp).is_less(foe.max_hp)
		foe.hp = foe.max_hp
		battle.active(0).ability = &"mold_breaker"
		_turn(battle)
		assert_int(foe.hp).is_less(foe.max_hp)


## What the first foe's ability answers to `move` of `user` on `targets`.
func _stopped(
	battle: WgBattle, user: WgBattler, targets: Array[WgBattler], move: WgMove
) -> StringName:
	for effect in battle.each_effects([battle.active(1)]):
		if effect.name in FIRST_STOPPERS:
			return effect.on_move_prevention_foe(battle, user, targets, move)
	return &"none"


func test_armor_tail_and_its_kin_guard_their_allies_but_not_from_what_aims_elsewhere() -> void:
	for ability in FIRST_STOPPERS:
		var battle := _battle([_mon(), _mon()], [_mon(ability), _mon()], true)
		var own := battle.active(0)
		var jab := _world.moves.find(&"swift_jab")
		assert_str(_stopped(battle, own, [battle.active(1, 1)], jab)).is_equal("prevent")
		assert_str(_stopped(battle, own, [battle.active(0, 1)], jab)).is_empty()
		var spikes := _change(&"tackle", {"priority": 1, "flags": []})
		assert_str(_stopped(battle, own, [battle.active(1)], spikes)).is_empty()
		var song := spikes.duplicate() as WgMove
		song.id = &"perish_song"
		assert_str(_stopped(battle, own, battle.fighting(), song)).is_equal("prevent")
