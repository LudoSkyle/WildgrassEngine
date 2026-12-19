extends GdUnitTestSuite

# Forced uses in a row (design 41, batch 14): Rollout, Ice Ball, Uproar, Bide.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")
const Flinch := preload("res://addons/wildgrass/battle/effects/flinch.gd")
const Protect := preload("res://addons/wildgrass/battle/effects/protect.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const RollEffect := preload("res://addons/wildgrass/battle/effects/rollout.gd")
const UproarEffect := preload("res://addons/wildgrass/battle/effects/uproar.gd")
const BideEffect := preload("res://addons/wildgrass/battle/effects/bide.gd")
const Uproar := preload("res://addons/wildgrass/battle/procedures/uproar.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A battle started, no critical hit: the player's Pokémon (`own`: species,
## moves, level) against a foe (`foe`: the same).
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(
		[_world.make(own[0], own[1], own[2])], [_world.make(foe[0], foe[1], foe[2])]
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## A double started: the player's two Pokémon against two foes, each knowing
## Splash but the first, who knows `known`.
func _double(known: Array) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", known, 50), _world.make(&"plainmon", [&"splash"], 50)],
		[_world.make(&"plainmon", [&"splash"], 50), _world.make(&"plainmon", [&"splash"], 50)]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## A turn, the player's first move chosen unless a move is forced: the keys
## said.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.keys(events)


## `user` uses `id` on `targets` straight through its procedure: the keys said.
func _use(battle: WgBattle, user: WgBattler, id: StringName, targets: Array) -> Array[String]:
	var aimed: Array[WgBattler] = []
	aimed.assign(targets)
	var move := _move(id)
	var start := battle.events.size()
	battle.procedures.procedure_for(move).proceed(battle, user, move, aimed)
	return World.keys(battle.events.slice(start))


func _power(battle: WgBattle, user: WgBattler, target: WgBattler, id: StringName) -> int:
	var move := _move(id)
	return battle.procedures.procedure_for(move).power_of(battle, user, target, move)


# Rollout, Ice Ball


func test_rollout_doubles_five_turns_in_a_row_then_starts_again() -> void:
	var battle := _battle([&"plainmon", [&"rollout"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var powers: Array[int] = []
	for turn in 5:
		powers.append(_power(battle, own, foe, &"rollout"))
		foe.hp = foe.max_hp
		_turn(battle)
	assert_array(powers).is_equal([30, 60, 120, 240, 480])
	assert_bool(battle.has_chosen()).is_false()
	assert_int(own.moves[0].pp).is_equal(9)
	assert_int(_power(battle, own, foe, &"rollout")).is_equal(30)


func test_ice_ball_rolls_as_rollout() -> void:
	var battle := _battle([&"plainmon", [&"ice_ball"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_bool(battle.has_chosen()).is_true()
	assert_int(_power(battle, own, foe, &"ice_ball")).is_equal(60)


func test_defense_curl_used_with_success_doubles_rollout_once_more() -> void:
	var battle := _battle([&"plainmon", [&"rollout"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.remember(_move(&"defense_curl"), 0, false)
	assert_int(_power(battle, own, foe, &"rollout")).is_equal(30)
	own.remember(_move(&"defense_curl"), 0, true)
	assert_int(_power(battle, own, foe, &"rollout")).is_equal(60)
	foe.hp = foe.max_hp
	_turn(battle)
	assert_int(_power(battle, own, foe, &"rollout")).is_equal(120)


func test_a_rollout_that_misses_ends_the_roll() -> void:
	var battle := _battle([&"plainmon", [&"rollout"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	_move(&"rollout").accuracy = 1
	assert_array(_turn(battle)).contains(["wg.battle.avoided.wild"])
	assert_object(own.effect(&"forced_move")).is_null()
	assert_bool(battle.has_chosen()).is_false()
	assert_int(_power(battle, own, foe, &"rollout")).is_equal(30)


func test_a_failure_before_any_roll_ends_nothing_else() -> void:
	var battle := _battle([&"plainmon", [&"rollout"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var other := ForcedMove.new(_move(&"tackle"), foe, 2)
	own.add_effect(other)
	var move := _move(&"rollout")
	var targets: Array[WgBattler] = [foe]
	battle.procedures.procedure_for(move).on_failure(battle, own, move, targets, &"accuracy")
	assert_bool(other.is_dead()).is_false()


func test_a_roll_ends_another_forced_move_as_it_starts() -> void:
	var battle := _battle([&"plainmon", [&"rollout"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var other := ForcedMove.new(_move(&"tackle"), foe, 2)
	own.add_effect(other)
	_use(battle, own, &"rollout", [foe])
	assert_bool(other.is_dead()).is_true()
	assert_object(own.effect(&"forced_move")).is_instanceof(RollEffect)


func test_a_blow_its_target_s_doll_took_keeps_the_roll() -> void:
	var battle := _battle([&"plainmon", [&"rollout"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.add_effect(Substitute.new(battle, foe))
	_use(battle, own, &"rollout", [foe])
	var roll := own.effect(&"forced_move") as RollEffect
	assert_object(roll).is_not_null()
	assert_int(roll.uses).is_equal(1)


# The pause


func test_a_paused_forced_move_waits_while_its_holder_cannot_act() -> void:
	var battle := _battle([&"plainmon", [&"rollout"], 50], [&"plainmon", [&"splash"], 50])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _move(&"tackle")
	for made: ForcedMove in [
		RollEffect.new(tackle, foe, 5),
		UproarEffect.new(tackle, foe, 3),
		BideEffect.new(tackle, own, foe, 3),
	]:
		own.effects.clear()
		own.add_effect(made)
		for status: StringName in [&"sleep", &"freeze"]:
			own.status = status
			made.count_down()
		own.status = &""
		var flinch := Flinch.new(battle, own)
		own.add_effect(flinch)
		flinch.count_down()
		made.count_down()
		assert_int(made.counter).is_equal(5 if made is RollEffect else 3)
		own.effects.erase(flinch)
		made.count_down()
		assert_int(made.counter).is_equal(4 if made is RollEffect else 2)


func test_a_forced_move_without_pause_counts_down_its_holder_asleep() -> void:
	var battle := _battle([&"plainmon", [&"outrage"], 50], [&"plainmon", [&"splash"], 50])
	var own: WgBattler = battle.sides[0][0]
	var rampage := ForcedMove.new(_move(&"outrage"), battle.sides[1][0], 3)
	own.add_effect(rampage)
	own.status = &"sleep"
	rampage.count_down()
	assert_int(rampage.counter).is_equal(2)


# Uproar


func test_uproar_wakes_and_keeps_everyone_awake_three_turns() -> void:
	var battle := _battle([&"plainmon", [&"uproar"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.status = &"sleep"
	foe.status_count = 3
	var keys: Array[String] = []
	for turn in 3:
		foe.hp = foe.max_hp
		keys.append_array(_turn(battle))
	assert_str(foe.status).is_empty()
	assert_int(keys.count("wg.battle.uproar.caused")).is_equal(1)
	assert_int(keys.count("wg.battle.uproar.woke.wild")).is_equal(1)
	assert_int(keys.count("wg.battle.uproar.woke")).is_equal(0)
	assert_int(keys.count("wg.battle.uproar.making")).is_equal(2)
	assert_int(keys.count("wg.battle.uproar.calmed")).is_equal(1)
	assert_int(keys.find("wg.battle.uproar.woke.wild")).is_greater(
		keys.find("wg.battle.uproar.caused")
	)
	assert_int(keys.rfind("wg.battle.uproar.calmed")).is_greater(
		keys.rfind("wg.battle.uproar.making")
	)
	assert_bool(battle.has_chosen()).is_false()
	assert_int(own.moves[0].pp).is_equal(9)
	assert_int(battle.field_effects.size()).is_equal(0)


func test_no_pokemon_falls_asleep_during_an_uproar() -> void:
	var battle := _battle([&"plainmon", [&"uproar"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_use(battle, own, &"uproar", [foe])
	assert_int(battle.field_effects.size()).is_equal(1)
	var start := battle.events.size()
	assert_bool(BattleStatuses.give_status(battle, foe, &"sleep", own)).is_false()
	assert_array(World.keys(battle.events.slice(start))).is_equal(
		["wg.battle.uproar.kept_awake.wild"]
	)
	assert_bool(BattleStatuses.give_status(battle, foe, &"burn", own)).is_true()


func test_a_second_uproar_turn_starts_nothing_again() -> void:
	var battle := _battle([&"plainmon", [&"uproar"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_use(battle, own, &"uproar", [foe])
	var uproar := own.effect(&"forced_move")
	assert_array(_use(battle, own, &"uproar", [foe])).not_contains(["wg.battle.uproar.caused"])
	assert_object(own.effect(&"forced_move")).is_same(uproar)
	assert_int(battle.field_effects.size()).is_equal(1)


func test_the_hush_ends_as_its_maker_faints_and_after_three_turns() -> void:
	var battle := _battle([&"plainmon", [&"uproar"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_use(battle, own, &"uproar", [foe])
	var hush: WgBattleEffect = battle.field_effects[0]
	own.effect(&"forced_move").kill()
	assert_bool(BattleStatuses.give_status(battle, foe, &"sleep", own)).is_false()
	own.hp = 0
	assert_bool(BattleStatuses.give_status(battle, foe, &"sleep", own)).is_true()
	for turn in 2:
		hush.count_down()
	assert_bool(hush.is_dead()).is_false()
	hush.count_down()
	assert_bool(hush.is_dead()).is_true()


func test_an_uproar_that_fails_calms_down_its_first_turn_too() -> void:
	var battle := _battle([&"plainmon", [&"uproar"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	_move(&"uproar").accuracy = 1
	var keys := _turn(battle)
	assert_int(keys.find("wg.battle.uproar.calmed")).is_greater(keys.find("wg.battle.avoided.wild"))
	assert_object(own.effect(&"forced_move")).is_null()
	assert_int(battle.field_effects.size()).is_equal(0)


func test_an_uproar_that_fails_on_its_second_turn_ends() -> void:
	var battle := _battle([&"plainmon", [&"uproar"], 50], [&"plainmon", [&"splash"], 100])
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	_move(&"uproar").accuracy = 1
	assert_array(_turn(battle)).contains(["wg.battle.uproar.calmed"])
	assert_object(own.effect(&"forced_move")).is_null()
	assert_bool(battle.has_chosen()).is_false()
	assert_int(battle.field_effects.size()).is_equal(1)


func test_rest_fails_while_a_pokemon_makes_an_uproar() -> void:
	var battle := _battle([&"plainmon", [&"rest"], 50], [&"plainmon", [&"uproar"], 50])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 10
	_use(battle, foe, &"uproar", [own])
	assert_bool(Uproar.roaring(battle)).is_true()
	assert_array(_use(battle, own, &"rest", [own])).contains(["wg.battle.uproar.kept_awake"])
	assert_str(own.status).is_empty()
	foe.effect(&"forced_move").kill()
	foe.add_effect(ForcedMove.new(_move(&"tackle"), own, 2))
	assert_bool(Uproar.roaring(battle)).is_false()
	_use(battle, own, &"rest", [own])
	assert_str(own.status).is_equal("sleep")


# Bide


func test_bide_stores_two_turns_then_hits_back_twice() -> void:
	var battle := _battle([&"plainmon", [&"bide"], 50], [&"plainmon", [&"tackle"], 50])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var first := _turn(battle)
	assert_array(first).contains(["wg.battle.used"])
	assert_int(first.find("wg.battle.bide.storing")).is_greater(first.find("wg.battle.used"))
	var second := _turn(battle)
	assert_array(second).not_contains(["wg.battle.used"])
	assert_array(second).contains(["wg.battle.bide.storing"])
	var stored := own.max_hp - own.hp
	assert_int(stored).is_greater(0)
	assert_int(foe.hp).is_equal(foe.max_hp)
	var third := _turn(battle)
	assert_array(third).contains(["wg.battle.bide.unleashed"])
	assert_array(third).not_contains(["wg.battle.used", "wg.battle.bide.storing"])
	assert_int(foe.max_hp - foe.hp).is_equal(mini(2 * stored, foe.max_hp))
	assert_bool(battle.has_chosen()).is_false()
	assert_int(own.moves[0].pp).is_equal(9)


func test_bide_with_nothing_stored_fails() -> void:
	var battle := _battle([&"plainmon", [&"bide"], 50], [&"plainmon", [&"splash"], 50])
	_turn(battle)
	assert_array(_turn(battle)).not_contains(["wg.battle.failed"])
	var third := _turn(battle)
	assert_int(third.find("wg.battle.failed")).is_greater(third.find("wg.battle.bide.unleashed"))
	assert_int(battle.sides[1][0].hp).is_equal(battle.sides[1][0].max_hp)


func test_bide_hits_a_ghost_through_protect() -> void:
	var battle := _battle([&"flamon", [&"bide"], 50], [&"spookmon", [&"hex"], 50])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	_turn(battle)
	var stored := own.max_hp - own.hp
	foe.add_effect(Protect.new(&"protect"))
	_move(&"bide").accuracy = 1
	_turn(battle)
	assert_int(foe.max_hp - foe.hp).is_equal(mini(2 * stored, foe.max_hp))
	assert_int(foe.hp).is_less(foe.max_hp)


func test_bide_stores_only_blows_of_moves_since_its_first_turn() -> void:
	var battle := _battle([&"plainmon", [&"bide"], 50], [&"plainmon", [&"splash"], 50])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _move(&"tackle")
	own.take_damage(battle.turn, 7, foe, tackle)
	var bide := BideEffect.new(_move(&"bide"), own, foe, 3)
	own.add_effect(bide)
	own.take_damage(battle.turn, 5, foe, tackle)
	own.take_damage(battle.turn, 11, null, tackle)
	own.take_damage(battle.turn, 13, foe, null)
	own.take_damage(battle.turn, 3, own, tackle)
	assert_int(bide.stored()).is_equal(8)


func test_bide_hits_the_last_pokemon_that_hit_its_user_this_turn() -> void:
	var battle := _double([&"bide"])
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var near: WgBattler = battle.sides[1][0]
	var far: WgBattler = battle.sides[1][1]
	var tackle := _move(&"tackle")
	var bide := BideEffect.new(_move(&"bide"), own, near, 1)
	own.add_effect(bide)
	own.take_damage(battle.turn, 20, far, tackle)
	own.take_damage(battle.turn, 5, near, null)
	_use(battle, own, &"bide", [near])
	assert_int(far.max_hp - far.hp).is_equal(40)
	assert_int(near.hp).is_equal(near.max_hp)
	own.take_damage(battle.turn, 10, ally, tackle)
	_use(battle, own, &"bide", [near])
	assert_int(ally.max_hp - ally.hp).is_equal(60)


func test_bide_hits_a_foe_drawn_when_none_hit_it_this_turn() -> void:
	var hit := {}
	for seed in 10:
		var battle := _double([&"bide"])
		battle.seed_all(seed)
		var own: WgBattler = battle.sides[0][0]
		var far: WgBattler = battle.sides[1][1]
		own.add_effect(BideEffect.new(_move(&"bide"), own, far, 1))
		own.take_damage(battle.turn - 1, 20, far, _move(&"tackle"))
		_use(battle, own, &"bide", [far])
		for foe: WgBattler in battle.sides[1]:
			if foe.hp < foe.max_hp:
				hit[foe.position] = true
	assert_array(hit.keys()).contains_exactly_in_any_order([0, 1])


func test_bide_leaves_out_an_attacker_no_longer_on_the_field() -> void:
	var battle := _double([&"bide"])
	var own: WgBattler = battle.sides[0][0]
	var near: WgBattler = battle.sides[1][0]
	var far: WgBattler = battle.sides[1][1]
	own.add_effect(BideEffect.new(_move(&"bide"), own, far, 1))
	own.take_damage(battle.turn, 20, far, _move(&"tackle"))
	far.hp = 0
	_use(battle, own, &"bide", [far])
	assert_int(near.max_hp - near.hp).is_equal(40)


func test_bide_with_no_foe_standing_reaches_none() -> void:
	var battle := _battle([&"plainmon", [&"bide"], 50], [&"plainmon", [&"splash"], 50])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 0
	var move := _move(&"bide")
	var none: Array[WgBattler] = []
	assert_bool(battle.procedures.procedure_for(move).proceed(battle, own, move, none)).is_false()


# The batch


func test_their_effect_takes_no_draw_whatever_its_chance() -> void:
	var battle := _battle([&"plainmon", [&"rollout"], 50], [&"plainmon", [&"splash"], 50])
	var own: WgBattler = battle.sides[0][0]
	var one: Array[WgBattler] = [battle.sides[1][0]]
	for id: StringName in [&"rollout", &"uproar", &"bide"]:
		var move := _move(id).duplicate() as WgMove
		move.effect_chance = 1
		var sure := battle.procedures.procedure_for(move)
		for _try in 20:
			assert_bool(sure.effect_working(battle, own, move, one)).is_true()


func test_each_move_of_the_batch_has_its_procedure() -> void:
	for id: StringName in [&"rollout", &"ice_ball", &"uproar", &"bide"]:
		assert_bool(_world.battles.has_procedure(id)).is_true()
