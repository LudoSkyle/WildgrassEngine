extends GdUnitTestSuite

# Lock-On and Mind Reader (design 39): its user takes aim at its target,
# its moves on it unable to miss till the end of the next turn.

const World := preload("res://tests/support/battle_world.gd")
const LockOn := preload("res://addons/wildgrass/battle/effects/lock_on.gd")
const LockOnMove := preload("res://addons/wildgrass/battle/procedures/lock_on.gd")
const Ohko := preload("res://addons/wildgrass/battle/procedures/ohko.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


## A wild battle, started, nothing said yet: the player's Pokémon knowing
## `moves`, faster, against a leafmon of `foe_level`.
func _battle(moves: Array = [&"lock_on", &"tackle"], foe_level := 50, own: Array = []) -> WgBattle:
	if own.is_empty():
		own = [_world.make(&"plainmon", moves)]
	var foe := _world.make(&"leafmon", [&"splash"], foe_level)
	var battle := _world.battle(own, [foe], 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.active(0).stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's `choice`: its events.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## The chance in 100 the player's `id` reaches the foe, a one-hit KO move
## if `ohko`; -1: it can't miss.
func _chance(battle: WgBattle, id: StringName, ohko := false) -> float:
	var procedure: WgMoveProcedure = Ohko.new() if ohko else WgMoveProcedure.new()
	var move := _world.moves.find(id)
	return procedure.chance_of_hit(battle, battle.active(0), battle.active(1), move)


func test_it_takes_aim_then_its_moves_on_its_target_cannot_miss_the_next_turn() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	var events := _turn(battle)
	var aimed := events.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.lock_on.at_wild"
	)
	assert_int(aimed.size()).is_equal(1)
	assert_dict(aimed[0].values).is_equal({"pokemon": own.name(), "target": foe.name()})
	assert_object((own.effect(&"lock_on") as LockOn).target).is_same(foe)
	# A move of 1 in 100 hits all the same.
	_world.moves.find(&"tackle").accuracy = 1
	assert_float(_chance(battle, &"tackle")).is_equal(-1.0)
	var hp := foe.hp
	_turn(battle, WgBattleChoice.use(1))
	assert_int(foe.hp).is_less(hp)
	# Gone at that turn's end.
	assert_object(own.effect(&"lock_on")).is_null()
	assert_float(_chance(battle, &"tackle")).is_equal(1.0)


func test_only_its_target_is_reached_for_sure() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon"), _world.make(&"plainmon")],
		[_world.make(&"plainmon"), _world.make(&"leafmon")]
	)
	battle.setup.double = true
	battle.start()
	var own := battle.active(0, 0)
	own.add_effect(LockOn.new(battle.active(1, 0)))
	var tackle := _world.moves.find(&"tackle")
	var procedure := WgMoveProcedure.new()
	assert_float(procedure.chance_of_hit(battle, own, battle.active(1, 0), tackle)).is_equal(-1.0)
	assert_float(procedure.chance_of_hit(battle, own, battle.active(1, 1), tackle)).is_equal(100.0)


func test_mind_reader_takes_aim_too() -> void:
	var battle := _battle([&"mind_reader"])
	_turn(battle)
	assert_object((battle.active(0).effect(&"lock_on") as LockOn).target).is_same(battle.active(1))


## The key of the words Lock-On's `pair` (its user, its target) says in
## `battle`.
func _said_by(pair: Array, battle: WgBattle) -> String:
	battle.events.clear()
	var targets: Array[WgBattler] = [pair[1]]
	LockOnMove.new().deal_effect(battle, pair[0], _world.moves.find(&"lock_on"), targets)
	return battle.events[-1].key


func test_its_words_by_both_pokemon_s_sides() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon"), _world.make(&"leafmon")],
		[_world.make(&"plainmon"), _world.make(&"leafmon")]
	)
	battle.setup.double = true
	battle.start()
	var own := battle.active(0, 0)
	var ally := battle.active(0, 1)
	var foe := battle.active(1, 0)
	var other := battle.active(1, 1)
	var pairs := [[own, ally], [own, foe], [foe, own], [foe, other]]
	var words := pairs.map(_said_by.bind(battle))
	foe.wild = false
	other.wild = false
	words.append_array([[own, foe], [foe, own], [foe, other]].map(_said_by.bind(battle)))
	assert_array(words).is_equal(
		[
			"wg.battle.lock_on",
			"wg.battle.lock_on.at_wild",
			"wg.battle.lock_on.wild",
			"wg.battle.lock_on.at_wild.wild",
			"wg.battle.lock_on.at_foe",
			"wg.battle.lock_on.foe",
			"wg.battle.lock_on.at_foe.foe"
		]
	)


func test_on_a_target_it_aims_at_already_it_does_not_affect_it() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var lock := LockOn.new(battle.active(1))
	own.add_effect(lock)
	var said := World.said(_turn(battle))
	assert_array(said).contains(["wg.battle.no_effect.wild"])
	assert_array(said).not_contains(["wg.battle.lock_on.at_wild"])
	(
		assert_array(
			own.effects.filter(
				func(effect: WgBattleEffect) -> bool: return effect.name == &"lock_on"
			)
		)
		. is_equal([lock])
	)


func test_a_prankster_s_does_not_affect_a_dark_type() -> void:
	var own := _world.make(&"plainmon", [&"lock_on"], 50, {"ability": &"prankster"})
	var battle := _battle([], 50, [own])
	battle.active(1).types.assign([&"dark"])
	var said := World.said(_turn(battle))
	assert_array(said).contains(["wg.battle.no_effect.wild"])
	assert_object(battle.active(0).effect(&"lock_on")).is_null()


func test_a_one_hit_ko_move_cannot_miss_but_never_on_a_higher_level() -> void:
	var battle := _battle([&"guillotine"])
	battle.active(0).add_effect(LockOn.new(battle.active(1)))
	assert_float(_chance(battle, &"guillotine", true)).is_equal(-1.0)
	battle = _battle([&"guillotine"], 51)
	battle.active(0).add_effect(LockOn.new(battle.active(1)))
	assert_float(_chance(battle, &"guillotine", true)).is_equal(0.0)


func test_baton_pass_passes_it_a_turn_more() -> void:
	var own := [_world.make(&"plainmon", [&"baton_pass"]), _world.make(&"leafmon", [&"tackle"])]
	var battle := _battle([], 50, own)
	var foe := battle.active(1)
	# Its last turn: taken aim the turn before.
	battle.active(0).add_effect(LockOn.new(foe, 1))
	_turn(battle)
	battle.replace(1)
	var next := battle.active(0)
	var lock := next.effect(&"lock_on") as LockOn
	assert_object(lock.target).is_same(foe)
	# 2 passed, one less at this turn's end: it aims at the next turn too.
	assert_int(lock.counter).is_equal(1)
