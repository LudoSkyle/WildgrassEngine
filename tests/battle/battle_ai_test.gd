extends GdUnitTestSuite

# A foe's mind (feature 33, step 7b): its level, its moves weighed as the
# reference's (power, effectiveness, kind, the procedures' own weighings),
# the wild AI's draw kept, switching, a trainer's items, who replaces a
# fallen foe.

const World := preload("res://tests/support/battle_world.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const Weighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
const Safeguard := preload("res://addons/wildgrass/battle/effects/safeguard.gd")
const AquaRing := preload("res://addons/wildgrass/battle/effects/aqua_ring.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const Embargo := preload("res://addons/wildgrass/battle/effects/embargo.gd")
const Procedure := preload("res://addons/wildgrass/battle/move_procedure.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _trainer(level: int) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = &"joey"
	trainer.title = "Youngster"
	trainer.name = "Joey"
	trainer.ai = level
	return trainer


## A battle of `own` against `foe` (Pokémon), started: a trainer's of AI
## `level`, or a wild one (`level` -1).
func _battle(own: Array, foe: Array, level := 0, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed, &"trainer" if level >= 0 else &"wild")
	battle.config.critical_rates.assign([0])
	battle.setup.player = "Red"
	if level >= 0:
		battle.setup.trainers.assign([_trainer(level)])
		battle.setup.trainer_bags.assign([{}])
	battle.start()
	return battle


## A battle of a plain own Pokémon knowing Tackle against one foe knowing
## `moves`.
func _against(moves: Array, level := 0, own_species := &"plainmon", seed := 1) -> WgBattle:
	return _battle(
		[_world.make(own_species, [&"tackle"])], [_world.make(&"plainmon", moves)], level, seed
	)


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## The foe's weight for its move `id` on its target.
func _weight(battle: WgBattle, id: StringName) -> float:
	var foe := battle.active(1)
	var move := _move(id)
	return BattleAi.move_weight(battle, move, foe, BattleAi.aim(battle, move, foe))


## What the foe chose, `times` times: each move's id or kind, counted.
func _chosen(battle: WgBattle, times := 30) -> Dictionary:
	var foe := battle.active(1)
	var counted := {}
	for i in times:
		var choice := BattleAi.choose(battle, foe)
		var what: Variant = choice.kind
		if choice.kind == &"move":
			what = foe.moves[choice.move].move if choice.move >= 0 else &"struggle"
		elif choice.kind == &"item":
			what = choice.item
		elif choice.kind == &"switch":
			what = battle.sides[1][choice.party_index].pokemon.species
		counted[what] = counted.get(what, 0) + 1
	return counted


## The foe's move Steady Dance (a status move on itself, of the plain
## procedure `steady`), weighing `weight` from level 1 when given.
func _steady(weight := -1.0) -> void:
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
	if weight >= 0.0:
		var weighing := {
			"weigh": _fixed(weight), "power": false, "effectiveness": false, "always": true
		}
		_world.battles.register_ai_weighing(&"steady", weighing, 1)


## A weighing's `weigh` giving `weight`.
func _fixed(weight: float) -> Callable:
	return func(_b: WgBattle, _m: WgMove, _u: WgBattler, _t: WgBattler) -> float: return weight


func _item(id: StringName, kind: StringName, data: Dictionary) -> void:
	var item := WgItem.new()
	item.id = id
	item.kind = kind
	item.name = String(id).capitalize()
	item.battle_usable = true
	item.data = data
	_world.items.register(item)


# --- Its level ----------------------------------------------------------------


func test_its_level_is_its_trainer_s_from_0_to_7_and_0_without_one() -> void:
	var battle := _against([&"tackle"], -1)
	assert_int(BattleAi.level_of(battle, battle.active(1))).is_equal(0)
	assert_bool(BattleAi.can(battle, "power", battle.active(1))).is_false()
	for case: Array in [[3, 3], [12, 7], [-2, 0]]:
		battle.setup.trainers.assign([_trainer(case[0])])
		assert_int(BattleAi.level_of(battle, battle.active(1))).is_equal(case[1])
	battle.setup.trainers.assign([_trainer(3)])
	assert_bool(BattleAi.can(battle, "kind", battle.active(1))).is_true()
	assert_bool(BattleAi.can(battle, "switch", battle.active(1))).is_false()
	battle.setup.trainers.assign([_trainer(4)])
	assert_bool(BattleAi.can(battle, "switch", battle.active(1))).is_true()
	# A game's levels, fewer: one above them sees nothing.
	battle.config.ai_levels.assign([[], ["power"]])
	assert_bool(BattleAi.can(battle, "power", battle.active(1))).is_false()
	battle.setup.trainers.assign([_trainer(1)])
	assert_bool(BattleAi.can(battle, "power", battle.active(1))).is_true()


# --- The wild AI --------------------------------------------------------------


func test_the_wild_ai_draws_one_of_its_usable_moves_as_before_the_ai() -> void:
	var moves := [&"tackle", &"water_gun", &"thunder_shock", &"thunder_wave"]
	var battle := _against(moves, -1, &"plainmon", 7)
	var twin := _against(moves, -1, &"plainmon", 7)
	var seen := {}
	for i in 40:
		var choice := BattleAi.choose(battle, battle.active(1))
		var usable := twin.usable_moves(twin.active(1))
		assert_int(choice.move).is_equal(usable[twin.random.randi_range(0, usable.size() - 1)])
		assert_int(choice.target_side).is_equal(0)
		seen[choice.move] = true
	assert_int(seen.size()).is_equal(4)
	assert_int(battle.random.state).is_equal(twin.random.state)


func test_a_trainer_never_chooses_a_move_without_its_procedure_none_left_struggle() -> void:
	var unknown := WgMove.new()
	unknown.id = &"odd_beam"
	unknown.type = &"normal"
	unknown.category = WgMove.Category.SPECIAL
	unknown.power = 90
	unknown.effect = &"no_such_procedure"
	unknown.pp = 10
	_world.moves.register(unknown)
	var battle := _against([&"tackle", &"odd_beam"])
	assert_array(BattleAi.usable(battle, battle.active(1))).is_equal([0])
	assert_dict(_chosen(battle)).is_equal({&"tackle": 30})
	assert_int(battle.active(1).moves.size()).is_equal(2)
	# A wild Pokémon keeps it: its draw as before.
	var wild := _against([&"tackle", &"odd_beam"], -1)
	assert_array(BattleAi.usable(wild, wild.active(1))).is_equal([0, 1])
	var stuck := _against([&"odd_beam"])
	assert_dict(_chosen(stuck, 3)).is_equal({&"struggle": 3})
	var choice := BattleAi.choose(stuck, stuck.active(1))
	assert_int(choice.target_side).is_equal(0)


func test_a_status_move_whose_status_cannot_work_weighs_a_quarter_drawn() -> void:
	var battle := _against([&"tackle", &"thunder_wave", &"confuse_ray"], -1)
	var own := battle.active(0)
	assert_float(_weight(battle, &"thunder_wave")).is_equal(1.0)
	assert_float(_weight(battle, &"tackle")).is_equal(1.0)
	own.status = &"paralysis"
	for i in 20:
		assert_float(_weight(battle, &"thunder_wave")).is_between(0.15, 0.5)
	# Confusion asks for confusion, not a status.
	assert_float(_weight(battle, &"confuse_ray")).is_equal(1.0)
	BattleStatuses.give_status(battle, own, &"confusion")
	assert_float(_weight(battle, &"confuse_ray")).is_between(0.15, 0.5)
	# The heaviest is always chosen: Tackle, a status move never.
	assert_dict(_chosen(battle)).is_equal({&"tackle": 30})


func test_a_status_move_that_also_flinches_keeps_its_weight() -> void:
	var stare := WgMove.new()
	stare.id = &"odd_stare"
	stare.type = &"normal"
	stare.category = WgMove.Category.STATUS
	stare.effect = &"status"
	stare.statuses.assign(
		[{"status": &"paralysis", "chance": 100}, {"status": &"flinch", "chance": 100}]
	)
	_world.moves.register(stare)
	var battle := _against([&"odd_stare"], -1)
	battle.active(0).status = &"paralysis"
	assert_float(_weight(battle, &"odd_stare")).is_equal(1.0)


# --- Power, effectiveness, kind --------------------------------------------------


func test_the_power_curve_is_the_game_s_damaging_moves_median_and_spread() -> void:
	var battle := _against([&"tackle"])
	var powers: Array[int] = []
	for move in _world.moves.all():
		if move.power > 0:
			powers.append(move.power)
	powers.sort()
	var at := func(fraction: float) -> float: return powers[floori((powers.size() - 1) * fraction)]
	var curve := Weighing.power_curve(battle)
	assert_float(curve["mean"]).is_equal_approx(1.5 * at.call(0.5), 0.0001)
	var sigma := maxf(1.5 * (at.call(0.9) - at.call(0.1)) / 2.5631, 20.0)
	assert_float(curve["std"]).is_equal_approx(sigma * sqrt(2.0), 0.0001)
	var mean: float = curve["mean"]
	assert_float(Weighing.power_weight(battle, mean)).is_equal_approx(0.875, 0.000001)
	assert_float(Weighing.power_weight(battle, mean + curve["std"])).is_equal_approx(
		0.875 + 0.125 * 0.8427008, 0.000001
	)
	assert_float(Weighing.power_weight(battle, mean - curve["std"])).is_equal_approx(
		0.875 - 0.125 * 0.8427008, 0.000001
	)
	assert_float(Weighing.power_weight(battle, 10000)).is_equal_approx(1.0, 0.000001)
	assert_float(Weighing.power_weight(battle, -10000)).is_equal_approx(0.75, 0.000001)


func test_the_power_curve_leaves_the_max_and_z_moves_out_and_is_fitted_once() -> void:
	var plain := _against([&"tackle"])
	var curve := Weighing.power_curve(plain).duplicate()
	after_test()
	before_test()
	for id: StringName in [
		&"max_strike", &"gmax_wildfire", &"catastropika", &"10_000_000_volt_thunderbolt"
	]:
		var huge := WgMove.new()
		huge.id = id
		huge.type = &"normal"
		huge.category = WgMove.Category.PHYSICAL
		huge.power = 900
		_world.moves.register(huge)
	var battle := _against([&"tackle"])
	assert_dict(Weighing.power_curve(battle)).is_equal(curve)
	var huge := WgMove.new()
	huge.id = &"mega_beam"
	huge.category = WgMove.Category.SPECIAL
	huge.power = 900
	_world.moves.register(huge)
	# Fitted once for a moves service: a move added after is not in it.
	assert_dict(Weighing.power_curve(battle)).is_equal(curve)


func test_the_power_curve_s_spread_is_20_at_least() -> void:
	var battle := _against([&"tackle"])
	var few := WgMovesService.new(_world.services.paths, _world.services.log)
	for power: int in [40, 50, 60]:
		var move := WgMove.new()
		move.id = StringName("blow_%d" % power)
		move.category = WgMove.Category.PHYSICAL
		move.power = power
		few.register(move)
	battle.moves = few
	var curve := Weighing.power_curve(battle)
	assert_float(curve["mean"]).is_equal_approx(75.0, 0.000001)
	assert_float(curve["std"]).is_equal_approx(20.0 * sqrt(2.0), 0.000001)


func test_level_1_weighs_the_power_level_0_does_not() -> void:
	var moves := [&"tackle", &"earthquake"]
	assert_int(_chosen(_against(moves, 0)).size()).is_equal(2)
	var battle := _against(moves, 1)
	assert_dict(_chosen(battle)).is_equal({&"earthquake": 30})
	assert_float(_weight(battle, &"earthquake")).is_equal_approx(
		Weighing.power_weight(battle, 100), 0.000001
	)


func test_level_2_weighs_the_effectiveness_and_same_type_bonus() -> void:
	var moves := [&"tackle", &"water_gun"]
	var level_1 := _battle(
		[_world.make(&"flamon", [&"tackle"])], [_world.make(&"plainmon", moves)], 1
	)
	assert_int(_chosen(level_1).size()).is_equal(2)
	var battle := _battle(
		[_world.make(&"flamon", [&"tackle"])], [_world.make(&"plainmon", moves)], 2
	)
	assert_dict(_chosen(battle)).is_equal({&"water_gun": 30})
	assert_float(_weight(battle, &"water_gun")).is_equal_approx(
		Weighing.power_weight(battle, 80), 0.000001
	)
	# Its own type: the same type's bonus; Adaptability's twice.
	var own_type := _battle(
		[_world.make(&"plainmon", [&"tackle"])], [_world.make(&"aquamon", moves)], 2
	)
	var foe := own_type.active(1)
	var water := _move(&"water_gun")
	assert_float(Weighing.effectiveness(own_type, water, foe, own_type.active(0))).is_equal(1.5)
	foe.ability = &"adaptability"
	assert_float(Weighing.effectiveness(own_type, water, foe, own_type.active(0))).is_equal(2.0)
	(
		assert_float(Weighing.effectiveness(own_type, _move(&"tackle"), foe, own_type.active(0)))
		. is_equal(1.0)
	)


func test_a_move_that_cannot_touch_its_target_weighs_nothing_from_level_2() -> void:
	var battle := _battle(
		[_world.make(&"spookmon", [&"tackle"])],
		[_world.make(&"plainmon", [&"tackle", &"thunder_wave", &"water_gun"])],
		2
	)
	assert_float(_weight(battle, &"tackle")).is_equal(0.0)
	var foe := battle.active(1)
	var own := battle.active(0)
	assert_float(Weighing.effectiveness(battle, _move(&"thunder_wave"), foe, own)).is_equal(1.0)
	var ground := _battle(
		[_world.make(&"mudmon", [&"tackle"])], [_world.make(&"plainmon", [&"thunder_wave"])], 2
	)
	(
		assert_float(
			Weighing.effectiveness(
				ground, _move(&"thunder_wave"), ground.active(1), ground.active(0)
			)
		)
		. is_equal(0.0)
	)
	assert_float(_weight(ground, &"thunder_wave")).is_equal(0.0)
	# A status move the target can take: its weight fades each turn since
	# its user came out.
	var status := _against([&"thunder_wave"], 2)
	status.turn = 3
	status.active(1).came_out = 1
	assert_float(_weight(status, &"thunder_wave")).is_equal_approx(exp(-0.1) * 0.85, 0.000001)


func test_no_target_weighs_1_a_weighing_may_leave_the_effectiveness_out() -> void:
	var battle := _battle(
		[_world.make(&"spookmon", [&"tackle"])], [_world.make(&"plainmon", [&"mean_look"])], 2
	)
	var foe := battle.active(1)
	assert_float(BattleAi.move_weight(battle, _move(&"tackle"), foe, null)).is_equal(1.0)
	# Mean Look is Normal, its target a Ghost: its weighing does not care.
	(
		assert_float(Weighing.effectiveness(battle, _move(&"mean_look"), foe, battle.active(0)))
		. is_equal(0.0)
	)
	assert_float(_weight(battle, &"mean_look")).is_equal_approx(exp(0.1) * 0.85, 0.000001)


func test_level_3_weighs_the_kind_its_raw_attack_over_the_target_s_defense() -> void:
	var own := _world.make(&"plainmon", [&"tackle"])
	own.evs[&"defense"] = 252
	var battle := _battle([own], [_world.make(&"plainmon", [&"tackle", &"swift"])], 3)
	var foe := battle.active(1)
	var target := battle.active(0)
	var physical := sqrt(float(foe.basis(&"attack")) / target.basis(&"defense"))
	assert_float(physical).is_less(1.0)
	assert_float(Weighing.kind_weight(battle, _move(&"tackle"), foe, target)).is_equal_approx(
		physical, 0.000001
	)
	assert_float(Weighing.kind_weight(battle, _move(&"swift"), foe, target)).is_equal_approx(
		1.0, 0.000001
	)
	assert_float(Weighing.kind_weight(battle, _move(&"thunder_wave"), foe, target)).is_equal(1.0)
	assert_float(_weight(battle, &"tackle")).is_equal_approx(
		Weighing.power_weight(battle, 40 * battle.config.stab) * physical, 0.000001
	)
	# The same power, special: Swift weighs more and is always chosen.
	assert_dict(_chosen(battle)).is_equal({&"swift": 30})


# --- The procedures' own weighings -----------------------------------------------


func test_a_healing_move_weighs_the_hp_its_user_lacks_twice() -> void:
	var battle := _against([&"tackle", &"recover", &"heal_pulse"], 1)
	var foe := battle.active(1)
	assert_float(_weight(battle, &"recover")).is_equal(0.0)
	assert_dict(_chosen(battle)).is_equal({&"tackle": 30})
	foe.hp = foe.max_hp / 4
	var lacking := 1.0 - float(foe.hp) / foe.max_hp
	assert_float(_weight(battle, &"recover")).is_equal_approx(lacking * 2.0, 0.000001)
	assert_dict(_chosen(battle)).is_equal({&"recover": 30})
	# Healing the player's Pokémon: never.
	battle.active(0).hp = 1
	assert_float(_weight(battle, &"heal_pulse")).is_equal(0.0)
	var blocked := WgBattleEffect.new()
	blocked.name = &"heal_block"
	foe.add_effect(blocked)
	assert_float(_weight(battle, &"recover")).is_equal(0.0)
	# Below its level, its own weighing is not there: the default.
	var level_0 := _against([&"recover"], 0)
	level_0.active(1).hp = 1
	assert_float(_weight(level_0, &"recover")).is_equal(1.0)


func test_heal_bell_weighs_from_0_75_to_1_when_its_side_has_a_status() -> void:
	var battle := _against([&"heal_bell"], 1)
	var foe := battle.active(1)
	assert_float(_weight(battle, &"heal_bell")).is_equal(0.0)
	foe.status = &"poison"
	for i in 10:
		assert_float(_weight(battle, &"heal_bell")).is_between(0.75, 1.0)
	foe.ability = &"soundproof"
	assert_float(_weight(battle, &"heal_bell")).is_equal(0.0)


func test_a_wall_weighs_nothing_up_more_when_a_foe_has_a_move_it_weakens() -> void:
	var battle := _against([&"reflect", &"light_screen", &"aurora_veil"], 1)
	# The player's Pokémon knows Tackle, physical: Reflect helps.
	for i in 10:
		assert_float(_weight(battle, &"reflect")).is_between(0.9, 1.0)
	assert_float(_weight(battle, &"light_screen")).is_equal(0.8)
	assert_float(_weight(battle, &"aurora_veil")).is_equal(0.0)
	battle.weather = Weather.new(&"hail", 5)
	assert_float(_weight(battle, &"aurora_veil")).is_between(0.9, 1.0)
	BattleStatuses.add_side_effect(battle, 1, Wall.new(battle, &"reflect", 1, 5))
	assert_float(_weight(battle, &"reflect")).is_equal(0.0)
	# A wall on the player's side is not its own.
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"light_screen", 0, 5))
	assert_float(_weight(battle, &"light_screen")).is_equal(0.8)


func test_a_weather_or_terrain_move_weighs_0_8_low_when_on_more_with_its_item() -> void:
	var battle := _against([&"rain_dance", &"electric_terrain"], 1)
	var foe := battle.active(1)
	assert_float(_weight(battle, &"rain_dance")).is_equal(0.8)
	assert_float(_weight(battle, &"electric_terrain")).is_equal(0.8)
	foe.held_item = &"damp_rock"
	assert_float(_weight(battle, &"rain_dance")).is_equal(0.8)
	battle.setup.trainers.assign([_trainer(3)])
	assert_float(_weight(battle, &"rain_dance")).is_equal_approx(0.88, 0.000001)
	foe.held_item = &"terrain_extender"
	assert_float(_weight(battle, &"rain_dance")).is_equal(0.8)
	assert_float(_weight(battle, &"electric_terrain")).is_equal_approx(0.88, 0.000001)
	battle.weather = Weather.new(&"rain", 5)
	battle.terrain = Terrain.new(&"electric_terrain", 5, battle)
	for i in 10:
		assert_float(_weight(battle, &"rain_dance")).is_between(0.2, 0.4)
		assert_float(_weight(battle, &"electric_terrain")).is_between(0.22, 0.44)
	battle.weather = Weather.new(&"sunny", 5)
	battle.terrain = Terrain.new(&"misty_terrain", 5, battle)
	assert_float(_weight(battle, &"rain_dance")).is_equal(0.8)
	assert_float(_weight(battle, &"electric_terrain")).is_equal_approx(0.88, 0.000001)


func test_a_multi_hit_move_weighs_its_blows_from_level_3() -> void:
	var tough := _world.make(&"plainmon", [&"tackle"])
	tough.evs[&"defense"] = 252
	var battle := _battle([tough], [_world.make(&"plainmon", [&"double_slap", &"double_kick"])], 3)
	var foe := battle.active(1)
	var own := battle.active(0)
	var kind := Weighing.kind_weight(battle, _move(&"double_slap"), foe, own)
	assert_float(kind).is_less(1.0)
	# Their user is Normal: the same type's bonus.
	var stab := battle.config.stab
	var cases := [
		[&"", &"", 15 * 3.1], [&"loaded_dice", &"", 15 * 4.5], [&"loaded_dice", &"skill_link", 75]
	]
	for case: Array in cases:
		foe.held_item = case[0]
		foe.ability = case[1]
		assert_float(_weight(battle, &"double_slap")).is_equal_approx(
			kind * Weighing.power_weight(battle, case[2] * stab), 0.000001
		)
	assert_float(_weight(battle, &"double_kick")).is_equal_approx(
		kind * Weighing.power_weight(battle, 60 * stab), 0.000001
	)
	# Below level 3: one blow's power.
	battle.setup.trainers.assign([_trainer(2)])
	assert_float(_weight(battle, &"double_kick")).is_equal_approx(
		Weighing.power_weight(battle, 30 * stab), 0.000001
	)


func test_last_resort_weighs_low_while_it_would_fail_from_level_3() -> void:
	var battle := _against([&"last_resort", &"tackle"], 3)
	var foe := battle.active(1)
	var low := _weight(battle, &"last_resort")
	foe.remember(_move(&"tackle"), 1, true)
	var full := _weight(battle, &"last_resort")
	assert_float(low).is_between(full * 0.25, full * 0.5)
	# Below level 3, the kind not seen: the same weight.
	battle.setup.trainers.assign([_trainer(2)])
	var seen := _weight(battle, &"last_resort")
	foe.history.clear()
	assert_float(_weight(battle, &"last_resort")).is_equal(seen)


func test_mean_look_foresight_and_disable_weigh_low_on_a_target_that_has_them() -> void:
	var battle := _against([&"mean_look", &"foresight", &"disable"], 1)
	var own := battle.active(0)
	assert_float(_weight(battle, &"mean_look")).is_equal_approx(exp(0.1) * 0.85, 0.000001)
	own.add_effect(Held.new(battle.active(1)))
	for i in 10:
		assert_float(_weight(battle, &"mean_look")).is_between(0.25, 0.5)
	assert_float(_weight(battle, &"foresight")).is_equal_approx(exp(0.1) * 0.85, 0.000001)
	BattleStatuses.give_status(battle, own, &"confusion")
	var seen := WgBattleEffect.new()
	seen.name = &"foresight"
	own.add_effect(seen)
	assert_float(_weight(battle, &"foresight")).is_between(0.25, 0.5)
	assert_float(_weight(battle, &"disable")).is_equal_approx(exp(0.1) * 0.85, 0.000001)
	var disabled := WgBattleEffect.new()
	disabled.name = &"disable"
	own.add_effect(disabled)
	assert_float(_weight(battle, &"disable")).is_between(0.25, 0.5)


func test_safeguard_weighs_low_when_its_side_has_it() -> void:
	var battle := _against([&"safeguard"], 1)
	assert_float(_weight(battle, &"safeguard")).is_equal_approx(exp(0.1) * 0.85, 0.000001)
	BattleStatuses.add_side_effect(battle, 0, Safeguard.new(0))
	assert_float(_weight(battle, &"safeguard")).is_equal_approx(exp(0.1) * 0.85, 0.000001)
	BattleStatuses.add_side_effect(battle, 1, Safeguard.new(1))
	for i in 10:
		assert_float(_weight(battle, &"safeguard")).is_between(0.25, 0.5)


func test_aqua_ring_weighs_low_when_its_user_has_it() -> void:
	var battle := _against([&"aqua_ring"], 1)
	assert_float(_weight(battle, &"aqua_ring")).is_equal_approx(exp(0.1) * 0.85, 0.000001)
	battle.active(1).add_effect(AquaRing.new())
	for i in 10:
		assert_float(_weight(battle, &"aqua_ring")).is_between(0.25, 0.5)


func test_a_game_s_weighing_replaces_the_engine_s_from_its_level() -> void:
	var battles := _world.battles
	var low := {"weigh": _fixed(0.3)}
	var high := {"weigh": _fixed(0.6)}
	battles.register_ai_weighing(&"steady", high, 5)
	battles.register_ai_weighing(&"steady", low, 2)
	assert_dict(battles.ai_weighing_of(&"steady", 1)).is_empty()
	assert_dict(battles.ai_weighing_of(&"steady", 2)).is_same(low)
	assert_dict(battles.ai_weighing_of(&"steady", 4)).is_same(low)
	assert_dict(battles.ai_weighing_of(&"steady", 7)).is_same(high)
	var other := {"weigh": _fixed(0.1)}
	battles.register_ai_weighing(&"steady", other, 2)
	assert_dict(battles.ai_weighing_of(&"steady", 3)).is_same(other)
	battles.register_ai_weighing(&"steady", {}, 5)
	assert_dict(battles.ai_weighing_of(&"steady", 7)).is_same(other)
	assert_dict(battles.ai_weighing_of(&"unknown", 7)).is_empty()
	# On a move: `always` counts below the level that sees the kind.
	_steady()
	battles.register_ai_weighing(&"steady", {}, 2)
	var battle := _against([&"steady_dance"], 1)
	var faded := exp(0.1) * 0.85
	assert_float(_weight(battle, &"steady_dance")).is_equal_approx(faded, 0.000001)
	battles.register_ai_weighing(&"steady", {"weigh": low["weigh"]}, 1)
	assert_float(_weight(battle, &"steady_dance")).is_equal_approx(faded, 0.000001)
	battles.register_ai_weighing(&"steady", {"weigh": low["weigh"], "always": true}, 1)
	assert_float(_weight(battle, &"steady_dance")).is_equal_approx(faded * 0.3, 0.000001)
	battles.register_ai_weighing(&"steady", {"weigh": low["weigh"], "power": false}, 1)
	assert_float(_weight(battle, &"steady_dance")).is_equal(1.0)
	battle.setup.trainers.assign([_trainer(3)])
	assert_float(_weight(battle, &"steady_dance")).is_equal_approx(0.3, 0.000001)


# --- Ties ------------------------------------------------------------------------


func test_moves_weighing_the_same_are_drawn_one_heaviest_takes_no_draw() -> void:
	var battle := _against([&"water_gun", &"thunder_shock"], 2)
	assert_int(_chosen(battle, 40).size()).is_equal(2)
	var alone := _against([&"tackle", &"earthquake"], 1, &"plainmon", 5)
	var state := alone.random.state
	BattleAi.choose(alone, alone.active(1))
	assert_int(alone.random.state).is_equal(state)


# --- Switching -------------------------------------------------------------------


## A trainer's battle of a Ghost against a Normal Pokémon knowing Tackle
## only, the bench `bench` (Pokémon) behind it.
func _stuck(level: int, bench: Array, foe_moves := [&"tackle"]) -> WgBattle:
	var foe: Array = [_world.make(&"plainmon", foe_moves)]
	foe.append_array(bench)
	return _battle([_world.make(&"spookmon", [&"tackle"])], foe, level)


func test_from_level_4_a_foe_whose_moves_do_nothing_switches_to_its_best_blow() -> void:
	var bench := [
		_world.make(&"plainmon", [&"tackle"]),
		_world.make(&"aquamon", [&"tackle", &"water_gun"]),
		_world.make(&"flamon", [&"flame_wheel"]),
	]
	assert_dict(_chosen(_stuck(3, bench))).is_equal({&"tackle": 30})
	var battle := _stuck(4, bench)
	assert_dict(_chosen(battle)).is_equal({&"flamon": 30})
	var choice := BattleAi.choose(battle, battle.active(1))
	assert_int(choice.party_index).is_equal(3)
	# Played: the trainer withdraws it, then sends the other out.
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	var said := World.keys(events)
	var withdrew := said.find("wg.battle.trainer.withdrew")
	var values: Dictionary = (
		events.filter(func(e: WgBattleEvent) -> bool: return e.key == said[withdrew])[0].values
	)
	assert_dict(values).is_equal({"title": "Youngster", "name": "Joey", "pokemon": "Plainmon"})
	assert_int(withdrew).is_greater_equal(0)
	assert_str(said[withdrew + 1]).is_equal("wg.battle.trainer.sent_out")
	assert_bool(said.has("wg.battle.come_back.switch")).is_false()
	assert_str(battle.active(1).pokemon.species).is_equal("flamon")


func test_a_held_foe_does_not_switch_a_ghost_does() -> void:
	var battle := _stuck(4, [_world.make(&"flamon", [&"flame_wheel"])])
	var foe := battle.active(1)
	foe.add_effect(Held.new(battle.active(0)))
	var said := battle.events.size()
	assert_dict(_chosen(battle)).is_equal({&"tackle": 30})
	# Its words are not said.
	assert_int(battle.events.size()).is_equal(said)
	var ghost := _battle(
		[_world.make(&"spookmon", [&"tackle"])],
		[_world.make(&"spookmon", [&"tackle"]), _world.make(&"flamon", [&"flame_wheel"])],
		4
	)
	ghost.active(1).add_effect(Held.new(ghost.active(0)))
	assert_dict(_chosen(ghost)).is_equal({&"flamon": 30})


func test_a_foe_switches_only_when_its_best_move_weighs_no_more_than_the_danger() -> void:
	# Level 7 reads the moves the player used.
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle", &"earthquake"])],
		[_world.make(&"plainmon", [&"earthquake"]), _world.make(&"crowmon", [&"double_edge"])],
		7
	)
	var own := battle.active(0)
	battle.active(1).came_out = -10
	own.history.append({"move": _move(&"tackle"), "turn": 0, "success": true})
	own.history.append({"move": _move(&"tackle"), "turn": 1, "success": true})
	assert_dict(_chosen(battle, 10)).is_equal({&"earthquake": 10})
	# Earthquake against Earthquake: the same weight, not more: a switch, to
	# a heavier blow.
	own.history.append({"move": _move(&"earthquake"), "turn": 2, "success": true})
	assert_dict(_chosen(battle, 10)).is_equal({&"crowmon": 10})


func test_a_foe_just_out_switches_one_in_10_4_2_by_turns_out_then_always() -> void:
	# Level 7 reads the moves: no draw for the danger, Earthquake's.
	var battle := _battle(
		[_world.make(&"plainmon", [&"earthquake"])],
		[_world.make(&"plainmon", [&"earthquake"]), _world.make(&"crowmon", [&"double_edge"])],
		7
	)
	battle.active(0).history.append({"move": _move(&"earthquake"), "turn": 0, "success": true})
	battle.turn = 4
	# The battle's draw, made again.
	var draw := RandomNumberGenerator.new()
	draw.seed = battle.random.seed
	var foe := battle.active(1)
	var switched := 0
	for case: Array in [[3, 10], [2, 4], [1, 2]]:
		foe.came_out = case[0]
		for i in 40:
			draw.state = battle.random.state
			var choice := BattleAi.choose(battle, foe)
			var expected := draw.randi_range(0, case[1] - 1) < 1
			assert_int(battle.random.state).is_equal(draw.state)
			assert_bool(choice.kind == &"switch").is_equal(expected)
			switched += 1 if expected else 0
	assert_int(switched).is_greater(0)
	for came_out: int in [0, -1, -20]:
		foe.came_out = came_out
		var state := battle.random.state
		assert_str(BattleAi.choose(battle, foe).kind).is_equal("switch")
		assert_int(battle.random.state).is_equal(state)


# --- Items -----------------------------------------------------------------------


func test_from_level_4_a_boost_from_its_trainer_s_bag_used_on_it_its_words_said() -> void:
	_item(&"x_attack", &"stat_boost", {"stat": &"attack", "count": 2})
	var battle := _against([&"tackle"], 3)
	battle.setup.trainer_bags[0][&"x_attack"] = 1
	assert_dict(_chosen(battle, 5)).is_equal({&"tackle": 5})
	battle.setup.trainers.assign([_trainer(4)])
	var choice := BattleAi.choose(battle, battle.active(1))
	assert_str(choice.item).is_equal("x_attack")
	assert_int(choice.party_index).is_equal(0)
	# Taken out of its bag as it is chosen.
	assert_dict(battle.setup.trainer_bags[0]).is_empty()
	assert_dict(_chosen(battle, 5)).is_equal({&"tackle": 5})
	battle.setup.trainer_bags[0][&"x_attack"] = 2
	var player_bag := _world.bag.count(&"x_attack")
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	var used := events.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.item.used"
	)
	assert_dict(used[0].values).is_equal({"player": "Joey", "item": "X Attack"})
	assert_int(battle.active(1).stages[&"attack"]).is_equal(2)
	assert_dict(battle.setup.trainer_bags[0]).is_equal({&"x_attack": 1})
	assert_int(_world.bag.count(&"x_attack")).is_equal(player_bag)
	# Not the player's last item.
	assert_str(_world.bag.last_battle_item()).is_empty()
	# One that did nothing is not given to the player's bag.
	_world.battles.add_item_use(
		&"dud",
		{
			"refusal": func(_b: WgBattle, _u: WgBattler, _i: WgItem) -> String: return "",
			"use": func(_b: WgBattle, _u: WgBattler, _i: WgItem, _m: int) -> bool: return false
		}
	)
	_item(&"dud_flute", &"dud", {})
	battle.config.ai_boost_items.assign(["dud_flute"])
	battle.setup.trainer_bags[0][&"dud_flute"] = 1
	battle.active(1).came_out = battle.turn + 5
	battle.choose(WgBattleChoice.use(0))
	assert_array(World.keys(battle.play_turn())).contains(["wg.battle.item.no_effect"])
	assert_int(_world.bag.count(&"dud_flute")).is_equal(0)


func test_a_boost_weighs_less_each_turn_since_it_came_out_an_hp_item_twice_its_share() -> void:
	_item(&"x_attack", &"stat_boost", {"stat": &"attack", "count": 2})
	_item(&"potion", &"heal", {"hp": 20})
	_item(&"super_potion", &"heal", {"hp_rate": 0.5})
	_steady()
	var battle := _against([&"steady_dance"], 6)
	var foe := battle.active(1)
	battle.setup.trainer_bags[0][&"x_attack"] = 9
	for case: Array in [[0, 0], [2, 0], [3, 5]]:
		battle.turn = case[0]
		foe.came_out = case[1]
		var boost := exp((case[1] - case[0] + 1) / 10.0) * 0.85
		_steady(boost + 0.001)
		assert_dict(_chosen(battle, 1)).is_equal({&"steady_dance": 1})
		_steady(boost - 0.001)
		assert_dict(_chosen(battle, 1)).is_equal({&"x_attack": 1})
	battle.setup.trainer_bags[0].clear()
	foe.hp = foe.max_hp / 10
	battle.setup.trainer_bags[0][&"potion"] = 1
	var potion := 20.0 / foe.max_hp * 2.0
	_steady(potion + 0.001)
	assert_dict(_chosen(battle, 1)).is_equal({&"steady_dance": 1})
	_steady(potion - 0.001)
	assert_dict(_chosen(battle, 1)).is_equal({&"potion": 1})
	battle.setup.trainer_bags[0][&"super_potion"] = 1
	_steady(1.001)
	assert_dict(_chosen(battle, 1)).is_equal({&"steady_dance": 1})
	_steady(0.999)
	assert_dict(_chosen(battle, 1)).is_equal({&"super_potion": 1})


func test_the_player_s_item_in_a_trainer_s_battle_is_said_with_the_player_s_name() -> void:
	_item(&"potion", &"heal", {"hp": 20})
	_world.bag.add(&"potion")
	var battle := _against([&"splash"], 1)
	battle.active(0).hp -= 50
	battle.choose(WgBattleChoice.use_item(&"potion", 0))
	var used := battle.play_turn().filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.item.used"
	)
	assert_dict(used[0].values).is_equal({"player": "Red", "item": "Potion"})


func test_an_item_its_trainer_lacks_or_that_would_do_nothing_is_not_used() -> void:
	_item(&"x_attack", &"stat_boost", {"stat": &"attack", "count": 2})
	_item(&"x_speed", &"stat_boost", {"stat": &"speed", "count": 2})
	var battle := _against([&"tackle"], 4)
	battle.setup.trainer_bags[0][&"x_speed"] = 0
	battle.setup.trainer_bags[0][&"x_attack"] = 1
	battle.active(1).stages[&"attack"] = WgBattler.MOST_STAGE
	assert_dict(_chosen(battle, 5)).is_equal({&"tackle": 5})
	battle.setup.trainer_bags[0][&"potion"] = 3
	assert_dict(_chosen(battle, 5)).is_equal({&"tackle": 5})
	# One the game does not have.
	battle.config.ai_boost_items.append("x_nothing")
	battle.setup.trainer_bags[0][&"x_nothing"] = 1
	assert_dict(_chosen(battle, 5)).is_equal({&"tackle": 5})


func test_from_level_6_an_hp_item_at_a_tenth_of_its_hp_twice_what_it_gives() -> void:
	_item(&"hyper_potion", &"heal", {"hp": 200})
	_item(&"potion", &"heal", {"hp": 20})
	_item(&"super_potion", &"heal", {"hp_rate": 0.9})
	var battle := _against([&"tackle"], 5)
	var foe := battle.active(1)
	battle.setup.trainer_bags[0][&"hyper_potion"] = 1
	foe.hp = foe.max_hp / 10
	assert_dict(_chosen(battle, 5)).is_equal({&"tackle": 5})
	battle.setup.trainers.assign([_trainer(6)])
	foe.hp = foe.max_hp / 10 + 1
	assert_dict(_chosen(battle, 5)).is_equal({&"tackle": 5})
	foe.hp = foe.max_hp / 10
	assert_dict(_chosen(battle, 1)).is_equal({&"hyper_potion": 1})
	# A Potion gives less than its weight in moves; a share of its HP twice.
	battle.setup.trainer_bags[0][&"potion"] = 5
	assert_dict(_chosen(battle, 3)).is_equal({&"tackle": 3})
	battle.setup.trainer_bags[0][&"super_potion"] = 1
	assert_dict(_chosen(battle, 1)).is_equal({&"super_potion": 1})
	battle.config.ai_heal_threshold = 0.05
	battle.setup.trainer_bags[0][&"super_potion"] = 1
	assert_dict(_chosen(battle, 1)).is_equal({&"tackle": 1})


func test_from_level_6_a_cure_for_its_status_weighs_by_the_status() -> void:
	_item(&"paralyze_heal", &"heal", {"statuses": [&"paralysis"]})
	_item(&"ice_heal", &"heal", {"statuses": [&"freeze"]})
	_item(&"awakening", &"heal", {"statuses": [&"sleep"]})
	_item(&"antidote", &"heal", {"statuses": [&"poison", &"toxic"]})
	_item(&"burn_heal", &"heal", {"statuses": [&"burn"]})
	var battle := _against([&"tackle"], 6)
	var foe := battle.active(1)
	foe.hp = foe.max_hp / 2
	_steady()
	foe.moves[0].move = &"steady_dance"
	for case: Array in [
		[&"paralysis", &"paralyze_heal", 0.78],
		[&"freeze", &"ice_heal", 0.85],
		[&"sleep", &"awakening", 0.76],
		[&"poison", &"antidote", 0.875],
		[&"toxic", &"antidote", 0.875],
		[&"burn", &"burn_heal", 0.875],
	]:
		foe.status = case[0]
		var item: StringName = case[1]
		battle.setup.trainer_bags[0][item] = 1
		_steady(case[2] + 0.001)
		assert_dict(_chosen(battle, 1)).is_equal({&"steady_dance": 1})
		_steady(case[2] - 0.001)
		assert_dict(_chosen(battle, 1)).is_equal({item: 1})
	# Below level 6, none.
	battle.setup.trainers.assign([_trainer(5)])
	battle.setup.trainer_bags[0][&"burn_heal"] = 1
	_steady(0.0)
	assert_dict(_chosen(battle, 1)).is_equal({&"steady_dance": 1})


# --- Who comes next ----------------------------------------------------------------


func test_a_fallen_pokemon_is_replaced_by_its_best_blow_a_wild_one_s_as_the_wild_weighs() -> void:
	var bench := [
		_world.make(&"plainmon", [&"tackle"]),
		_world.make(&"aquamon", [&"water_gun"]),
	]
	var foe: Array = [_world.make(&"plainmon", [&"tackle"])]
	foe.append_array(bench)
	var battle := _battle([_world.make(&"flamon", [&"tackle"])], foe, 2)
	var first := battle.active(1)
	assert_object(BattleAi.replacement(battle, first)).is_same(battle.sides[1][2])
	# Its damaging moves only: a status move weighing more is not a blow.
	var status := _battle(
		[_world.make(&"flamon", [&"tackle"])],
		[
			_world.make(&"plainmon", [&"tackle"]),
			_world.make(&"plainmon", [&"thunder_wave"]),
			_world.make(&"plainmon", [&"tackle", &"thunder_wave"]),
		],
		2
	)
	var bench_wave := BattleAi.move_weight(
		status, _move(&"thunder_wave"), status.sides[1][1], status.active(0)
	)
	assert_float(bench_wave).is_greater(_weight(status, &"tackle"))
	assert_object(BattleAi.replacement(status, status.active(1))).is_same(status.sides[1][2])
	# A wild one, with the wild's mind: one with no blow never comes,
	# though first.
	var wild_foe: Array = [
		_world.make(&"plainmon", [&"tackle"]),
		_world.make(&"plainmon", [&"thunder_wave"]),
		_world.make(&"aquamon", [&"water_gun"]),
	]
	var wild := _battle([_world.make(&"flamon", [&"tackle"])], wild_foe, -1)
	assert_object(BattleAi.replacement(wild, wild.active(1))).is_same(wild.sides[1][2])
	# Played: it faints, the Water one comes.
	first.hp = 1
	battle.choose(WgBattleChoice.use(0))
	var said := World.keys(battle.play_turn())
	assert_str(battle.active(1).pokemon.species).is_equal("aquamon")
	assert_bool(said.has("wg.battle.trainer.sent_out")).is_true()
	for each: WgBattler in battle.sides[1]:
		if each != battle.active(1):
			each.hp = 0
	battle.active(1).position = -1
	assert_object(BattleAi.replacement(battle, battle.active(0))).is_null()


func test_a_trainer_s_pokemon_leaving_by_u_turn_is_replaced_by_its_best_blow() -> void:
	var foe: Array = [
		_world.make(&"plainmon", [&"u_turn"]),
		_world.make(&"plainmon", [&"tackle"]),
		_world.make(&"aquamon", [&"water_gun"]),
	]
	for seed in 4:
		var battle := _battle([_world.make(&"flamon", [&"tackle"])], foe.duplicate(true), 2, seed)
		battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
		assert_str(battle.active(1).pokemon.species).is_equal("aquamon")


func test_no_item_on_one_under_embargo() -> void:
	_item(&"x_attack", &"stat_boost", {"stat": &"attack", "count": 2})
	_item(&"potion", &"heal", {"hp": 20})
	_steady(0.01)
	var battle := _against([&"steady_dance"], 6)
	var foe := battle.active(1)
	foe.hp = foe.max_hp / 10
	foe.came_out = battle.turn + 5
	# Each alone is used, as the foe's trainer may.
	battle.setup.trainer_bags[0][&"x_attack"] = 1
	assert_bool(_chosen(battle).has(&"x_attack")).is_true()
	battle.setup.trainer_bags[0].clear()
	battle.setup.trainer_bags[0][&"potion"] = 1
	assert_bool(_chosen(battle).has(&"potion")).is_true()
	battle.setup.trainer_bags[0][&"x_attack"] = 1
	foe.add_effect(Embargo.new(5))
	assert_dict(_chosen(battle)).is_equal({&"steady_dance": 30})
