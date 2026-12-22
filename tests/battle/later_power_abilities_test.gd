extends "res://tests/support/ability_suite.gd"

# The later games' abilities on a move's power, rows or near ones of a built
# effect: Dragon's Maw, Rocky Payload, Transistor, Sharpness, Punk Rock, Ice
# Scales, Power Spot and Steely Spirit; and on the moves taken: Earth Eater,
# Well-Baked Body.

# --- The power -----------------------------------------------------------------


func test_an_ability_strengthens_its_type_at_any_hp() -> void:
	var rows := {
		&"dragon_s_maw": [&"dragon", 1.5],
		&"rocky_payload": [&"rock", 1.5],
		&"transistor": [&"electric", 1.3],
	}
	var slash := _world.moves.find(&"slash")
	for ability: StringName in rows:
		var battle := _battle([_mon(ability)], [_mon()])
		var own := battle.active(0)
		var foe := battle.active(1)
		var move := _change(&"tackle", {"type": rows[ability][0]})
		assert_float(_power(battle, own, foe, move)).is_equal(rows[ability][1])
		assert_float(_power(battle, foe, own, move)).is_equal(1.0)
		assert_float(_power(battle, own, foe, slash)).is_equal(1.0)


func test_sharpness_strengthens_its_slicing_moves() -> void:
	var battle := _battle([_mon(&"sharpness")], [_mon()])
	var own := battle.active(0)
	var foe := battle.active(1)
	var cut := _change(&"slash", {"flags": [&"slicing"]})
	assert_float(_power(battle, own, foe, cut)).is_equal(1.5)
	assert_float(_power(battle, foe, own, cut)).is_equal(1.0)
	assert_float(_power(battle, own, foe, _world.moves.find(&"tackle"))).is_equal(1.0)


func test_punk_rock_strengthens_its_sounds_and_softens_those_on_it() -> void:
	var battle := _battle([_mon(&"punk_rock")], [_mon()])
	var own := battle.active(0)
	var foe := battle.active(1)
	var song := _change(&"water_gun", {"flags": [&"sound"]})
	assert_float(_power(battle, own, foe, song)).is_equal(1.3)
	assert_float(_power(battle, foe, own, song)).is_equal(0.5)
	assert_float(_power(battle, own, foe, _world.moves.find(&"tackle"))).is_equal(1.0)
	assert_float(_power(battle, foe, own, _world.moves.find(&"tackle"))).is_equal(1.0)
	foe.ability = &"mold_breaker"
	assert_float(_power(battle, foe, own, song)).is_equal(1.0)


func test_ice_scales_softens_special_moves_whatever_defense_they_hit() -> void:
	var battle := _battle([_mon(&"ice_scales")], [_mon()])
	var own := battle.active(0)
	var foe := battle.active(1)
	var gun := _world.moves.find(&"water_gun")
	assert_float(_power(battle, foe, own, gun)).is_equal(0.5)
	assert_float(_power(battle, own, foe, gun)).is_equal(1.0)
	assert_float(_power(battle, foe, own, _world.moves.find(&"tackle"))).is_equal(1.0)
	foe.ability = &"teravolt"
	assert_float(_power(battle, foe, own, gun)).is_equal(1.0)


func test_power_spot_strengthens_its_allies_moves_not_its_holder_s() -> void:
	var battle := _battle([_mon(&"power_spot"), _mon()], [_mon(), _mon()], true)
	var tackle := _world.moves.find(&"tackle")
	var foe := battle.active(1)
	assert_float(_power(battle, battle.active(0, 1), foe, tackle)).is_equal_approx(1.3, 0.001)
	assert_float(_power(battle, battle.active(0, 0), foe, tackle)).is_equal(1.0)
	assert_float(_power(battle, foe, battle.active(0, 0), tackle)).is_equal(1.0)


func test_steely_spirit_strengthens_its_side_s_steel_moves_and_adds_up() -> void:
	var battle := _battle([_mon(&"steely_spirit"), _mon()], [_mon(), _mon()], true)
	var steel := _change(&"tackle", {"type": &"steel"})
	var foe := battle.active(1)
	assert_float(_power(battle, battle.active(0, 0), foe, steel)).is_equal(1.5)
	assert_float(_power(battle, battle.active(0, 1), foe, steel)).is_equal(1.5)
	assert_float(_power(battle, foe, battle.active(0, 0), steel)).is_equal(1.0)
	var slash := _world.moves.find(&"slash")
	assert_float(_power(battle, battle.active(0, 1), foe, slash)).is_equal(1.0)
	battle.active(0, 1).ability = &"steely_spirit"
	assert_float(_power(battle, battle.active(0, 1), foe, steel)).is_equal(2.25)


# --- The moves taken -------------------------------------------------------------


func test_earth_eater_heals_by_a_ground_move() -> void:
	_change(&"tackle", {"type": &"ground"})
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"earth_eater")])
	var foe := battle.active(1)
	foe.hp = 1
	var told := _turn(battle)
	assert_array(told).contains(["ability 1 earth_eater"])
	@warning_ignore("integer_division")
	assert_int(foe.hp).is_equal(1 + foe.max_hp / 4)


func test_well_baked_body_takes_fire_moves_for_two_stages_of_defense() -> void:
	var battle := _battle([_mon(&"", [&"flame_wheel"])], [_mon(&"well_baked_body")])
	var foe := battle.active(1)
	var told := _turn(battle)
	assert_array(told).contains(
		["ability 1 well_baked_body", "wg.battle.stat.defense.rose_sharply.wild"]
	)
	assert_int(foe.stages[&"defense"]).is_equal(2)
	assert_int(foe.hp).is_equal(foe.max_hp)
	battle.active(0).ability = &"mold_breaker"
	_turn(battle)
	assert_int(foe.stages[&"defense"]).is_equal(2)
	assert_int(foe.hp).is_less(foe.max_hp)


func test_well_baked_body_takes_a_fire_status_move_too() -> void:
	_change(&"growl", {"type": &"fire"})
	var battle := _battle([_mon(&"", [&"growl"])], [_mon(&"well_baked_body")])
	_turn(battle)
	assert_int(battle.active(1).stages[&"defense"]).is_equal(2)
	assert_int(battle.active(1).stages[&"attack"]).is_equal(0)
