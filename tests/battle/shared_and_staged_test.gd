extends GdUnitTestSuite

# HP or a status shared, a drop then a faint or a drain, stages on the
# Pokémon passing a test (design 41, batch 29): Pain Split, Psycho Shift,
# Memento, Strength Sap, Venom Drench, Gear Up, Magnetic Flux, Flower
# Shield, Rototiller.

const World := preload("res://tests/support/battle_world.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const PainSplit := preload("res://addons/wildgrass/battle/procedures/pain_split.gd")
const PsychoShift := preload("res://addons/wildgrass/battle/procedures/psycho_shift.gd")
const Memento := preload("res://addons/wildgrass/battle/procedures/memento.gd")
const StrengthSap := preload("res://addons/wildgrass/battle/procedures/strength_sap.gd")
const VenomDrench := preload("res://addons/wildgrass/battle/procedures/venom_drench.gd")
const PlusMinus := preload("res://addons/wildgrass/battle/procedures/plus_minus.gd")
const GrassBoost := preload("res://addons/wildgrass/battle/procedures/grass_boost.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const OutOfReach := preload("res://addons/wildgrass/battle/effects/out_of_reach.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


## An effect keeping every status off its holder, unsaid.
class NoStatus:
	extends WgBattleEffect

	func on_status_prevention(
		_battle: WgBattle, _target: WgBattler, _status: StringName, _by: WgBattler, _move: WgMove
	) -> StringName:
		return PREVENT


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var down_two := [{"stat": &"attack", "stages": -2}, {"stat": &"special_attack", "stages": -2}]
	var up_one := [{"stat": &"attack", "stages": 1}, {"stat": &"special_attack", "stages": 1}]
	for move: Array in [
		[&"pain_split", &"normal", &"adjacent_pokemon", 0, []],
		[&"psycho_shift", &"psychic", &"adjacent_pokemon", 0, []],
		[&"memento", &"dark", &"adjacent_pokemon", 100, down_two],
		[&"strength_sap", &"grass", &"adjacent_pokemon", 0, [{"stat": &"attack", "stages": -1}]],
		[&"venom_drench", &"poison", &"adjacent_all_foe", 0, []],
		[&"gear_up", &"steel", &"all_ally", 0, []],
		[&"magnetic_flux", &"electric", &"all_ally", 0, []],
		[&"flower_shield", &"fairy", &"all_pokemon", 0, []],
		[&"rototiller", &"ground", &"all_pokemon", 0, up_one],
	]:
		_world._move(
			move[0],
			move[1],
			status,
			0,
			{"accuracy": move[3], "target": move[2], "effect": move[0], "stat_changes": move[4]}
		)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, species := &"plainmon", more := {}) -> WgPokemon:
	return _world.make(species, known, 50, more)


## A wild battle started, the player's first faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.start()
	battle.events.clear()
	for battler: WgBattler in battle.fighting():
		battler.set_basis(&"speed", 500 if battler.side == 0 else 100)
	return battle


## A turn, the player using its move in `slot`: the events.
func _play(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## A turn, the player using its move in `slot`: the keys said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	return World.keys(_play(battle, slot))


func _procedure(id: StringName) -> WgMoveProcedure:
	return _world.battles.procedure_for(_world.moves.find(id))


func _stages(battler: WgBattler, stats: Array) -> Array:
	return stats.map(func(stat: StringName) -> int: return battler.stages.get(stat, 0))


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	var cases := {
		&"pain_split": PainSplit,
		&"psycho_shift": PsychoShift,
		&"memento": Memento,
		&"strength_sap": StrengthSap,
		&"venom_drench": VenomDrench,
		&"gear_up": PlusMinus,
		&"magnetic_flux": PlusMinus,
		&"flower_shield": GrassBoost,
		&"rototiller": GrassBoost,
	}
	for id: StringName in cases:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(cases[id])
		assert_object(MoreProcedures.PROCEDURES[id]).is_same(cases[id])


# --- Pain Split -------------------------------------------------------------------


func test_pain_split_shares_the_hp_on_average_rounded_down() -> void:
	var battle := _battle([_mon([&"pain_split"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.hp = 50
	var said := _turn(battle)
	var shared := said.find("wg.battle.pain_split")
	assert_int(shared).is_greater(-1)
	assert_int(said.find("wg.battle.hp_restored")).is_greater(shared)
	assert_array(said).not_contains(["wg.battle.hp_restored.wild"])
	assert_int(own.hp).is_equal(112)
	assert_int(foe.hp).is_equal(112)
	# Even, nothing back nor said.
	assert_array(_turn(battle)).not_contains(["wg.battle.hp_restored"])
	assert_int(own.hp).is_equal(112)


func test_pain_split_counts_a_target_s_doll_and_sets_it_not_its_user_s() -> void:
	var battle := _battle([_mon([&"pain_split"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	var doll := Substitute.new(battle, foe)
	foe.add_effect(doll)
	own.hp = 10
	_turn(battle)
	assert_int(own.hp).is_equal(26)
	assert_int(doll.hp).is_equal(26)
	assert_int(foe.hp).is_equal(foe.max_hp)
	own.hp = 175
	doll.hp = 1
	_turn(battle)
	assert_int(own.hp).is_equal(88)
	assert_int(doll.hp).is_equal(43)
	own.effects.clear()
	own.add_effect(Substitute.new(battle, own))
	foe.effects.clear()
	own.hp = 50
	_turn(battle)
	assert_int(own.hp).is_equal(112)
	assert_int(foe.hp).is_equal(112)


func test_pain_split_under_heal_block_says_so() -> void:
	var battle := _battle([_mon([&"pain_split"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.add_effect(HealBlock.new())
	own.hp = 50
	assert_array(_turn(battle)).contains(["wg.battle.heal_prevented"])
	assert_int(own.hp).is_equal(50)
	assert_int(foe.hp).is_equal(112)


# --- Psycho Shift -----------------------------------------------------------------


func test_psycho_shift_moves_its_user_s_status_to_its_target() -> void:
	var battle := _battle([_mon([&"psycho_shift"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	Statuses.give_status(battle, own, &"burn")
	battle.events.clear()
	var said := _turn(battle)
	var given := said.find("wg.battle.status.burn.wild")
	assert_int(given).is_greater(-1)
	assert_int(said.find("wg.battle.cured.burn")).is_greater(given)
	assert_str(String(foe.status)).is_equal("burn")
	assert_str(String(own.status)).is_equal("")


func test_psycho_shift_fails_with_no_status_or_on_a_doll() -> void:
	var battle := _battle([_mon([&"psycho_shift"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	Statuses.give_status(battle, own, &"poison")
	foe.add_effect(Substitute.new(battle, foe))
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_str(String(foe.status)).is_equal("")
	assert_str(String(own.status)).is_equal("poison")
	var move := _world.moves.find(&"psycho_shift")
	var targets: Array[WgBattler] = [foe]
	_procedure(&"psycho_shift").deal_effect(battle, own, move, targets)
	assert_str(String(foe.status)).is_equal("")
	assert_str(String(own.status)).is_equal("poison")


func test_psycho_shift_doesn_t_affect_one_that_can_t_have_the_status() -> void:
	var battle := _battle([_mon([&"psycho_shift"])], [_mon([&"splash"], &"flamon")])
	var own := battle.active(0)
	var foe := battle.active(1)
	var move := _world.moves.find(&"psycho_shift")
	var procedure := _procedure(&"psycho_shift")
	own.status = &"burn"
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_true()
	own.status = &"paralysis"
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_false()
	foe.ability = &"comatose"
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_true()
	foe.ability = &""
	foe.status = &"sleep"
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_true()
	foe.status = &""
	foe.types.assign([&"dark"])
	own.ability = &"prankster"
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_true()


func test_psycho_shift_kept_off_leaves_its_user_s_status() -> void:
	var battle := _battle([_mon([&"psycho_shift"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.status = &"paralysis"
	foe.add_effect(NoStatus.new())
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.cured.paralysis"])
	assert_str(String(own.status)).is_equal("paralysis")


# --- Memento ----------------------------------------------------------------------


func test_memento_lowers_its_target_then_its_user_faints() -> void:
	var battle := _battle([_mon([&"memento"]), _mon([&"splash"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	assert_array(_stages(foe, [&"attack", &"special_attack"])).is_equal([-2, -2])
	assert_bool(own.is_alive()).is_false()


func test_memento_out_of_reach_leaves_its_user_standing() -> void:
	var battle := _battle([_mon([&"memento"]), _mon([&"splash"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.add_effect(OutOfReach.new([], []))
	_turn(battle)
	assert_bool(own.is_alive()).is_true()
	assert_array(_stages(foe, [&"attack", &"special_attack"])).is_equal([0, 0])


# --- Strength Sap -----------------------------------------------------------------


func test_strength_sap_lowers_its_target_s_attack_then_drains_it_as_it_is() -> void:
	var battle := _battle([_mon([&"strength_sap"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.hp = 1
	var said := _turn(battle)
	assert_int(foe.stages[&"attack"]).is_equal(-1)
	assert_int(own.hp).is_equal(1 + 80)
	assert_int(said.find("wg.battle.hp_restored")).is_greater(-1)
	own.hp = own.max_hp
	assert_array(_turn(battle)).contains(["wg.battle.hp_full"])


func test_strength_sap_with_a_big_root_drains_30_percent_more() -> void:
	var battle := _battle(
		[_mon([&"strength_sap"], &"plainmon", {"held_item": &"big_root"})], [_mon([&"splash"])]
	)
	var own := battle.active(0)
	own.hp = 1
	_turn(battle)
	assert_int(own.hp).is_equal(1 + 104)


func test_strength_sap_on_liquid_ooze_hurts_its_user() -> void:
	var battle := _battle([_mon([&"strength_sap"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.ability = &"liquid_ooze"
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.liquid_ooze"])
	assert_int(own.hp).is_equal(own.max_hp - 80)


func test_strength_sap_fails_on_an_attack_that_can_t_fall() -> void:
	var battle := _battle([_mon([&"strength_sap"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.hp = 1
	foe.stages[&"attack"] = -6
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(own.hp).is_equal(1)
	foe.ability = &"contrary"
	assert_array(_turn(battle)).not_contains(["wg.battle.failed"])
	foe.stages[&"attack"] = 6
	assert_array(_turn(battle)).contains(["wg.battle.failed"])


# --- Venom Drench -----------------------------------------------------------------


func test_venom_drench_lowers_a_poisoned_target_s_three_stats() -> void:
	var stats := [&"attack", &"special_attack", &"speed"]
	var battle := _battle([_mon([&"venom_drench"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_array(_stages(foe, stats)).is_equal([0, 0, 0])
	foe.status = &"toxic"
	_turn(battle)
	assert_array(_stages(foe, stats)).is_equal([-1, -1, -1])
	foe.status = &"poison"
	var targets: Array[WgBattler] = [foe, own]
	_procedure(&"venom_drench").deal_effect(
		battle, own, _world.moves.find(&"venom_drench"), targets
	)
	assert_array(_stages(foe, stats)).is_equal([-2, -2, -2])
	assert_array(_stages(own, stats)).is_equal([0, 0, 0])


# --- Gear Up, Magnetic Flux -------------------------------------------------------


func test_gear_up_and_magnetic_flux_raise_those_with_plus_or_minus() -> void:
	var battle := _battle([_mon([&"gear_up", &"magnetic_flux"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.failed"])
	assert_array(_stages(own, [&"attack", &"special_attack"])).is_equal([0, 0])
	own.ability = &"plus"
	_turn(battle)
	assert_array(_stages(own, [&"attack", &"special_attack"])).is_equal([1, 1])
	own.ability = &"minus"
	_turn(battle, 1)
	assert_array(_stages(own, [&"defense", &"special_defense"])).is_equal([1, 1])
	var procedure := _procedure(&"gear_up")
	var gear := _world.moves.find(&"gear_up")
	var both: Array[WgBattler] = [foe, own]
	var none: Array[WgBattler] = [foe]
	assert_bool(procedure.effect_working(battle, own, gear, both)).is_true()
	assert_bool(procedure.effect_working(battle, own, gear, none)).is_false()
	procedure.deal_effect(battle, own, gear, both)
	assert_array(_stages(foe, [&"attack", &"special_attack"])).is_equal([0, 0])
	assert_array(_stages(own, [&"attack", &"special_attack"])).is_equal([2, 2])


# --- Flower Shield, Rototiller ----------------------------------------------------


func test_flower_shield_raises_the_defense_of_the_grass_types_it_reaches() -> void:
	var battle := _battle([_mon([&"flower_shield"], &"leafmon")], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	assert_int(own.stages[&"defense"]).is_equal(1)
	assert_int(foe.stages.get(&"defense", 0)).is_equal(0)
	foe.types.assign([&"grass"])
	_turn(battle)
	assert_array([own.stages[&"defense"], foe.stages[&"defense"]]).is_equal([2, 1])
	own.add_effect(OutOfReach.new([], []))
	foe.add_effect(OutOfReach.new([], []))
	assert_array(_turn(battle)).contains(["wg.battle.failed"])


func test_flower_shield_fails_with_no_grass_type() -> void:
	var battle := _battle([_mon([&"flower_shield"])], [_mon([&"splash"], &"leafmon")])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.types.assign([&"water"])
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(own.stages.get(&"defense", 0)).is_equal(0)
	var move := _world.moves.find(&"flower_shield")
	var targets: Array[WgBattler] = [own, foe]
	foe.types.assign([&"grass"])
	foe.add_effect(OutOfReach.new([], []))
	_procedure(&"flower_shield").deal_stats(battle, own, move, targets)
	assert_int(foe.stages.get(&"defense", 0)).is_equal(0)


func test_rototiller_raises_the_grass_types_on_the_ground() -> void:
	var stats := [&"attack", &"special_attack"]
	var battle := _battle([_mon([&"rototiller"])], [_mon([&"splash"], &"leafmon")])
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	assert_array(_stages(foe, stats)).is_equal([1, 1])
	assert_array(_stages(own, stats)).is_equal([0, 0])
	foe.types.assign([&"grass", &"flying"])
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.failed"])
	assert_array(_stages(foe, stats)).is_equal([1, 1])
	foe.types.assign([&"water"])
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	foe.types.assign([&"grass"])
	foe.hp = 0
	var move := _world.moves.find(&"rototiller")
	var none: Array[WgBattler] = []
	_procedure(&"rototiller").deal_stats(battle, own, move, none)
	assert_array(_stages(foe, stats)).is_equal([1, 1])
