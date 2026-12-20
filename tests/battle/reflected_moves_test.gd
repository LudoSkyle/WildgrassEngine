extends GdUnitTestSuite

# Moves stolen or sent back (design 41, batch 20): Snatch, Magic Coat; a
# move sent back played by its target on its user.

const World := preload("res://tests/support/battle_world.gd")
const SnatchMark := preload("res://addons/wildgrass/battle/effects/snatch.gd")
const MagicCoatMark := preload("res://addons/wildgrass/battle/effects/magic_coat.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var steal := {"effect": &"snatch", "accuracy": 0, "target": &"user", "priority": 4}
	_world._move(&"snatch", &"dark", status, 0, steal)
	var coat := {"effect": &"magic_coat", "accuracy": 0, "target": &"user", "priority": 4}
	_world._move(&"magic_coat", &"psychic", status, 0, coat)
	var sharpen := {"effect": &"stat", "accuracy": 0, "target": &"user"}
	sharpen["flags"] = [&"snatchable"]
	sharpen["stat_changes"] = [{"stat": &"attack", "stages": 1}]
	_world._move(&"sharpen", &"normal", status, 0, sharpen)
	var leer := {"effect": &"stat", "flags": [&"reflectable", &"protectable"]}
	leer["stat_changes"] = [{"stat": &"defense", "stages": -1}]
	_world._move(&"leer", &"normal", status, 0, leer)
	var quick := leer.merged({"priority": 5}, true)
	_world._move(&"quick_leer", &"normal", status, 0, quick)
	_world._move(&"wild_leer", &"normal", status, 0, leer.merged({"accuracy": 1}, true))
	var seal := {"effect": &"imprison", "accuracy": 0, "target": &"user"}
	seal["flags"] = [&"snatchable"]
	_world._move(&"imprison", &"psychic", status, 0, seal)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, more := {}) -> WgPokemon:
	return _world.make(&"plainmon", known, 50, more)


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


## A turn, the player's first Pokémon using its move in `slot`: the keys
## said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return World.keys(events)


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	for id: StringName in [&"snatch", &"magic_coat"]:
		var move := WgMove.new()
		move.effect = id
		var made := _world.battles.procedure_for(move)
		assert_object(made.get_script()).is_same(MoreProcedures.PROCEDURES[id])


# --- Snatch --------------------------------------------------------------------


func test_snatch_steals_a_foe_s_move_flagged_so() -> void:
	var battle := _battle([_mon([&"snatch"])], [_mon([&"sharpen"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.snatch", "wg.battle.snatched.at_wild"])
	assert_int(own.stages[&"attack"]).is_equal(1)
	assert_int(foe.stages[&"attack"]).is_equal(0)
	assert_int(foe.moves[0].pp).is_equal(9)
	assert_str(String((foe.last_used()["move"] as WgMove).id)).is_equal("sharpen")
	assert_object(own.effect(&"snatch")).is_null()


func test_snatch_waits_this_turn_only() -> void:
	var battle := _battle([_mon([&"snatch"])], [_mon([&"splash"])])
	var own := _own(battle)
	_turn(battle)
	assert_object(own.effect(&"snatch")).is_null()
	assert_object(_foe(battle).effect(&"snatched")).is_null()


func test_snatch_fails_from_a_user_waiting_already() -> void:
	var battle := _battle([_mon([&"snatch"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.add_effect(SnatchMark.new())
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.snatch"])
	assert_bool(own.last_used()["success"]).is_false()


func test_the_stolen_move_is_played_by_its_thief() -> void:
	var battle := _battle([_mon([&"snatch"])], [_mon([&"imprison"])])
	_turn(battle)
	assert_object(_own(battle).effect(&"imprison")).is_not_null()
	assert_object(_foe(battle).effect(&"imprison")).is_null()


func test_the_fastest_other_one_waiting_steals_an_ally_s_move_too() -> void:
	var battle := _world.battle(
		[_mon([&"sharpen"]), _mon([&"splash"])], [_mon([&"splash"]), _mon([&"splash"])]
	)
	battle.setup.double = true
	battle.start()
	var own := _own(battle)
	var partner: WgBattler = battle.sides[0][1]
	var foe := _foe(battle)
	var sharpen := _move(&"sharpen")
	own.add_effect(SnatchMark.new())
	assert_object(BattleField.snatcher(battle, own, sharpen)).is_null()
	assert_object(own.effect(&"snatch")).is_not_null()
	foe.add_effect(SnatchMark.new())
	partner.add_effect(SnatchMark.new())
	partner.stages[&"speed"] = 6
	assert_object(BattleField.snatcher(battle, own, _move(&"splash"))).is_null()
	assert_object(BattleField.snatcher(battle, own, sharpen)).is_same(partner)
	assert_object(partner.effect(&"snatch")).is_null()
	assert_object(own.effect(&"snatched")).is_not_null()
	assert_object(BattleField.snatcher(battle, own, sharpen)).is_same(foe)
	assert_object(BattleField.snatcher(battle, own, sharpen)).is_null()


# --- Magic Coat ----------------------------------------------------------------


func test_magic_coat_sends_a_status_move_back_unsaid() -> void:
	var battle := _battle([_mon([&"magic_coat"])], [_mon([&"leer"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.magic_coat"])
	assert_int(own.stages[&"defense"]).is_equal(0)
	assert_int(foe.stages[&"defense"]).is_equal(-1)
	assert_int(foe.moves[0].pp).is_equal(9)
	assert_bool(foe.last_used()["success"]).is_true()


func test_magic_coat_fails_from_a_user_acting_last() -> void:
	var battle := _battle([_mon([&"magic_coat"])], [_mon([&"quick_leer"])])
	var own := _own(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_object(own.effect(&"magic_coat")).is_null()
	assert_int(own.stages[&"defense"]).is_equal(-1)


func test_magic_coat_lasts_the_turn() -> void:
	var battle := _battle([_mon([&"magic_coat", &"splash"])], [_mon([&"splash"])])
	_turn(battle)
	assert_object(_own(battle).effect(&"magic_coat")).is_null()


func test_a_mold_breaker_goes_past_magic_coat_as_the_reference() -> void:
	var foe := _mon([&"leer"], {"ability": &"mold_breaker"})
	var battle := _battle([_mon([&"magic_coat"])], [foe])
	_turn(battle)
	assert_int(_own(battle).stages[&"defense"]).is_equal(-1)
	assert_int(_foe(battle).stages[&"defense"]).is_equal(0)


func test_a_holder_immune_or_missed_sends_nothing_back() -> void:
	var foe := _mon([&"leer"], {"ability": &"prankster"})
	var battle := _battle([_mon([&"magic_coat"])], [foe])
	_own(battle).set_types([&"dark"])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.no_effect"])
	assert_int(_foe(battle).stages[&"defense"]).is_equal(0)
	var missed := _battle([_mon([&"magic_coat"])], [_mon([&"wild_leer"])])
	_turn(missed)
	assert_int(_own(missed).stages[&"defense"]).is_equal(0)
	assert_int(_foe(missed).stages[&"defense"]).is_equal(0)


func test_spikes_sent_back_land_on_their_user_s_side() -> void:
	var battle := _battle([_mon([&"magic_coat"])], [_mon([&"spikes"])])
	_turn(battle)
	assert_object(BattleStatuses.side_effect(battle, 1, &"spikes")).is_not_null()
	assert_object(BattleStatuses.side_effect(battle, 0, &"spikes")).is_null()


func test_a_move_sent_back_is_not_sent_again() -> void:
	var battle := _battle([_mon([&"magic_coat"])], [_mon([&"leer"])])
	_foe(battle).add_effect(MagicCoatMark.new())
	_turn(battle)
	assert_int(_own(battle).stages[&"defense"]).is_equal(0)
	assert_int(_foe(battle).stages[&"defense"]).is_equal(-1)


func test_only_a_status_move_flagged_so_is_sent_back() -> void:
	var battle := _battle([_mon([&"magic_coat"])], [_mon([&"growl"])])
	var own := _own(battle)
	var foe := _foe(battle)
	_turn(battle)
	assert_int(own.stages[&"attack"]).is_equal(-1)
	own.add_effect(MagicCoatMark.new())
	var targets: Array[WgBattler] = [own, foe]
	var reflected := BattleField.reflectors(battle, foe, _move(&"leer"), targets)
	assert_array(reflected).contains_exactly([own])
	assert_array(BattleField.reflectors(battle, own, _move(&"leer"), targets)).is_empty()
	var blow := _move(&"jab").duplicate() as WgMove
	blow.flags.append(&"reflectable")
	assert_array(BattleField.reflectors(battle, foe, blow, targets)).is_empty()
	var coat := own.effect(&"magic_coat")
	assert_bool(coat.on_move_reflection(battle, own, foe, _move(&"leer"))).is_false()


func test_the_thief_s_own_abilities_play_the_stolen_move() -> void:
	var own := _mon([&"snatch"], {"ability": &"protean"})
	var battle := _battle([own], [_mon([&"sharpen"])])
	_own(battle).set_types([&"water"])
	_turn(battle)
	assert_array(_own(battle).types).is_equal([&"normal"])


func test_every_hazard_sent_back_lands_on_its_user_s_side() -> void:
	for id: StringName in [&"spikes", &"toxic_spikes", &"stealth_rock", &"sticky_web"]:
		var battle := _battle([_mon([&"magic_coat"])], [_mon([id])])
		_turn(battle)
		assert_object(BattleStatuses.side_effect(battle, 1, id)).is_not_null()
		assert_object(BattleStatuses.side_effect(battle, 0, id)).is_null()


func test_a_move_sent_back_is_played_by_its_holder() -> void:
	var foe := _mon([&"leer"], {"ability": &"clear_body"})
	var battle := _battle([_mon([&"magic_coat"])], [foe])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.stats_not_lowered.wild"])
	assert_int(_foe(battle).stages[&"defense"]).is_equal(0)


func test_a_holder_sends_a_move_back_once_whatever_its_effects() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"leer"])])
	_own(battle).add_effect(MagicCoatMark.new())
	_own(battle).add_effect(MagicCoatMark.new())
	_turn(battle)
	assert_int(_foe(battle).stages[&"defense"]).is_equal(-1)


func test_magic_coat_fails_as_any_move_its_user_may_not_use() -> void:
	var battle := _battle([_mon([&"magic_coat"])], [_mon([&"leer"])])
	battle.config.one_species_moves["magic_coat"] = "nomon"
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.magic_coat"])
	assert_int(_own(battle).stages[&"defense"]).is_equal(-1)
