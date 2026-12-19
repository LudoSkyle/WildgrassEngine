extends GdUnitTestSuite

# Moves that hinder (feature 33, step 5c): Protect and its kind, Wrap and
# its kind, Mean Look, Smack Down, Foresight, Follow Me, Mirror Move and
# Copycat; running away and switching refused.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Bind := preload("res://addons/wildgrass/battle/procedures/bind.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const ProtectEffect := preload("res://addons/wildgrass/battle/effects/protect.gd")
const EndureEffect := preload("res://addons/wildgrass/battle/effects/endure.gd")

var _world: World


## Keeps its holder from using Jab.
class NoJab:
	extends WgBattleEffect

	func on_move_prevention_user(
		_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], move: WgMove
	) -> StringName:
		return PREVENT if move.id == &"jab" else &""


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit, the player's Pokémon faster.
func _battle(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	return battle


## A plainmon knowing `moves` against one of level 50 knowing `foe_moves`
## (Growl: a move that works, said and kept off by nothing here).
func _plain(moves: Array, foe_moves: Array = [&"growl"]) -> WgBattle:
	return _battle([_world.make(&"plainmon", moves)], [_world.make(&"plainmon", foe_moves)])


## A turn: the player's move `slot` chosen, unless an effect chooses.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## A turn where the player switches to its Pokémon `index`.
func _switch(battle: WgBattle, index: int) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.switch_to(index))
	events.append_array(battle.play_turn())
	return events


static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler:
			found.append(event.from - event.to)
	return found


# --- Protect and its kind ---------------------------------------------------


func test_protect_keeps_off_a_protectable_move_and_says_so() -> void:
	var battle := _plain([&"protect"], [&"jab"])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	var keys := World.keys(events)
	assert_array(keys).contains_exactly(
		["wg.battle.used", "wg.battle.protect", "wg.battle.used.wild", "wg.battle.protected"]
	)
	assert_array(_lost(events, own)).is_empty()
	# Its turn over, it no longer protects.
	assert_object(own.effect(&"protect")).is_null()


func test_protect_lets_through_a_move_not_protectable() -> void:
	var battle := _plain([&"protect"], [&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	assert_array(_lost(_turn(battle), own)).has_size(1)


func test_protect_fails_when_no_one_acts_after_its_user() -> void:
	var battle := _plain([&"protect"], [&"detect"])
	battle.sides[0][0].stages[&"speed"] = -6
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains_exactly(
		["wg.battle.used.wild", "wg.battle.protect.wild", "wg.battle.used", "wg.battle.failed"]
	)


func test_a_row_of_protects_is_drawn_against_a_failure_ending_the_row() -> void:
	var battle := _plain([&"protect"])
	battle.config.protect_divisor = 1.0e9
	var said: Array = []
	for turn in 3:
		said.append("wg.battle.failed" in World.keys(_turn(battle)))
	assert_array(said).is_equal([false, true, false])


func test_a_row_of_protects_drawn_counts_up_to_its_most() -> void:
	var battle := _plain([&"protect"])
	battle.config.protect_divisor = 1.0e9
	battle.config.protect_row_most = 0
	for turn in 3:
		assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.failed"])


func test_a_row_of_protects_counts_endure_and_no_other_move() -> void:
	var battle := _plain([&"endure", &"protect", &"jab"])
	battle.config.protect_divisor = 1.0e9
	_turn(battle, 0)
	assert_array(World.keys(_turn(battle, 1))).contains(["wg.battle.failed"])
	_turn(battle, 1)
	_turn(battle, 2)
	assert_array(World.keys(_turn(battle, 1))).not_contains(["wg.battle.failed"])


func test_a_row_of_protects_counts_only_since_its_user_came_out() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"protect"]), _world.make(&"plainmon", [&"splash"])],
		[_world.make(&"plainmon", [&"growl"])]
	)
	battle.config.protect_divisor = 1.0e9
	assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.failed"])
	_switch(battle, 1)
	_switch(battle, 0)
	battle.sides[0][0].stages[&"speed"] = 6
	assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.failed"])


func test_quick_guard_and_wide_guard_are_never_drawn() -> void:
	var battle := _plain([&"quick_guard", &"wide_guard"])
	battle.config.protect_divisor = 1.0e9
	for slot: int in [0, 0, 1]:
		assert_array(World.keys(_turn(battle, slot))).not_contains(["wg.battle.failed"])


func test_mat_block_works_on_its_user_s_first_turn_only_and_lets_status_moves_through() -> void:
	var battle := _plain([&"mat_block"], [&"jab"])
	battle.config.protect_divisor = 1.0
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	assert_array(World.keys(events)).contains(["wg.battle.protect", "wg.battle.protected"])
	assert_array(_lost(events, own)).is_empty()
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	battle = _plain([&"mat_block"], [&"glower"])
	_turn(battle)
	assert_int(battle.sides[0][0].stages[&"defense"]).is_equal(-1)


func test_king_s_shield_lowers_the_attack_of_a_user_with_contact_and_lets_status_through() -> void:
	var battle := _plain([&"king_s_shield"], [&"jab"])
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_int(foe.stages[&"attack"]).is_equal(-1)
	battle = _plain([&"king_s_shield"], [&"glower"])
	_turn(battle)
	assert_int(battle.sides[0][0].stages[&"defense"]).is_equal(-1)


func test_spiky_shield_costs_a_user_with_contact_an_eighth_of_its_max_hp() -> void:
	var battle := _plain([&"spiky_shield"], [&"jab"])
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_lost(_turn(battle), foe)).is_equal([foe.max_hp / 8])
	battle = _plain([&"spiky_shield"], [&"jab"])
	battle.config.spiky_shield_part = 10000
	foe = battle.sides[1][0]
	assert_array(_lost(_turn(battle), foe)).is_equal([1])
	battle = _plain([&"spiky_shield"], [&"swift_jab"])
	foe = battle.sides[1][0]
	assert_array(_lost(_turn(battle), foe)).is_empty()


func test_baneful_bunker_poisons_a_user_with_contact() -> void:
	var battle := _plain([&"baneful_bunker"], [&"jab"])
	_turn(battle)
	assert_str(battle.sides[1][0].status).is_equal("poison")


func test_quick_guard_keeps_off_a_raised_priority_only() -> void:
	var battle := _plain([&"quick_guard"], [&"swift_jab"])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	assert_array(World.keys(events)).contains(["wg.battle.quick_guard"])
	assert_int(World.keys(events).count("wg.battle.quick_guard")).is_equal(2)
	assert_array(_lost(events, own)).is_empty()
	battle = _plain([&"quick_guard"], [&"jab"])
	assert_array(_lost(_turn(battle), battle.sides[0][0])).has_size(1)


func test_wide_guard_keeps_off_a_move_aimed_at_more_than_one_pokemon_only() -> void:
	var battle := _plain([&"wide_guard"], [&"wave"])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	assert_int(World.keys(events).count("wg.battle.wide_guard")).is_equal(2)
	assert_array(_lost(events, own)).is_empty()
	battle = _plain([&"wide_guard"], [&"jab"])
	assert_array(_lost(_turn(battle), battle.sides[0][0])).has_size(1)


func test_endure_leaves_1_hp_against_a_move_but_not_the_end_of_turn() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"endure"])], [_world.make(&"plainmon", [&"jab"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	own.hp = 5
	var events := _turn(battle)
	assert_int(own.hp).is_equal(1)
	var keys := World.keys(events)
	assert_array(keys).contains(["wg.battle.braced", "wg.battle.endured"])
	assert_array(keys).not_contains(["wg.battle.fainted"])
	# A move that leaves it standing: nothing said.
	battle = _battle(
		[_world.make(&"plainmon", [&"endure"])], [_world.make(&"plainmon", [&"jab"], 2)]
	)
	assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.endured"])
	# Poisoned: the end of turn knocks it out.
	battle = _battle(
		[_world.make(&"plainmon", [&"endure"])], [_world.make(&"plainmon", [&"jab"], 100)]
	)
	own = battle.sides[0][0]
	own.hp = 5
	BattleStatuses.give_status(battle, own, &"poison")
	_turn(battle)
	assert_bool(own.is_alive()).is_false()


func test_endure_holds_against_a_one_hit_ko_which_then_says_nothing_of_it() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"endure"])], [_world.make(&"plainmon", [&"guillotine"], 100)]
	)
	battle.config.ohko_chance = 100
	var own: WgBattler = battle.sides[0][0]
	var keys := World.keys(_turn(battle))
	assert_int(own.hp).is_equal(1)
	assert_array(keys).contains(["wg.battle.endured"])
	assert_array(keys).not_contains(["wg.battle.one_hit_ko"])


# --- Bind and its kind ------------------------------------------------------


func test_wrap_binds_hurts_each_end_of_turn_then_frees() -> void:
	var battle := _plain([&"wrap"])
	battle.config.bind_turns.assign([2])
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp
	var events := _turn(battle)
	var keys := World.keys(events)
	assert_array(keys).contains(["wg.battle.bind.wrap.wild", "wg.battle.hurt_by.wild"])
	assert_array(keys).not_contains(["wg.battle.freed.wild"])
	assert_int(_lost(events, foe).back()).is_equal(foe.max_hp / 8)
	events = _turn(battle)
	keys = World.keys(events)
	# Already bound: not bound again, its turns run on.
	assert_int(keys.count("wg.battle.bind.wrap.wild")).is_equal(0)
	assert_int(keys.find("wg.battle.hurt_by.wild")).is_less(keys.find("wg.battle.freed.wild"))
	assert_object(foe.effect(&"bind")).is_null()


func test_a_binding_s_turns_are_drawn_and_its_damage_is_at_least_1() -> void:
	var drawn := {}
	for seed in 12:
		var battle := _world.battle(
			[_world.make(&"plainmon", [&"wrap"])], [_world.make(&"plainmon", [&"growl"])], seed
		)
		battle.config.bind_turns.assign([2, 7])
		battle.config.bind_part = 10000
		battle.start()
		battle.sides[0][0].stages[&"speed"] = 6
		var foe: WgBattler = battle.sides[1][0]
		var events := _turn(battle)
		assert_int(_lost(events, foe).back()).is_equal(1)
		drawn[foe.effect(&"bind").counter] = true
	assert_array(drawn.keys()).contains_exactly_in_any_order([1, 6])


func test_wrap_s_words_name_the_bound_pokemon_s_side_and_its_binder_s() -> void:
	var wrap := _world.moves.find(&"wrap")
	var battle := _plain([&"wrap"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_str(Bind.words(wrap, own, foe)).is_equal("wg.battle.bind.wrap.wild")
	assert_str(Bind.words(wrap, foe, own)).is_equal("wg.battle.bind.wrap")
	battle = _battle(
		[_world.make(&"plainmon", [&"wrap"])], [_world.make(&"plainmon", [&"wrap"])], &"trainer"
	)
	own = battle.sides[0][0]
	foe = battle.sides[1][0]
	assert_str(Bind.words(wrap, own, foe)).is_equal("wg.battle.bind.wrap.foe")
	assert_str(Bind.words(wrap, foe, own)).is_equal("wg.battle.bind.wrap.by_foe")


func test_a_pokemon_bound_can_neither_run_away_nor_switch_the_player_choosing_again() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])],
		[_world.make(&"plainmon", [&"wrap"])]
	)
	_turn(battle)
	var events := battle.choose(WgBattleChoice.run())
	assert_array(World.keys(events)).is_equal(["wg.battle.cant_escape"])
	assert_bool(battle.has_chosen()).is_false()
	assert_bool(battle.is_over()).is_false()
	events = battle.choose(WgBattleChoice.switch_to(1))
	assert_array(World.keys(events)).is_equal(["wg.battle.cant_escape"])
	assert_bool(battle.has_chosen()).is_false()


func test_a_ghost_is_never_held() -> void:
	var battle := _battle(
		[_world.make(&"spookmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])],
		[_world.make(&"plainmon", [&"growl"])]
	)
	var own: WgBattler = battle.sides[0][0]
	own.add_effect(Held.new(battle.sides[1][0]))
	battle.choose(WgBattleChoice.switch_to(1))
	assert_bool(battle.has_chosen()).is_true()


func test_a_binding_ends_silently_once_its_user_leaves_the_field() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"wrap"]), _world.make(&"plainmon", [&"splash"])],
		[_world.make(&"plainmon", [&"growl"])]
	)
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_object(foe.effect(&"bind")).is_not_null()
	var keys := World.keys(_switch(battle, 1))
	assert_object(foe.effect(&"bind")).is_null()
	assert_array(keys).not_contains(["wg.battle.hurt_by.wild", "wg.battle.freed.wild"])


# --- Mean Look and its kind -------------------------------------------------


func test_mean_look_holds_its_target_while_its_user_stays_out() -> void:
	var battle := _plain([&"mean_look", &"jab"])
	var foe: WgBattler = battle.sides[1][0]
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.cant_escape_now.wild"])
	assert_object(foe.effect(&"cant_escape")).is_not_null()
	# An effect that changes no type's factor: a blow as before.
	var jab := _world.moves.find(&"jab")
	assert_float(BattleFormulas.type_factor(battle, jab.type, foe)).is_equal(1.0)
	# Held already: it fails.
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	battle.sides[0][0].position = -1
	assert_object(foe.effect(&"cant_escape")).is_null()


func test_a_held_pokemon_can_t_run_away() -> void:
	var battle := _plain([&"splash"], [&"mean_look"])
	_turn(battle)
	assert_array(World.keys(battle.choose(WgBattleChoice.run()))).is_equal(
		["wg.battle.cant_escape"]
	)


func test_mean_look_does_nothing_to_a_ghost_but_anchor_shot_holds_a_foe() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"mean_look"])], [_world.make(&"spookmon", [&"splash"])]
	)
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.no_effect.wild"])
	assert_object((battle.sides[1][0] as WgBattler).effect(&"cant_escape")).is_null()
	battle = _plain([&"anchor_shot"])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.cant_escape_now.wild"])
	# A damaging one on a Pokémon held already: no word of failure.
	assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.failed"])


# --- Smack Down, Foresight --------------------------------------------------


func test_smack_down_grounds_a_flying_type_for_ground_moves() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"smack_down", &"earthquake"])],
		[_world.make(&"birdmon", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.fell_down.wild"])
	var events := _turn(battle, 1)
	assert_array(World.keys(events)).not_contains(["wg.battle.no_effect.wild"])
	# Its Flying type hit ×1 by the damage too, not ×0 (1 HP).
	assert_array(_lost(events, foe)).has_size(1)
	assert_int(_lost(events, foe)[0]).is_greater(1)
	# Grounded already: nothing more said.
	assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.fell_down.wild"])


func test_smack_down_says_nothing_on_a_pokemon_on_the_ground() -> void:
	var battle := _plain([&"smack_down"])
	assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.fell_down.wild"])
	assert_object((battle.sides[1][0] as WgBattler).effect(&"smack_down")).is_null()


func test_smack_down_brings_down_a_pokemon_flying_its_charge_lost() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"smack_down"])], [_world.make(&"plainmon", [&"fly"], 100)]
	)
	battle.sides[0][0].stages[&"speed"] = -6
	var foe: WgBattler = battle.sides[1][0]
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.crashed.wild", "wg.battle.fell_down.wild"])
	assert_int(keys.find("wg.battle.crashed.wild")).is_less(keys.find("wg.battle.fell_down.wild"))
	assert_object(foe.effect(&"out_of_reach")).is_null()
	assert_object(foe.effect(&"forced_move")).is_null()


func test_thousand_arrows_hits_a_flying_type_not_grounded() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"thousand_arrows"])],
		[_world.make(&"crowmon", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_array(_lost(events, foe)).has_size(1)
	assert_int(_lost(events, foe)[0]).is_greater(1)
	assert_array(World.keys(events)).contains(["wg.battle.fell_down.wild"])
	# Its Normal type still counts against Ground: neutral, no words.
	assert_array(World.keys(events)).not_contains(["wg.battle.super_effective.wild"])
	for event in events:
		if event.kind == &"hp" and event.battler == foe:
			assert_str(String(event.what)).is_equal("effective")


func test_foresight_lets_normal_moves_hit_a_ghost_and_leaves_its_evasion_raised_out() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"foresight", &"jab"])],
		[_world.make(&"spookmon", [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var jab := _world.moves.find(&"jab")
	foe.stages[&"evasion"] = 3
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, jab)).is_equal(50.0)
	assert_array(World.keys(_turn(battle, 1))).contains(["wg.battle.no_effect.wild"])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.identified.wild"])
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, jab)).is_equal(100.0)
	foe.stages[&"evasion"] = -3
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, jab)).is_equal(200.0)
	var lost := _lost(_turn(battle, 1), foe)
	assert_array(lost).has_size(1)
	assert_int(lost[0]).is_greater(1)
	# Said again, one effect still.
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.identified.wild"])
	var identified := foe.effects.filter(
		func(effect: WgBattleEffect) -> bool: return effect.name == &"foresight"
	)
	assert_int(identified.size()).is_equal(1)


func test_follow_me_fails_in_a_single_battle() -> void:
	var battle := _plain([&"follow_me"])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.used", "wg.battle.failed"])


# --- Mirror Move, Copycat ---------------------------------------------------


func test_mirror_move_uses_its_target_s_last_move_without_its_pp_nor_being_stopped() -> void:
	var battle := _plain([&"mirror_move"], [&"jab"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.stages[&"speed"] = -6
	own.add_effect(NoJab.new())
	var events := _turn(battle)
	assert_int(World.keys(events).count("wg.battle.used")).is_equal(2)
	assert_array(_lost(events, foe)).has_size(1)
	assert_int(own.moves[0].pp).is_equal(9)
	var used: Array = own.history.map(
		func(entry: Dictionary) -> StringName: return entry["move"].id
	)
	assert_array(used).is_equal([&"jab", &"mirror_move"])


func test_mirror_move_fails_on_a_move_not_mirrorable_or_too_old() -> void:
	var battle := _plain([&"mirror_move"], [&"tackle"])
	battle.sides[0][0].stages[&"speed"] = -6
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	# Its target faster: nothing tried yet, then last turn's move.
	battle = _plain([&"mirror_move"], [&"jab"])
	var foe: WgBattler = battle.sides[1][0]
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.failed"])
	# Tried two turns ago: too old.
	foe.history.back()["turn"] -= 1
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])


func test_copycat_uses_the_last_move_tried_unless_excluded() -> void:
	var battle := _plain([&"copycat"], [&"jab"])
	battle.sides[0][0].stages[&"speed"] = -6
	var events := _turn(battle)
	assert_int(World.keys(events).count("wg.battle.used")).is_equal(2)
	assert_array(_lost(events, battle.sides[1][0])).has_size(1)
	battle = _plain([&"copycat"], [&"jab"])
	battle.config.calling.copycat_excluded.append("jab")
	battle.sides[0][0].stages[&"speed"] = -6
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	battle.config.calling.copycat_excluded.erase("jab")
	# Never its own last move.
	battle = _plain([&"jab", &"copycat"])
	_turn(battle, 0)
	_turn(battle, 1)
	var copier: WgBattler = battle.sides[0][0]
	var used: Array = copier.history.map(
		func(entry: Dictionary) -> StringName: return entry["move"].id
	)
	assert_array(used).is_equal([&"jab", &"growl", &"copycat"])
	# Nothing used yet: it fails.
	battle = _plain([&"copycat"])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])


func test_the_config_s_hindrance_numbers_are_checked() -> void:
	var own := WgBattleConfig.new()
	own.protect_divisor = 0.5
	own.protect_row_most = -1
	own.spiky_shield_part = 0
	own.bind_turns.assign([0])
	own.bind_part = 0
	var config := WgBattleConfig.new()
	assert_int(config.take_from(own, WgBattleConfig.new()).size()).is_equal(5)
	assert_float(config.protect_divisor).is_equal(3.0)
	assert_int(config.protect_row_most).is_equal(6)
	assert_int(config.spiky_shield_part).is_equal(8)
	assert_array(config.bind_turns).is_equal([4, 5])
	assert_int(config.bind_part).is_equal(8)


func test_foresight_changes_only_normal_and_fighting_on_a_ghost_type() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"foresight"])], [_world.make(&"shademon", [&"growl"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	var jab := _world.moves.find(&"jab")
	var lick := _world.moves.find(&"lick")
	# Its Rock type still halves Normal; Ghost still hits it twice.
	assert_float(BattleFormulas.type_factor(battle, jab.type, foe)).is_equal(0.5)
	assert_float(BattleFormulas.type_factor(battle, lick.type, foe)).is_equal(2.0)


func test_a_protection_and_endure_care_for_their_holder_only() -> void:
	var battle := _plain([&"growl"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var jab := _world.moves.find(&"jab")
	var shield := ProtectEffect.new(&"protect")
	own.add_effect(shield)
	assert_bool(shield.on_move_prevention_target(battle, foe, foe, jab)).is_false()
	assert_bool(shield.on_move_prevention_target(battle, foe, own, jab)).is_true()
	var endure := EndureEffect.new()
	own.add_effect(endure)
	var said: Array[WgBattleEvent] = []
	assert_int(endure.damage_from_move(battle, foe, foe.hp, own, jab, said)).is_equal(foe.hp)
	assert_int(endure.damage_from_move(battle, own, own.hp - 1, foe, jab, said)).is_equal(
		own.hp - 1
	)
	assert_array(said).is_empty()
	assert_int(endure.damage_from_move(battle, own, own.hp, foe, jab, said)).is_equal(own.hp - 1)
	assert_array(said).has_size(1)
