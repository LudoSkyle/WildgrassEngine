extends GdUnitTestSuite

# The terrains at work in battle (feature 33, step 6b): who is on the
# ground, and what each terrain does to the battlers it reaches.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const OutOfReach := preload("res://addons/wildgrass/battle/effects/out_of_reach.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Formulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


## An effect of that name on a battler or on the field, doing nothing.
class _Named:
	extends WgBattleEffect

	func _init(effect_name: StringName) -> void:
		name = effect_name


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(species, moves, 50, more)


## A wild battle started, no critical hit, the damage's random factor at
## 100, `terrain` on for 5 turns.
func _battle(own: Array, foe: Array, terrain := &"") -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	if not terrain.is_empty():
		battle.terrain = Terrain.new(terrain, 5, battle)
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return World.said(events)


## The damage of `id` from the player's on the foe.
func _damage(battle: WgBattle, id: StringName) -> int:
	return Formulas.damage(
		battle, battle.sides[0][0], battle.sides[1][0], battle.moves.find(id), false
	)


# --- On the ground ---------------------------------------------------------------


func test_grounded_unless_flying_levitating_or_lifted_held_down_by_what_holds_it() -> void:
	var battle := _battle([_mon()], [_mon()])
	assert_bool(BattleField.is_grounded(battle, battle.sides[0][0])).is_true()
	var lifted := [
		func(one: WgBattler) -> void: one.types.assign([&"flying"]),
		func(one: WgBattler) -> void: one.ability = &"levitate",
		func(one: WgBattler) -> void: one.held_item = &"air_balloon",
		func(one: WgBattler) -> void: one.add_effect(_Named.new(&"magnet_rise")),
		func(one: WgBattler) -> void: one.add_effect(_Named.new(&"telekinesis")),
	]
	var held := [
		func(one: WgBattler, _on: WgBattle) -> void: one.held_item = &"iron_ball",
		func(one: WgBattler, _on: WgBattle) -> void: one.add_effect(_Named.new(&"ingrain")),
		func(one: WgBattler, _on: WgBattle) -> void: one.add_effect(_Named.new(&"smack_down")),
		func(_one: WgBattler, on: WgBattle) -> void:
			on.field_effects.append(_Named.new(&"gravity")),
	]
	for lift: Callable in lifted:
		for hold: Callable in held:
			var made := _battle([_mon()], [_mon()])
			var own: WgBattler = made.sides[0][0]
			lift.call(own)
			assert_bool(BattleField.is_grounded(made, own)).is_false()
			hold.call(own, made)
			assert_bool(BattleField.is_grounded(made, own)).is_true()
	# A dead Gravity holds nothing; no battle, no Gravity read.
	var flying := _battle([_mon(&"birdmon")], [_mon()])
	var bird: WgBattler = flying.sides[0][0]
	var gravity := _Named.new(&"gravity")
	flying.field_effects.append(gravity)
	gravity.kill()
	assert_bool(BattleField.is_grounded(flying, bird)).is_false()
	assert_bool(BattleField.is_grounded(null, bird)).is_false()


func test_ground_moves_hit_a_flying_type_held_on_the_ground_other_types_as_they_are() -> void:
	var held := [
		func(one: WgBattler, _on: WgBattle) -> void: one.held_item = &"iron_ball",
		func(one: WgBattler, _on: WgBattle) -> void: one.add_effect(_Named.new(&"ingrain")),
		func(one: WgBattler, _on: WgBattle) -> void: one.add_effect(_Named.new(&"smack_down")),
		func(_one: WgBattler, on: WgBattle) -> void:
			on.field_effects.append(_Named.new(&"gravity")),
	]
	# Electric strong on Flying: held on the ground, it stays so.
	_world.types.find(&"electric").damage[&"flying"] = 2.0
	for hold: Callable in held:
		var battle := _battle([_mon()], [_mon(&"birdmon")])
		var bird: WgBattler = battle.sides[1][0]
		assert_array(Formulas.type_factors(battle, &"ground", bird)).is_equal([0.0])
		hold.call(bird, battle)
		assert_array(Formulas.type_factors(battle, &"ground", bird)).is_equal([1.0])
		assert_array(Formulas.type_factors(battle, &"electric", bird)).is_equal([2.0])
		# Its other type as it is.
		bird.types.assign([&"electric", &"flying"])
		assert_array(Formulas.type_factors(battle, &"ground", bird)).is_equal([2.0, 1.0])


func test_levitate_held_on_the_ground_is_hit_by_ground_moves() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"earthquake"])], [_mon(&"plainmon", {"ability": &"levitate"})]
	)
	var foe: WgBattler = battle.sides[1][0]
	battle.field_effects.append(_Named.new(&"gravity"))
	assert_array(_turn(battle)).not_contains(["wg.battle.no_effect.wild"])
	assert_int(foe.hp).is_less(foe.max_hp)
	var own: WgBattler = battle.sides[0][0]
	var quake := battle.moves.find(&"earthquake")
	battle.field_effects.clear()
	assert_bool(foe.ability_effect.on_move_ability_immunity(battle, own, foe, quake)).is_true()
	foe.held_item = &"iron_ball"
	assert_bool(foe.ability_effect.on_move_ability_immunity(battle, own, foe, quake)).is_false()


func test_a_terrain_reaches_the_grounded_not_those_out_of_reach() -> void:
	var battle := _battle([_mon()], [_mon(&"birdmon")])
	var own: WgBattler = battle.sides[0][0]
	assert_bool(BattleField.on_terrain(battle, own)).is_true()
	assert_bool(BattleField.on_terrain(battle, battle.sides[1][0])).is_false()
	own.add_effect(OutOfReach.new([], []))
	assert_bool(BattleField.on_terrain(battle, own)).is_false()


# --- Each terrain ----------------------------------------------------------------


func test_each_terrain_strengthens_its_type_for_a_grounded_user_by_the_config() -> void:
	for case: Array in [
		[&"electric_terrain", &"thunder_shock"],
		[&"grassy_terrain", &"vine_whip"],
		[&"psychic_terrain", &"confusion"],
	]:
		var battle := _battle([_mon()], [_mon()])
		var plain := _damage(battle, case[1])
		battle.terrain = Terrain.new(case[0], 5, battle)
		var boosted := _damage(battle, case[1])
		assert_int(boosted).override_failure_message(str(case)).is_greater(plain)
		assert_int(_damage(battle, &"tackle")).is_equal(
			_damage(_battle([_mon()], [_mon()]), &"tackle")
		)
		var terrain := battle.terrain as Terrain
		var move: WgMove = battle.moves.find(case[1])
		(
			assert_float(
				terrain.mod1_multiplier(battle.sides[0][0], battle.sides[1][0], move, false)
			)
			. is_equal(1.3)
		)
		battle.config.terrain_boost = 1.5
		(
			assert_float(
				terrain.mod1_multiplier(battle.sides[0][0], battle.sides[1][0], move, false)
			)
			. is_equal(1.5)
		)
		# A user off the ground: nothing.
		battle.sides[0][0].ability = &"levitate"
		(
			assert_float(
				terrain.mod1_multiplier(battle.sides[0][0], battle.sides[1][0], move, false)
			)
			. is_equal(1.0)
		)
		battle.config.terrain_boost = 1.3


func test_misty_halves_dragon_moves_and_grassy_earthquake_against_the_grounded() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var misty := Terrain.new(&"misty_terrain", 5, battle)
	var grassy := Terrain.new(&"grassy_terrain", 5, battle)
	for case: Array in [[misty, &"dragon_breath"], [grassy, &"earthquake"]]:
		var terrain: Terrain = case[0]
		var move: WgMove = battle.moves.find(case[1])
		assert_float(terrain.mod1_multiplier(own, foe, move, false)).is_equal(0.5)
		foe.ability = &"levitate"
		assert_float(terrain.mod1_multiplier(own, foe, move, false)).is_equal(1.0)
		foe.ability = &""
	assert_float(misty.mod1_multiplier(own, foe, battle.moves.find(&"earthquake"), false)).is_equal(
		1.0
	)
	(
		assert_float(grassy.mod1_multiplier(own, foe, battle.moves.find(&"dragon_breath"), false))
		. is_equal(1.0)
	)


func test_grassy_heals_the_grounded_a_16th_at_each_end_of_turn_but_its_last() -> void:
	var battle := _battle([_mon()], [_mon(&"birdmon")], &"grassy_terrain")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 10
	foe.hp = 10
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.hp_restored"])
	assert_int(own.hp).is_equal(10 + own.max_hp / 16)
	assert_int(foe.hp).is_equal(10)
	(battle.terrain as Terrain).turns = 1
	own.hp = 10
	said = _turn(battle)
	assert_int(own.hp).is_equal(10)
	assert_array(said).contains(["wg.battle.grassy_terrain.ended"])


func test_electric_keeps_the_grounded_awake_with_its_words() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"hypnosis"])], [_mon()], &"electric_terrain")
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.electric_terrain.protected.wild"])
	assert_str(foe.status).is_empty()
	# An added effect's: kept out, unsaid; another status given.
	var tackle: WgMove = battle.moves.find(&"tackle")
	battle.events.clear()
	assert_bool(Statuses.give_status(battle, foe, &"sleep", battle.sides[0][0], tackle)).is_false()
	assert_array(World.keys(battle.events)).is_empty()
	assert_bool(Statuses.give_status(battle, foe, &"burn")).is_true()
	# Off the ground: asleep.
	var flying := _battle(
		[_mon(&"plainmon", {}, [&"hypnosis"])], [_mon(&"birdmon")], &"electric_terrain"
	)
	# A terrain that outlasts the tries.
	flying.terrain = Terrain.new(&"electric_terrain", 99, flying)
	var bird: WgBattler = flying.sides[1][0]
	for _try in 10:
		_turn(flying)
		if not bird.status.is_empty():
			break
	assert_str(bird.status).is_equal("sleep")


func test_misty_keeps_every_status_and_confusion_from_the_grounded() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"confuse_ray"])], [_mon()], &"misty_terrain")
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.mist.protected.wild"])
	assert_object(foe.effect(&"confusion")).is_null()
	for status: StringName in [&"burn", &"poison", &"paralysis", &"sleep", &"freeze"]:
		assert_bool(Statuses.give_status(battle, foe, status)).is_false()
	var misty := battle.terrain as Terrain
	assert_str(String(misty.on_status_prevention(battle, foe, &"flinch", null, null))).is_empty()


func test_psychic_keeps_priority_moves_off_the_grounded() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"aqua_jet", &"tackle"])], [_mon()], &"psychic_terrain"
	)
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.psychic_terrain.protected.wild"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	_turn(battle, 1)
	assert_int(foe.hp).is_less(foe.max_hp)
	# Off the ground, hit.
	var flying := _battle(
		[_mon(&"plainmon", {}, [&"aqua_jet"])], [_mon(&"birdmon")], &"psychic_terrain"
	)
	_turn(flying)
	assert_int(flying.sides[1][0].hp).is_less(flying.sides[1][0].max_hp)


func test_each_terrain_keeps_its_moves_off_the_grounded_target_before_they_hit() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var bird: WgBattler = _battle([_mon()], [_mon(&"birdmon")]).sides[1][0]
	for case: Array in [
		[&"electric_terrain", [&"hypnosis"], [&"confuse_ray", &"tackle", &"thunder_shock"]],
		[&"misty_terrain", [&"hypnosis", &"confuse_ray"], [&"tackle", &"dragon_breath"]],
		[&"psychic_terrain", [&"aqua_jet", &"swift_jab"], [&"jab", &"hypnosis"]],
	]:
		var terrain := Terrain.new(case[0], 5, battle)
		for id: StringName in case[1]:
			var move: WgMove = battle.moves.find(id)
			(
				assert_bool(terrain.on_move_prevention_target(battle, own, foe, move))
				. override_failure_message("%s %s" % [case[0], id])
				. is_true()
			)
			assert_bool(terrain.on_move_prevention_target(battle, own, bird, move)).is_false()
			assert_bool(terrain.on_move_prevention_target(battle, own, own, move)).is_false()
		for id: StringName in case[2]:
			var move: WgMove = battle.moves.find(id)
			(
				assert_bool(terrain.on_move_prevention_target(battle, own, foe, move))
				. override_failure_message("%s %s" % [case[0], id])
				. is_false()
			)


func test_a_terrain_gives_its_statuses_to_those_off_the_ground() -> void:
	for terrain: StringName in [&"electric_terrain", &"misty_terrain"]:
		var battle := _battle([_mon()], [_mon(&"birdmon")], terrain)
		var bird: WgBattler = battle.sides[1][0]
		(
			assert_bool(Statuses.give_status(battle, bird, &"sleep"))
			. override_failure_message(String(terrain))
			. is_true()
		)
