extends GdUnitTestSuite

# Moves that hit several times, hurt their user or drain (feature 33, step
# 5): `multi_hit`, `2hits`, `recoil`, `absorb`, Struggle; the words of a
# blow before a faint.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit, the foe only splashing about.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## The player's first move used; the turn's events.
func _use(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## The HP events of `battler`, each `[from, to]`.
static func _hp(events: Array[WgBattleEvent], battler: WgBattler) -> Array:
	var found := []
	for event in events:
		if event.kind == &"hp" and event.battler == battler:
			found.append([event.from, event.to])
	return found


static func _message(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


func test_a_multi_hit_move_hits_as_many_times_as_drawn_and_says_how_many() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"double_slap"])], [_world.make(&"flamon", [&"splash"])]
	)
	battle.config.multi_hit_counts.assign([4])
	var events := _use(battle)
	assert_int(_hp(events, battle.sides[1][0]).size()).is_equal(4)
	var said := _message(events, "wg.battle.hit_times")
	assert_dict(said.values).is_equal({"count": 4, "plural": true})


func test_the_blows_are_drawn_from_the_config_s_counts() -> void:
	var counts := {}
	for seed in 12:
		var battle := _world.battle(
			[_world.make(&"plainmon", [&"double_slap"], 50)],
			[_world.make(&"flamon", [&"splash"], 50)],
			seed
		)
		battle.config.critical_rates.assign([0])
		battle.config.multi_hit_counts.assign([2, 5])
		battle.start()
		counts[_message(_use(battle), "wg.battle.hit_times").values["count"]] = true
	assert_array(counts.keys()).contains_exactly_in_any_order([2, 5])


func test_the_blows_stop_once_the_target_faints_its_effectiveness_said_then() -> void:
	var foe := _world.make(&"aquamon", [&"splash"], 5)
	var battle := _battle([_world.make(&"leafmon", [&"bullet_seed"], 50)], [foe])
	battle.config.multi_hit_counts.assign([5])
	var events := _use(battle)
	assert_int(_hp(events, battle.sides[1][0]).size()).is_equal(1)
	(
		assert_array(World.keys(events))
		. contains_exactly(
			[
				"wg.battle.used",
				"wg.battle.super_effective.wild",
				"wg.battle.fainted.wild",
				"wg.battle.hit_times",
			]
		)
	)
	assert_dict(_message(events, "wg.battle.hit_times").values).is_equal(
		{"count": 1, "plural": false}
	)


func test_the_effectiveness_is_said_once_at_the_last_blow() -> void:
	var battle := _battle(
		[_world.make(&"leafmon", [&"bullet_seed"], 5)], [_world.make(&"aquamon", [&"splash"], 50)]
	)
	battle.config.multi_hit_counts.assign([3])
	var keys := World.keys(_use(battle))
	assert_int(keys.count("wg.battle.super_effective.wild")).is_equal(1)
	assert_int(keys.find("wg.battle.super_effective.wild")).is_less(
		keys.find("wg.battle.hit_times")
	)


func test_a_two_hits_move_always_hits_twice() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"double_kick"])], [_world.make(&"flamon", [&"splash"])]
	)
	battle.config.multi_hit_counts.assign([5])
	var events := _use(battle)
	assert_int(_hp(events, battle.sides[1][0]).size()).is_equal(2)
	assert_dict(_message(events, "wg.battle.hit_times").values).is_equal(
		{"count": 2, "plural": true}
	)


func test_a_recoil_move_costs_its_user_the_damage_over_its_factor() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"double_edge", &"ram_charge"])],
		[_world.make(&"flamon", [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var events := _use(battle)
	var dealt: int = _hp(events, foe)[0][0] - _hp(events, foe)[0][1]
	assert_array(_hp(events, own)).is_equal([[own.max_hp, own.max_hp - dealt / 3]])
	assert_array(World.keys(events)).contains(["wg.battle.recoil"])
	# A move not in `recoil_factors`: the default quarter.
	events = _use(battle, 1)
	dealt = _hp(events, foe)[0][0] - _hp(events, foe)[0][1]
	var before: int = _hp(events, own)[0][0]
	assert_array(_hp(events, own)).is_equal([[before, before - dealt / 4]])


func test_a_recoil_is_at_least_1_and_said_before_its_user_faints() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"ram_charge"], 50)], [_world.make(&"flamon", [&"splash"], 1)]
	)
	battle.sides[1][0].hp = 1
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var events := _use(battle)
	assert_array(_hp(events, own)).is_equal([[1, 0]])
	var keys := World.keys(events)
	assert_int(keys.find("wg.battle.recoil")).is_less(keys.find("wg.battle.fainted"))
	# Both last ones down at once: lost, as the reference's.
	assert_str(battle.result).is_equal("lost")


func test_a_draining_move_gives_back_half_the_damage_and_says_so() -> void:
	var battle := _battle(
		[_world.make(&"leafmon", [&"giga_drain"])], [_world.make(&"plainmon", [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	own.hp = 10
	var events := _use(battle)
	var foe_hp: Array = _hp(events, battle.sides[1][0])[0]
	var dealt: int = foe_hp[0] - foe_hp[1]
	assert_array(_hp(events, own)).is_equal([[10, 10 + dealt / 2]])
	var drained := _message(events, "wg.battle.drained.wild")
	assert_str(drained.values["pokemon"]).is_equal("Plainmon")


func test_a_move_of_its_own_factor_drains_three_quarters() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"draining_kiss"])], [_world.make(&"flamon", [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	own.hp = 10
	var events := _use(battle)
	var foe_hp: Array = _hp(events, battle.sides[1][0])[0]
	var dealt: int = foe_hp[0] - foe_hp[1]
	assert_array(_hp(events, own)).is_equal([[10, 10 + floori(dealt * 3 / 4.0)]])


func test_nothing_drained_at_full_hp() -> void:
	var battle := _battle(
		[_world.make(&"leafmon", [&"giga_drain"])], [_world.make(&"plainmon", [&"splash"], 100)]
	)
	var events := _use(battle)
	assert_array(_hp(events, battle.sides[0][0])).is_empty()
	assert_array(World.keys(events)).not_contains(["wg.battle.drained.wild"])


func test_a_critical_hit_is_said_before_the_target_faints() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 50)], [_world.make(&"flamon", [&"splash"], 2)]
	)
	battle.config.critical_rates.assign([100000])
	var keys := World.keys(_use(battle))
	assert_int(keys.find("wg.battle.critical")).is_less(keys.find("wg.battle.fainted.wild"))


func test_struggle_s_recoil_is_said_before_its_user_faints() -> void:
	var own := _world.make(&"plainmon", [&"tackle"], 50)
	var battle := _battle([own], [_world.make(&"flamon", [&"splash"], 100)])
	battle.sides[0][0].moves[0].pp = 0
	battle.sides[0][0].hp = 1
	var keys := World.keys(_use(battle))
	assert_int(keys.find("wg.battle.recoil")).is_less(keys.find("wg.battle.fainted"))
