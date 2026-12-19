extends GdUnitTestSuite

# Refusals on a mental effect (design 41, batch 19): Encore, Torment,
# Imprison; the foes' effects asked whether a move goes on.

const World := preload("res://tests/support/battle_world.gd")
const Encore := preload("res://addons/wildgrass/battle/procedures/encore.gd")
const EncoreMark := preload("res://addons/wildgrass/battle/effects/encore.gd")
const TormentMark := preload("res://addons/wildgrass/battle/effects/torment.gd")
const ImprisonMark := preload("res://addons/wildgrass/battle/effects/imprison.gd")
const Disable := preload("res://addons/wildgrass/battle/effects/disable.gd")
const ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var mental := [&"protectable", &"mental", &"bypasses_substitute"]
	_world._move(&"encore", &"normal", status, 0, {"effect": &"encore", "flags": mental})
	_world._move(&"torment", &"dark", status, 0, {"effect": &"torment", "flags": mental})
	var seal := {"effect": &"imprison", "accuracy": 0, "target": &"user"}
	_world._move(&"imprison", &"psychic", status, 0, seal)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array) -> WgPokemon:
	return _world.make(&"plainmon", known, 50)


## A wild battle started, no critical hit: the player's `own` against
## `foe`, the player's first Pokémon faster unless `faster` is false.
func _battle(own: Array, foe: Array, faster := true) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	_own(battle).stages[&"speed"] = 6 if faster else -6
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## A turn, the player's choice made: the keys said.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	return World.keys(events)


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func _last(battler: WgBattler) -> StringName:
	return (battler.last_used()["move"] as WgMove).id


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	for id: StringName in [&"encore", &"torment", &"imprison"]:
		var move := WgMove.new()
		move.effect = id
		var made := _world.battles.procedure_for(move)
		assert_object(made.get_script()).is_same(MoreProcedures.PROCEDURES[id])


# --- Encore --------------------------------------------------------------------


func test_encore_has_its_target_use_its_last_move_three_turns() -> void:
	var battle := _battle([_mon([&"encore", &"splash"])], [_mon([&"jab", &"tackle"])])
	var foe := _foe(battle)
	foe.remember(_move(&"jab"), 0, true)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.encore.wild"])
	assert_array(battle.usable_moves(foe)).is_equal([0])
	assert_str(String(_last(foe))).is_equal("jab")
	assert_bool("wg.battle.encore.ended.wild" in said).is_false()
	assert_bool("wg.battle.encore.ended.wild" in _turn(battle, WgBattleChoice.use(1))).is_false()
	assert_array(_turn(battle, WgBattleChoice.use(1))).contains(["wg.battle.encore.ended.wild"])
	assert_object(foe.effect(&"encore")).is_null()
	assert_array(battle.usable_moves(foe)).is_equal([0, 1])


func test_encore_turns_its_target_s_move_left_this_turn_into_its_last() -> void:
	var battle := _battle([_mon([&"jab", &"tackle"])], [_mon([&"encore"])], false)
	var own := _own(battle)
	own.remember(_move(&"jab"), 0, true, false, 1, 0)
	_turn(battle, WgBattleChoice.use(1))
	assert_str(String(_last(own))).is_equal("jab")
	assert_int(own.moves[0].pp).is_equal(9)
	assert_int(own.moves[1].pp).is_equal(10)


func test_encore_s_holder_cannot_choose_another_move() -> void:
	var battle := _battle([_mon([&"jab", &"tackle"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.add_effect(EncoreMark.new(_move(&"jab"), 3))
	var events := battle.choose(WgBattleChoice.use(1))
	assert_array(World.keys(events)).is_equal(["wg.battle.cannot_use"])
	assert_str(String(events[0].values["move"])).is_equal("Tackle")
	assert_array(battle.usable_moves(own)).is_equal([0])
	assert_array(battle.usable_moves(_foe(battle))).is_equal([0])


func test_encore_s_holder_using_another_move_fails_but_struggles() -> void:
	var battle := _battle([_mon([&"jab", &"tackle"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.add_effect(EncoreMark.new(_move(&"jab"), 3))
	battle.use_move(own, _move(&"tackle"), 1, 1, 0)
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.used", "wg.battle.failed"])
	assert_int(own.moves[1].pp).is_equal(10)
	battle.events.clear()
	battle.use_move(own, battle.struggle(), -1, 1, 0)
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.failed"])
	assert_bool(own.last_used()["success"]).is_true()


func test_an_encored_move_disabled_leaves_struggle_as_the_main_games() -> void:
	var battle := _battle([_mon([&"jab", &"tackle"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.add_effect(EncoreMark.new(_move(&"jab"), 3))
	own.add_effect(Disable.new(_move(&"jab")))
	assert_array(battle.usable_moves(own)).is_empty()
	_turn(battle)
	assert_str(String(_last(own))).is_equal("struggle")
	assert_bool(own.last_used()["success"]).is_true()


func test_encore_s_turns_wait_while_its_holder_is_held_up() -> void:
	var battle := _battle([_mon([&"jab"])], [_mon([&"splash"])])
	var own := _own(battle)
	var mark := EncoreMark.new(_move(&"jab"), 3)
	own.add_effect(mark)
	mark.count_down()
	assert_int(mark.counter).is_equal(2)
	own.status = &"sleep"
	mark.count_down()
	assert_int(mark.counter).is_equal(2)
	var charged := EncoreMark.new(_move(&"solar_beam"), 3)
	own.add_effect(charged)
	charged.count_down()
	assert_int(charged.counter).is_equal(2)


func test_encore_ends_once_its_move_has_no_pp_left() -> void:
	var battle := _battle([_mon([&"jab"])], [_mon([&"splash"])])
	var own := _own(battle)
	var mark := EncoreMark.new(_move(&"jab"), 3)
	own.add_effect(mark)
	mark.on_post_action_event(battle)
	assert_bool(mark.is_dead()).is_false()
	var other := _battle([_mon([&"jab", &"tackle"])], [_mon([&"splash"])])
	var drained := EncoreMark.new(_move(&"jab"), 3)
	_own(other).add_effect(drained)
	_own(other).moves[0].pp = 0
	drained.on_post_action_event(other)
	assert_bool(drained.is_dead()).is_true()
	own.moves[0].pp = 1
	var said := _turn(battle)
	assert_int(own.moves[0].pp).is_equal(0)
	assert_array(said).contains(["wg.battle.encore.ended"])


func test_encore_fails_on_a_target_that_tried_nothing() -> void:
	var battle := _battle([_mon([&"encore"])], [_mon([&"jab"])])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.encore.wild"])
	assert_object(_foe(battle).effect(&"encore")).is_null()
	assert_bool(_own(battle).last_used()["success"]).is_false()


func test_encore_on_a_target_that_moved_this_turn_holds_it_next_turns() -> void:
	var battle := _battle([_mon([&"encore"])], [_mon([&"jab"])], false)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.encore.wild"])
	assert_object(_foe(battle).effect(&"encore")).is_not_null()


func test_encore_is_kept_off_by_protect() -> void:
	var battle := _battle([_mon([&"encore"])], [_mon([&"protect"])], false)
	_foe(battle).remember(_move(&"jab"), 0, true)
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.encore.wild"])
	assert_object(_foe(battle).effect(&"encore")).is_null()


func test_encore_lasts_the_turns_the_config_says() -> void:
	var battle := _battle([_mon([&"encore"])], [_mon([&"jab"])])
	battle.config.encore_turns = 1
	_foe(battle).remember(_move(&"jab"), 0, true)
	assert_array(_turn(battle)).contains(["wg.battle.encore.ended.wild"])


func test_encore_s_move_is_one_its_target_may_use_again() -> void:
	var battle := _battle([_mon([&"encore"])], [_mon([&"jab", &"tackle"])])
	var foe := _foe(battle)
	assert_int(Encore.encored_slot(battle, foe)).is_equal(-1)
	foe.remember(_move(&"tackle"), 0, true)
	assert_int(Encore.encored_slot(battle, foe)).is_equal(1)
	battle.config.encore_excluded.append("tackle")
	assert_int(Encore.encored_slot(battle, foe)).is_equal(-1)
	battle.config.encore_excluded.erase("tackle")
	foe.moves[1].pp = 0
	assert_int(Encore.encored_slot(battle, foe)).is_equal(-1)
	foe.moves[1].pp = 5
	foe.remember(_move(&"growl"), 0, true, true)
	assert_int(Encore.encored_slot(battle, foe)).is_equal(-1)
	foe.remember(_move(&"jab"), 0, true)
	assert_int(Encore.encored_slot(battle, foe)).is_equal(0)
	var trap := WgBattleEffect.new()
	trap.name = &"shell_trap"
	for forcing: WgBattleEffect in [EncoreMark.new(_move(&"jab"), 3), _forced(), trap]:
		foe.add_effect(forcing)
		assert_int(Encore.encored_slot(battle, foe)).is_equal(-1)
		forcing.kill()
	assert_int(Encore.encored_slot(battle, foe)).is_equal(0)


func test_encore_s_default_list_is_the_reference_s() -> void:
	var excluded := WgBattleConfig.new().encore_excluded
	assert_array(excluded).contains_exactly(
		["encore", "mimic", "mirror_move", "sketch", "struggle", "transform"]
	)
	assert_int(WgBattleConfig.new().encore_turns).is_equal(3)


func _forced() -> WgBattleEffect:
	return ForcedMove.new(_move(&"jab"), null, 2)


# --- Torment -------------------------------------------------------------------


func test_torment_keeps_its_target_from_its_last_move_twice_in_a_row() -> void:
	var battle := _battle([_mon([&"torment"])], [_mon([&"jab", &"tackle"])])
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.torment.wild"])
	var first := _last(foe)
	assert_array(battle.usable_moves(foe)).is_equal([1 if first == &"jab" else 0])
	_turn(battle)
	assert_str(String(_last(foe))).is_not_equal(String(first))


func test_a_tormented_pokemon_s_last_move_chosen_is_refused() -> void:
	var battle := _battle([_mon([&"jab", &"tackle"])], [_mon([&"jab"])])
	var own := _own(battle)
	own.add_effect(TormentMark.new())
	own.remember(_move(&"jab"), battle.turn, true)
	var events := battle.choose(WgBattleChoice.use(0))
	assert_array(World.keys(events)).is_equal(["wg.battle.torment.refused"])
	assert_array(battle.usable_moves(own)).is_equal([1])
	assert_array(battle.usable_moves(_foe(battle))).is_equal([0])


func test_a_tormented_pokemon_using_its_last_move_again_fails() -> void:
	var battle := _battle([_mon([&"jab", &"tackle"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.add_effect(TormentMark.new())
	own.remember(_move(&"jab"), battle.turn, true)
	battle.use_move(own, _move(&"jab"), 0, 1, 0)
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.used", "wg.battle.failed"])
	battle.events.clear()
	battle.use_move(own, _move(&"tackle"), 1, 1, 0)
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.failed"])


func test_torment_refuses_only_the_last_move_since_it_came_out_struggle_aside() -> void:
	var battle := _battle([_mon([&"jab", &"tackle"])], [_mon([&"splash"])])
	var own := _own(battle)
	var mark := TormentMark.new()
	own.add_effect(mark)
	assert_bool(mark.refuses(_move(&"jab"))).is_false()
	own.remember(_move(&"jab"), own.came_out, true)
	own.remember(battle.struggle(), own.came_out, true)
	assert_bool(mark.refuses(_move(&"jab"))).is_true()
	assert_bool(mark.refuses(_move(&"tackle"))).is_false()
	assert_bool(mark.refuses(battle.struggle())).is_false()
	own.came_out += 1
	assert_bool(mark.refuses(_move(&"jab"))).is_false()
	own.came_out -= 1
	var instructed := WgBattleEffect.new()
	instructed.name = &"instruct"
	own.add_effect(instructed)
	assert_bool(mark.refuses(_move(&"jab"))).is_false()


func test_torment_doesn_t_affect_one_tormented_already() -> void:
	var battle := _battle([_mon([&"torment"])], [_mon([&"jab"])])
	var foe := _foe(battle)
	var mark := TormentMark.new()
	foe.add_effect(mark)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.no_effect.wild"])
	assert_array(said).not_contains(["wg.battle.torment.wild"])
	assert_object(foe.effect(&"torment")).is_same(mark)
	var veiled := _battle(
		[_mon([&"torment"])], [_world.make(&"plainmon", [&"jab"], 50, {"ability": &"aroma_veil"})]
	)
	assert_array(_turn(veiled)).not_contains(["wg.battle.torment.wild"])
	assert_object(_foe(veiled).effect(&"torment")).is_null()
	var pranked := _battle(
		[_world.make(&"plainmon", [&"torment"], 50, {"ability": &"prankster"})], [_mon([&"jab"])]
	)
	_foe(pranked).set_types([&"dark"])
	assert_array(_turn(pranked)).contains(["wg.battle.no_effect.wild"])
	assert_object(_foe(pranked).effect(&"torment")).is_null()


# --- Imprison ------------------------------------------------------------------


func test_imprison_seals_its_user_s_moves_from_its_foes() -> void:
	var battle := _battle([_mon([&"imprison", &"jab"])], [_mon([&"jab", &"tackle"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.imprison"])
	assert_object(own.effect(&"imprison")).is_not_null()
	assert_array(battle.usable_moves(foe)).is_equal([1])
	assert_array(battle.usable_moves(own)).is_equal([0, 1])


func test_a_move_sealed_used_anyway_is_stopped() -> void:
	var battle := _battle([_mon([&"imprison", &"jab"])], [_mon([&"jab"])])
	var own := _own(battle)
	var foe := _foe(battle)
	own.add_effect(ImprisonMark.new())
	battle.use_move(foe, _move(&"jab"), 0, 0, 0)
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.imprison.refused.wild"])
	assert_str(String(battle.events[0].values["move"])).is_equal("Jab")
	assert_int(foe.moves[0].pp).is_equal(10)
	assert_bool(foe.last_used()["success"]).is_false()
	battle.events.clear()
	battle.use_move(foe, battle.struggle(), -1, 0, 0)
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.imprison.refused.wild"])


func test_imprison_fails_on_a_user_sealing_already() -> void:
	var battle := _battle([_mon([&"imprison"])], [_mon([&"jab"])])
	var own := _own(battle)
	var mark := ImprisonMark.new()
	own.add_effect(mark)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.imprison"])
	assert_bool(own.last_used()["success"]).is_false()
	assert_int(own.effects.size()).is_equal(1)


func test_imprison_spares_its_holder_its_allies_and_ends_as_it_leaves() -> void:
	var battle := _world.battle(
		[_mon([&"imprison", &"jab"]), _mon([&"jab"]), _mon([&"jab"])],
		[_mon([&"jab"]), _mon([&"jab"])]
	)
	battle.setup.double = true
	battle.start()
	var own := _own(battle)
	var partner: WgBattler = battle.sides[0][1]
	var foe := _foe(battle)
	var mark := ImprisonMark.new()
	own.add_effect(mark)
	assert_bool(mark.seals(battle, foe, _move(&"jab"))).is_true()
	assert_bool(mark.seals(battle, foe, battle.struggle())).is_false()
	assert_bool(mark.seals(battle, foe, _move(&"tackle"))).is_false()
	assert_bool(mark.seals(battle, own, _move(&"jab"))).is_false()
	assert_bool(mark.seals(battle, partner, _move(&"jab"))).is_false()
	assert_array(battle.usable_moves(partner)).is_equal([0])
	assert_array(battle.usable_moves(foe)).is_empty()
	battle.choose(WgBattleChoice.switch_to(2))
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.play_turn()
	assert_array(battle.usable_moves(foe)).is_equal([0])
