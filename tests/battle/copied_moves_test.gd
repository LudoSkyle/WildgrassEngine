extends GdUnitTestSuite

# A slot of a move last used changed or drained (design 41, batch 18):
# Mimic, Sketch, Spite, Grudge.

const World := preload("res://tests/support/battle_world.gd")
const Mimic := preload("res://addons/wildgrass/battle/procedures/mimic.gd")
const Sketch := preload("res://addons/wildgrass/battle/procedures/sketch.gd")
const Spite := preload("res://addons/wildgrass/battle/procedures/spite.gd")
const Grudge := preload("res://addons/wildgrass/battle/effects/grudge.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var copy := {"effect": &"mimic", "accuracy": 0, "flags": [&"protectable"]}
	_world._move(&"mimic", &"normal", status, 0, copy)
	_world._move(&"sketch", &"normal", status, 0, {"effect": &"sketch", "accuracy": 0, "pp": 1})
	_world._move(&"spite", &"ghost", status, 0, {"effect": &"spite", "flags": [&"protectable"]})
	var grudge := {"effect": &"grudge", "accuracy": 0, "target": &"user", "pp": 5}
	_world._move(&"grudge", &"ghost", status, 0, grudge)
	_world._move(&"chatter", &"flying", WgMove.Category.SPECIAL, 65)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A plainmon knowing `known`.
func _mon(known: Array) -> WgPokemon:
	return _world.make(&"plainmon", known, 50)


## A wild battle started, no critical hit: the player's `own` against a
## plainmon knowing `foe_known`, the player's first one faster unless
## `faster` is false.
func _battle(own: Array, foe_known: Array, faster := true) -> WgBattle:
	var battle := _world.battle(own, [_mon(foe_known)])
	battle.config.critical_rates.assign([0])
	battle.config.calling = WgCallingConfig.new()
	battle.start()
	battle.events.clear()
	(battle.sides[0][0] as WgBattler).stages[&"speed"] = 6 if faster else -6
	return battle


## A turn, the player's first Pokémon using its move in `slot`: the events.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## The values of the message `key` said; empty if none.
func _values(events: Array[WgBattleEvent], key: String) -> Dictionary:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event.values
	return {}


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	for id: StringName in [&"mimic", &"sketch", &"spite", &"grudge"]:
		var move := WgMove.new()
		move.effect = id
		var made := _world.battles.procedure_for(move)
		assert_object(made.get_script()).is_same(MoreProcedures.PROCEDURES[id])


# --- Mimic ---------------------------------------------------------------------


func test_mimic_takes_the_target_s_last_move_with_five_pp() -> void:
	var battle := _battle([_mon([&"mimic", &"tackle"])], [&"jab"], false)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_str(String(own.moves[0].move)).is_equal("jab")
	assert_int(own.moves[0].pp).is_equal(Mimic.PP)
	assert_int(own.moves[0].max_pp).is_equal(Mimic.PP)
	var values := _values(events, "wg.battle.mimic")
	assert_str(String(values["move"])).is_equal("Jab")
	var lost := foe.max_hp - foe.hp
	_turn(battle)
	assert_int(foe.max_hp - foe.hp).is_greater(lost)
	assert_int(own.moves[0].pp).is_equal(Mimic.PP - 1)


func test_mimic_gives_its_slot_back_as_its_user_leaves_and_keeps_its_pp() -> void:
	var battle := _battle([_mon([&"mimic"]), _mon([&"tackle"])], [&"jab"], false)
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	battle.write_back_party()
	assert_int(own.pokemon.moves[0].pp).is_equal(9)
	assert_int(own.pokemon.moves.size()).is_equal(1)
	assert_int(own.moves.size()).is_equal(1)
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_str(String(own.moves[0].move)).is_equal("mimic")
	assert_int(own.moves[0].pp).is_equal(9)


func test_mimic_fails_on_a_target_that_tried_nothing_or_a_move_left_out() -> void:
	var first := _battle([_mon([&"mimic"])], [&"jab"])
	assert_array(World.keys(_turn(first))).contains(["wg.battle.failed"])
	assert_bool((first.sides[0][0] as WgBattler).last_used()["success"]).is_false()
	assert_str(String((first.sides[0][0] as WgBattler).moves[0].move)).is_equal("mimic")
	var left_out := _battle([_mon([&"mimic"])], [&"jab"], false)
	left_out.config.calling.mimic_excluded.append("jab")
	assert_array(World.keys(_turn(left_out))).contains(["wg.battle.failed"])
	assert_str(String((left_out.sides[0][0] as WgBattler).moves[0].move)).is_equal("mimic")


func test_mimic_called_by_another_changes_no_slot() -> void:
	var battle := _battle([_mon([&"tackle"])], [&"jab"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.remember(_move(&"jab"), 1, true)
	var targets: Array[WgBattler] = [foe]
	assert_bool(Mimic.new().deal_effect(battle, own, _move(&"mimic"), targets)).is_true()
	assert_str(String(own.moves[0].move)).is_equal("tackle")
	var none: Array[WgBattler] = []
	var nothing: Array[String] = []
	assert_object(Mimic.copied_move(none, nothing)).is_null()


func test_unmimic_without_a_copy_changes_nothing() -> void:
	var battle := _battle([_mon([&"mimic"])], [&"jab"])
	var own: WgBattler = battle.sides[0][0]
	own.unmimic()
	assert_str(String(own.moves[0].move)).is_equal("mimic")
	own.mimic(0, WgMoveSlot.of(&"jab", Mimic.PP))
	own.unmimic()
	own.moves[0] = WgMoveSlot.of(&"tackle", 5)
	own.unmimic()
	assert_str(String(own.moves[0].move)).is_equal("tackle")


# --- Sketch --------------------------------------------------------------------


func test_sketch_takes_the_target_s_last_move_for_good() -> void:
	var battle := _battle([_mon([&"tackle", &"sketch"])], [&"jab"], false)
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle, 1)
	assert_str(String(own.moves[1].move)).is_equal("jab")
	assert_int(own.moves[1].pp).is_equal(10)
	assert_int(own.moves[1].max_pp).is_equal(10)
	assert_str(String(own.pokemon.moves[1].move)).is_equal("jab")
	assert_str(String(own.pokemon.moves[0].move)).is_equal("tackle")
	assert_object(own.pokemon.moves[1]).is_not_same(own.moves[1])
	assert_str(String(_values(events, "wg.battle.sketch")["move"])).is_equal("Jab")


func test_sketch_writes_only_the_slot_it_took_the_place_of() -> void:
	var battle := _battle([_mon([&"sketch"])], [&"jab"], false)
	var own: WgBattler = battle.sides[0][0]
	own.pokemon.moves.append(WgMoveSlot.of(&"sketch", 1))
	_turn(battle)
	assert_str(String(own.pokemon.moves[0].move)).is_equal("jab")
	assert_str(String(own.pokemon.moves[1].move)).is_equal("sketch")


func test_sketch_fails_on_chatter_and_struggle_as_the_main_games() -> void:
	assert_array(WgCallingConfig.new().sketch_excluded).contains(["chatter", "struggle"])
	var battle := _battle([_mon([&"sketch"])], [&"chatter"], false)
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	assert_str(String((battle.sides[0][0] as WgBattler).moves[0].move)).is_equal("sketch")
	var open := _battle([_mon([&"sketch"])], [&"chatter"], false)
	open.config.calling.sketch_excluded.clear()
	_turn(open)
	assert_str(String((open.sides[0][0] as WgBattler).moves[0].move)).is_equal("chatter")


func test_sketch_fails_on_a_target_that_tried_nothing() -> void:
	var battle := _battle([_mon([&"sketch"])], [&"jab"])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])


func test_sketch_fails_from_a_user_transformed_or_not_knowing_it() -> void:
	var battle := _battle([_mon([&"sketch"])], [&"jab", &"sketch"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var sketch := Sketch.new()
	assert_bool(sketch.usable(battle, own, _move(&"sketch"))).is_true()
	own.transform_into(foe)
	assert_bool(sketch.usable(battle, own, _move(&"sketch"))).is_false()
	foe.moves.remove_at(1)
	assert_bool(sketch.usable(battle, foe, _move(&"sketch"))).is_false()
	battle.config.one_species_moves["sketch"] = "flamon"
	own.untransform()
	assert_bool(sketch.usable(battle, own, _move(&"sketch"))).is_false()


# --- Spite ---------------------------------------------------------------------


func test_spite_cuts_four_pp_from_the_target_s_last_move() -> void:
	var battle := _battle([_mon([&"spite"])], [&"tackle", &"jab"], false)
	var foe: WgBattler = battle.sides[1][0]
	foe.moves[0].pp = 0
	var events := _turn(battle)
	assert_int(foe.moves[1].pp).is_equal(10 - 1 - 4)
	assert_int(foe.moves[0].pp).is_equal(0)
	var values := _values(events, "wg.battle.spite.wild")
	assert_str(String(values["move"])).is_equal("Jab")
	assert_int(values["count"]).is_equal(4)


func test_spite_cuts_at_most_the_pp_left_as_the_config_says() -> void:
	var battle := _battle([_mon([&"spite"])], [&"jab"], false)
	var foe: WgBattler = battle.sides[1][0]
	foe.moves[0].pp = 3
	battle.config.spite_pp = 6
	var events := _turn(battle)
	assert_int(foe.moves[0].pp).is_equal(0)
	assert_int(_values(events, "wg.battle.spite.wild")["count"]).is_equal(2)
	var lighter := _battle([_mon([&"spite"])], [&"jab"], false)
	lighter.config.spite_pp = 2
	_turn(lighter)
	assert_int((lighter.sides[1][0] as WgBattler).moves[0].pp).is_equal(10 - 1 - 2)


func test_spite_fails_on_a_target_that_tried_nothing_or_without_pp_left() -> void:
	var fresh := _battle([_mon([&"spite"])], [&"jab"])
	assert_array(World.keys(_turn(fresh))).contains(["wg.battle.failed"])
	var drained := _battle([_mon([&"spite"])], [&"jab"], false)
	var foe: WgBattler = drained.sides[1][0]
	foe.moves[0].pp = 1
	var keys := World.keys(_turn(drained))
	assert_array(keys).contains(["wg.battle.failed"])
	assert_array(keys).not_contains(["wg.battle.spite.wild"])
	assert_bool((drained.sides[0][0] as WgBattler).last_used()["success"]).is_false()


func test_spite_on_a_move_not_known_drains_the_first_slot_as_the_reference() -> void:
	var battle := _battle([_mon([&"spite"])], [&"jab", &"tackle"])
	var foe: WgBattler = battle.sides[1][0]
	assert_object(Spite.drained_slot(foe)).is_null()
	foe.remember(_move(&"growl"), 0, true, true)
	assert_object(Spite.drained_slot(foe)).is_same(foe.moves[0])
	foe.remember(_move(&"tackle"), 0, true)
	assert_object(Spite.drained_slot(foe)).is_same(foe.moves[1])
	foe.moves[1] = WgMoveSlot.of(&"jab", 10)
	foe.remember(_move(&"jab"), 0, true)
	assert_object(Spite.drained_slot(foe)).is_same(foe.moves[0])
	foe.moves.clear()
	assert_object(Spite.drained_slot(foe)).is_null()


# --- Grudge --------------------------------------------------------------------


func test_grudge_drains_the_move_that_knocks_its_user_out() -> void:
	var battle := _battle([_mon([&"grudge"]), _mon([&"tackle"])], [&"jab"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.grudge"])
	own.hp = 1
	foe.moves[0].pp = 8
	battle.events.clear()
	foe.stages[&"speed"] = 6
	own.stages[&"speed"] = -6
	keys = World.keys(_turn(battle))
	assert_bool(own.is_alive()).is_false()
	assert_int(foe.moves[0].pp).is_equal(0)
	assert_array(keys).contains(["wg.battle.grudge.taken.wild"])


func test_grudge_ends_as_its_user_tries_a_move() -> void:
	var battle := _battle([_mon([&"grudge", &"splash"]), _mon([&"tackle"])], [&"jab"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	_turn(battle, 1)
	own.hp = 1
	own.stages[&"speed"] = -6
	foe.stages[&"speed"] = 6
	foe.moves[0].pp = 8
	_turn(battle, 1)
	assert_bool(own.is_alive()).is_false()
	assert_int(foe.moves[0].pp).is_equal(7)


func test_grudge_s_holder_fainting_otherwise_drains_nothing() -> void:
	var battle := _battle([_mon([&"grudge"]), _mon([&"tackle"])], [&"jab"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var grudge := Grudge.new()
	own.add_effect(grudge)
	foe.hp = 0
	foe.take_damage(battle.turn, 10, own, _move(&"tackle"))
	grudge.on_battler_fainted(battle, foe)
	assert_object(own.effect(&"after_faint")).is_null()
	grudge.on_battler_fainted(battle, own)
	assert_object(foe.effect(&"after_faint")).is_null()


func test_grudge_s_drain_says_it_and_drains_the_first_slot_of_its_move() -> void:
	var battle := _battle([_mon([&"tackle"])], [&"jab"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.moves.append(WgMoveSlot.of(&"jab", 10))
	Grudge.Drain.new(own).act(battle, own, foe, _move(&"tackle"))
	assert_int(foe.moves[0].pp).is_equal(10)
	Grudge.Drain.new(own).act(battle, own, foe, _move(&"jab"))
	assert_int(foe.moves[0].pp).is_equal(0)
	assert_int(foe.moves[1].pp).is_equal(10)
	assert_array(World.keys(battle.events)).contains(["wg.battle.grudge.taken.wild"])
