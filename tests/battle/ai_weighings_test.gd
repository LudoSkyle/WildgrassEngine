extends GdUnitTestSuite

# The AI's weighings of lot 7 of the battle review, as the reference's:
# effects that do not add up on a Pokémon or a side, Spikes' layers,
# Transform, Belch, Roost, Healing Wish, Rest, and the moves that read
# sleep (`ai_weighing.gd`).

const World := preload("res://tests/support/battle_world.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const Weighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const BattleTransform := preload("res://addons/wildgrass/battle/battle_transform.gd")
const Spikes := preload("res://addons/wildgrass/battle/effects/spikes.gd")
const ToxicSpikes := preload("res://addons/wildgrass/battle/effects/toxic_spikes.gd")
const Sleep := preload("res://addons/wildgrass/battle/effects/sleep.gd")

## The moves on one Pokémon: procedure → [its effect's name, its target].
const ON_ONE := {
	&"encore": [&"encore", &"adjacent_pokemon"],
	&"taunt": [&"taunt", &"adjacent_pokemon"],
	&"torment": [&"torment", &"adjacent_pokemon"],
	&"embargo": [&"embargo", &"adjacent_pokemon"],
	&"yawn": [&"drowsiness", &"adjacent_pokemon"],
	&"leech_seed": [&"leech_seed", &"adjacent_pokemon"],
	&"miracle_eye": [&"miracle_eye", &"adjacent_pokemon"],
	&"ingrain": [&"ingrain", &"user"],
	&"magnet_rise": [&"magnet_rise", &"user"],
	&"focus_energy": [&"focus_energy", &"user"],
}
## The moves on a side: procedure → its target.
const ON_SIDE := {
	&"lucky_chant": &"all_ally",
	&"mist": &"all_ally",
	&"tailwind": &"all_ally",
	&"stealth_rock": &"all_foe",
	&"sticky_web": &"all_foe",
}

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A trainer's battle, of AI `level`, of `own` against `foe` (Pokémon);
## `double`, two at a time.
func _battle(own: Array, foe: Array, level: int, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"trainer")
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


## The id of a move of procedure `procedure` aimed at `target`, registered
## once: `ai_<procedure>`.
func _known(
	procedure: StringName,
	target := &"adjacent_pokemon",
	category := WgMove.Category.STATUS,
	power := 0
) -> StringName:
	var id := StringName("ai_" + String(procedure))
	if _world.moves.find(id) == null:
		var move := WgMove.new()
		move.id = id
		move.name = String(id)
		move.type = &"normal"
		move.category = category
		move.power = power
		move.accuracy = 0
		move.pp = 10
		move.effect = procedure
		move.target = target
		_world.moves.register(move)
	return id


## The foe's weight for its move `id`, on whom the AI aims it.
func _weight(battle: WgBattle, id: StringName) -> float:
	var foe := battle.active(1)
	var move := _world.moves.find(id)
	return BattleAi.move_weight(battle, move, foe, BattleAi.aim(battle, move, foe))


## A status move's weight from its power alone, since `user` came out.
func _status_power(battle: WgBattle, user: WgBattler) -> float:
	return exp((user.came_out - battle.turn + 1) / 10.0) * 0.85


func _effect(effect_name: StringName) -> WgBattleEffect:
	var made := WgBattleEffect.new()
	made.name = effect_name
	return made


## The foe asleep for a while, `slept` turns slept already.
func _asleep(battle: WgBattle, battler: WgBattler, slept: int) -> void:
	BattleStatuses.give_status(battle, battler, &"sleep")
	battler.status_count = 7
	(battler.status_effect as Sleep).slept = slept


func test_a_move_whose_effect_its_target_has_weighs_low_from_level_1() -> void:
	for procedure: StringName in ON_ONE:
		var id := _known(procedure, ON_ONE[procedure][1])
		var battle := _battle(
			[_world.make(&"plainmon")], [_world.make(&"plainmon", [id, &"tackle"])], 1
		)
		var foe := battle.active(1)
		(
			assert_float(_weight(battle, id))
			. override_failure_message(String(procedure))
			. is_equal_approx(_status_power(battle, foe), 0.000001)
		)
		var target := foe if ON_ONE[procedure][1] == &"user" else battle.active(0)
		target.add_effect(_effect(ON_ONE[procedure][0]))
		for i in 5:
			(
				assert_float(_weight(battle, id))
				. override_failure_message(String(procedure))
				. is_between(0.25, 0.5)
			)
		# Below its level, the default: its power alone.
		var level_0 := _battle(
			[_world.make(&"plainmon")], [_world.make(&"plainmon", [id, &"tackle"])], 0
		)
		var aimed := level_0.active(1) if ON_ONE[procedure][1] == &"user" else level_0.active(0)
		aimed.add_effect(_effect(ON_ONE[procedure][0]))
		assert_float(_weight(level_0, id)).is_equal(1.0)


func test_a_move_whose_effect_its_target_s_side_has_weighs_low() -> void:
	for procedure: StringName in ON_SIDE:
		var id := _known(procedure, ON_SIDE[procedure])
		var battle := _battle(
			[_world.make(&"plainmon")], [_world.make(&"plainmon", [id, &"tackle"])], 1
		)
		var foe := battle.active(1)
		var side := 1 if ON_SIDE[procedure] == &"all_ally" else 0
		BattleStatuses.add_side_effect(battle, 1 - side, _effect(procedure))
		(
			assert_float(_weight(battle, id))
			. override_failure_message(String(procedure))
			. is_equal_approx(_status_power(battle, foe), 0.000001)
		)
		BattleStatuses.add_side_effect(battle, side, _effect(procedure))
		for i in 5:
			(
				assert_float(_weight(battle, id))
				. override_failure_message(String(procedure))
				. is_between(0.25, 0.5)
			)


func test_spikes_weigh_low_only_at_their_most_layers() -> void:
	var battle := _battle(
		[_world.make(&"plainmon")], [_world.make(&"plainmon", [&"spikes", &"toxic_spikes"])], 1
	)
	var foe := battle.active(1)
	var spikes := Spikes.new(0)
	BattleStatuses.add_side_effect(battle, 0, spikes)
	var toxic := ToxicSpikes.new(0)
	BattleStatuses.add_side_effect(battle, 0, toxic)
	for layers in range(1, Spikes.MOST):
		spikes.layers = layers
		assert_float(_weight(battle, &"spikes")).is_equal_approx(
			_status_power(battle, foe), 0.000001
		)
	assert_float(_weight(battle, &"toxic_spikes")).is_equal_approx(
		_status_power(battle, foe), 0.000001
	)
	spikes.layers = Spikes.MOST
	toxic.layers = ToxicSpikes.MOST
	for i in 5:
		assert_float(_weight(battle, &"spikes")).is_between(0.25, 0.5)
		assert_float(_weight(battle, &"toxic_spikes")).is_between(0.25, 0.5)
	# On the foe's own side, they don't count.
	var other := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon", [&"spikes"])], 1)
	var own_spikes := Spikes.new(1)
	own_spikes.layers = Spikes.MOST
	BattleStatuses.add_side_effect(other, 1, own_spikes)
	assert_float(_weight(other, &"spikes")).is_equal_approx(
		_status_power(other, other.active(1)), 0.000001
	)


func test_transform_weighs_low_when_its_user_or_its_target_is_transformed() -> void:
	var make := func() -> WgBattle:
		return _battle(
			[_world.make(&"plainmon"), _world.make(&"flamon")],
			[_world.make(&"plainmon", [&"transform"]), _world.make(&"aquamon")],
			1
		)
	var battle: WgBattle = make.call()
	assert_float(_weight(battle, &"transform")).is_equal_approx(
		_status_power(battle, battle.active(1)), 0.000001
	)
	BattleTransform.copy(battle, battle.active(1), battle.active(0))
	assert_float(_weight(battle, &"transform")).is_between(0.25, 0.5)
	var copied: WgBattle = make.call()
	BattleTransform.copy(copied, copied.active(0), copied.active(1))
	assert_float(_weight(copied, &"transform")).is_between(0.25, 0.5)


func test_belch_weighs_low_until_its_user_ate_a_berry_from_level_3() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon", [&"belch"], 50)], 3)
	var foe := battle.active(1)
	var own := battle.active(0)
	own.set_basis(&"special_defense", foe.basis(&"special_attack") / 4)
	var move := _world.moves.find(&"belch")
	var weigh: Callable = battle.procedures.ai_weighing_of(&"belch", 3)["weigh"]
	for i in 5:
		assert_float(float(weigh.call(battle, move, foe, own))).is_between(0.25, 0.5)
	foe.ate_berry = true
	assert_float(float(weigh.call(battle, move, foe, own))).is_equal_approx(
		Weighing.kind_weight(battle, move, foe, own), 0.000001
	)
	assert_float(Weighing.kind_weight(battle, move, foe, own)).is_greater(1.9)
	# Below its level, its default; at level 3 it counts with the kind.
	assert_dict(battle.procedures.ai_weighing_of(&"belch", 1)).is_empty()
	assert_bool(battle.procedures.ai_weighing_of(&"belch", 3)["always"]).is_false()


func test_roost_weighs_the_hp_its_user_lacks_twice() -> void:
	var id := _known(&"roost", &"user")
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon", [id])], 1)
	var foe := battle.active(1)
	assert_float(_weight(battle, id)).is_equal(0.0)
	foe.hp = foe.max_hp / 4
	assert_float(_weight(battle, id)).is_equal_approx(
		(1.0 - float(foe.hp) / foe.max_hp) * 2.0, 0.000001
	)


func test_healing_wish_weighs_nothing_with_a_bench_and_no_hurt_partner() -> void:
	for procedure: StringName in [&"healing_wish", &"lunar_dance"]:
		var id := _known(procedure, &"user")
		var benched := _battle(
			[_world.make(&"plainmon")], [_world.make(&"plainmon", [id]), _world.make(&"flamon")], 1
		)
		var foe := benched.active(1)
		foe.hp = foe.max_hp / 4
		assert_float(_weight(benched, id)).override_failure_message(String(procedure)).is_equal(0.0)
		var alone := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon", [id])], 1)
		var last := alone.active(1)
		last.hp = last.max_hp / 4
		assert_float(_weight(alone, id)).is_equal_approx(
			(1.0 - float(last.hp) / last.max_hp) * 2.0, 0.000001
		)


func test_healing_wish_weighs_with_a_partner_at_three_quarters_of_its_hp() -> void:
	var id := _known(&"healing_wish", &"user")
	var battle := _battle(
		[_world.make(&"plainmon"), _world.make(&"plainmon")],
		[_world.make(&"plainmon", [id]), _world.make(&"flamon"), _world.make(&"aquamon")],
		1,
		true
	)
	var foe := battle.active(1)
	var partner := battle.active(1, 1)
	foe.hp = foe.max_hp / 2
	partner.max_hp = 100
	partner.hp = 76
	assert_float(_weight(battle, id)).is_equal(0.0)
	partner.hp = 75
	assert_float(_weight(battle, id)).is_equal_approx(
		(1.0 - float(foe.hp) / foe.max_hp) * 2.0, 0.000001
	)


func test_rest_weighs_the_hp_its_user_lacks_twice_plus_1_with_a_status() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon", [&"rest"])], 1)
	var foe := battle.active(1)
	assert_float(_weight(battle, &"rest")).is_equal(0.0)
	foe.hp = foe.max_hp / 2
	var lacking := (1.0 - float(foe.hp) / foe.max_hp) * 2.0
	assert_float(_weight(battle, &"rest")).is_equal_approx(lacking, 0.000001)
	BattleStatuses.give_status(battle, foe, &"poison")
	assert_float(_weight(battle, &"rest")).is_equal_approx(lacking + 1.0, 0.000001)


func test_sleep_counts_the_turns_its_holder_slept() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon")], 1)
	var own := battle.active(0)
	BattleStatuses.give_status(battle, own, &"sleep")
	own.status_count = 3
	var tackle := _world.moves.find(&"tackle")
	var sleep := own.status_effect as Sleep
	assert_int(sleep.slept).is_equal(0)
	assert_int(Weighing.slept(own)).is_equal(0)
	var none: Array[WgBattler] = []
	sleep.on_move_prevention_user(battle, own, none, tackle)
	sleep.on_move_prevention_user(battle, own, none, tackle)
	assert_int(sleep.slept).is_equal(2)
	# Waking takes no more turn; awake, -1.
	sleep.on_move_prevention_user(battle, own, none, tackle)
	assert_int(sleep.slept).is_equal(2)
	assert_int(Weighing.slept(own)).is_equal(-1)


func test_sleep_talk_weighs_1_asleep_since_fewer_than_3_turns_from_level_2() -> void:
	var id := _known(&"sleep_talk", &"user")
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon", [id])], 2)
	var foe := battle.active(1)
	for i in 5:
		assert_float(_weight(battle, id)).is_between(0.25, 0.5)
	_asleep(battle, foe, Weighing.SLEEP_TURNS - 1)
	assert_float(_weight(battle, id)).is_equal(1.0)
	_asleep(battle, foe, Weighing.SLEEP_TURNS)
	assert_float(_weight(battle, id)).is_between(0.25, 0.5)
	battle.cure(foe)
	foe.ability = &"comatose"
	for i in 5:
		assert_float(_weight(battle, id)).is_between(0.6, 0.7)
	# At level 1, not its own weighing: its power alone.
	var level_1 := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon", [id])], 1)
	assert_float(_weight(level_1, id)).is_equal_approx(
		_status_power(level_1, level_1.active(1)), 0.000001
	)


func test_snore_weighs_the_root_of_its_kind_asleep_from_level_2() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon", [&"snore"])], 3)
	var foe := battle.active(1)
	var own := battle.active(0)
	own.set_basis(&"special_defense", own.basis(&"special_attack") / 4)
	var move := _world.moves.find(&"snore")
	var weigh: Callable = battle.procedures.ai_weighing_of(&"snore", 2)["weigh"]
	var kind := Weighing.kind_weight(battle, move, foe, own)
	for i in 5:
		assert_float(float(weigh.call(battle, move, foe, own))).is_between(0.25, 0.5)
	_asleep(battle, foe, 0)
	assert_float(float(weigh.call(battle, move, foe, own))).is_equal_approx(sqrt(kind), 0.000001)
	_asleep(battle, foe, Weighing.SLEEP_TURNS)
	assert_float(float(weigh.call(battle, move, foe, own))).is_between(0.25, 0.5)
	battle.cure(foe)
	foe.ability = &"comatose"
	assert_float(float(weigh.call(battle, move, foe, own))).is_equal_approx(kind, 0.000001)
	assert_bool(battle.procedures.ai_weighing_of(&"snore", 2)["always"]).is_false()
	assert_dict(battle.procedures.ai_weighing_of(&"snore", 1)).is_empty()


func test_dream_eater_weighs_low_on_a_target_awake_or_asleep_for_long() -> void:
	var battle := _battle(
		[_world.make(&"plainmon")], [_world.make(&"plainmon", [&"dream_eater"])], 3
	)
	var foe := battle.active(1)
	var own := battle.active(0)
	own.set_basis(&"special_defense", own.basis(&"special_attack") / 4)
	var move := _world.moves.find(&"dream_eater")
	var weigh: Callable = battle.procedures.ai_weighing_of(&"dream_eater", 2)["weigh"]
	var kind := Weighing.kind_weight(battle, move, foe, own)
	for i in 5:
		assert_float(float(weigh.call(battle, move, foe, own))).is_between(0.25, 0.5)
	_asleep(battle, own, Weighing.SLEEP_TURNS - 1)
	assert_float(float(weigh.call(battle, move, foe, own))).is_equal_approx(kind, 0.000001)
	_asleep(battle, own, Weighing.SLEEP_TURNS)
	assert_float(float(weigh.call(battle, move, foe, own))).is_between(0.25, 0.5)
	battle.cure(own)
	own.ability = &"comatose"
	assert_float(float(weigh.call(battle, move, foe, own))).is_equal_approx(kind, 0.000001)
	assert_dict(battle.procedures.ai_weighing_of(&"dream_eater", 1)).is_empty()


func test_nightmare_weighs_less_each_turn_its_target_slept_from_level_3() -> void:
	var id := _known(&"nightmare")
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon", [id])], 3)
	var own := battle.active(0)
	for i in 5:
		assert_float(_weight(battle, id)).is_between(0.25, 0.5)
	_asleep(battle, own, 2)
	assert_float(_weight(battle, id)).is_equal_approx(0.75, 0.000001)
	_asleep(battle, own, 0)
	assert_float(_weight(battle, id)).is_equal(1.0)
	battle.cure(own)
	own.ability = &"comatose"
	assert_float(_weight(battle, id)).is_equal_approx(
		_status_power(battle, battle.active(1)), 0.000001
	)
	assert_dict(battle.procedures.ai_weighing_of(&"nightmare", 2)).is_empty()
