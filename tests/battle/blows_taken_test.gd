extends GdUnitTestSuite

# The damage each battler took (design 41, batch 4), and the moves whose
# power doubles on it or on the order: Assurance, Avalanche, Revenge,
# Payback, Retaliate.

const World := preload("res://tests/support/battle_world.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit, the damage's random factor at
## 100: the player's flamon knowing `known` against a plainmon of level 100
## knowing `foe_known`; nothing said yet.
func _battle(known: Array, foe_known: Array = [&"splash"]) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"flamon", known), _world.make(&"aquamon", known)],
		[_world.make(&"plainmon", foe_known, 100), _world.make(&"leafmon", foe_known, 100)]
	)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.config.random_max = 100
	battle.start()
	battle.events.clear()
	return battle


## The power of `move_id` from `user` on `target`.
func _power(battle: WgBattle, move_id: StringName, user: WgBattler, target: WgBattler) -> int:
	var move := _world.moves.find(move_id)
	return battle.procedures.procedure_for(move).power_of(battle, user, target, move)


## A turn, the player's first move chosen: its events.
func _turn(battle: WgBattle) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	return events


## The HP `battler` lost in `events`, blow by blow.
static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler:
			found.append(event.from - event.to)
	return found


# --- The damage taken -------------------------------------------------------------


func test_a_blow_is_kept_with_its_turn_its_user_its_move_and_its_hp() -> void:
	var battle := _battle([&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var lost := _lost(_turn(battle), foe)
	assert_int(foe.damage_taken.size()).is_equal(1)
	var taken := foe.damage_taken[0]
	assert_int(taken["turn"]).is_equal(1)
	assert_int(taken["lost"]).is_equal(lost[0])
	assert_object(WgBattler.dealer(taken)).is_same(own)
	assert_object(taken["move"]).is_same(_world.moves.find(&"tackle"))
	assert_bool(taken["ko"]).is_false()
	assert_array(foe.damage_on(1)).is_equal([taken])
	assert_array(foe.damage_on(2)).is_empty()


func test_hp_lost_to_no_move_is_kept_with_no_user() -> void:
	var battle := _battle([&"tackle"])
	var foe: WgBattler = battle.sides[1][0]
	battle.hurt(foe, foe.hp)
	var taken := foe.damage_taken[0]
	assert_object(WgBattler.dealer(taken)).is_null()
	assert_object(taken["move"]).is_null()
	assert_bool(taken["ko"]).is_true()


func test_a_blow_its_doll_took_is_not_kept() -> void:
	var battle := _battle([&"tackle"])
	var foe: WgBattler = battle.sides[1][0]
	foe.add_effect(Substitute.new(battle, foe))
	_turn(battle)
	assert_array(foe.damage_taken).is_empty()


# --- Revenge, Avalanche -----------------------------------------------------------


func test_revenge_doubles_on_a_target_that_hurt_its_user_this_turn() -> void:
	var battle := _battle([&"revenge"], [&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_bool(foe.damage_taken.is_empty()).is_false()
	var revenge := _world.moves.find(&"revenge")
	var lost := _lost(events, foe)
	assert_int(lost[0]).is_equal(BattleFormulas.damage(battle, own, foe, revenge, false, 120))


func test_revenge_and_avalanche_don_t_double_on_another_s_blow_or_last_turn_s() -> void:
	var battle := _battle([&"revenge"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var other: WgBattler = battle.sides[1][1]
	battle.turn = 3
	var tackle := _world.moves.find(&"tackle")
	battle.hurt(own, 1, &"effective", [], other, tackle)
	assert_int(_power(battle, &"revenge", own, foe)).is_equal(60)
	battle.hurt(own, 1, &"effective", [], foe, tackle)
	assert_int(_power(battle, &"revenge", own, foe)).is_equal(120)
	assert_int(_power(battle, &"avalanche", own, foe)).is_equal(120)
	battle.turn = 4
	assert_int(_power(battle, &"revenge", own, foe)).is_equal(60)


# --- Assurance --------------------------------------------------------------------


func test_assurance_doubles_on_a_target_that_lost_hp_this_turn_whatever_hurt_it() -> void:
	var battle := _battle([&"assurance"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.turn = 2
	assert_int(_power(battle, &"assurance", own, foe)).is_equal(60)
	battle.hurt(foe, 1)
	assert_int(_power(battle, &"assurance", own, foe)).is_equal(120)
	battle.turn = 3
	assert_int(_power(battle, &"assurance", own, foe)).is_equal(60)


# --- Payback ----------------------------------------------------------------------


func test_payback_doubles_on_a_target_that_acted_first() -> void:
	var battle := _battle([&"payback"], [&"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_int(_power(battle, &"payback", own, foe)).is_equal(50)
	foe.acted = true
	assert_int(_power(battle, &"payback", own, foe)).is_equal(100)


func test_payback_after_a_target_that_moved_with_no_damage_doubles_in_the_turn() -> void:
	var battle := _battle([&"payback"], [&"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.stages[&"speed"] = -6
	var payback := _world.moves.find(&"payback")
	var lost := _lost(_turn(battle), foe)
	assert_int(lost[0]).is_equal(BattleFormulas.damage(battle, own, foe, payback, false, 100))


func test_payback_does_not_double_on_a_target_sent_out_this_turn_having_acted_before() -> void:
	var battle := _battle([&"splash"], [&"payback"])
	var back: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	# It acted on its last turn out.
	back.acted = true
	battle.choose(WgBattleChoice.switch_to(1))
	var payback := _world.moves.find(&"payback")
	assert_int(_lost(battle.play_turn(), back)[0]).is_equal(
		BattleFormulas.damage(battle, foe, back, payback, false, 50)
	)


# --- Retaliate --------------------------------------------------------------------


func test_retaliate_doubles_when_one_of_its_team_fainted_last_turn() -> void:
	var battle := _battle([&"retaliate"])
	var own: WgBattler = battle.sides[0][0]
	var mate: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	battle.turn = 2
	battle.hurt(mate, mate.hp)
	assert_int(_power(battle, &"retaliate", own, foe)).is_equal(70)
	battle.turn = 3
	assert_int(_power(battle, &"retaliate", own, foe)).is_equal(140)
	battle.turn = 4
	assert_int(_power(battle, &"retaliate", own, foe)).is_equal(70)


func test_retaliate_reads_its_own_team_not_the_player_s() -> void:
	var battle := _battle([&"retaliate"], [&"retaliate"])
	var own: WgBattler = battle.sides[0][0]
	var mate: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var foe_mate: WgBattler = battle.sides[1][1]
	battle.turn = 2
	battle.hurt(mate, mate.hp)
	battle.turn = 3
	assert_int(_power(battle, &"retaliate", foe, own)).is_equal(70)
	battle.hurt(foe_mate, foe_mate.hp)
	battle.turn = 4
	assert_int(_power(battle, &"retaliate", foe, own)).is_equal(140)
	assert_int(_power(battle, &"retaliate", own, foe)).is_equal(70)


func test_retaliate_doesn_t_read_a_partner_trainer_s_pokemon() -> void:
	var battle := _battle([&"retaliate"])
	var own: WgBattler = battle.sides[0][0]
	var mate: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	mate.trainer_index = 1
	battle.turn = 2
	battle.hurt(mate, mate.hp)
	battle.turn = 3
	assert_int(_power(battle, &"retaliate", own, foe)).is_equal(70)


func test_retaliate_needs_a_faint_not_a_blow() -> void:
	var battle := _battle([&"retaliate"])
	var own: WgBattler = battle.sides[0][0]
	var mate: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	battle.turn = 2
	battle.hurt(mate, 1)
	battle.turn = 3
	assert_int(_power(battle, &"retaliate", own, foe)).is_equal(70)
