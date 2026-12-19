extends GdUnitTestSuite

# Tangled Feet, No Guard, Unaware, Serene Grace, Super Luck, Simple, Rock
# Head, Light Metal, Scrappy and Wonder Guard (design 41, batch 37): one
# hook each.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", moves: Array = [&"splash"], species := &"plainmon") -> WgPokemon:
	return _world.make(species, moves, 50, {"ability": ability})


## A wild battle started, no critical hit, the damage's random factor at
## 100, the player's Pokémon faster; the start's events gone.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


## The messages' keys and the banners ("ability simple").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


## A turn of the player's first move: what was said and shown.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return _told(events)


func _chance(battle: WgBattle, user: WgBattler, target: WgBattler, move: StringName) -> float:
	return BattleFormulas.chance_of_hit(battle, user, target, _world.moves.find(move))


# --- The accuracy ----------------------------------------------------------------------


func test_tangled_feet_halves_a_move_s_chance_on_its_confused_holder() -> void:
	var battle := _battle([_mon()], [_mon(&"tangled_feet")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var plain := _chance(battle, own, foe, &"thunder_wave")
	assert_bool(Statuses.give_status(battle, foe, &"confusion")).is_true()
	assert_float(_chance(battle, own, foe, &"thunder_wave")).is_equal(plain / 2.0)
	assert_float(_chance(battle, foe, own, &"thunder_wave")).is_equal(plain)
	own.ability = &"mold_breaker"
	assert_float(_chance(battle, own, foe, &"thunder_wave")).is_equal(plain)


func test_no_guard_its_user_s_or_its_target_s_a_move_cannot_miss() -> void:
	for own_ability: StringName in [&"no_guard", &""]:
		var battle := _battle([_mon(own_ability)], [_mon(&"" if own_ability else &"no_guard")])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		foe.stages[&"evasion"] = 6
		assert_float(_chance(battle, own, foe, &"thunder_wave")).is_equal(-1.0)
		assert_float(_chance(battle, foe, own, &"thunder_wave")).is_equal(-1.0)
	var plain := _battle([_mon()], [_mon()])
	assert_float(_chance(plain, plain.sides[0][0], plain.sides[1][0], &"thunder_wave")).is_equal(
		90.0
	)


func test_unaware_leaves_the_other_s_accuracy_and_evasion_stages_out() -> void:
	var battle := _battle([_mon(&"unaware")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.stages[&"evasion"] = 2
	foe.stages[&"accuracy"] = 2
	assert_float(_chance(battle, own, foe, &"thunder_wave")).is_equal(90.0)
	assert_float(_chance(battle, foe, own, &"thunder_wave")).is_equal(90.0)
	# Its own stages still count.
	own.stages[&"accuracy"] = 1
	assert_float(_chance(battle, own, foe, &"thunder_wave")).is_equal(120.0)
	own.stages[&"accuracy"] = 0
	own.stages[&"evasion"] = 1
	assert_float(_chance(battle, foe, own, &"thunder_wave")).is_equal(67.5)
	# A mold breaker's stages count.
	own.stages[&"evasion"] = 0
	foe.ability = &"mold_breaker"
	assert_float(_chance(battle, foe, own, &"thunder_wave")).is_equal(150.0)


# --- Unaware's damage ------------------------------------------------------------------


## The HP the foe loses from the player's Slash, the player's Attack and
## the foe's Defense at those stages.
func _slash(own_ability: StringName, foe_ability: StringName, attack: int, defense: int) -> int:
	var battle := _battle([_mon(own_ability, [&"slash"])], [_mon(foe_ability)])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.stages[&"attack"] = attack
	foe.stages[&"defense"] = defense
	var hp := foe.hp
	_turn(battle)
	return hp - foe.hp


func test_unaware_hit_the_attacker_s_attack_stages_do_not_count() -> void:
	var plain := _slash(&"", &"", 0, 0)
	assert_int(_slash(&"", &"unaware", 2, 0)).is_equal(plain)
	assert_int(_slash(&"", &"unaware", -2, 0)).is_equal(plain)
	assert_int(_slash(&"", &"", 2, 0)).is_greater(plain)
	assert_int(_slash(&"mold_breaker", &"unaware", 2, 0)).is_greater(plain)


func test_unaware_hitting_the_target_s_defense_stages_do_not_count() -> void:
	var plain := _slash(&"", &"", 0, 0)
	assert_int(_slash(&"unaware", &"", 0, 2)).is_equal(plain)
	assert_int(_slash(&"unaware", &"", 0, -2)).is_equal(plain)
	assert_int(_slash(&"", &"", 0, 2)).is_less(plain)


func test_unaware_on_a_critical_hit_the_raised_attack_counts() -> void:
	var lost: Array[int] = []
	for stage: int in [0, 2]:
		var battle := _battle([_mon(&"", [&"slash"])], [_mon(&"unaware")])
		battle.config.critical_rates.assign([100000])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		own.stages[&"attack"] = stage
		var hp := foe.hp
		assert_array(_turn(battle)).contains(["wg.battle.critical"])
		lost.append(hp - foe.hp)
	assert_int(lost[1]).is_greater(lost[0])


# --- The odds --------------------------------------------------------------------------


func test_serene_grace_doubles_its_moves_added_effects_chance() -> void:
	var battle := _battle([_mon(&"serene_grace")], [_mon()])
	var grace := _ability(battle, battle.sides[0][0])
	assert_float(grace.effect_chance_modifier(_world.moves.find(&"tackle"))).is_equal(2.0)
	var other := _battle([_mon(&"super_luck")], [_mon()])
	var luck := _ability(other, other.sides[0][0])
	assert_float(luck.effect_chance_modifier(_world.moves.find(&"tackle"))).is_equal(1.0)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_int(grace.critical_count_modifier(own, foe, _world.moves.find(&"tackle"))).is_equal(0)


func test_super_luck_raises_its_moves_critical_stage_by_one() -> void:
	var battle := _battle([_mon(&"super_luck")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var luck := _ability(battle, own)
	var tackle := _world.moves.find(&"tackle")
	assert_int(luck.critical_count_modifier(own, foe, tackle)).is_equal(1)
	assert_int(luck.critical_count_modifier(foe, own, tackle)).is_equal(0)
	# Tackle's own stage is 1: only stage 2 draws, every blow a critical hit.
	battle.config.critical_rates.assign([0, 0, 100000])
	assert_bool(BattleFormulas.is_critical(battle, own, foe, tackle)).is_true()
	assert_bool(BattleFormulas.is_critical(battle, foe, own, tackle)).is_false()


# --- The stages ------------------------------------------------------------------------


func test_simple_doubles_every_change_of_its_stages_with_its_banner() -> void:
	var battle := _battle([_mon(&"simple")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.events.clear()
	Statuses.change_stage(battle, own, &"attack", -1, foe)
	assert_array(_told(battle.events)).contains(["ability simple"])
	assert_int(own.stages[&"attack"]).is_equal(-2)
	Statuses.change_stage(battle, own, &"speed", 2, own)
	assert_int(own.stages[&"speed"]).is_equal(5)
	Statuses.change_stage(battle, own, &"defense", 1, null)
	assert_int(own.stages[&"defense"]).is_equal(2)
	Statuses.change_stage(battle, foe, &"attack", -1, own)
	assert_int(foe.stages[&"attack"]).is_equal(-1)
	var simple := _ability(battle, own)
	assert_int(simple.on_stat_change(battle, foe, &"attack", -1, own, null)).is_equal(-1)
	foe.ability = &"mold_breaker"
	Statuses.change_stage(battle, own, &"special_attack", -1, foe)
	assert_int(own.stages[&"special_attack"]).is_equal(-1)


# --- Rock Head, Light Metal, Scrappy -----------------------------------------------------


func test_rock_head_takes_no_recoil() -> void:
	for ability: StringName in [&"rock_head", &""]:
		var battle := _battle([_mon(ability, [&"double_edge"])], [_mon()])
		var own: WgBattler = battle.sides[0][0]
		var said := _turn(battle)
		if ability == &"rock_head":
			assert_int(own.hp).is_equal(own.max_hp)
			assert_array(said).not_contains(["wg.battle.recoil"])
		else:
			assert_int(own.hp).is_less(own.max_hp)


func test_light_metal_halves_its_weight_but_for_a_mold_breaker() -> void:
	var battle := _battle([_mon(&"light_metal")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var data := own.form_data()
	data.weight = 50.0
	assert_float(own.weight()).is_equal(25.0)
	assert_float(own.weight(false)).is_equal(50.0)
	assert_float(foe.weight()).is_equal(foe.form_data().weight)


func test_scrappy_s_normal_and_fighting_moves_hit_a_ghost() -> void:
	var battle := _battle([_mon(&"scrappy")], [_mon(&"", [&"splash"], &"shademon")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(BattleFormulas.type_factors(battle, &"normal", foe, own)).is_equal([1.0, 0.5])
	assert_array(BattleFormulas.type_factors(battle, &"fighting", foe, own)).is_equal([1.0, 1.0])
	assert_array(BattleFormulas.type_factors(battle, &"normal", foe)).is_equal([0.0, 0.5])
	assert_array(BattleFormulas.type_factors(battle, &"normal", foe, foe)).is_equal([0.0, 0.5])
	assert_array(BattleFormulas.type_factors(battle, &"ghost", foe, own)).is_equal([2.0, 1.0])


func test_a_scrappy_holder_s_damage_counts_a_ghost_as_neutral() -> void:
	var dealt: Array[int] = []
	for ability: StringName in [&"scrappy", &""]:
		var battle := _battle([_mon(ability)], [_mon(&"", [&"splash"], &"spookmon")])
		var tackle := _world.moves.find(&"tackle")
		dealt.append(
			BattleFormulas.damage(battle, battle.sides[0][0], battle.sides[1][0], tackle, false)
		)
	assert_int(dealt[0]).is_greater(1)
	assert_int(dealt[1]).is_equal(1)


func test_a_scrappy_tackle_hurts_a_ghost() -> void:
	for ability: StringName in [&"scrappy", &""]:
		var battle := _battle([_mon(ability, [&"tackle"])], [_mon(&"", [&"splash"], &"spookmon")])
		var foe: WgBattler = battle.sides[1][0]
		_turn(battle)
		if ability == &"scrappy":
			assert_int(foe.hp).is_less(foe.max_hp)
		else:
			assert_int(foe.hp).is_equal(foe.max_hp)


# --- Wonder Guard ----------------------------------------------------------------------


func test_wonder_guard_keeps_off_a_damaging_move_not_super_effective() -> void:
	var battle := _battle(
		[_mon(&"", [&"tackle"])], [_mon(&"wonder_guard", [&"splash"], &"leafmon")]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_array(said).contains(["ability wonder_guard"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	var guard := _ability(battle, foe)
	var moves := battle.moves
	(
		assert_bool(guard.on_move_ability_immunity(battle, own, foe, moves.find(&"flame_wheel")))
		. is_false()
	)
	(
		assert_bool(guard.on_move_ability_immunity(battle, own, foe, moves.find(&"water_gun")))
		. is_true()
	)
	(
		assert_bool(guard.on_move_ability_immunity(battle, own, foe, moves.find(&"thunder_wave")))
		. is_false()
	)
	assert_bool(guard.on_move_ability_immunity(battle, foe, own, moves.find(&"tackle"))).is_false()
	var struggle := moves.find(&"tackle").duplicate() as WgMove
	struggle.effect = &"struggle"
	assert_bool(guard.on_move_ability_immunity(battle, own, foe, struggle)).is_false()
	own.ability = &"mold_breaker"
	assert_bool(guard.on_move_ability_immunity(battle, own, foe, moves.find(&"tackle"))).is_false()


func test_a_super_effective_move_goes_past_wonder_guard() -> void:
	var battle := _battle(
		[_mon(&"", [&"flame_wheel"])], [_mon(&"wonder_guard", [&"splash"], &"leafmon")]
	)
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_array(said).not_contains(["ability wonder_guard"])
	assert_int(foe.hp).is_less(foe.max_hp)
