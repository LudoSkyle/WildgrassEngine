extends GdUnitTestSuite

# The AI's aim, lot 7 of the battle review, as the reference's: a move on
# several weighed by its mean on all it reaches, a partner counted; below
# the level that weighs targets, the target drawn before the move is
# weighed; the type and the same type's bonus of the move as played.

const World := preload("res://tests/support/battle_world.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const Weighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const Procedure := preload("res://addons/wildgrass/battle/move_procedure.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A trainer's battle, of AI `level`, of `own` against `foe` (Pokémon);
## `double`, two at a time.
func _battle(own: Array, foe: Array, level: int, double := false, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed, &"trainer")
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.setup.player = "Red"
	var trainer := WgTrainer.new()
	trainer.id = &"joey"
	trainer.name = "Joey"
	trainer.ai = level
	battle.setup.trainers.assign([trainer])
	battle.setup.trainer_bags.assign([{}])
	battle.start()
	return battle


## A move `id` of `type`, `target`, `power`, of the plain procedure,
## registered once.
func _known(id: StringName, type: StringName, target: StringName, power := 80) -> StringName:
	if _world.moves.find(id) == null:
		var move := WgMove.new()
		move.id = id
		move.name = String(id)
		move.type = type
		move.category = WgMove.Category.PHYSICAL
		move.power = power
		move.accuracy = 100
		move.pp = 10
		move.target = target
		_world.moves.register(move)
	return id


## Steady Dance, a status move on its user weighing `weight` from level 1.
func _steady(weight: float) -> StringName:
	if _world.moves.find(&"steady_dance") == null:
		_world.battles.register_procedure(&"steady", Procedure)
		var move := WgMove.new()
		move.id = &"steady_dance"
		move.type = &"normal"
		move.category = WgMove.Category.STATUS
		move.effect = &"steady"
		move.target = &"user"
		move.pp = 10
		_world.moves.register(move)
	var fixed := func(_b: WgBattle, _m: WgMove, _u: WgBattler, _t: WgBattler) -> float:
		return weight
	var weighing := {"weigh": fixed, "power": false, "effectiveness": false, "always": true}
	_world.battles.register_ai_weighing(&"steady", weighing, 1)
	return &"steady_dance"


func test_a_move_on_several_weighs_its_mean_on_all_it_reaches_a_partner_counted() -> void:
	var quake := _known(&"ai_quake", &"ground", &"adjacent_all_pokemon")
	var battle := _battle(
		[_world.make(&"birdmon"), _world.make(&"plainmon")],
		[_world.make(&"mudmon", [quake]), _world.make(&"flamon")],
		2,
		true
	)
	var foe := battle.active(1)
	var move := _world.moves.find(quake)
	var on_bird := BattleAi.move_weight(battle, move, foe, battle.active(0))
	var on_plain := BattleAi.move_weight(battle, move, foe, battle.active(0, 1))
	var on_partner := BattleAi.move_weight(battle, move, foe, battle.active(1, 1))
	assert_float(on_bird).is_equal(0.0)
	assert_float(on_plain).is_greater(0.0)
	assert_float(on_partner).is_greater(0.0)
	assert_float(BattleAi.spread_weight(battle, move, foe)).is_equal_approx(
		(on_bird + on_plain + on_partner) / 3.0, 0.000001
	)
	# Chosen by that mean: over a move weighing less, though it does nothing
	# to the first foe.
	var dance := _steady((on_plain + on_partner) / 6.0)
	var chooser := _battle(
		[_world.make(&"birdmon"), _world.make(&"plainmon")],
		[_world.make(&"mudmon", [dance, quake]), _world.make(&"flamon")],
		2,
		true
	)
	assert_int(BattleAi.choose(chooser, chooser.active(1)).move).is_equal(1)
	# One foe alone: weighed on it alone, as before.
	var single := _battle([_world.make(&"birdmon")], [_world.make(&"mudmon", [quake])], 2)
	assert_float(BattleAi.spread_weight(single, move, single.active(1))).is_equal(0.0)


func test_a_move_on_its_side_weighs_its_mean_on_its_user_and_partner() -> void:
	var battle := _battle(
		[_world.make(&"plainmon"), _world.make(&"plainmon")],
		[_world.make(&"plainmon", [&"heal_bell"]), _world.make(&"plainmon")],
		1,
		true
	)
	var foe := battle.active(1)
	var move := _world.moves.find(&"heal_bell")
	assert_float(BattleAi.spread_weight(battle, move, foe)).is_equal(0.0)
	BattleStatuses.give_status(battle, battle.active(1, 1), &"poison")
	for i in 5:
		assert_float(BattleAi.spread_weight(battle, move, foe)).is_between(0.375, 0.5)


func test_below_level_5_the_target_is_drawn_before_its_move_is_weighed() -> void:
	# Water Gun weighs high on Flamon, low on Leafmon; Steady Dance between.
	# Drawn first, Water Gun goes only at Flamon; drawn at Leafmon, the
	# AI dances instead.
	var probe := _battle(
		[_world.make(&"flamon"), _world.make(&"leafmon")],
		[_world.make(&"plainmon", [&"water_gun"]), _world.make(&"plainmon")],
		2,
		true
	)
	var water := _world.moves.find(&"water_gun")
	var high := BattleAi.move_weight(probe, water, probe.active(1), probe.active(0))
	var low := BattleAi.move_weight(probe, water, probe.active(1), probe.active(0, 1))
	assert_float(high).is_greater(low)
	var dance := _steady((high + low) / 2.0)
	var seen := {}
	for seed in 20:
		var battle := _battle(
			[_world.make(&"flamon"), _world.make(&"leafmon")],
			[_world.make(&"plainmon", [&"water_gun", dance]), _world.make(&"plainmon")],
			2,
			true,
			seed
		)
		battle.seed_all(seed)
		var choice := BattleAi.choose(battle, battle.active(1))
		var what := "dance" if choice.move == 1 else "water_%d" % choice.target_position
		seen[what] = true
	assert_dict(seen).is_equal({"water_0": true, "dance": true})


func test_level_5_still_weighs_each_foe_and_aims_at_the_heaviest() -> void:
	for seed in 10:
		var battle := _battle(
			[_world.make(&"leafmon"), _world.make(&"flamon")],
			[_world.make(&"plainmon", [&"water_gun"]), _world.make(&"plainmon")],
			5,
			true,
			seed
		)
		var choice := BattleAi.choose(battle, battle.active(1))
		assert_int(choice.target_side).is_equal(0)
		assert_int(choice.target_position).is_equal(1)


func test_the_type_and_same_type_bonus_are_the_played_move_s() -> void:
	var battle := _battle([_world.make(&"flamon")], [_world.make(&"aquamon", [&"weather_ball"])], 2)
	var foe := battle.active(1)
	var own := battle.active(0)
	var ball := _world.moves.find(&"weather_ball")
	assert_float(Weighing.effectiveness(battle, ball, foe, own)).is_equal(1.0)
	battle.weather = Weather.new(&"rain", 5)
	assert_float(Weighing.effectiveness(battle, ball, foe, own)).is_equal(battle.config.stab * 2.0)
	assert_str(Weighing.played_type(battle, ball, foe, own)).is_equal("water")
	# A skin changes it too: Refrigerate's Tackle is Ice, on a Grass foe.
	var skinned := _battle(
		[_world.make(&"leafmon")],
		[_world.make(&"icemon", [&"tackle"], 50, {"ability": &"refrigerate"})],
		2
	)
	var tackle := _world.moves.find(&"tackle")
	(
		assert_float(Weighing.effectiveness(skinned, tackle, skinned.active(1), skinned.active(0)))
		. is_equal(skinned.config.stab * 2.0)
	)


func test_the_played_type_is_read_with_nothing_said_drawn_or_changed() -> void:
	var battle := _battle(
		[_world.make(&"plainmon")],
		[_world.make(&"plainmon", [&"magnitude", &"present"], 50, {"ability": &"protean"})],
		3
	)
	var foe := battle.active(1)
	var own := battle.active(0)
	var said := battle.events.size()
	var state := battle.random.state
	for id: StringName in [&"magnitude", &"present"]:
		var move := _world.moves.find(id)
		assert_str(Weighing.played_type(battle, move, foe, own)).is_equal(String(move.type))
		Weighing.effectiveness(battle, move, foe, own)
	assert_int(battle.events.size()).is_equal(said)
	assert_int(battle.random.state).is_equal(state)
	assert_array(foe.types).is_equal([&"normal"])
