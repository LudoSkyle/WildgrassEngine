extends GdUnitTestSuite

# Moves changing the turn's order (design 41, batch 15): Pursuit, Round,
# After You, Quash, Instruct; the turn's actions left.

const World := preload("res://tests/support/battle_world.gd")
const BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")
const ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")
const Instructed := preload("res://addons/wildgrass/battle/effects/instructed.gd")
const Instruct := preload("res://addons/wildgrass/battle/procedures/instruct.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Pokémon from `made`: each `[species, moves, level]`.
func _made(made: Array) -> Array:
	return made.map(func(one: Array) -> WgPokemon: return _world.make(one[0], one[1], one[2]))


## A battle started, no critical hit: the player's Pokémon against the
## foes, a double with two on each side, a triple with three.
func _battle(own: Array, foe: Array, places := 1) -> WgBattle:
	var battle := _world.battle(_made(own), _made(foe))
	battle.setup.double = places == 2
	battle.setup.triple = places == 3
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## A turn, the player's choices made in order: its events.
func _turn(battle: WgBattle, choices: Array) -> Array[WgBattleEvent]:
	for choice: WgBattleChoice in choices:
		battle.choose(choice)
	return battle.play_turn()


## Who used a move, in order.
func _users(events: Array[WgBattleEvent]) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for event in events:
		if event.kind == &"message" and event.key.begins_with("wg.battle.used"):
			found.append(event.battler)
	return found


func _action(battle: WgBattle, battler: WgBattler, choice: WgBattleChoice) -> Dictionary:
	return BattleOrder.action(battle, battler, choice)


# The actions left


func test_no_action_is_played_once_the_battle_is_over() -> void:
	# The faster wild foe runs away before a move of priority -7.
	_world._move(&"last_word", &"normal", WgMove.Category.PHYSICAL, 40, {"priority": -7})
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"last_word"], 30)], [_world.make(&"flamon", [&"tackle"], 40)]
	)
	battle.setup.foe_flees = true
	battle.start()
	battle.events.clear()
	var events := _turn(battle, [WgBattleChoice.use(0)])
	assert_str(battle.result).is_equal("foe_fled")
	assert_array(_users(events)).is_empty()


# Pursuit


func test_pursuit_hits_first_a_pokemon_switching_out() -> void:
	var battle := _battle(
		[[&"plainmon", [&"tackle"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"pursuit"], 30]]
	)
	var leaving: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle, [WgBattleChoice.switch_to(1)])
	assert_array(_users(events)).is_equal([foe])
	assert_int(leaving.hp).is_less(leaving.max_hp)
	assert_object(battle.active(0, 0)).is_same(battle.sides[0][1])
	assert_int(battle.sides[0][1].hp).is_equal(battle.sides[0][1].max_hp)


func test_pursuit_doubles_on_a_pokemon_yet_to_switch_out() -> void:
	var battle := _battle([[&"plainmon", [&"tackle"], 50]], [[&"plainmon", [&"pursuit"], 50]])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var move := _move(&"pursuit")
	var pursuit := battle.procedures.procedure_for(move)
	assert_int(pursuit.power_of(battle, foe, own, move)).is_equal(40)
	battle._rest.append(_action(battle, own, WgBattleChoice.switch_to(1)))
	assert_int(pursuit.power_of(battle, foe, own, move)).is_equal(80)
	assert_int(pursuit.power_of(battle, own, foe, move)).is_equal(40)


func test_pursuit_on_a_pokemon_staying_keeps_its_place() -> void:
	var battle := _battle([[&"plainmon", [&"tackle"], 50]], [[&"plainmon", [&"pursuit"], 30]])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_users(_turn(battle, [WgBattleChoice.use(0)]))).is_equal([own, foe])


func test_only_a_pursuit_aimed_at_one_switching_goes_first() -> void:
	var battle := _battle(
		[[&"plainmon", [&"tackle"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"pursuit", &"tackle"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var switch := _action(battle, own, WgBattleChoice.switch_to(2))
	var at_leaving := _action(battle, foe, WgBattleChoice.use(0, 0, 0))
	var at_other := _action(battle, foe, WgBattleChoice.use(0, 0, 1))
	var tackle := _action(battle, foe, WgBattleChoice.use(1, 0, 0))
	var actions: Array[Dictionary] = [switch, at_leaving, at_other, tackle]
	BattleOrder.mark_pursuits(battle, actions)
	assert_bool(at_leaving["pursuing"]).is_true()
	assert_bool(at_other["pursuing"]).is_false()
	assert_bool(tackle.has("pursuing")).is_false()
	assert_bool(BattleOrder.before(at_leaving, switch)).is_true()
	assert_bool(BattleOrder.before(switch, at_leaving)).is_false()
	assert_bool(BattleOrder.before(switch, at_other)).is_true()


# Round


func test_round_has_its_allies_rounds_follow_doubled() -> void:
	var battle := _battle(
		[[&"plainmon", [&"round"], 70], [&"plainmon", [&"round"], 30]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var first: WgBattler = battle.sides[0][0]
	var second: WgBattler = battle.sides[0][1]
	var events := _turn(battle, [WgBattleChoice.use(0, 1, 0), WgBattleChoice.use(0, 1, 0)])
	var users := _users(events)
	assert_object(users[0]).is_same(first)
	assert_object(users[1]).is_same(second)


func test_round_doubles_after_an_ally_s_this_turn_even_failed() -> void:
	var battle := _battle(
		[[&"plainmon", [&"round"], 50], [&"plainmon", [&"round"], 50]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var move := _move(&"round")
	var round := battle.procedures.procedure_for(move)
	foe.remember(move, battle.turn, true)
	ally.remember(move, battle.turn - 1, true)
	ally.remember(_move(&"tackle"), battle.turn, true)
	assert_int(round.power_of(battle, own, foe, move)).is_equal(60)
	ally.remember(move, battle.turn, false)
	assert_int(round.power_of(battle, own, foe, move)).is_equal(120)


func test_a_round_that_misses_leaves_its_allies_in_place() -> void:
	var battle := _battle(
		[[&"plainmon", [&"round"], 70], [&"plainmon", [&"round"], 30]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	_move(&"round").accuracy = 1
	var users := _users(_turn(battle, [WgBattleChoice.use(0, 1, 0), WgBattleChoice.use(0, 1, 0)]))
	assert_object(users[3]).is_same(battle.sides[0][1])


func test_round_s_allies_follow_the_slowest_first() -> void:
	var battle := _battle(
		[
			[&"plainmon", [&"round"], 70],
			[&"plainmon", [&"round"], 40],
			[&"plainmon", [&"round"], 45]
		],
		[
			[&"plainmon", [&"splash"], 50],
			[&"plainmon", [&"splash"], 50],
			[&"plainmon", [&"splash"], 50],
		],
		3
	)
	var at_foe := WgBattleChoice.use(0, 1, 1)
	var users := _users(_turn(battle, [at_foe, at_foe, at_foe]))
	assert_array(users.slice(0, 3)).is_equal(
		[battle.active(0, 0), battle.active(0, 1), battle.active(0, 2)]
	)


func test_round_leaves_a_foe_s_round_and_its_allies_other_moves_in_place() -> void:
	var battle := _battle(
		[[&"plainmon", [&"round"], 70], [&"plainmon", [&"tackle"], 30]],
		[[&"plainmon", [&"round"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var users := _users(_turn(battle, [WgBattleChoice.use(0, 1, 0), WgBattleChoice.use(0, 1, 0)]))
	assert_object(users[1]).is_same(battle.sides[1][0])
	assert_object(users[3]).is_same(battle.sides[0][1])


# After You, Quash


func test_after_you_has_its_target_move_next() -> void:
	var battle := _battle(
		[[&"plainmon", [&"after_you"], 70], [&"plainmon", [&"tackle"], 30]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var ally: WgBattler = battle.sides[0][1]
	var events := _turn(battle, [WgBattleChoice.use(0, 0, 1), WgBattleChoice.use(0, 1, 0)])
	assert_object(_users(events)[1]).is_same(ally)
	assert_array(World.keys(events)).contains(["wg.battle.after_you"])


func test_after_you_fails_on_a_target_that_already_moved() -> void:
	var battle := _battle(
		[[&"plainmon", [&"after_you"], 30], [&"plainmon", [&"tackle"], 70]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var keys := World.keys(
		_turn(battle, [WgBattleChoice.use(0, 0, 1), WgBattleChoice.use(0, 1, 0)])
	)
	assert_array(keys).contains(["wg.battle.failed"])
	assert_array(keys).not_contains(["wg.battle.after_you"])


func test_after_you_on_a_target_not_moving_changes_nothing_unsaid() -> void:
	var battle := _battle(
		[
			[&"plainmon", [&"after_you"], 70],
			[&"plainmon", [&"tackle"], 30],
			[&"plainmon", [&"tackle"], 30],
		],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var keys := World.keys(
		_turn(battle, [WgBattleChoice.use(0, 0, 1), WgBattleChoice.switch_to(2)])
	)
	assert_array(keys).not_contains(["wg.battle.failed", "wg.battle.after_you"])


func test_quash_has_its_target_move_last() -> void:
	var battle := _battle(
		[[&"plainmon", [&"quash"], 70], [&"plainmon", [&"tackle"], 30]],
		[[&"plainmon", [&"splash"], 60], [&"plainmon", [&"splash"], 50]],
		2
	)
	var quashed: WgBattler = battle.sides[1][0]
	var events := _turn(battle, [WgBattleChoice.use(0, 1, 0), WgBattleChoice.use(0, 1, 1)])
	var users := _users(events)
	assert_object(users[users.size() - 1]).is_same(quashed)
	assert_array(World.keys(events)).contains(["wg.battle.quash.wild"])


func test_the_actions_left_are_found_moved_and_added() -> void:
	var battle := _battle(
		[[&"plainmon", [&"tackle"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var switch := _action(battle, own, WgBattleChoice.switch_to(2))
	var hit := _action(battle, own, WgBattleChoice.use(0))
	battle._rest.assign([switch, _action(battle, ally, WgBattleChoice.use(0)), hit])
	assert_int(BattleOrder.queued(battle, own)).is_equal(2)
	assert_int(BattleOrder.queued(battle, foe)).is_equal(-1)
	assert_object(BattleOrder.queued_move(battle, foe)).is_null()
	assert_bool(BattleOrder.play_last(battle, foe)).is_false()
	assert_bool(BattleOrder.play_next(battle, foe)).is_false()
	assert_bool(BattleOrder.play_next(battle, own)).is_true()
	assert_object(battle._rest[0]).is_same(hit)
	assert_object(BattleOrder.queued_move(battle, own)).is_same(_move(&"tackle"))
	assert_bool(BattleOrder.play_last(battle, own)).is_true()
	assert_object(battle._rest[2]).is_same(hit)
	assert_bool(BattleOrder.switching(battle, own)).is_true()
	assert_bool(BattleOrder.switching(battle, ally)).is_false()
	BattleOrder.add_next(battle, foe, 0, 0, 1)
	var added: Dictionary = battle._rest[0]
	assert_object(added["battler"]).is_same(foe)
	assert_object(added["move"]).is_same(_move(&"splash"))
	assert_int(added["choice"].target_side).is_equal(0)
	assert_int(added["choice"].target_position).is_equal(1)
	assert_array(added["first"]).is_empty()


# Instruct


func test_instruct_has_its_target_use_its_last_move_again_at_once() -> void:
	var battle := _battle(
		[[&"plainmon", [&"instruct"], 30], [&"plainmon", [&"tackle"], 70]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][1]
	var events := _turn(battle, [WgBattleChoice.use(0, 0, 1), WgBattleChoice.use(0, 1, 1)])
	var users := _users(events)
	assert_object(users[users.size() - 2]).is_same(own)
	assert_object(users[users.size() - 1]).is_same(ally)
	assert_int(ally.moves[0].pp).is_equal(8)
	assert_int(foe.damage_taken.size()).is_equal(2)
	assert_int(ally.hp).is_equal(ally.max_hp)
	assert_int(battle.sides[1][0].hp).is_equal(battle.sides[1][0].max_hp)
	assert_object(ally.effect(&"instruct")).is_null()


func test_instruct_fails_on_a_target_yet_to_move() -> void:
	var battle := _battle(
		[[&"plainmon", [&"instruct"], 70], [&"plainmon", [&"tackle"], 30]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var keys := World.keys(
		_turn(battle, [WgBattleChoice.use(0, 0, 1), WgBattleChoice.use(0, 1, 1)])
	)
	assert_array(keys).contains(["wg.battle.failed"])


func test_instruct_refuses_a_move_it_may_not_have_used_again() -> void:
	var battle := _battle(
		[[&"plainmon", [&"instruct"], 50], [&"plainmon", [&"tackle", &"rollout"], 50]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var ally: WgBattler = battle.sides[0][1]
	var tackle := _move(&"tackle")
	assert_int(Instruct.repeated(battle, ally)).is_equal(-1)
	ally.remember(tackle, 1, true, false, 1, 0)
	assert_int(Instruct.repeated(battle, ally)).is_equal(0)
	for flag: StringName in [&"charge", &"recharge"]:
		var flagged := tackle.duplicate() as WgMove
		flagged.flags = tackle.flags.duplicate()
		flagged.flags.append(flag)
		ally.remember(flagged, 1, true)
		assert_int(Instruct.repeated(battle, ally)).is_equal(-1)
	ally.remember(_move(&"rollout"), 1, true)
	assert_int(Instruct.repeated(battle, ally)).is_equal(-1)
	ally.remember(_move(&"splash"), 1, true)
	assert_int(Instruct.repeated(battle, ally)).is_equal(-1)
	ally.remember(tackle, 1, true)
	ally.moves[0].pp = 0
	assert_int(Instruct.repeated(battle, ally)).is_equal(-1)
	ally.moves[0].pp = 5
	for busy: StringName in [&"forced_move", &"out_of_reach"]:
		var effect := ForcedMove.new(tackle, null, 2)
		effect.name = busy
		ally.add_effect(effect)
		assert_int(Instruct.repeated(battle, ally)).is_equal(-1)
		effect.kill()
	assert_int(Instruct.repeated(battle, ally)).is_equal(0)


func test_fake_out_instructed_fails_even_on_its_first_turn() -> void:
	var battle := _battle([[&"plainmon", [&"fake_out"], 50]], [[&"plainmon", [&"splash"], 50]])
	var own: WgBattler = battle.sides[0][0]
	var move := _move(&"fake_out")
	var fake_out := battle.procedures.procedure_for(move)
	battle.turn = own.came_out + 1
	assert_bool(fake_out.usable(battle, own, move)).is_true()
	var mark := Instructed.new(own)
	own.add_effect(mark)
	assert_bool(fake_out.usable(battle, own, move)).is_false()
	mark.on_post_action_event(battle)
	assert_bool(mark.is_dead()).is_false()
	own.remember(move, battle.turn, true)
	mark.on_post_action_event(battle)
	assert_bool(mark.is_dead()).is_true()


func test_fake_out_instructed_in_battle_fails_on_its_first_turn() -> void:
	var battle := _battle(
		[[&"plainmon", [&"instruct"], 30], [&"plainmon", [&"fake_out"], 70]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	var ally: WgBattler = battle.sides[0][1]
	var events := _turn(battle, [WgBattleChoice.use(0, 0, 1), WgBattleChoice.use(0, 1, 0)])
	var users := _users(events)
	assert_object(users[users.size() - 1]).is_same(ally)
	assert_array(World.keys(events)).contains(["wg.battle.failed"])
	var foe: WgBattler = battle.sides[1][0]
	assert_int(foe.damage_taken.size()).is_equal(1)


func test_a_move_s_aimed_place_is_kept_in_its_history() -> void:
	var battle := _battle(
		[[&"plainmon", [&"tackle"], 50], [&"plainmon", [&"tackle"], 50]],
		[[&"plainmon", [&"splash"], 50], [&"plainmon", [&"splash"], 50]],
		2
	)
	_turn(battle, [WgBattleChoice.use(0, 1, 1), WgBattleChoice.use(0, 1, 0)])
	var own: WgBattler = battle.sides[0][0]
	var last := own.last_used()
	assert_int(last["side"]).is_equal(1)
	assert_int(last["position"]).is_equal(1)


func test_each_move_of_the_batch_has_its_procedure() -> void:
	for id: StringName in [&"pursuit", &"round", &"after_you", &"quash", &"instruct"]:
		assert_bool(_world.battles.has_procedure(id)).is_true()


func test_round_s_effect_takes_no_draw_whatever_its_chance() -> void:
	var battle := _battle([[&"plainmon", [&"round"], 50]], [[&"plainmon", [&"splash"], 50]])
	var move := _move(&"round").duplicate() as WgMove
	move.effect_chance = 1
	var one: Array[WgBattler] = [battle.sides[1][0]]
	var round := battle.procedures.procedure_for(move)
	for _try in 20:
		assert_bool(round.effect_working(battle, battle.sides[0][0], move, one)).is_true()
