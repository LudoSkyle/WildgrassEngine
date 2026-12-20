extends GdUnitTestSuite

# Marks on the user after its stages, and stage moves with their own test
# (design 41, batch 24): Charge, Focus Energy, Minimize, Autotomize,
# Acupressure, Belly Drum, Captivate, Toxic Thread; a status tested unsaid.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const BattleTransform := preload("res://addons/wildgrass/battle/battle_transform.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const UserMarks := preload("res://addons/wildgrass/battle/procedures/user_marks.gd")
const FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

const MALE := WgPokemon.Gender.MALE
const FEMALE := WgPokemon.Gender.FEMALE

var _world: World
var _said: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var on_user := {"accuracy": 0, "target": &"user", "flags": [&"snatchable"]}
	for move: Array in [
		[&"charge", &"electric", &"charge", &"special_defense", 1],
		[&"focus_energy", &"normal", &"focus_energy", &"", 0],
		[&"minimize", &"normal", &"minimize", &"evasion", 2],
		[&"autotomize", &"steel", &"autotomize", &"speed", 2],
		[&"belly_drum", &"normal", &"bellydrum", &"attack", 6],
	]:
		var more := on_user.merged({"effect": move[2]})
		if move[4] != 0:
			more["stat_changes"] = [{"stat": move[3], "stages": move[4]}]
		_world._move(move[0], move[1], status, 0, more)
	_world._move(
		&"acupressure",
		&"normal",
		status,
		0,
		{"accuracy": 0, "target": &"user_or_adjacent_ally", "effect": &"acupressure"}
	)
	_world._move(
		&"captivate",
		&"normal",
		status,
		0,
		{
			"effect": &"captivate",
			"flags": [&"protectable", &"reflectable"],
			"stat_changes": [{"stat": &"special_attack", "stages": -2}]
		}
	)
	_world._move(
		&"toxic_thread",
		&"poison",
		status,
		0,
		{
			"effect": &"toxic_thread",
			"flags": [&"protectable", &"reflectable"],
			"stat_changes": [{"stat": &"speed", "stages": -1}],
			"statuses": [{"chance": 100, "status": &"poison"}]
		}
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, ability := &"", gender := MALE) -> WgPokemon:
	var made := _world.make(&"plainmon", known, 50, {"ability": ability})
	made.gender = gender
	return made


## A wild battle started, no critical hit, its stages at 0: the player's
## `own` against `foe`, the player's first Pokémon first.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	for side in 2:
		(battle.sides[side][0] as WgBattler).reset_stages()
	_own(battle).set_basis(&"speed", 500)
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## A turn, the player's first Pokémon using its move in `slot`: the keys
## said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	_said = events
	return World.keys(events)


## The values of the first event said with `key` in the last turn.
func _values(key: String) -> Dictionary:
	for event in _said:
		if event.key == key:
			return event.values
	return {}


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	for id: StringName in [&"charge", &"focus_energy", &"minimize", &"autotomize"]:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(UserMarks)
	for id: StringName in [&"acupressure", &"bellydrum", &"captivate", &"toxic_thread"]:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(
			MoreProcedures.PROCEDURES[id]
		)


# --- Charge, Focus Energy, Minimize, Autotomize --------------------------------


func test_charge_doubles_its_electric_moves_till_the_end_of_the_next_turn() -> void:
	var battle := _battle([_mon([&"charge", &"thunder_shock", &"tackle"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var said := _turn(battle)
	var charge := own.effect(&"charge")
	assert_object(charge).is_not_null()
	assert_int(own.stages[&"special_defense"]).is_equal(1)
	assert_array(said).contains(["wg.battle.charging"])
	assert_dict(_values("wg.battle.charging")).is_equal({"pokemon": own.name()})
	var shock := _move(&"thunder_shock")
	assert_float(charge.base_power_multiplier(own, foe, shock, 40)).is_equal(2.0)
	assert_float(charge.base_power_multiplier(own, foe, _move(&"tackle"), 40)).is_equal(1.0)
	assert_float(charge.base_power_multiplier(foe, own, shock, 40)).is_equal(1.0)
	_turn(battle, 1)
	assert_object(own.effect(&"charge")).is_null()


func test_charge_once_charged_says_nothing_and_adds_none() -> void:
	var battle := _battle([_mon([&"charge"])], [_mon([&"splash"])])
	var own := _own(battle)
	_turn(battle)
	var charge := own.effect(&"charge")
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.charging"])
	assert_bool(charge.is_dead()).is_true()
	assert_object(own.effect(&"charge")).is_null()
	assert_int(own.stages[&"special_defense"]).is_equal(2)


func test_focus_energy_pumps_its_user_once() -> void:
	var battle := _battle([_mon([&"focus_energy"])], [_mon([&"splash"])])
	var own := _own(battle)
	var said := _turn(battle)
	assert_object(own.effect(&"focus_energy")).is_not_null()
	assert_object(own.effect(&"focus_energy").holder).is_same(own)
	assert_dict(_values("wg.battle.focused")).is_equal({"pokemon": own.name()})
	assert_array(said).contains(["wg.battle.focused"])
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	var targets: Array[WgBattler] = [own]
	battle.events.clear()
	UserMarks.new().deal_effect(battle, own, _move(&"focus_energy"), targets)
	assert_array(battle.events).is_empty()


func test_minimize_marks_its_user_once() -> void:
	var battle := _battle([_mon([&"minimize"])], [_mon([&"splash"])])
	var own := _own(battle)
	_turn(battle)
	var mark := own.effect(&"minimize")
	assert_object(mark).is_not_null()
	assert_int(own.stages[&"evasion"]).is_equal(2)
	_turn(battle)
	(
		assert_int(
			own.effects.filter(func(e: WgBattleEffect) -> bool: return e.name == &"minimize").size()
		)
		. is_equal(1)
	)


func test_autotomize_lightens_its_user_by_100_kg_till_it_leaves() -> void:
	var battle := _battle([_mon([&"autotomize"], &"heavy_metal")], [_mon([&"splash"])])
	var own := _own(battle)
	own.set_weight(250.0)
	var said := _turn(battle)
	assert_float(own.weight(false)).is_equal(400.0)
	assert_float(own.weight()).is_equal(800.0)
	assert_dict(_values("wg.battle.nimble")).is_equal({"pokemon": own.name()})
	assert_array(said).contains(["wg.battle.nimble"])
	_turn(battle)
	assert_float(own.weight(false)).is_equal(700.0)
	BattleTransform.revert(battle, own)
	assert_float(own.weight(false)).is_equal(own.form_data().weight)


func test_autotomize_leaves_at_least_0_1_kg() -> void:
	var battle := _battle([_mon([&"autotomize"])], [_mon([&"splash"])])
	_own(battle).set_weight(50.0)
	_turn(battle)
	assert_float(_own(battle).weight()).is_equal(0.1)


func test_autotomize_lightens_nothing_once_its_speed_is_at_most() -> void:
	var battle := _battle([_mon([&"autotomize"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.set_weight(250.0)
	own.stages[&"speed"] = 6
	assert_array(_turn(battle)).not_contains(["wg.battle.nimble"])
	assert_float(own.weight()).is_equal(250.0)


# --- Acupressure, Belly Drum ---------------------------------------------------


func test_acupressure_raises_by_2_a_stage_that_can_rise() -> void:
	var battle := _battle([_mon([&"acupressure"])], [_mon([&"splash"])])
	var own := _own(battle)
	for stat: StringName in WgBattler.STAGED:
		own.stages[stat] = 6
	own.stages[&"defense"] = 0
	var said := _turn(battle)
	assert_int(own.stages[&"defense"]).is_equal(2)
	assert_array(said).contains(["wg.battle.stat.defense.rose_sharply"])
	for stat: StringName in WgBattler.STAGED:
		own.stages[stat] = 6
	assert_array(_turn(battle)).contains(["wg.battle.failed"])


func test_acupressure_draws_among_the_stages_that_can_rise() -> void:
	var battle := _battle([_mon([&"acupressure"])], [_mon([&"splash"])])
	var own := _own(battle)
	for stat: StringName in WgBattler.STAGED:
		own.stages[stat] = 6
	own.stages[&"speed"] = 0
	own.stages[&"evasion"] = 0
	var targets: Array[WgBattler] = [own]
	var procedure: WgMoveProcedure = MoreProcedures.PROCEDURES[&"acupressure"].new()
	for _index in 6:
		procedure.deal_stats(battle, own, _move(&"acupressure"), targets)
	assert_int(own.stages[&"speed"] + own.stages[&"evasion"]).is_equal(12)
	(
		assert_array(
			WgBattler.STAGED.filter(func(stat: StringName) -> bool: return own.stages[stat] != 6)
		)
		. is_empty()
	)


func test_acupressure_draws_with_the_battle_s_random() -> void:
	var battle := _battle([_mon([&"acupressure"])], [_mon([&"splash"])])
	var own := _own(battle)
	var targets: Array[WgBattler] = [own]
	var procedure: WgMoveProcedure = MoreProcedures.PROCEDURES[&"acupressure"].new()
	var drawn: Array[StringName] = []
	for seed_value in 8:
		for stat: StringName in WgBattler.STAGED:
			own.stages[stat] = 0
		battle.random.seed = seed_value
		var copy := RandomNumberGenerator.new()
		copy.seed = seed_value
		var expected: StringName = WgBattler.STAGED[copy.randi_range(
			0, WgBattler.STAGED.size() - 1
		)]
		procedure.deal_stats(battle, own, _move(&"acupressure"), targets)
		assert_int(own.stages[expected]).is_equal(2)
		drawn.append(expected)
	(
		assert_array(drawn.filter(func(stat: StringName) -> bool: return stat != drawn[0]))
		. is_not_empty()
	)


func test_belly_drum_raises_then_cuts_half_its_hp() -> void:
	var battle := _battle([_mon([&"belly_drum"])], [_mon([&"splash"])])
	var own := _own(battle)
	var said := _turn(battle)
	assert_int(own.stages[&"attack"]).is_equal(6)
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 2)
	var rose := said.find("wg.battle.stat.attack.rose_drastically")
	var cut := said.find("wg.battle.belly_drum")
	assert_int(rose).is_less(cut)
	assert_int(said.find("wg.battle.stat.attack.max")).is_greater(cut)
	assert_dict(_values("wg.battle.belly_drum")).is_equal({"pokemon": own.name()})


func test_belly_drum_fails_at_half_its_hp_or_at_its_most_attack() -> void:
	var battle := _battle([_mon([&"belly_drum"])], [_mon([&"splash"])])
	var own := _own(battle)
	@warning_ignore("integer_division")
	own.hp = own.max_hp / 2
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	own.hp = own.max_hp
	own.stages[&"attack"] = 6
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(own.hp).is_equal(own.max_hp)
	var contrary := _battle([_mon([&"belly_drum"], &"contrary")], [_mon([&"splash"])])
	_own(contrary).stages[&"attack"] = -6
	assert_array(_turn(contrary)).not_contains(["wg.battle.failed"])
	assert_int(_own(contrary).hp).is_less(_own(contrary).max_hp)


func test_belly_drum_on_a_target_at_half_its_hp_does_nothing() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	@warning_ignore("integer_division")
	own.hp = own.max_hp / 2
	var targets: Array[WgBattler] = [own]
	battle.events.clear()
	(MoreProcedures.PROCEDURES[&"bellydrum"].new() as WgMoveProcedure).deal_effect(
		battle, own, _move(&"belly_drum"), targets
	)
	assert_array(battle.events).is_empty()


# --- Captivate, Toxic Thread ---------------------------------------------------


func test_captivate_lowers_a_target_of_the_other_gender() -> void:
	var battle := _battle([_mon([&"captivate"])], [_mon([&"splash"], &"", FEMALE)])
	_turn(battle)
	assert_int(_foe(battle).stages[&"special_attack"]).is_equal(-2)
	var genderless := _battle(
		[_mon([&"captivate"], &"", WgPokemon.Gender.NONE)], [_mon([&"splash"], &"", FEMALE)]
	)
	_turn(genderless)
	assert_int(_foe(genderless).stages[&"special_attack"]).is_equal(-2)


func test_captivate_does_not_affect_its_gender_a_genderless_target_or_oblivious() -> void:
	for pair: Array in [[MALE, &""], [WgPokemon.Gender.NONE, &""], [FEMALE, &"oblivious"]]:
		var battle := _battle([_mon([&"captivate"])], [_mon([&"splash"], pair[1], pair[0])])
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.no_effect.wild"])
		assert_int(_foe(battle).stages[&"special_attack"]).is_equal(0)


func test_toxic_thread_fails_only_on_a_target_it_can_neither_slow_nor_poison() -> void:
	var battle := _battle([_mon([&"toxic_thread"])], [_mon([&"splash"])])
	var foe := _foe(battle)
	foe.stages[&"speed"] = -6
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.failed"])
	assert_str(String(foe.status)).is_equal("poison")
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	var slowed := _battle([_mon([&"toxic_thread"])], [_mon([&"splash"])])
	BattleStatuses.give_status(slowed, _foe(slowed), &"burn")
	_turn(slowed)
	assert_int(_foe(slowed).stages[&"speed"]).is_equal(-1)
	assert_str(String(_foe(slowed).status)).is_equal("burn")


func test_status_works_tells_unsaid_whether_a_status_would_be_given() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"], &"immunity")])
	var own := _own(battle)
	var foe := _foe(battle)
	battle.events.clear()
	assert_bool(BattleStatuses.status_works(battle, own, &"poison")).is_true()
	assert_bool(BattleStatuses.status_works(battle, foe, &"poison", own)).is_false()
	own.types.assign([&"poison"])
	assert_bool(BattleStatuses.status_works(battle, own, &"poison")).is_false()
	assert_bool(BattleStatuses.status_works(battle, own, &"burn")).is_true()
	assert_array(battle.events).is_empty()
	own.hp = 0
	assert_bool(BattleStatuses.status_works(battle, own, &"burn")).is_false()
