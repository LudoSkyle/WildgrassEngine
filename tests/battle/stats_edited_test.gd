extends GdUnitTestSuite

# Stats averaged or swapped, stages swapped, copied or reversed (design 41,
# batch 23): Power Split, Guard Split, Speed Swap, Power Trick, Power Swap,
# Guard Swap, Heart Swap, Psych Up, Topsy-Turvy; a stat set in the battle,
# a stage set, a stage change tested.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const BattleTransform := preload("res://addons/wildgrass/battle/battle_transform.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const StatsEdited := preload("res://addons/wildgrass/battle/procedures/stats_edited.gd")
const FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")
const OutOfReach := preload("res://addons/wildgrass/battle/effects/out_of_reach.gd")
const TopsyTurvy := preload("res://addons/wildgrass/battle/procedures/topsy_turvy.gd")

var _world: World
var _said: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	for id: StringName in [
		&"power_split",
		&"guard_split",
		&"speed_swap",
		&"power_swap",
		&"guard_swap",
		&"heart_swap",
		&"psych_up",
	]:
		_world._move(id, &"psychic", status, 0, {"accuracy": 0, "effect": id})
	_world._move(
		&"power_trick",
		&"psychic",
		status,
		0,
		{"accuracy": 0, "effect": &"power_trick", "target": &"user"}
	)
	_world._move(&"topsy_turvy", &"dark", status, 0, {"effect": &"topsy_turvy"})


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", known, 50, {"ability": ability})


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


## The `stat` events of `events`, each "side stat from>to".
func _stats(events: Array[WgBattleEvent]) -> Array[String]:
	var shown: Array[String] = []
	for event in events:
		if event.kind == &"stat":
			shown.append("%d %s %d>%d" % [event.battler.side, event.what, event.from, event.to])
	return shown


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	for id: StringName in [
		&"power_split",
		&"guard_split",
		&"speed_swap",
		&"power_trick",
		&"power_swap",
		&"guard_swap",
		&"heart_swap",
	]:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(StatsEdited)
	for id: StringName in [&"psych_up", &"topsy_turvy"]:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(
			MoreProcedures.PROCEDURES[id]
		)


# --- A stat set in the battle --------------------------------------------------


func test_a_stat_set_stays_through_a_level_gained_and_goes_as_it_leaves() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	var attack := own.basis(&"attack")
	own.set_basis(&"attack", attack + 40)
	own.refresh()
	assert_int(own.basis(&"attack")).is_equal(attack + 40)
	BattleTransform.revert(battle, own)
	assert_int(own.basis(&"attack")).is_equal(attack)


func test_transform_copies_the_stats_set_over_its_own() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	own.set_basis(&"attack", 177)
	foe.set_basis(&"defense", 3)
	BattleTransform.copy(battle, foe, own)
	assert_int(foe.basis(&"attack")).is_equal(177)
	assert_int(foe.basis(&"defense")).is_equal(own.basis(&"defense"))
	assert_int(foe.basis(&"speed")).is_equal(500)


# --- Power Split, Guard Split, Speed Swap --------------------------------------


func test_power_split_averages_attack_and_special_attack_rounded_down() -> void:
	var battle := _battle([_mon([&"power_split"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	own.set_basis(&"attack", 100)
	foe.set_basis(&"attack", 51)
	own.set_basis(&"special_attack", 41)
	foe.set_basis(&"special_attack", 40)
	var defense := foe.basis(&"defense")
	var said := _turn(battle)
	for battler: WgBattler in [own, foe]:
		assert_int(battler.basis(&"attack")).is_equal(75)
		assert_int(battler.basis(&"special_attack")).is_equal(40)
	assert_int(foe.basis(&"defense")).is_equal(defense)
	assert_array(said).contains(["wg.battle.power_shared"])
	assert_dict(_values("wg.battle.power_shared")).is_equal({"pokemon": own.name()})


func test_guard_split_averages_defense_and_special_defense() -> void:
	var battle := _battle([_mon([&"guard_split"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	own.set_basis(&"defense", 20)
	foe.set_basis(&"defense", 100)
	own.set_basis(&"special_defense", 30)
	foe.set_basis(&"special_defense", 10)
	var said := _turn(battle)
	assert_int(foe.basis(&"defense")).is_equal(60)
	assert_int(own.basis(&"special_defense")).is_equal(20)
	assert_array(said).contains(["wg.battle.guard_shared"])


func test_speed_swap_swaps_the_speeds_saying_nothing() -> void:
	var battle := _battle([_mon([&"speed_swap"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	foe.set_basis(&"speed", 20)
	var said := _turn(battle)
	assert_int(own.basis(&"speed")).is_equal(20)
	assert_int(foe.basis(&"speed")).is_equal(500)
	assert_array(said).is_equal(["wg.battle.used", "wg.battle.used.wild", "wg.battle.nothing"])


func test_a_target_out_of_reach_fails() -> void:
	var battle := _battle([_mon([&"power_split"])], [_mon([&"splash"])])
	var foe := _foe(battle)
	foe.add_effect(OutOfReach.new([], []))
	var attack := foe.basis(&"attack")
	_own(battle).set_basis(&"attack", attack + 100)
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(foe.basis(&"attack")).is_equal(attack)


func test_a_target_out_of_reach_is_left_out() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	foe.add_effect(OutOfReach.new([], []))
	var attack := own.basis(&"attack")
	foe.set_basis(&"attack", attack + 100)
	var targets: Array[WgBattler] = [foe]
	StatsEdited.new().deal_effect(battle, own, _world.moves.find(&"power_split"), targets)
	assert_int(own.basis(&"attack")).is_equal(attack)
	assert_array(World.keys(battle.events)).is_empty()


# --- Power Trick ---------------------------------------------------------------


func test_power_trick_swaps_its_attack_and_defense_then_back() -> void:
	var battle := _battle([_mon([&"power_trick"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.set_basis(&"attack", 30)
	own.set_basis(&"defense", 90)
	var said := _turn(battle)
	assert_array([own.basis(&"attack"), own.basis(&"defense")]).is_equal([90, 30])
	assert_object(own.effect(&"power_trick")).is_not_null()
	assert_array(said).contains(["wg.battle.power_tricked"])
	assert_dict(_values("wg.battle.power_tricked")).is_equal({"pokemon": own.name()})
	_turn(battle)
	assert_array([own.basis(&"attack"), own.basis(&"defense")]).is_equal([30, 90])
	assert_object(own.effect(&"power_trick")).is_null()


func test_power_trick_is_passed_by_baton_pass() -> void:
	var known := [&"power_trick", &"baton_pass"]
	var battle := _battle([_mon(known), _mon(known)], [_mon([&"splash"])])
	var own := _own(battle)
	var next: WgBattler = battle.sides[0][1]
	next.set_basis(&"attack", 40)
	next.set_basis(&"defense", 70)
	_turn(battle)
	_turn(battle, 1)
	battle.replace(1)
	assert_bool(next.on_field()).is_true()
	assert_array([next.basis(&"attack"), next.basis(&"defense")]).is_equal([70, 40])
	assert_object(next.effect(&"power_trick")).is_not_null()
	assert_object(own.effect(&"power_trick")).is_null()
	assert_int(own.basis(&"attack")).is_equal(own.pokemon.stat(&"attack"))


# --- Power Swap, Guard Swap, Heart Swap ----------------------------------------


func test_power_swap_and_guard_swap_swap_their_stages() -> void:
	for pair: Array in [
		[&"power_swap", [&"attack", &"special_attack"], "wg.battle.power_swapped"],
		[&"guard_swap", [&"defense", &"special_defense"], "wg.battle.guard_swapped"],
	]:
		var battle := _battle([_mon([pair[0]])], [_mon([&"splash"])])
		var own := _own(battle)
		var foe := _foe(battle)
		for stat: StringName in WgBattler.STAGED:
			own.stages[stat] = 2
			foe.stages[stat] = -1
		var said := _turn(battle)
		for stat: StringName in WgBattler.STAGED:
			var swapped: bool = stat in pair[1]
			assert_int(own.stages[stat]).is_equal(-1 if swapped else 2)
			assert_int(foe.stages[stat]).is_equal(2 if swapped else -1)
		assert_array(said).contains([pair[2]])
		assert_dict(_values(pair[2])).is_equal({"pokemon": own.name()})


func test_heart_swap_swaps_every_stage_with_its_events() -> void:
	var battle := _battle([_mon([&"heart_swap"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	own.stages[&"accuracy"] = 3
	foe.stages[&"evasion"] = -2
	foe.stages[&"attack"] = 1
	var said := _turn(battle)
	assert_array([own.stages[&"evasion"], own.stages[&"attack"], own.stages[&"accuracy"]]).is_equal(
		[-2, 1, 0]
	)
	assert_int(foe.stages[&"accuracy"]).is_equal(3)
	assert_array(_stats(_said)).is_equal(
		[
			"1 attack 1>0",
			"0 attack 0>1",
			"1 accuracy 0>3",
			"0 accuracy 3>0",
			"1 evasion -2>0",
			"0 evasion 0>-2"
		]
	)
	assert_array(said).contains(["wg.battle.stages_swapped"])


# --- Psych Up ------------------------------------------------------------------


func test_psych_up_copies_its_target_s_stages_and_focus_energy() -> void:
	var battle := _battle([_mon([&"psych_up"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	own.stages[&"defense"] = 4
	foe.stages[&"attack"] = 2
	foe.stages[&"evasion"] = -1
	var focus := FocusEnergy.new(battle, foe)
	foe.add_effect(focus)
	var said := _turn(battle)
	assert_array([own.stages[&"attack"], own.stages[&"evasion"], own.stages[&"defense"]]).is_equal(
		[2, -1, 0]
	)
	assert_int(foe.stages[&"attack"]).is_equal(2)
	var copied := own.effect(&"focus_energy")
	assert_object(copied).is_not_null()
	assert_object(copied).is_not_same(focus)
	assert_object(copied.holder).is_same(own)
	assert_object(focus.holder).is_same(foe)
	assert_array(said).contains(["wg.battle.stages_copied"])
	assert_dict(_values("wg.battle.stages_copied")).is_equal(
		{"pokemon": own.name(), "target": foe.name()}
	)


func test_psych_up_keeps_its_focus_energy_or_loses_it_as_its_target_has_it() -> void:
	var battle := _battle([_mon([&"psych_up"])], [_mon([&"splash"])])
	var own := _own(battle)
	var mine := FocusEnergy.new(battle, own)
	own.add_effect(mine)
	_foe(battle).add_effect(FocusEnergy.new(battle, _foe(battle)))
	_turn(battle)
	assert_object(own.effect(&"focus_energy")).is_same(mine)
	(_foe(battle).effect(&"focus_energy")).kill()
	_turn(battle)
	assert_object(own.effect(&"focus_energy")).is_null()


# --- Topsy-Turvy ---------------------------------------------------------------


func test_topsy_turvy_reverses_its_target_s_stages() -> void:
	var battle := _battle([_mon([&"topsy_turvy"])], [_mon([&"splash"])])
	var foe := _foe(battle)
	foe.stages[&"attack"] = 2
	foe.stages[&"defense"] = -3
	var said := _turn(battle)
	assert_array([foe.stages[&"attack"], foe.stages[&"defense"], foe.stages[&"speed"]]).is_equal(
		[-2, 3, 0]
	)
	assert_array(_stats(_said)).is_equal(["1 attack 2>-2", "1 defense -3>3"])
	assert_array(said).contains(["wg.battle.stages_reversed.wild"])
	assert_dict(_values("wg.battle.stages_reversed.wild")).is_equal({"pokemon": foe.name()})


func test_topsy_turvy_fails_on_a_target_without_stages() -> void:
	var battle := _battle([_mon([&"topsy_turvy"])], [_mon([&"splash"])])
	_own(battle).stages[&"attack"] = 2
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(_own(battle).stages[&"attack"]).is_equal(2)
	battle.events.clear()
	var targets: Array[WgBattler] = [_foe(battle)]
	TopsyTurvy.new().deal_effect(battle, _own(battle), _world.moves.find(&"topsy_turvy"), targets)
	assert_array(battle.events).is_empty()
	_foe(battle).stages[&"defense"] = -1
	assert_array(_turn(battle)).contains(["wg.battle.stages_reversed.wild"])
	assert_int(_foe(battle).stages[&"defense"]).is_equal(1)


# --- The stage tools -----------------------------------------------------------


func test_set_stage_is_bounded_and_shows_a_change_only() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	BattleStatuses.set_stage(battle, own, &"attack", 9)
	BattleStatuses.set_stage(battle, own, &"attack", 6)
	BattleStatuses.set_stage(battle, own, &"defense", -8)
	assert_array([own.stages[&"attack"], own.stages[&"defense"]]).is_equal([6, -6])
	assert_array(_stats(battle.events)).is_equal(["0 attack 0>6", "0 defense 0>-6"])
	assert_array(World.keys(battle.events)).is_empty()


func test_stage_changes_tells_unsaid_whether_a_stage_would_change() -> void:
	var battle := _battle([_mon([&"splash"], &"contrary")], [_mon([&"splash"], &"clear_body")])
	var own := _own(battle)
	var foe := _foe(battle)
	battle.events.clear()
	own.stages[&"attack"] = 6
	assert_bool(BattleStatuses.stage_changes(battle, own, &"attack", 1)).is_true()
	assert_bool(BattleStatuses.stage_changes(battle, own, &"attack", -1)).is_false()
	own.stages[&"defense"] = -6
	assert_bool(BattleStatuses.stage_changes(battle, own, &"defense", 1)).is_false()
	foe.stages[&"defense"] = -6
	assert_bool(BattleStatuses.stage_changes(battle, foe, &"defense", 1)).is_true()
	assert_bool(BattleStatuses.stage_changes(battle, foe, &"speed", -1, own)).is_false()
	foe.stages[&"speed"] = 6
	assert_bool(BattleStatuses.stage_changes(battle, foe, &"speed", 1)).is_false()
	assert_bool(BattleStatuses.stage_changes(battle, foe, &"speed", 0)).is_false()
	assert_bool(BattleStatuses.stage_changes(battle, foe, &"hp", 1)).is_false()
	assert_array(battle.events).is_empty()
	foe.hp = 0
	assert_bool(BattleStatuses.stage_changes(battle, foe, &"attack", 1)).is_false()
	assert_array([own.stages[&"attack"], foe.stages[&"defense"]]).is_equal([6, -6])
