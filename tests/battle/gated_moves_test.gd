extends GdUnitTestSuite

# "But it failed!" gates before the move (design 41, batch 10): Snore,
# Sucker Punch, Synchronoise, Fake Out, Burn Up; Comatose acting asleep.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const AiWeighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const SuckerPunch := preload("res://addons/wildgrass/battle/procedures/sucker_punch.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit: the player's `species` of
## `ability` knowing `known` (a plainmon after it), against a `foe` of
## `foe_ability` knowing `foe_known`.
func _battle(
	known: Array,
	species := &"plainmon",
	foe := &"plainmon",
	ability := &"",
	foe_known: Array = [&"splash"],
	foe_ability := &""
) -> WgBattle:
	var battle := _world.battle(
		[_world.make(species, known, 50, {"ability": ability}), _world.make(&"plainmon")],
		[_world.make(foe, foe_known, 50, {"ability": foe_ability})]
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## A wild double started: the player's `own` (species, moves) against
## `foes`, each a plainmon knowing Splash unless said.
func _double(own: Array, foes: Array) -> WgBattle:
	var made := []
	for each: Array in own:
		made.append(_world.make(each[0], each[1]))
	var against := []
	for each: Array in foes:
		against.append(_world.make(each[0], each[1]))
	var battle := _world.battle(made, against)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## A turn, the player's move in slot `slot` chosen: what is said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return World.said(events)


# --- Snore ---------------------------------------------------------------------


func test_snore_fails_from_a_user_awake() -> void:
	var battle := _battle([&"snore"])
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(foe.hp).is_equal(foe.max_hp)


func test_snore_works_from_a_user_of_comatose_never_asleep() -> void:
	var battle := _battle([&"snore"], &"plainmon", &"plainmon", &"comatose")
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).not_contains(["wg.battle.failed"])
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_str((battle.sides[0][0] as WgBattler).status).is_empty()


# --- Comatose ------------------------------------------------------------------


func test_comatose_acts_asleep_for_dream_eater_and_wake_up_slap() -> void:
	var battle := _battle([&"dream_eater"], &"plainmon", &"plainmon", &"", [&"splash"], &"comatose")
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(WgBattle.acts_asleep(foe)).is_true()
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
	var slap := _battle([&"wake_up_slap"], &"plainmon", &"plainmon", &"", [&"splash"], &"comatose")
	var target: WgBattler = slap.sides[1][0]
	var procedure := slap.procedures.procedure_for(_move(&"wake_up_slap"))
	assert_int(procedure.power_of(slap, slap.sides[0][0], target, _move(&"wake_up_slap"))).is_equal(
		140
	)
	var said := _turn(slap)
	assert_array(said).contains(["wg.battle.woke_up.wild"])
	assert_str(target.status).is_empty()
	assert_bool(WgBattle.acts_asleep(target)).is_true()


func test_wake_up_slap_says_nothing_of_a_target_of_comatose_it_knocked_out() -> void:
	var battle := _battle(
		[&"wake_up_slap"], &"plainmon", &"plainmon", &"", [&"splash"], &"comatose"
	)
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 1
	var said := _turn(battle)
	assert_bool(foe.is_alive()).is_false()
	assert_array(said).not_contains(["wg.battle.woke_up.wild"])


func test_wake_up_slap_tells_one_waking_and_none_of_a_target_awake() -> void:
	var battle := _battle([&"wake_up_slap"], &"plainmon", &"plainmon", &"", [&"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var slap := _move(&"wake_up_slap")
	var procedure := battle.procedures.procedure_for(slap)
	procedure.deal_effect(battle, own, slap, [foe])
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.woke_up.wild"])
	foe.status = &"sleep"
	procedure.deal_effect(battle, own, slap, [foe])
	assert_int(World.keys(battle.events).count("wg.battle.woke_up.wild")).is_equal(1)
	assert_str(foe.status).is_empty()


func test_comatose_keeps_every_major_status_off_even_from_a_mold_breaker() -> void:
	var battle := _battle([&"splash"], &"plainmon", &"plainmon", &"mold_breaker", [&"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.ability = &"comatose"
	for status: StringName in [&"poison", &"toxic", &"burn", &"paralysis", &"freeze", &"sleep"]:
		battle.events.clear()
		assert_bool(BattleStatuses.give_status(battle, foe, status, own)).is_false()
		assert_array(World.keys(battle.events)).is_equal(["wg.battle.failed"])
		assert_str(foe.status).is_empty()
	# Not a status it doesn't keep, nor another's.
	var comatose := BattleField.ability_of(battle, foe)
	assert_str(comatose.on_status_prevention(battle, foe, &"confusion", own, null)).is_empty()
	assert_str(comatose.on_status_prevention(battle, own, &"burn", own, null)).is_empty()


# --- Sucker Punch --------------------------------------------------------------


func test_sucker_punch_fails_on_a_target_planning_no_damaging_move() -> void:
	var battle := _battle([&"sucker_punch"])
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	var hit := _battle([&"sucker_punch"], &"plainmon", &"plainmon", &"", [&"tackle"])
	var target: WgBattler = hit.sides[1][0]
	assert_array(_turn(hit)).not_contains(["wg.battle.failed"])
	assert_int(target.hp).is_less(target.max_hp)


func test_sucker_punch_reads_each_target_s_plan_and_order() -> void:
	var battle := _battle([&"sucker_punch"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var me_first := _move(&"splash").duplicate() as WgMove
	me_first.id = &"me_first"
	own.attack_order = 0
	foe.attack_order = 1
	for case: Array in [
		[null, true], [_move(&"splash"), true], [_move(&"tackle"), false], [me_first, false]
	]:
		foe.planned_move = case[0]
		assert_bool(SuckerPunch._waits_without_blow(foe, own)).is_equal(case[1])
	# A target that already acted lets it hit, as the reference.
	foe.planned_move = _move(&"splash")
	foe.attack_order = 0
	own.attack_order = 1
	assert_bool(SuckerPunch._waits_without_blow(foe, own)).is_false()
	foe.attack_order = -1
	assert_bool(SuckerPunch._waits_without_blow(foe, own)).is_true()
	own.attack_order = -1
	foe.attack_order = 0
	assert_bool(SuckerPunch._waits_without_blow(foe, own)).is_true()


func test_sucker_punch_works_when_one_target_plans_a_blow() -> void:
	var targets: Array[WgBattler] = []
	var battle := _battle([&"sucker_punch"])
	var own: WgBattler = battle.sides[0][0]
	var calm: WgBattler = battle.sides[1][0]
	var striker: WgBattler = battle.sides[0][1]
	own.attack_order = 0
	calm.planned_move = _move(&"splash")
	striker.planned_move = _move(&"tackle")
	targets.assign([calm, striker])
	var procedure := battle.procedures.procedure_for(_move(&"sucker_punch"))
	battle.events.clear()
	procedure.proceed(battle, own, _move(&"sucker_punch"), targets)
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.failed"])


# --- Synchronoise --------------------------------------------------------------


func test_synchronoise_fails_on_a_target_of_none_of_its_user_s_types() -> void:
	var battle := _battle([&"synchronoise"], &"flamon", &"plainmon")
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	var shared := _battle([&"synchronoise"], &"crowmon", &"birdmon")
	var target: WgBattler = shared.sides[1][0]
	assert_array(_turn(shared)).not_contains(["wg.battle.failed"])
	assert_int(target.hp).is_less(target.max_hp)


func test_synchronoise_hits_only_those_sharing_a_type_and_a_typeless_user_none() -> void:
	var battle := _double(
		[[&"flamon", [&"synchronoise"]], [&"plainmon", [&"splash"]]],
		[[&"flamon", [&"splash"]], [&"plainmon", [&"splash"]]]
	)
	var ally: WgBattler = battle.sides[0][1]
	var kin: WgBattler = battle.sides[1][0]
	var other: WgBattler = battle.sides[1][1]
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(kin.hp).is_less(kin.max_hp)
	assert_int(other.hp).is_equal(other.max_hp)
	assert_int(ally.hp).is_equal(ally.max_hp)
	var typeless := _battle([&"synchronoise"], &"flamon", &"flamon")
	(typeless.sides[0][0] as WgBattler).set_types([])
	assert_array(_turn(typeless)).contains(["wg.battle.failed"])


# --- Fake Out ------------------------------------------------------------------


func test_fake_out_works_on_its_user_s_first_turn_out_only() -> void:
	var battle := _battle([&"fake_out"], &"plainmon", &"plainmon", &"", [&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.flinched.wild"])
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_int(own.hp).is_equal(own.max_hp)
	var hp := foe.hp
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(foe.hp).is_equal(hp)


func test_the_ai_weighs_fake_out_high_on_its_first_turn_only() -> void:
	var battle := _battle([&"splash"], &"plainmon", &"plainmon", &"", [&"fake_out"])
	var foe: WgBattler = battle.sides[1][0]
	var own: WgBattler = battle.sides[0][0]
	battle.turn = foe.came_out + 1
	assert_float(AiWeighing._fake_out(battle, _move(&"fake_out"), foe, own)).is_equal(1.5)
	battle.turn += 1
	var weight := AiWeighing._fake_out(battle, _move(&"fake_out"), foe, own)
	assert_float(weight).is_between(0.25, 0.5)


# --- Burn Up -------------------------------------------------------------------


func test_burn_up_fails_from_a_user_not_of_its_type_even_of_protean() -> void:
	for ability: StringName in [&"", &"protean"]:
		var battle := _battle([&"burn_up"], &"plainmon", &"plainmon", ability)
		var foe: WgBattler = battle.sides[1][0]
		assert_array(_turn(battle)).contains(["wg.battle.failed"])
		assert_int(foe.hp).is_equal(foe.max_hp)


func test_burn_up_burns_its_type_out_of_its_user_till_it_leaves() -> void:
	var battle := _battle([&"burn_up"], &"flamon")
	var own: WgBattler = battle.sides[0][0]
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.burned_out"])
	assert_array(own.types).is_empty()
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	battle.choose(WgBattleChoice.switch_to(0))
	battle.play_turn()
	assert_array(own.types).is_equal([&"fire"])


func test_burn_up_leaves_its_user_s_other_types_and_the_one_added() -> void:
	var battle := _battle([&"burn_up"], &"flamon")
	var own: WgBattler = battle.sides[0][0]
	own.set_types([&"water", &"fire"])
	own.add_type(&"ghost")
	_turn(battle)
	assert_array(own.types).is_equal([&"water", &"ghost"])
	assert_str(own.added_type).is_equal(&"ghost")


func test_each_move_of_the_batch_has_its_procedure() -> void:
	for id: StringName in [&"snore", &"sucker_punch", &"synchronoise", &"fake_out", &"burn_up"]:
		assert_bool(_world.battles.has_procedure(id)).is_true()
