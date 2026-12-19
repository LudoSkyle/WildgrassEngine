extends GdUnitTestSuite

# Moves of a sure effect (design 41, batch 11): Feint, Hyperspace Hole,
# Throat Chop, Core Enforcer, Spectral Thief, Knock Off, Incinerate; Burn
# Up's weighing.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const AiWeighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const Feint := preload("res://addons/wildgrass/battle/procedures/feint.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for made: Array in [
		[&"leftovers", {}],
		[&"rocky_helmet", {}],
		[&"fire_gem", {}],
		[&"sitrus_berry", {"berry": {}, "hp": 30}],
	]:
		var data: Dictionary = made[1]
		var item := WgItem.new()
		item.id = made[0]
		item.kind = &"heal" if data.has("berry") else &""
		item.name = String(made[0]).capitalize()
		item.battle_usable = true
		item.data = data
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit: the player's Pokémon (`own`:
## species, moves, level, more) against a foe (`foe`: the same), a plainmon
## after the player's.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(
		[_world.make(own[0], own[1], own[2], own[3] if own.size() > 3 else {})],
		[_world.make(foe[0], foe[1], foe[2], foe[3] if foe.size() > 3 else {})]
	)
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


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


# --- The sure effect -----------------------------------------------------------


func test_a_sure_effect_takes_no_draw_whatever_its_chance() -> void:
	var battle := _battle([&"plainmon", [&"knock_off"], 50], [&"plainmon", [&"splash"], 50])
	var tackle := _move(&"tackle").duplicate() as WgMove
	tackle.effect_chance = 1
	var one: Array[WgBattler] = [_foe(battle)]
	var drawn := battle.procedures.procedure_for(tackle)
	var worked := 0
	for _try in 20:
		if drawn.effect_working(battle, _own(battle), tackle, one):
			worked += 1
	assert_int(worked).is_less(20)
	for id: StringName in [
		&"feint",
		&"hyperspace_hole",
		&"throat_chop",
		&"core_enforcer",
		&"knock_off",
		&"thief",
		&"pay_day",
	]:
		var move := _move(id).duplicate() as WgMove
		move.effect_chance = 1
		var sure := battle.procedures.procedure_for(move)
		for _try in 20:
			assert_bool(sure.effect_working(battle, _own(battle), move, one)).is_true()


func test_each_move_of_the_batch_has_its_procedure() -> void:
	for id: StringName in [
		&"feint",
		&"hyperspace_hole",
		&"throat_chop",
		&"core_enforcer",
		&"spectral_thief",
		&"knock_off",
		&"incinerate",
	]:
		assert_bool(_world.battles.has_procedure(id)).is_true()


# --- Feint and Hyperspace Hole ---------------------------------------------------


func test_feint_hits_through_protect_and_lifts_it() -> void:
	var battle := _battle([&"plainmon", [&"feint"], 50], [&"plainmon", [&"protect"], 50])
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.fell_for_feint.wild"])
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_object(foe.effect(&"protect")).is_null()
	var feint := battle.procedures.procedure_for(_move(&"feint"))
	assert_int(feint.power_of(battle, _own(battle), foe, _move(&"feint"))).is_equal(50)


func test_feint_s_power_is_its_own_on_a_target_that_did_not_protect_itself() -> void:
	var battle := _battle([&"plainmon", [&"feint"], 50], [&"plainmon", [&"splash"], 50])
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.fell_for_feint.wild"])
	var feint := battle.procedures.procedure_for(_move(&"feint"))
	assert_int(feint.power_of(battle, _own(battle), foe, _move(&"feint"))).is_equal(30)


func test_a_protection_counts_this_turn_only_and_once_it_worked() -> void:
	var battle := _battle([&"plainmon", [&"feint"], 50], [&"plainmon", [&"splash"], 50])
	var foe := _foe(battle)
	battle.turn = 4
	foe.remember(_move(&"protect"), 4, true)
	assert_bool(Feint.protected_this_turn(battle, foe)).is_true()
	foe.remember(_move(&"protect"), 4, false)
	assert_bool(Feint.protected_this_turn(battle, foe)).is_true()
	battle.turn = 5
	assert_bool(Feint.protected_this_turn(battle, foe)).is_false()
	foe.remember(_move(&"tackle"), 5, true)
	assert_bool(Feint.protected_this_turn(battle, foe)).is_false()
	foe.history.clear()
	foe.remember(_move(&"protect"), 5, false)
	assert_bool(Feint.protected_this_turn(battle, foe)).is_false()


func test_feint_goes_past_quick_guard_and_wide_guard_and_lifts_them() -> void:
	for guard: StringName in [&"quick_guard", &"wide_guard"]:
		var battle := _battle([&"plainmon", [&"feint"], 50], [&"plainmon", [guard], 50])
		var foe := _foe(battle)
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.fell_for_feint.wild"])
		assert_int(foe.hp).is_less(foe.max_hp)
		assert_object(foe.effect(&"protect")).is_null()


func test_hyperspace_hole_lifts_a_protection_its_power_its_own() -> void:
	var battle := _battle([&"plainmon", [&"hyperspace_hole"], 50], [&"plainmon", [&"protect"], 50])
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.fell_for_feint.wild"])
	assert_int(foe.hp).is_less(foe.max_hp)
	var hole := battle.procedures.procedure_for(_move(&"hyperspace_hole"))
	assert_int(hole.power_of(battle, _own(battle), foe, _move(&"hyperspace_hole"))).is_equal(80)


# --- Throat Chop -----------------------------------------------------------------


func test_throat_chop_keeps_sound_moves_off_two_turns_after() -> void:
	var battle := _battle(
		[&"plainmon", [&"throat_chop"], 50], [&"plainmon", [&"splash", &"hyper_voice"], 50]
	)
	var foe := _foe(battle)
	_turn(battle)
	assert_object(foe.effect(&"throat_chop")).is_not_null()
	var refused := BattleField.move_refusal(battle, foe, _move(&"hyper_voice"))
	assert_array(World.said(refused)).is_equal(["wg.battle.throat_chop.wild"])
	assert_array(BattleField.move_refusal(battle, foe, _move(&"splash"))).is_empty()
	# Its holder's alone, nor a move without sound.
	assert_array(BattleField.move_refusal(battle, _own(battle), _move(&"hyper_voice"))).is_empty()
	var none: Array[WgBattler] = []
	var chop := foe.effect(&"throat_chop")
	assert_str(chop.on_move_prevention_user(battle, foe, none, _move(&"splash"))).is_empty()
	assert_str(chop.on_move_prevention_user(battle, foe, none, _move(&"hyper_voice"))).is_equal(
		WgBattleEffect.PREVENT
	)
	# Used again while it holds: not renewed.
	_turn(battle)
	assert_int(foe.effect(&"throat_chop").counter).is_equal(1)
	_turn(battle)
	assert_object(foe.effect(&"throat_chop")).is_null()


func test_a_sound_move_chosen_before_throat_chop_is_kept_off() -> void:
	var battle := _battle([&"plainmon", [&"throat_chop"], 100], [&"plainmon", [&"hyper_voice"], 50])
	var own := _own(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.throat_chop.wild"])
	assert_int(own.hp).is_equal(own.max_hp)


# --- Core Enforcer ---------------------------------------------------------------


func test_core_enforcer_suppresses_the_ability_of_a_target_that_moved() -> void:
	var battle := _battle(
		[&"plainmon", [&"core_enforcer"], 10], [&"plainmon", [&"splash"], 100, {"ability": &"guts"}]
	)
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.ability_suppressed.wild"])
	assert_object(foe.effect(&"ability_suppressed")).is_not_null()


func test_core_enforcer_leaves_a_target_yet_to_move() -> void:
	var battle := _battle(
		[&"plainmon", [&"core_enforcer"], 100], [&"plainmon", [&"splash"], 50, {"ability": &"guts"}]
	)
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.ability_suppressed.wild"])
	assert_object(_foe(battle).effect(&"ability_suppressed")).is_null()


func test_core_enforcer_counts_a_bag_item_used_this_turn_only() -> void:
	var battle := _battle(
		[&"plainmon", [&"splash"], 50, {"ability": &"guts"}], [&"plainmon", [&"core_enforcer"], 10]
	)
	var own := _own(battle)
	own.hp = own.max_hp / 2
	_world.bag.add(&"sitrus_berry", 1)
	var events := battle.choose(WgBattleChoice.use_item(&"sitrus_berry", 0))
	events.append_array(battle.play_turn())
	assert_array(World.said(events)).contains(["wg.battle.ability_suppressed"])
	var later := _battle(
		[&"plainmon", [&"splash"], 50, {"ability": &"guts"}], [&"plainmon", [&"core_enforcer"], 60]
	)
	_own(later).used_item = true
	assert_array(_turn(later)).not_contains(["wg.battle.ability_suppressed"])
	assert_bool(_own(later).is_alive()).is_true()


func test_core_enforcer_counts_an_item_used_and_suppresses_once_nor_a_fainted_one() -> void:
	var battle := _battle([&"plainmon", [&"core_enforcer"], 50], [&"plainmon", [&"splash"], 50])
	var foe := _foe(battle)
	var move := _move(&"core_enforcer")
	var procedure := battle.procedures.procedure_for(move)
	var one: Array[WgBattler] = [foe]
	procedure.deal_effect(battle, _own(battle), move, one)
	assert_object(foe.effect(&"ability_suppressed")).is_null()
	foe.used_item = true
	procedure.deal_effect(battle, _own(battle), move, one)
	procedure.deal_effect(battle, _own(battle), move, one)
	assert_int(World.keys(battle.events).count("wg.battle.ability_suppressed.wild")).is_equal(1)
	battle.events.clear()
	foe.effects.clear()
	foe.hp = 0
	procedure.deal_effect(battle, _own(battle), move, one)
	assert_array(World.keys(battle.events)).is_empty()


# --- Spectral Thief ----------------------------------------------------------------


func test_spectral_thief_takes_the_raised_stages_before_its_blow() -> void:
	var battle := _battle([&"plainmon", [&"spectral_thief"], 50], [&"flamon", [&"splash"], 50])
	var own := _own(battle)
	var foe := _foe(battle)
	own.stages[&"attack"] = 4
	foe.stages[&"attack"] = 2
	foe.stages[&"defense"] = -1
	foe.stages[&"speed"] = 1
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.stole_boosts"])
	assert_int(own.stages[&"attack"]).is_equal(2)
	assert_int(own.stages[&"speed"]).is_equal(1)
	assert_int(foe.stages[&"attack"]).is_equal(0)
	assert_int(foe.stages[&"speed"]).is_equal(0)
	assert_int(foe.stages[&"defense"]).is_equal(-1)


func test_spectral_thief_hits_with_the_stages_it_took() -> void:
	var plain := _battle([&"plainmon", [&"spectral_thief"], 50], [&"flamon", [&"splash"], 50])
	var quiet := _turn(plain)
	var lost := _foe(plain).max_hp - _foe(plain).hp
	var boosted := _battle([&"plainmon", [&"spectral_thief"], 50], [&"flamon", [&"splash"], 50])
	_foe(boosted).stages[&"attack"] = 6
	var said := _turn(boosted)
	assert_int(_foe(boosted).max_hp - _foe(boosted).hp).is_greater(lost)
	assert_array(quiet).not_contains(["wg.battle.stole_boosts"])
	assert_array(said).contains(["wg.battle.stole_boosts"])


# --- Knock Off -------------------------------------------------------------------


func test_knock_off_hits_harder_and_knocks_the_item_off() -> void:
	var battle := _battle(
		[&"plainmon", [&"knock_off"], 50],
		[&"plainmon", [&"splash"], 50, {"held_item": &"leftovers"}]
	)
	var foe := _foe(battle)
	var knock := _move(&"knock_off")
	var procedure := battle.procedures.procedure_for(knock)
	assert_int(procedure.power_of(battle, _own(battle), foe, knock)).is_equal(97)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.knocked_off.at_wild"])
	assert_str(foe.held_item).is_empty()
	assert_int(procedure.power_of(battle, _own(battle), foe, knock)).is_equal(65)


func test_knock_off_says_both_sides_when_a_wild_one_knocks_the_player_s_off() -> void:
	var battle := _battle(
		[&"plainmon", [&"splash"], 50, {"held_item": &"leftovers"}],
		[&"plainmon", [&"knock_off"], 50]
	)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.knocked_off.wild"])
	assert_str(_own(battle).held_item).is_empty()
	assert_str(_own(battle).kept_item).is_equal("leftovers")


func test_knock_off_neither_hits_harder_nor_knocks_off_through_sticky_hold_or_a_doll() -> void:
	var sticky := _battle(
		[&"plainmon", [&"knock_off"], 50],
		[&"plainmon", [&"splash"], 50, {"held_item": &"leftovers", "ability": &"sticky_hold"}]
	)
	var knock := _move(&"knock_off")
	var procedure := sticky.procedures.procedure_for(knock)
	assert_int(procedure.power_of(sticky, _own(sticky), _foe(sticky), knock)).is_equal(65)
	_turn(sticky)
	assert_str(_foe(sticky).held_item).is_equal("leftovers")
	var doll := _battle(
		[&"plainmon", [&"knock_off"], 50],
		[&"plainmon", [&"splash"], 50, {"held_item": &"leftovers"}]
	)
	_foe(doll).add_effect(Substitute.new(doll, _foe(doll)))
	assert_int(procedure.power_of(doll, _own(doll), _foe(doll), knock)).is_equal(65)
	_turn(doll)
	assert_str(_foe(doll).held_item).is_equal("leftovers")


func test_a_user_knocked_out_by_rocky_helmet_or_rough_skin_knocks_nothing_off() -> void:
	for held: Array in [[&"rocky_helmet", &""], [&"leftovers", &"rough_skin"]]:
		var battle := _battle(
			[&"plainmon", [&"knock_off"], 50],
			[&"plainmon", [&"splash"], 50, {"held_item": held[0], "ability": held[1]}]
		)
		var own := _own(battle)
		var foe := _foe(battle)
		var knock := _move(&"knock_off")
		var one: Array[WgBattler] = [foe]
		own.hp = 0
		battle.procedures.procedure_for(knock).deal_effect(battle, own, knock, one)
		assert_str(foe.held_item).is_equal(String(held[0]))
		own.hp = own.max_hp
		battle.procedures.procedure_for(knock).deal_effect(battle, own, knock, one)
		assert_str(foe.held_item).is_empty()


# --- Incinerate --------------------------------------------------------------------


func test_incinerate_burns_a_berry_up_before_the_blow_could_set_it_off() -> void:
	var battle := _battle(
		[&"plainmon", [&"incinerate"], 50],
		[&"plainmon", [&"splash"], 50, {"held_item": &"sitrus_berry"}]
	)
	var foe := _foe(battle)
	foe.hp = foe.max_hp / 2 + 5
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.burned_up.wild"])
	assert_str(foe.held_item).is_empty()
	assert_str(foe.kept_item).is_empty()
	assert_int(foe.hp).is_less(foe.max_hp / 2)


func test_incinerate_burns_a_gem_silently_and_leaves_another_item() -> void:
	var gem := _battle(
		[&"plainmon", [&"incinerate"], 50],
		[&"plainmon", [&"splash"], 50, {"held_item": &"fire_gem"}]
	)
	var said := _turn(gem)
	assert_str(_foe(gem).held_item).is_empty()
	assert_array(said).not_contains(["wg.battle.burned_up.wild"])
	var other := _battle(
		[&"plainmon", [&"incinerate"], 50],
		[&"plainmon", [&"splash"], 50, {"held_item": &"leftovers"}]
	)
	_turn(other)
	assert_str(_foe(other).held_item).is_equal("leftovers")


func test_incinerate_burns_nothing_behind_a_doll() -> void:
	var battle := _battle(
		[&"plainmon", [&"incinerate"], 50],
		[&"plainmon", [&"splash"], 50, {"held_item": &"sitrus_berry"}]
	)
	var foe := _foe(battle)
	foe.add_effect(Substitute.new(battle, foe))
	_turn(battle)
	assert_str(foe.held_item).is_equal("sitrus_berry")


# --- Burn Up's weighing ----------------------------------------------------------


func test_the_ai_weighs_burn_up_as_a_blow_from_a_user_of_its_type_only() -> void:
	var battle := _battle([&"flamon", [&"burn_up"], 50], [&"plainmon", [&"burn_up"], 50])
	var burn := _move(&"burn_up")
	var own := _own(battle)
	var foe := _foe(battle)
	assert_float(AiWeighing._burn_up(battle, burn, own, foe)).is_equal(
		AiWeighing.kind_weight(battle, burn, own, foe)
	)
	var low := AiWeighing._burn_up(battle, burn, foe, own)
	assert_float(low).is_between(0.25, 0.5)
