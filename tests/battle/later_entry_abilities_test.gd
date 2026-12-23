extends "res://tests/support/ability_suite.gd"

# The later games' abilities at work as their holder comes in: Intrepid
# Sword, Dauntless Shield, Supersweet Syrup, Hospitality, Curious Medicine,
# Costar, Screen Cleaner, Supreme Overlord and Pastel Veil.

const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const DragonCheer := preload("res://addons/wildgrass/battle/effects/dragon_cheer.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")


## The words and banners as the player's `index` comes in at `position`.
func _come(battle: WgBattle, index: int, position := 0) -> Array[String]:
	battle.events.clear()
	battle._switch(battle.active(0, position), battle.sides[0][index])
	return _told(battle.events)


# --- Once a battle ---------------------------------------------------------------


func test_a_stage_gained_once_a_battle_as_it_comes_in() -> void:
	var stats := {&"intrepid_sword": &"attack", &"dauntless_shield": &"defense"}
	for ability: StringName in stats:
		var battle := _battle([_mon(), _mon(ability), _mon()], [_mon()])
		var holder: WgBattler = battle.sides[0][1]
		assert_array(_come(battle, 1)).contains(
			["ability 0 %s" % ability, "wg.battle.stat.%s.rose" % stats[ability]]
		)
		assert_int(holder.stages[stats[ability]]).is_equal(1)
		_come(battle, 2)
		assert_array(_come(battle, 1)).not_contains(["ability 0 %s" % ability])
		assert_int(holder.stages[stats[ability]]).is_equal(0)


func test_supersweet_syrup_lowers_the_near_foes_evasion_once() -> void:
	var battle := _battle(
		[_mon(), _mon(), _mon(&"supersweet_syrup")], [_mon(), _mon(&"clear_body")], true
	)
	var told := _come(battle, 2)
	assert_array(told).contains(
		[
			"ability 0 supersweet_syrup",
			"wg.battle.supersweet_syrup",
			"wg.battle.stat.evasion.fell.wild"
		]
	)
	assert_int(battle.active(1, 0).stages[&"evasion"]).is_equal(-1)
	assert_int(battle.active(1, 1).stages[&"evasion"]).is_equal(0)
	_come(battle, 0)
	assert_array(_come(battle, 2)).not_contains(["wg.battle.supersweet_syrup"])


# --- Its allies -------------------------------------------------------------------


func test_hospitality_heals_an_ally_hurt_by_a_quarter() -> void:
	var battle := _battle([_mon(), _mon(), _mon(&"hospitality")], [_mon(), _mon()], true)
	var ally := battle.active(0, 1)
	ally.hp = 1
	assert_array(_come(battle, 2)).contains(["ability 0 hospitality", "wg.battle.hp_restored"])
	@warning_ignore("integer_division")
	assert_int(ally.hp).is_equal(1 + ally.max_hp / 4)


func test_hospitality_does_nothing_with_no_ally_to_heal() -> void:
	var double := _battle([_mon(), _mon(), _mon(&"hospitality")], [_mon(), _mon()], true)
	assert_array(_come(double, 2)).not_contains(["ability 0 hospitality"])
	var single := _battle([_mon(), _mon(&"hospitality")], [_mon()])
	assert_array(_come(single, 1)).not_contains(["ability 0 hospitality"])


func test_curious_medicine_ends_its_allies_stages_alone() -> void:
	var battle := _battle([_mon(), _mon(), _mon(&"curious_medicine")], [_mon(), _mon()], true)
	var ally := battle.active(0, 1)
	ally.stages[&"attack"] = 2
	battle.active(1).stages[&"attack"] = 2
	assert_array(_come(battle, 2)).contains(["ability 0 curious_medicine", "wg.battle.stats_reset"])
	assert_int(ally.stages[&"attack"]).is_equal(0)
	assert_int(battle.active(1).stages[&"attack"]).is_equal(2)
	_come(battle, 0)
	assert_array(_come(battle, 2)).not_contains(["ability 0 curious_medicine"])


func test_costar_copies_an_ally_s_stages_and_focus_energy() -> void:
	var battle := _battle([_mon(), _mon(), _mon(&"costar")], [_mon(), _mon()], true)
	var ally := battle.active(0, 1)
	ally.reset_stages()
	assert_array(_come(battle, 2)).not_contains(["ability 0 costar"])
	_come(battle, 0)
	ally.stages[&"attack"] = 2
	ally.stages[&"evasion"] = -1
	# A Dragon Cheer of one stage.
	ally.add_effect(DragonCheer.new(battle, ally))
	assert_array(_come(battle, 2)).contains(["ability 0 costar", "wg.battle.stages_copied"])
	var holder := battle.active(0)
	assert_int(holder.stages[&"attack"]).is_equal(2)
	assert_int(holder.stages[&"evasion"]).is_equal(-1)
	assert_object(holder.effect(&"focus_energy")).is_not_null()
	assert_object(holder.effect(&"focus_energy").holder).is_same(holder)
	assert_int(holder.effect(&"focus_energy").critical_count_modifier(holder, null, null)).is_equal(
		1
	)
	# One it has already (Baton Pass) stays alone.
	_come(battle, 0)
	holder.add_effect(DragonCheer.new(battle, holder))
	_come(battle, 2)
	var focused := holder.effects.filter(
		func(one: WgBattleEffect) -> bool: return one.name == &"focus_energy"
	)
	assert_int(focused.size()).is_equal(1)


# --- The sides --------------------------------------------------------------------


func test_screen_cleaner_ends_the_walls_of_both_sides() -> void:
	var battle := _battle([_mon(), _mon(&"screen_cleaner")], [_mon()])
	for side in 2:
		for wall: StringName in [&"reflect", &"light_screen", &"aurora_veil"]:
			BattleStatuses.add_side_effect(battle, side, Wall.new(battle, wall, side, 5))
	var told := _come(battle, 1)
	assert_int(told.count("ability 0 screen_cleaner")).is_equal(1)
	assert_int(told.find("ability 0 screen_cleaner")).is_less(
		told.find("wg.battle.reflect.ended.foe")
	)
	assert_int(told.find("wg.battle.reflect.ended.foe")).is_less(
		told.find("wg.battle.reflect.ended")
	)
	assert_array(battle.side_effects[0]).is_empty()
	assert_array(battle.side_effects[1]).is_empty()
	_come(battle, 0)
	assert_array(_come(battle, 1)).not_contains(["ability 0 screen_cleaner"])


func test_supreme_overlord_gains_a_tenth_for_each_fallen_up_to_five() -> void:
	var own: Array = [_mon(), _mon(&"supreme_overlord")]
	for more in 4:
		own.append(_mon())
	var battle := _battle(own, [_mon()])
	var tackle := _world.moves.find(&"tackle")
	assert_array(_come(battle, 1)).not_contains(["ability 0 supreme_overlord"])
	assert_float(_power(battle, battle.active(0), battle.active(1), tackle)).is_equal(1.0)
	_come(battle, 0)
	battle.sides[0][2].hp = 0
	battle.sides[0][3].hp = 0
	assert_array(_come(battle, 1)).contains(
		["ability 0 supreme_overlord", "wg.battle.supreme_overlord"]
	)
	battle.sides[0][4].hp = 0
	var holder := battle.active(0)
	assert_float(_power(battle, holder, battle.active(1), tackle)).is_equal_approx(1.2, 0.001)
	assert_float(_power(battle, battle.active(1), holder, tackle)).is_equal(1.0)


# --- Pastel Veil --------------------------------------------------------------------


func test_pastel_veil_cures_its_allies_as_it_comes_in() -> void:
	var battle := _battle([_mon(), _mon(), _mon(&"pastel_veil")], [_mon(), _mon()], true)
	var ally := battle.active(0, 1)
	BattleStatuses.give_status(battle, ally, &"toxic")
	assert_array(_come(battle, 2)).contains(["ability 0 pastel_veil", "wg.battle.cured.poison"])
	assert_str(ally.status).is_empty()
	_come(battle, 0)
	BattleStatuses.give_status(battle, ally, &"burn")
	_come(battle, 2)
	assert_str(ally.status).is_equal("burn")


func test_pastel_veil_keeps_poison_off_its_side_but_from_a_mold_breaker() -> void:
	var battle := _battle([_mon(&"pastel_veil"), _mon()], [_mon(), _mon()], true)
	var foe := battle.active(1)
	for position in 2:
		var own := battle.active(0, position)
		battle.events.clear()
		assert_bool(BattleStatuses.give_status(battle, own, &"poison", foe)).is_false()
		assert_array(_told(battle.events)).is_equal(
			["ability 0 pastel_veil", "wg.battle.cannot.poison"]
		)
		assert_object(battle.events[-1].battler).is_same(own)
	assert_bool(BattleStatuses.give_status(battle, foe, &"poison")).is_true()
	assert_bool(BattleStatuses.give_status(battle, battle.active(0, 1), &"sleep", foe)).is_true()
	var other := battle.active(0)
	foe.ability = &"mold_breaker"
	assert_bool(BattleStatuses.give_status(battle, other, &"poison", foe)).is_true()
