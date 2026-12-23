extends "res://tests/support/ability_suite.gd"

# Neutralizing Gas: the other abilities on the field suppressed while a
# holder is there, then back as on entering.

const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const BattleGas := preload("res://addons/wildgrass/battle/battle_gas.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const ComingAndGoing := preload("res://addons/wildgrass/battle/battle_coming_and_going.gd")
const FILLED := "wg.battle.neutralizing_gas"
const GONE := "wg.battle.neutralizing_gas.ended"
const GAS := &"neutralizing_gas"


## The words and banners told, the foe's words as any.
static func _heard(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for told in _told(events):
		found.append(told.trim_suffix(".wild").trim_suffix(".foe"))
	return found


static func _heard_turn(battle: WgBattle) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	return _heard(events)


func _start(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.events.assign(battle.start())
	return battle


static func _out(battle: WgBattle, to: int) -> Array[String]:
	battle.events.clear()
	battle.choose(WgBattleChoice.switch_to(to))
	return _heard(battle.play_turn())


func test_the_gas_comes_before_any_entry_and_silences_the_others() -> void:
	var battle := _start([_mon(&"intimidate")], [_mon(GAS)])
	var told := _heard(battle.events)
	assert_array(told).contains(["ability 1 neutralizing_gas", FILLED])
	assert_array(told).not_contains(["ability 0 intimidate"])
	assert_int(told.count(FILLED)).is_equal(1)
	assert_str(String(battle.active(0).ability)).is_empty()
	assert_str(String(battle.active(1).ability)).is_equal("neutralizing_gas")
	assert_int(battle.active(1).stages[&"attack"]).is_equal(0)


func test_who_comes_in_the_gas_has_no_ability_and_nothing_is_said_again() -> void:
	var battle := _start([_mon(), _mon(&"intimidate")], [_mon(GAS)])
	var told := _out(battle, 1)
	assert_array(told).not_contains(["ability 0 intimidate", FILLED, GONE])
	assert_str(String(battle.active(0).ability)).is_empty()


func test_the_abilities_come_back_as_on_entering_before_the_holder_leaves() -> void:
	var battle := _start([_mon(GAS), _mon()], [_mon(&"intimidate")])
	var left := battle.active(0)
	battle.events.clear()
	battle.choose(WgBattleChoice.switch_to(1))
	var events := battle.play_turn()
	var told := _heard(events)
	assert_int(told.count(GONE)).is_equal(1)
	assert_int(told.find("ability 1 intimidate")).is_greater(told.find(GONE))
	# On the holder still there, not on who comes.
	assert_int(battle.active(0).stages[&"attack"]).is_equal(0)
	var lowered := events.filter(func(one: WgBattleEvent) -> bool: return one.kind == &"stat")
	assert_int(lowered.size()).is_equal(1)
	assert_object((lowered[0] as WgBattleEvent).battler).is_same(left)
	assert_str(String(battle.active(1).ability)).is_equal("intimidate")


func test_the_gas_ends_as_its_holder_faints() -> void:
	var battle := _start([_mon(&"intimidate", [&"tackle"])], [_mon(GAS), _mon()], true)
	battle.active(1).hp = 1
	battle.events.clear()
	battle.choose(WgBattleChoice.use(0, 1, battle.active(1).position))
	var told := _heard(battle.play_turn())
	assert_array(told).contains([GONE, "ability 0 intimidate"])
	assert_bool(battle.gas_out).is_false()


func test_nothing_is_said_when_the_battle_ends_with_the_gas() -> void:
	var battle := _start([_mon(&"intimidate", [&"tackle"])], [_mon(GAS)])
	battle.active(1).hp = 1
	battle.events.clear()
	var told := _heard_turn(battle)
	assert_bool(battle.is_over()).is_true()
	assert_array(told).not_contains([GONE, "ability 0 intimidate"])
	assert_str(String(battle.active(0).ability)).is_equal("intimidate")


func test_the_gas_stays_while_another_holder_does() -> void:
	var battle := _start([_mon(GAS), _mon(&"intimidate")], [_mon(GAS)])
	var told := _out(battle, 1)
	assert_array(told).not_contains([GONE, FILLED, "ability 0 intimidate"])
	assert_bool(battle.gas_out).is_true()


func test_the_gas_ends_as_its_holder_s_ability_is_suppressed_or_changed() -> void:
	_world._move(&"gastro_acid", &"poison", WgMove.Category.STATUS, 0, {"effect": &"gastro_acid"})
	var battle := _start([_mon(&"intimidate", [&"gastro_acid"])], [_mon(GAS)])
	battle.events.clear()
	assert_array(_heard_turn(battle)).contains([GONE, "ability 0 intimidate"])
	battle = _start([_mon(&"intimidate")], [_mon(GAS)])
	battle.events.clear()
	BattleAbilities.change_ability(battle, battle.active(1), &"insomnia")
	assert_array(_heard_turn(battle)).contains([GONE, "ability 0 intimidate"])


func test_some_abilities_are_never_neutralized() -> void:
	for ability: StringName in BattleGas.NEVER_NEUTRALIZED:
		var battle := _start([_mon(ability)], [_mon(GAS)])
		assert_str(String(battle.active(0).ability)).is_equal(String(ability))
	for ability: StringName in [&"hunger_switch", &"commander", &"levitate"]:
		var battle := _start([_mon(ability)], [_mon(GAS)])
		assert_str(String(battle.active(0).ability)).is_empty()


func test_an_ability_shield_keeps_its_holder_s() -> void:
	var item := WgItem.new()
	item.id = &"ability_shield"
	_world.items.register(item)
	var own := _mon(&"intimidate")
	own.held_item = &"ability_shield"
	var battle := _start([own], [_mon(GAS)])
	assert_str(String(battle.active(0).ability)).is_equal("intimidate")
	assert_int(battle.active(1).stages[&"attack"]).is_equal(-1)


func test_unnerve_and_imposter_come_back_unsaid() -> void:
	for ability: StringName in [&"unnerve", &"imposter"]:
		var battle := _start([_mon(GAS), _mon()], [_mon(ability)])
		assert_array(_out(battle, 1)).contains([GONE]).not_contains(["ability 1 %s" % ability])
		assert_str(String(battle.active(1).ability)).is_equal(String(ability))
		assert_bool(battle.active(1).is_transformed()).is_false()


func test_the_weather_is_felt_again_as_the_gas_silences_air_lock() -> void:
	var battle := _start([_mon(), _mon(GAS)], [_mon(&"air_lock")])
	battle.config.critical_rates.assign([0])
	Weather.start(battle, &"rain", battle.active(0))
	assert_str(String(BattleField.weather_felt(battle))).is_empty()
	_out(battle, 1)
	assert_str(String(BattleField.weather_felt(battle))).is_equal("rain")
	_out(battle, 0)
	assert_str(String(BattleField.weather_felt(battle))).is_empty()


func test_a_primal_weather_ends_as_the_gas_comes() -> void:
	var battle := _start([_mon(), _mon(GAS)], [_mon(&"primordial_sea")])
	assert_str(String(battle.weather.name)).is_equal("hardrain")
	_out(battle, 1)
	assert_str(String(BattleField.weather_felt(battle))).is_empty()


func test_an_illusion_wears_off_in_the_gas() -> void:
	var battle := _start(
		[_mon(), _mon(GAS)], [_mon(&"illusion"), _mon(&"", [&"splash"], &"leafmon")]
	)
	assert_object(battle.active(1).illusion).is_not_null()
	assert_array(_out(battle, 1)).contains(["wg.battle.illusion_off"])
	assert_object(battle.active(1).illusion).is_null()


func test_an_ability_acting_as_one_leaves_does_nothing_in_the_gas() -> void:
	for ability: StringName in [&"regenerator", &"natural_cure"]:
		var battle := _start([_mon(ability), _mon()], [_mon(GAS)])
		var own := battle.active(0)
		own.hp = 10
		Statuses.give_status(battle, own, &"burn", null)
		assert_str(String(own.status)).is_equal("burn")
		_out(battle, 1)
		assert_int(own.hp).is_equal(10)
		assert_str(String(own.status)).is_equal("burn")
		assert_str(String(own.ability)).is_equal(String(ability))


func test_a_neutralized_one_has_its_ability_back_off_the_field() -> void:
	var battle := _start([_mon(&"intimidate"), _mon()], [_mon(GAS)])
	var own := battle.active(0)
	_out(battle, 1)
	assert_str(String(own.ability)).is_equal("intimidate")


func test_the_gas_ends_for_the_fastest_first() -> void:
	var battle := _start([_mon(GAS), _mon(), _mon()], [_mon(&"pressure"), _mon(&"unnerve")], true)
	battle.active(1).set_basis(&"speed", 10)
	var second: WgBattler = battle.sides[1][1]
	second.ability = &"mold_breaker"
	second.set_basis(&"speed", 300)
	battle.events.clear()
	battle._recall(battle.active(0))
	var told := _heard(battle.events)
	assert_array(told).contains_exactly(
		[
			GONE,
			"ability 1 mold_breaker",
			"wg.battle.mold_breaker",
			"ability 1 pressure",
			"wg.battle.pressure"
		]
	)


func test_the_gas_ends_as_its_holder_faints_out_of_an_action() -> void:
	var battle := _start([_mon(&"intimidate"), _mon()], [_mon(GAS), _mon()], true)
	battle.active(1).hp = 0
	battle.events.clear()
	ComingAndGoing.faint(battle, battle.active(1))
	assert_array(_heard(battle.events)).contains([GONE, "ability 0 intimidate"])


func test_one_rotated_out_has_its_ability_back_unsaid() -> void:
	var setup := WgBattleSetup.wild(
		[_mon(&"intimidate"), _mon(), _mon()], [_mon(GAS), _mon(), _mon()]
	)
	setup.kind = &"trainer"
	setup.rotation = true
	var battle := _world.battles.create(setup)
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	var away := WgBattleChoice.use(0)
	away.rotate = &"left"
	battle.choose(away)
	battle.play_turn()
	assert_object(battle.active(0)).is_not_same(own)
	assert_object(own.effect(&"neutralized")).is_not_null()
	battle.active(1).ability = &"insomnia"
	battle.events.clear()
	BattleGas.settle(battle)
	assert_array(_heard(battle.events)).is_equal([GONE])
	assert_str(String(own.ability)).is_equal("intimidate")
