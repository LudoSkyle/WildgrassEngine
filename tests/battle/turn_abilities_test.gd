extends GdUnitTestSuite

# The turn's abilities (design 41, batch 38): Stall moving last in its
# priority, Analytic's power when last, Triage's healing moves first,
# Truant loafing every other move, Skill Link's most blows.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", moves: Array = [&"tackle"], level := 50) -> WgPokemon:
	return _world.make(&"plainmon", moves, level, {"ability": ability})


## A wild battle started, no critical hit.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## Who used a move this turn, in order.
static func _users(events: Array[WgBattleEvent]) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for event in events:
		if event.kind == &"message" and event.key.begins_with("wg.battle.used"):
			found.append(event.battler)
	return found


func _move(battle: WgBattle, id: StringName) -> WgMove:
	return battle.moves.find(id)


func test_a_faster_stall_holder_moves_after_a_slower_foe() -> void:
	var battle := _battle([_mon(&"stall", [&"tackle"], 100)], [_mon(&"", [&"tackle"], 5)])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_users(_turn(battle))).is_equal([foe, own])


func test_stall_keeps_the_priority_and_two_holders_go_by_speed() -> void:
	var first := _battle([_mon(&"stall", [&"quick_attack"], 5)], [_mon(&"", [&"tackle"], 100)])
	assert_array(_users(_turn(first))).is_equal([first.sides[0][0], first.sides[1][0]])
	var both := _battle([_mon(&"stall", [&"splash"], 100)], [_mon(&"stall", [&"splash"], 5)])
	assert_array(_users(_turn(both))).is_equal([both.sides[0][0], both.sides[1][0]])


func test_a_stall_holder_let_go_first_by_quick_claw_goes_first() -> void:
	var battle := _battle([_mon(&"stall", [&"tackle"], 5)], [_mon(&"", [&"tackle"], 100)])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var stalling := BattleOrder.action(battle, own, WgBattleChoice.use(0))
	var other := BattleOrder.action(battle, foe, WgBattleChoice.use(0))
	assert_bool(stalling["last"]).is_true()
	assert_bool(other["last"]).is_false()
	assert_bool(BattleOrder.before(other, stalling)).is_true()
	stalling["first"] = [WgBattleEvent.of(&"item", own)]
	assert_bool(BattleOrder.before(stalling, other)).is_true()
	assert_bool(BattleOrder.action(battle, own, WgBattleChoice.run())["last"]).is_false()


func test_analytic_strengthens_its_holder_s_move_when_it_moves_last() -> void:
	var battle := _battle([_mon(&"analytic")], [_mon(), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _move(battle, &"tackle")
	var analytic := BattleField.ability_of(battle, own)
	own.attack_order = 1
	foe.attack_order = 0
	assert_float(analytic.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.3)
	assert_float(analytic.base_power_multiplier(foe, own, tackle, 40)).is_equal(1.0)
	foe.attack_order = 2
	assert_float(analytic.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.0)
	assert_float(analytic.base_power_multiplier(foe, own, tackle, 40)).is_equal(1.0)
	foe.hp = 0
	assert_float(analytic.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.3)
	own.attack_order = -1
	assert_float(analytic.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.0)


func test_analytic_s_holder_hits_harder_moving_after_its_foe() -> void:
	var lost: Array[int] = []
	for stages: int in [6, -6]:
		var battle := _battle([_mon(&"analytic")], [_mon(&"", [&"splash"])])
		var foe: WgBattler = battle.sides[1][0]
		foe.stages[&"speed"] = stages
		_turn(battle)
		lost.append(foe.max_hp - foe.hp)
	assert_int(lost[0]).is_greater(lost[1])


func test_triage_gives_its_holder_s_healing_moves_three_more_priority() -> void:
	var battle := _battle([_mon(&"triage", [&"recover", &"giga_drain", &"tackle"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var recover := _move(battle, &"recover")
	assert_int(BattleField.priority_of(battle, own, recover)).is_equal(recover.priority + 3)
	assert_int(BattleField.priority_of(battle, own, _move(battle, &"giga_drain"))).is_equal(3)
	assert_int(BattleField.priority_of(battle, own, _move(battle, &"tackle"))).is_equal(0)
	var triage := BattleField.ability_of(battle, own)
	assert_int(triage.move_priority(foe, recover, 0)).is_equal(0)


func test_truant_loafs_every_other_move() -> void:
	var battle := _battle([_mon(&"truant")], [_mon(&"", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	assert_array(_users(_turn(battle))).contains([own])
	var lost := _turn(battle)
	assert_array(_users(lost)).not_contains([own])
	var loafing := lost.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.loafing"
	)
	assert_int(loafing.size()).is_equal(1)
	assert_str(loafing[0].values["pokemon"]).is_equal(own.name())
	assert_array(_users(_turn(battle))).contains([own])


func test_truant_starts_afresh_on_a_switch_and_minds_only_its_holder() -> void:
	var battle := _battle([_mon(&"truant"), _mon()], [_mon(&"", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var truant := BattleField.ability_of(battle, own)
	var none: Array[WgBattler] = []
	var tackle := _move(battle, &"tackle")
	assert_str(truant.on_move_prevention_user(battle, own, none, tackle)).is_empty()
	assert_str(truant.on_move_prevention_user(battle, foe, none, tackle)).is_empty()
	truant.on_switch_event(battle, foe, foe)
	assert_str(truant.on_move_prevention_user(battle, own, none, tackle)).is_equal(
		WgBattleEffect.PREVENT
	)
	assert_str(truant.on_move_prevention_user(battle, own, none, tackle)).is_empty()
	truant.on_switch_event(battle, own, battle.sides[0][1])
	assert_str(truant.on_move_prevention_user(battle, own, none, tackle)).is_empty()


func test_skill_link_gives_a_multi_hit_move_its_most_blows() -> void:
	for counts: Array in [[2, 3, 4, 5], [2, 3]]:
		var battle := _battle([_mon(&"skill_link", [&"double_slap"], 100)], [_mon()])
		battle.config.multi_hit_counts.assign(counts)
		var hits := _turn(battle).filter(
			func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.hit_times"
		)
		assert_int(hits[0].values["count"]).is_equal(counts.max())


func test_skill_link_leaves_a_two_blow_move_at_two() -> void:
	var battle := _battle([_mon(&"skill_link", [&"double_kick"], 100)], [_mon()])
	var hits := _turn(battle).filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.hit_times"
	)
	assert_int(hits[0].values["count"]).is_equal(2)
