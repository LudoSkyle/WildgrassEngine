extends GdUnitTestSuite

# Damage set by the move, or power known only during the use (design 41,
# batch 7): Psywave, Endeavor, Final Gambit, Trump Card, Magnitude, Triple
# Kick, Present.

const World := preload("res://tests/support/battle_world.gd")
const Psywave := preload("res://addons/wildgrass/battle/procedures/psywave.gd")
const Magnitude := preload("res://addons/wildgrass/battle/procedures/magnitude.gd")
const Present := preload("res://addons/wildgrass/battle/procedures/present.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const OutOfReach := preload("res://addons/wildgrass/battle/effects/out_of_reach.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const Weighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit, the damage's random factor at
## 100: the player's `species` of level `level` knowing `known` against a
## `foe` of level 100 knowing `foe_known`; nothing said yet.
func _battle(
	known: Array,
	foe := &"plainmon",
	level := 50,
	species := &"flamon",
	foe_known: Array = [&"splash"]
) -> WgBattle:
	var battle := _world.battle(
		[_world.make(species, known, level)], [_world.make(foe, foe_known, 100)]
	)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.config.random_max = 100
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func _procedure(battle: WgBattle, id: StringName) -> WgMoveProcedure:
	return battle.procedures.procedure_for(_move(id))


## A turn, the player's move in slot `slot` chosen: its events.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## The HP `battler` lost in `events`, each loss.
static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler and event.to < event.from:
			found.append(event.from - event.to)
	return found


## A copy of `random`: what it draws next, drawn without moving it.
static func _probe(random: RandomNumberGenerator) -> RandomNumberGenerator:
	var probe := RandomNumberGenerator.new()
	probe.seed = random.seed
	probe.state = random.state
	return probe


## `battle`'s accuracy draws moved on until its next two give a hit then a
## miss at 90.
static func _hit_then_miss(battle: WgBattle) -> void:
	while true:
		var probe := _probe(battle.accuracy_random)
		if probe.randi_range(0, 99) < 90 and probe.randi_range(0, 99) >= 90:
			return
		battle.accuracy_random.randi()


# --- Psywave ------------------------------------------------------------------


func test_psywave_deals_its_user_s_level_times_51_to_150_percent_rounded_down() -> void:
	var found := []
	for drawn: Array in [[50, 1], [50, 100], [1, 49], [1, 50], [100, 51], [7, 65]]:
		found.append(Psywave.damage_for(drawn[0], drawn[1]))
	assert_array(found).is_equal([25, 75, 0, 1, 101, 8])


func test_psywave_draws_its_damage_and_may_deal_0_at_level_1() -> void:
	var battle := _battle([&"psywave"], &"plainmon", 1)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var procedure := _procedure(battle, &"psywave")
	while _probe(battle.random).randi_range(1, 100) > 49:
		battle.random.randi()
	assert_int(procedure.damage_of(battle, own, foe, _move(&"psywave"), false)).is_equal(0)
	own.level = 100
	var roll := _probe(battle.random).randi_range(1, 100)
	assert_int(procedure.damage_of(battle, own, foe, _move(&"psywave"), false)).is_equal(roll + 50)


# --- Endeavor -----------------------------------------------------------------


func test_endeavor_brings_its_target_down_to_its_user_s_hp() -> void:
	var battle := _battle([&"endeavor"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 30
	var events := _turn(battle)
	assert_int(foe.hp).is_equal(30)
	assert_array(World.keys(events)).not_contains(["wg.battle.failed"])
	assert_bool(own.last_used()["success"]).is_true()


func test_endeavor_fails_on_a_target_with_no_more_hp_than_its_user() -> void:
	for gap: int in [0, -5]:
		var battle := _battle([&"endeavor"])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		foe.hp = 40
		own.hp = 40 - gap
		var events := _turn(battle)
		assert_int(foe.hp).is_equal(40)
		assert_array(World.keys(events)).contains(["wg.battle.failed"])
		assert_bool(own.last_used()["success"]).is_false()


func test_endeavor_fails_before_a_ghost_is_asked_but_a_ghost_with_more_hp_is_immune() -> void:
	var battle := _battle([&"endeavor"], &"spookmon")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = foe.hp
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.failed"])
	assert_array(keys).not_contains(["wg.battle.no_effect.wild"])
	own.hp = 1
	var hp := foe.hp
	keys = World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.no_effect.wild"])
	assert_int(foe.hp).is_equal(hp)


func test_endeavor_goes_past_a_doll_and_leaves_no_dealer_for_revenge() -> void:
	var battle := _battle([&"endeavor"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var doll := Substitute.new(battle, foe)
	foe.add_effect(doll)
	var shield := doll.hp
	own.hp = 10
	_turn(battle)
	assert_int(foe.hp).is_equal(10)
	assert_int(doll.hp).is_equal(shield)
	assert_int(foe.damage_taken.back()["lost"]).is_equal(foe.max_hp - 10)
	assert_object(WgBattler.dealer(foe.damage_taken.back())).is_null()


func test_endeavor_on_several_leaves_one_with_no_more_hp_untouched() -> void:
	_move(&"endeavor").target = &"adjacent_all_foe"
	var own := [_world.make(&"flamon", [&"endeavor"]), _world.make(&"flamon", [&"splash"])]
	var foes := [_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])]
	var battle := _world.battle(own, foes)
	battle.setup.double = true
	battle.start()
	var user: WgBattler = battle.sides[0][0]
	var low: WgBattler = battle.sides[1][1]
	user.hp = 20
	low.hp = 10
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.choose(WgBattleChoice.use(0, 0, 1))
	battle.play_turn()
	assert_int((battle.sides[1][0] as WgBattler).hp).is_equal(20)
	assert_int(low.hp).is_equal(10)
	assert_array(low.damage_taken).is_empty()


# --- Final Gambit -------------------------------------------------------------


func test_final_gambit_faints_its_user_then_deals_its_hp_with_no_effectiveness_said() -> void:
	var battle := _battle([&"final_gambit"], &"leafmon")
	_move(&"final_gambit").type = &"fire"
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 60
	var events := _turn(battle)
	assert_bool(own.is_alive()).is_false()
	assert_array(_lost(events, foe)).is_equal([60])
	var said := World.said(events)
	assert_int(said.find("hp flamon")).is_less(said.find("hp leafmon"))
	assert_array(World.keys(events)).not_contains(["wg.battle.super_effective.wild"])


func test_final_gambit_missing_or_kept_off_spares_its_user() -> void:
	var battle := _battle([&"final_gambit"], &"spookmon")
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_bool(own.is_alive()).is_true()
	battle = _battle([&"final_gambit"])
	own = battle.sides[0][0]
	battle.sides[1][0].stages[&"evasion"] = 6
	_move(&"final_gambit").accuracy = 1
	_turn(battle)
	assert_bool(own.is_alive()).is_true()


func test_final_gambit_s_blow_goes_to_a_doll() -> void:
	var battle := _battle([&"final_gambit"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var doll := Substitute.new(battle, foe)
	foe.add_effect(doll)
	var shield := doll.hp
	own.hp = 5
	var hp := foe.hp
	_turn(battle)
	assert_int(foe.hp).is_equal(hp)
	assert_int(doll.hp).is_equal(shield - 5)


func test_final_gambit_last_against_last_faints_both_and_the_battle_is_lost() -> void:
	var battle := _battle([&"final_gambit"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 60
	foe.hp = 30
	_turn(battle)
	assert_bool(foe.is_alive()).is_false()
	assert_str(String(battle.result)).is_equal("lost")


# --- Trump Card ---------------------------------------------------------------


func test_trump_card_s_power_follows_its_pp_left_and_is_40_with_no_slot() -> void:
	var battle := _battle([&"trump_card"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var procedure := _procedure(battle, &"trump_card")
	var found := []
	for pp in 6:
		own.moves[0].pp = pp
		found.append(procedure.power_of(battle, own, foe, _move(&"trump_card")))
	found.append(procedure.power_of(battle, foe, own, _move(&"trump_card")))
	assert_array(found).is_equal([200, 80, 60, 50, 40, 40, 40])


func test_trump_card_reads_its_pp_once_this_use_is_paid() -> void:
	var battle := _battle([&"trump_card"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.moves[0].pp = 1
	var expected := _procedure(battle, &"trump_card")
	own.moves[0].pp = 0
	var at_200 := expected.damage_of(battle, own, foe, _move(&"trump_card"), false)
	own.moves[0].pp = 1
	assert_array(_lost(_turn(battle), foe)).is_equal([at_200])


func test_trump_card_cannot_miss_but_does_not_reach_out_of_reach() -> void:
	var battle := _battle([&"trump_card"])
	var foe: WgBattler = battle.sides[1][0]
	foe.stages[&"evasion"] = 6
	for each in 5:
		foe.hp = foe.max_hp
		assert_array(_lost(_turn(battle), foe)).has_size(1)
	foe.add_effect(OutOfReach.new([], []))
	assert_array(_lost(_turn(battle), foe)).is_empty()


# --- Magnitude ----------------------------------------------------------------


func test_magnitude_s_draw_gives_its_magnitude_and_power() -> void:
	var found := []
	for dice: int in [0, 4, 5, 14, 15, 34, 35, 64, 65, 84, 85, 94, 95, 99]:
		var row := Magnitude.magnitude_for(dice)
		found.append([row[1], row[2]])
	assert_array(found).is_equal(
		[
			[4, 10],
			[4, 10],
			[5, 30],
			[5, 30],
			[6, 50],
			[6, 50],
			[7, 70],
			[7, 70],
			[8, 90],
			[8, 90],
			[9, 110],
			[9, 110],
			[10, 150],
			[10, 150]
		]
	)


func test_magnitude_draws_once_a_use_says_it_and_plays_a_copy_of_its_power() -> void:
	var battle := _battle([&"magnitude"])
	var own: WgBattler = battle.sides[0][0]
	var row := Magnitude.magnitude_for(_probe(battle.random).randi_range(0, 99))
	var played := _procedure(battle, &"magnitude").played_move(battle, own, _move(&"magnitude"))
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.magnitude." + str(row[1])])
	assert_int(played.power).is_equal(row[2])
	assert_int(_move(&"magnitude").power).is_equal(0)
	(
		assert_int(
			_procedure(battle, &"magnitude").power_of(battle, own, battle.sides[1][0], played)
		)
		. is_equal(row[2])
	)


func test_magnitude_is_said_right_after_its_use() -> void:
	var battle := _battle([&"magnitude"])
	var keys := World.keys(_turn(battle))
	var used := keys.rfind("wg.battle.used")
	assert_str(keys[used + 1]).starts_with("wg.battle.magnitude.")


func test_magnitude_reads_70_to_the_ai() -> void:
	var battle := _battle([&"magnitude"])
	var power := _procedure(battle, &"magnitude").power_of(
		battle, battle.sides[0][0], battle.sides[1][0], _move(&"magnitude")
	)
	assert_int(power).is_equal(70)


func test_magnitude_hits_each_target_with_the_one_magnitude_drawn() -> void:
	var own := [_world.make(&"flamon", [&"magnitude"]), _world.make(&"flamon", [&"splash"])]
	var foes := [_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])]
	_move(&"magnitude").target = &"adjacent_all_foe"
	var battle := _world.battle(own, foes)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.config.random_max = 100
	battle.start()
	battle.events.clear()
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.choose(WgBattleChoice.use(0, 0, 0))
	var events := battle.play_turn()
	var first := _lost(events, battle.sides[1][0])
	assert_array(first).has_size(1)
	assert_array(_lost(events, battle.sides[1][1])).is_equal(first)


func test_magnitude_deals_twice_its_damage_underground() -> void:
	var battle := _battle([&"magnitude"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var procedure := _procedure(battle, &"magnitude")
	var played := procedure.played_move(battle, own, _move(&"magnitude"))
	var plain := procedure.damage_of(battle, own, foe, played, false)
	var config := battle.config
	foe.add_effect(
		OutOfReach.new(
			config.out_of_reach_moves["dig"],
			config.reaching_procedures,
			config.out_of_reach_doubled["dig"]
		)
	)
	assert_int(procedure.damage_of(battle, own, foe, played, false)).is_between(
		plain * 2 - 1, plain * 2 + 1
	)


# --- Triple Kick --------------------------------------------------------------


func test_triple_kick_kicks_three_times_harder_each_its_effectiveness_said_at_the_last() -> void:
	var battle := _battle([&"triple_kick"], &"leafmon")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_move(&"triple_kick").accuracy = 0
	_move(&"triple_kick").type = &"fire"
	var expected: Array[int] = []
	for power: int in [10, 20, 30]:
		var kick := _move(&"triple_kick").duplicate() as WgMove
		kick.power = power
		expected.append(_procedure(battle, &"triple_kick").damage_of(battle, own, foe, kick, false))
	var events := _turn(battle)
	assert_array(_lost(events, foe)).is_equal(expected)
	var said := World.said(events)
	assert_int(said.count("wg.battle.super_effective.wild")).is_equal(1)
	assert_int(said.find("wg.battle.super_effective.wild")).is_greater(said.rfind("hp leafmon"))
	assert_dict(_values(events, "wg.battle.hit_times")).is_equal({"count": 3, "plural": true})


func test_triple_kick_draws_its_accuracy_again_and_a_miss_ends_its_kicks() -> void:
	var battle := _battle([&"triple_kick"], &"leafmon")
	_move(&"triple_kick").type = &"fire"
	var foe: WgBattler = battle.sides[1][0]
	_hit_then_miss(battle)
	var events := _turn(battle)
	assert_array(_lost(events, foe)).has_size(1)
	var keys := World.keys(events)
	assert_array(keys).contains(["wg.battle.avoided.wild"])
	assert_array(keys).not_contains(["wg.battle.super_effective.wild"])
	assert_dict(_values(events, "wg.battle.hit_times")).is_equal({"count": 1, "plural": false})


func test_triple_kick_with_skill_link_or_the_loaded_dice_draws_its_accuracy_once() -> void:
	for more: Dictionary in [{"ability": &"skill_link"}, {"held_item": &"loaded_dice"}]:
		var battle := _world.battle(
			[_world.make(&"flamon", [&"triple_kick"], 50, more)],
			[_world.make(&"plainmon", [&"splash"], 100)]
		)
		battle.config.critical_rates.assign([0])
		battle.start()
		_hit_then_miss(battle)
		assert_array(_lost(_turn(battle), battle.sides[1][0])).has_size(3)


func test_triple_kick_stops_once_its_target_faints() -> void:
	var battle := _battle([&"triple_kick"])
	var foe: WgBattler = battle.sides[1][0]
	_world.moves.find(&"triple_kick").accuracy = 0
	foe.hp = 1
	var events := _turn(battle)
	assert_array(_lost(events, foe)).is_equal([1])
	assert_dict(_values(events, "wg.battle.hit_times")).is_equal({"count": 1, "plural": false})


func test_triple_kick_stops_once_its_user_faints_and_then_gives_no_added_effect() -> void:
	var kick := _move(&"triple_kick")
	kick.accuracy = 0
	kick.flags.append(&"contact")
	kick.stat_changes.assign([{"stat": &"defense", "stages": -1}])
	var foe_mon := _world.make(&"plainmon", [&"splash"], 100, {"ability": &"rough_skin"})
	var battle := _world.battle([_world.make(&"flamon", [&"triple_kick"])], [foe_mon])
	battle.config.critical_rates.assign([0])
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 1
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	assert_array(_lost(events, foe)).has_size(1)
	assert_int(foe.stages.get(&"defense", 0)).is_equal(0)


func test_triple_kick_s_added_effect_still_meets_the_doll_as_the_multi_hit_moves() -> void:
	var kick := _move(&"triple_kick")
	kick.accuracy = 0
	kick.statuses.assign([{"status": &"paralysis", "chance": 100}])
	var battle := _battle([&"triple_kick"])
	var foe: WgBattler = battle.sides[1][0]
	foe.add_effect(Substitute.new(battle, foe))
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed_to_affect.wild"])
	assert_str(String(foe.status)).is_empty()


## The values of the message of `key` in `events`; {} if none.
static func _values(events: Array[WgBattleEvent], key: String) -> Dictionary:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event.values
	return {}


# --- Present ------------------------------------------------------------------


func test_present_s_draw_gives_40_80_120_or_a_heal() -> void:
	var found := []
	for roll: int in [1, 40, 41, 70, 71, 80, 81, 100]:
		found.append(Present.power_for(roll))
	assert_array(found).is_equal([40, 40, 80, 80, 120, 120, 0, 0])


func test_present_plays_a_copy_of_the_power_drawn_and_the_ai_reads_its_own_draw() -> void:
	var battle := _battle([&"present"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var procedure := _procedure(battle, &"present")
	var power := Present.power_for(_probe(battle.random).randi_range(1, 100))
	var played := procedure.played_move(battle, own, _move(&"present"))
	assert_int(played.power).is_equal(power)
	var state := battle.random.state
	assert_int(procedure.power_of(battle, own, foe, played)).is_equal(power)
	assert_int(battle.random.state).is_equal(state)
	power = Present.power_for(_probe(battle.random).randi_range(1, 100))
	assert_int(procedure.power_of(battle, own, foe, _move(&"present"))).is_equal(power)
	assert_int(battle.random.state).is_not_equal(state)


## The player's Present played with power `power` on the foe at `foe_hp`
## (its max: -1): its events.
func _present(battle: WgBattle, power: int, foe_hp := -1) -> Array[WgBattleEvent]:
	var foe: WgBattler = battle.sides[1][0]
	if foe_hp >= 0:
		foe.hp = foe_hp
	var played := _move(&"present").duplicate() as WgMove
	played.power = power
	played.set_meta(Present.DRAWN, true)
	var targets: Array[WgBattler] = [foe]
	battle.events.clear()
	_procedure(battle, &"present").proceed(battle, battle.sides[0][0], played, targets)
	return battle.events


func test_present_hurts_on_a_power_drawn_and_heals_none() -> void:
	var battle := _battle([&"present"])
	var foe: WgBattler = battle.sides[1][0]
	_move(&"present").accuracy = 0
	var events := _present(battle, 40, 100)
	assert_int(foe.hp).is_less(100)
	assert_array(World.keys(events)).not_contains(["wg.battle.hp_restored.wild"])


func test_present_heals_a_quarter_on_0_or_says_its_target_is_full_or_blocked() -> void:
	var battle := _battle([&"present"])
	var foe: WgBattler = battle.sides[1][0]
	_move(&"present").accuracy = 0
	_present(battle, 0, 10)
	@warning_ignore("integer_division")
	assert_int(foe.hp).is_equal(10 + foe.max_hp / 4)
	var keys := World.keys(_present(battle, 0, foe.max_hp))
	assert_array(keys).contains(["wg.battle.hp_full.wild"])
	foe.add_effect(HealBlock.new())
	keys = World.keys(_present(battle, 0, 10))
	assert_array(keys).contains(["wg.battle.heal_prevented.wild"])
	assert_int(foe.hp).is_equal(10)


# --- The AI's weighings -------------------------------------------------------


func test_the_ai_weighs_triple_kick_for_six_times_its_power() -> void:
	var battle := _battle([&"triple_kick"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var weigh: Callable = battle.procedures.ai_weighing_of(&"triple_kick", 3)["weigh"]
	var move := _move(&"triple_kick")
	var expected := (
		Weighing.kind_weight(battle, move, own, foe)
		* Weighing.power_weight(battle, 60 * Weighing.effectiveness(battle, move, own, foe))
	)
	assert_float(float(weigh.call(battle, move, own, foe))).is_equal_approx(expected, 0.000001)
	assert_dict(battle.procedures.ai_weighing_of(&"triple_kick", 2)).is_empty()


func test_the_ai_weighs_endeavor_by_the_hp_between_from_level_4() -> void:
	var battle := _battle([&"endeavor"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var move := _move(&"endeavor")
	var simple: Callable = battle.procedures.ai_weighing_of(&"endeavor", 1)["weigh"]
	var scaled: Callable = battle.procedures.ai_weighing_of(&"endeavor", 4)["weigh"]
	var kind := Weighing.kind_weight(battle, move, own, foe)
	var mean := (own.max_hp + foe.max_hp) / 2.0
	own.hp = foe.hp
	var state := battle.random.state
	var low := float(scaled.call(battle, move, own, foe))
	assert_float(low).is_between(0.25, 0.5)
	assert_int(battle.random.state).is_not_equal(state)
	own.hp = foe.hp - 1
	assert_float(float(simple.call(battle, move, own, foe))).is_equal_approx(kind, 0.000001)
	assert_float(float(scaled.call(battle, move, own, foe))).is_equal_approx(
		kind * (0.5 + 1.5 / mean), 0.000001
	)
	own.hp = 1
	foe.hp = foe.max_hp
	assert_float(float(scaled.call(battle, move, own, foe))).is_equal_approx(kind * 1.5, 0.000001)


func test_the_ai_weighs_endeavor_nothing_on_a_ghost() -> void:
	var battle := _battle([&"endeavor"], &"spookmon")
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var simple: Callable = battle.procedures.ai_weighing_of(&"endeavor", 1)["weigh"]
	assert_float(float(simple.call(battle, _move(&"endeavor"), own, battle.sides[1][0]))).is_zero()
