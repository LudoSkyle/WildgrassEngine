extends "res://tests/support/ability_suite.gd"

# Protosynthesis and Quark Drive: the highest stat raised in the sun, on
# Electric Terrain or by a Booster Energy.

const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const PROTO := "wg.battle.protosynthesis"
const QUARK := "wg.battle.quark_drive"
const RAISED := "wg.battle.heightened."
const STATS: Array[StringName] = [
	&"attack", &"defense", &"special_attack", &"special_defense", &"speed"
]


## The words and banners told, the foe's words as any.
static func _heard(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for told in _told(events):
		found.append(told.trim_suffix(".wild").trim_suffix(".foe"))
	return found


func before_test() -> void:
	super()
	for id: StringName in [&"booster_energy", &"utility_umbrella"]:
		var item := WgItem.new()
		item.id = id
		_world.items.register(item)


## A battle, the foe of `ability` holding `item`, every stat of 100.
func _facing(ability: StringName, item := &"") -> WgBattle:
	var foe := _mon(ability)
	foe.held_item = item
	var battle := _battle([_mon()], [foe])
	_even(battle.active(1))
	return battle


static func _even(battler: WgBattler, best := &"") -> void:
	for stat in STATS:
		battler.set_basis(stat, 120 if stat == best else 100)


static func _raises(battler: WgBattler) -> Dictionary[StringName, float]:
	var found: Dictionary[StringName, float] = {}
	var own := battler.ability_effect
	for stat in STATS:
		if own.stat_modifier(stat) != 1.0:
			found[stat] = own.stat_modifier(stat)
	return found


func test_each_stat_may_be_the_one_raised() -> void:
	for stat in STATS:
		var battle := _facing(&"protosynthesis")
		_even(battle.active(1), stat)
		Weather.start(battle, &"sunny", battle.active(0))
		assert_array(_heard(battle.events)).contains(
			["ability 1 protosynthesis", PROTO, RAISED + stat]
		)
		var factor := 1.5 if stat == &"speed" else 1.3
		assert_dict(_raises(battle.active(1))).is_equal({stat: factor})
		assert_int(BattleFormulas.stat_of(battle, battle.active(1), stat)).is_equal(
			roundi(120 * factor)
		)


func test_a_tie_goes_to_the_first_and_the_stages_count() -> void:
	var battle := _facing(&"protosynthesis")
	Weather.start(battle, &"sunny", battle.active(0))
	assert_dict(_raises(battle.active(1))).contains_keys([&"attack"])
	battle = _facing(&"protosynthesis")
	battle.active(1).stages[&"special_defense"] = 1
	Weather.start(battle, &"sunny", battle.active(0))
	assert_dict(_raises(battle.active(1))).contains_keys([&"special_defense"])


func test_the_raise_keeps_its_stat_then_ends_with_the_sun() -> void:
	var battle := _facing(&"protosynthesis")
	Weather.start(battle, &"sunny", battle.active(0))
	battle.active(1).stages[&"defense"] = 6
	battle.events.clear()
	Terrain.start(battle, &"electric_terrain", battle.active(0))
	assert_array(_heard(battle.events)).not_contains([PROTO, RAISED + "defense"])
	assert_dict(_raises(battle.active(1))).contains_keys([&"attack"])
	Weather.start(battle, &"rain", battle.active(0))
	assert_array(_heard(battle.events)).contains([PROTO + ".ended"])
	assert_dict(_raises(battle.active(1))).is_empty()


func test_quark_drive_on_electric_terrain_alone() -> void:
	var battle := _facing(&"quark_drive")
	Weather.start(battle, &"sunny", battle.active(0))
	Terrain.start(battle, &"grassy_terrain", battle.active(0))
	assert_dict(_raises(battle.active(1))).is_empty()
	battle.events.clear()
	Terrain.start(battle, &"electric_terrain", battle.active(0))
	assert_array(_heard(battle.events)).contains(
		["ability 1 quark_drive", QUARK, RAISED + "attack"]
	)
	battle.events.clear()
	(battle.terrain as Terrain).end(battle)
	assert_array(_heard(battle.events)).contains([QUARK + ".ended"])
	assert_dict(_raises(battle.active(1))).is_empty()


func test_the_booster_is_used_up_as_the_holder_comes_in_and_lasts() -> void:
	for ability: StringName in [&"protosynthesis", &"quark_drive"]:
		var foe := _mon(ability)
		foe.held_item = &"booster_energy"
		var battle := _world.battle([_mon()], [foe])
		battle.events.assign(battle.start())
		var told := _heard(battle.events)
		assert_array(told).contains(["wg.battle.%s.booster" % ability])
		assert_array(told).not_contains(["ability 1 %s" % ability])
		var banners := battle.events.filter(
			func(one: WgBattleEvent) -> bool:
				return one.kind == &"item" and one.what == &"booster_energy"
		)
		assert_int(banners.size()).is_equal(1)
		assert_str(String(battle.active(1).held_item)).is_empty()
		assert_int(_raises(battle.active(1)).size()).is_equal(1)
		battle.events.clear()
		Weather.start(battle, &"sunny", battle.active(0))
		Terrain.start(battle, &"electric_terrain", battle.active(0))
		(battle.terrain as Terrain).end(battle)
		Weather.start(battle, &"rain", battle.active(0))
		assert_array(_heard(battle.events)).not_contains(
			["wg.battle.%s" % ability, "wg.battle.%s.ended" % ability]
		)
		assert_int(_raises(battle.active(1)).size()).is_equal(1)


func test_the_booster_waits_for_the_sun_to_end() -> void:
	var battle := _battle([_mon()], [_mon(&"protosynthesis")])
	Weather.start(battle, &"sunny", battle.active(0))
	battle.active(1).held_item = &"booster_energy"
	battle.events.clear()
	Weather.start(battle, &"rain", battle.active(0))
	var told := _heard(battle.events)
	assert_int(told.find(PROTO + ".booster")).is_greater(told.find(PROTO + ".ended"))
	assert_array(told).contains([PROTO + ".ended"])
	assert_str(String(battle.active(1).held_item)).is_empty()


func test_another_item_or_ability_raises_nothing() -> void:
	var battle := _facing(&"protosynthesis", &"utility_umbrella")
	assert_dict(_raises(battle.active(1))).is_empty()
	Weather.start(battle, &"sunny", battle.active(0))
	assert_dict(_raises(battle.active(1))).contains_keys([&"attack"])
	var foe := _mon()
	foe.held_item = &"booster_energy"
	battle = _battle([_mon()], [foe])
	assert_str(String(battle.active(1).held_item)).is_equal("booster_energy")


func test_a_transformed_one_raises_nothing() -> void:
	var battle := _battle([_mon()], [_mon(&"imposter")])
	battle.active(1).ability = &"protosynthesis"
	assert_bool(battle.active(1).is_transformed()).is_true()
	Weather.start(battle, &"sunny", battle.active(0))
	assert_array(_heard(battle.events)).not_contains([PROTO])


func test_the_raise_is_gone_as_it_leaves_then_begins_anew() -> void:
	var battle := _battle([_mon(&"protosynthesis"), _mon()], [_mon()])
	var own := battle.active(0)
	own.held_item = &"booster_energy"
	Weather.start(battle, &"rain", own)
	assert_int(_raises(own).size()).is_equal(1)
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_dict(_raises(own)).is_empty()
	Weather.start(battle, &"sunny", own)
	battle.events.clear()
	battle.choose(WgBattleChoice.switch_to(0))
	assert_array(_heard(battle.play_turn())).contains([PROTO])
	assert_int(_raises(own).size()).is_equal(1)


func test_a_blow_dealt_and_taken_feels_the_raise() -> void:
	var lost: Array[Array] = []
	for stat: StringName in [&"", &"attack", &"defense"]:
		var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"protosynthesis", [&"tackle"])])
		battle.active(1).moves[0].pp = 10
		_even(battle.active(1), stat)
		if stat != &"":
			Weather.start(battle, &"sunny", battle.active(0))
			battle.active(1).set_basis(stat, 100)
		_turn(battle)
		lost.append(
			[
				battle.active(0).max_hp - battle.active(0).hp,
				battle.active(1).max_hp - battle.active(1).hp
			]
		)
	assert_int(lost[1][0]).is_greater(lost[0][0])
	assert_int(lost[1][1]).is_equal(lost[0][1])
	assert_int(lost[2][0]).is_equal(lost[0][0])
	assert_int(lost[2][1]).is_less(lost[0][1])


func test_the_sun_of_desolate_land_too() -> void:
	var battle := _battle([_mon(&"desolate_land")], [_mon(&"protosynthesis")])
	assert_int(_raises(battle.active(1)).size()).is_equal(1)
