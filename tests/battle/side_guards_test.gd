extends GdUnitTestSuite

# Guards on their user's side (design 41, batch 26): Tailwind, Lucky Chant,
# Mist and Crafty Shield.

const World := preload("res://tests/support/battle_world.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const SideGuards := preload("res://addons/wildgrass/battle/procedures/side_guards.gd")
const CraftyShield := preload("res://addons/wildgrass/battle/effects/crafty_shield.gd")
const Feint := preload("res://addons/wildgrass/battle/procedures/feint.gd")
const Tailwind := preload("res://addons/wildgrass/battle/effects/tailwind.gd")
const LuckyChant := preload("res://addons/wildgrass/battle/effects/lucky_chant.gd")

var _world: World
var _said: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	for move: Array in [
		[&"tailwind", &"flying", 0],
		[&"lucky_chant", &"normal", 0],
		[&"mist", &"ice", 0],
		[&"crafty_shield", &"fairy", 3],
	]:
		_world._move(
			move[0],
			move[1],
			status,
			0,
			{
				"accuracy": 0,
				"target": &"all_ally",
				"effect": move[0],
				"priority": move[2],
				"flags": [&"snatchable"]
			}
		)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array) -> WgPokemon:
	return _world.make(&"plainmon", known, 50)


## A wild battle started, no critical hit, its stages at 0: the player's
## `own` against `foe`, the player's first Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	_own(battle).set_basis(&"speed", 500)
	_foe(battle).set_basis(&"speed", 100)
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## A turn, the player using its move in `slot`: the keys said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	_said = events
	return World.keys(events)


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	for id: StringName in [&"tailwind", &"lucky_chant", &"mist", &"crafty_shield"]:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(SideGuards)
		assert_object(MoreProcedures.PROCEDURES[id]).is_same(SideGuards)


# --- Tailwind ------------------------------------------------------------------


func test_tailwind_doubles_its_side_s_speed_for_4_turns() -> void:
	var battle := _battle([_mon([&"tailwind", &"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_int(said.find("wg.battle.tailwind")).is_greater(said.find("wg.battle.used"))
	assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(1000)
	assert_int(BattleFormulas.stat_of(battle, own, &"attack")).is_equal(
		floori(own.basis(&"attack"))
	)
	assert_int(BattleFormulas.stat_of(battle, foe, &"speed")).is_equal(100)
	for turn in 2:
		assert_array(_turn(battle, 1)).not_contains(["wg.battle.tailwind.ended"])
	said = _turn(battle, 1)
	assert_int(said.count("wg.battle.tailwind.ended")).is_equal(1)
	assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(500)


func test_tailwind_on_already_fails() -> void:
	var battle := _battle([_mon([&"tailwind"])], [_mon([&"splash"])])
	_turn(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.tailwind"])
	assert_int(battle.side_effects[0].size()).is_equal(1)


func test_the_foe_s_guards_say_so_and_end_with_the_foe_s_words() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"tailwind"])])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.tailwind.foe"])
	assert_object(BattleStatuses.side_effect(battle, 1, &"tailwind")).is_not_null()
	for turn in 3:
		said = _turn(battle)
	assert_array(said).contains(["wg.battle.tailwind.ended.foe"])


func test_court_change_takes_tailwind_and_lucky_chant_across() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var tailwind := Tailwind.new(0)
	var lucky := LuckyChant.new(0)
	BattleStatuses.add_side_effect(battle, 0, tailwind)
	BattleStatuses.add_side_effect(battle, 0, lucky)
	var court := WgMove.new()
	court.effect = &"court_change"
	var targets: Array[WgBattler] = []
	battle.procedures.procedure_for(court).deal_effect(battle, own, court, targets)
	assert_int(BattleFormulas.stat_of(battle, foe, &"speed")).is_equal(200)
	assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(500)
	assert_bool(BattleFormulas.critical_prevented(battle, own, foe, _move(&"tackle"))).is_true()
	assert_bool(BattleFormulas.critical_prevented(battle, foe, own, _move(&"tackle"))).is_false()
	battle.events.clear()
	tailwind.on_delete(battle)
	lucky.on_delete(battle)
	assert_array(World.keys(battle.events)).is_equal(
		["wg.battle.tailwind.ended.foe", "wg.battle.lucky_chant.ended.foe"]
	)


# --- Lucky Chant ---------------------------------------------------------------


func test_lucky_chant_keeps_critical_hits_off_its_side_for_5_turns() -> void:
	var battle := _battle([_mon([&"lucky_chant", &"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var tackle := _move(&"tackle")
	assert_bool(BattleFormulas.critical_prevented(battle, foe, own, tackle)).is_false()
	var said := _turn(battle)
	assert_int(said.find("wg.battle.lucky_chant")).is_greater(said.find("wg.battle.used"))
	assert_bool(BattleFormulas.critical_prevented(battle, foe, own, tackle)).is_true()
	assert_bool(BattleFormulas.critical_prevented(battle, own, foe, tackle)).is_false()
	for turn in 3:
		assert_array(_turn(battle, 1)).not_contains(["wg.battle.lucky_chant.ended"])
	said = _turn(battle, 1)
	assert_int(said.count("wg.battle.lucky_chant.ended")).is_equal(1)
	assert_bool(BattleFormulas.critical_prevented(battle, foe, own, tackle)).is_false()


func test_lucky_chant_on_already_fails_saying_nothing() -> void:
	var battle := _battle([_mon([&"lucky_chant"])], [_mon([&"splash"])])
	_turn(battle)
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.lucky_chant"])
	assert_int(battle.side_effects[0].size()).is_equal(1)
	assert_bool(_own(battle).history[-1]["success"]).is_false()


# --- Mist ----------------------------------------------------------------------


func test_mist_keeps_its_side_s_stats_from_falling() -> void:
	var battle := _battle([_mon([&"mist"])], [_mon([&"growl"])])
	var own := _own(battle)
	var said := _turn(battle)
	assert_int(said.find("wg.battle.mist")).is_greater(said.find("wg.battle.used"))
	assert_array(said).contains(["wg.battle.mist.protected"])
	assert_int(own.stages[&"attack"]).is_equal(0)
	said = _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_int(battle.side_effects[0].size()).is_equal(1)


# --- Crafty Shield -------------------------------------------------------------


func test_crafty_shield_keeps_off_a_foe_s_status_move_for_the_turn() -> void:
	var battle := _battle([_mon([&"crafty_shield", &"splash"])], [_mon([&"growl"])])
	var own := _own(battle)
	var said := _turn(battle)
	assert_int(said.find("wg.battle.crafty_shield")).is_greater(said.find("wg.battle.used"))
	assert_array(said).contains(["wg.battle.crafty_shield.protected"])
	assert_int(own.stages[&"attack"]).is_equal(0)
	assert_object(own.effect(&"crafty_shield")).is_null()
	said = _turn(battle, 1)
	assert_array(said).not_contains(["wg.battle.crafty_shield.protected"])
	assert_int(own.stages[&"attack"]).is_equal(-1)


func test_crafty_shield_lets_through_its_holder_s_own_moves_curse_and_blows() -> void:
	var battle := _battle([_mon([&"swords_dance"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var shield := CraftyShield.new()
	own.add_effect(shield)
	(
		assert_bool(shield.on_move_prevention_target(battle, own, own, _move(&"swords_dance")))
		. is_false()
	)
	assert_bool(shield.on_move_prevention_target(battle, foe, own, _move(&"curse"))).is_false()
	assert_bool(shield.on_move_prevention_target(battle, foe, own, _move(&"tackle"))).is_false()
	assert_bool(shield.on_move_prevention_target(battle, foe, foe, _move(&"growl"))).is_false()
	assert_bool(shield.on_move_prevention_target(battle, own, foe, _move(&"growl"))).is_false()
	assert_array(battle.events).is_empty()
	assert_bool(shield.on_move_prevention_target(battle, foe, own, _move(&"growl"))).is_true()
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.crafty_shield.protected"])
	assert_dict(battle.events[0].values).is_equal({"pokemon": own.name()})


func test_feint_lifts_crafty_shield_its_power_raised() -> void:
	var battle := _battle([_mon([&"feint"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var feint := battle.procedures.procedure_for(_move(&"feint"))
	foe.add_effect(CraftyShield.new())
	foe.remember(_move(&"crafty_shield"), battle.turn, true)
	assert_bool(Feint.protected_this_turn(battle, foe)).is_true()
	assert_int(feint.power_of(battle, own, foe, _move(&"feint"))).is_equal(50)
	var targets: Array[WgBattler] = [foe]
	feint.deal_effect(battle, own, _move(&"feint"), targets)
	assert_object(foe.effect(&"crafty_shield")).is_null()
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.fell_for_feint.wild"])
	battle.events.clear()
	feint.deal_effect(battle, own, _move(&"feint"), targets)
	assert_array(battle.events).is_empty()
