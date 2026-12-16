extends GdUnitTestSuite

# Taunt (design 39, batch 2): its target can't use a status move for three
# of its turns; refused in the menu, stopped when chosen before; Struggle
# when nothing is left.

const World := preload("res://tests/support/battle_world.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const Taunt := preload("res://addons/wildgrass/battle/effects/taunt.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(&"plainmon", moves, 50)


## A wild battle started, no critical hit; the player's Pokémon faster if
## `own_first`, else slower.
func _battle(own: Array, foe: Array, own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.start()
	_own(battle).stages[&"speed"] = 1 if own_first else -1
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## A turn, the player's choice made: what is said and shown.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return World.said(events)


# --- The taunt -----------------------------------------------------------------------


func test_taunt_keeps_its_target_from_its_status_moves_three_turns() -> void:
	var battle := _battle([_mon([&"taunt", &"splash"])], [_mon([&"tackle", &"splash"])])
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.taunt.fell.wild"])
	assert_array(battle.usable_moves(foe)).is_equal([0])
	for left in 3:
		var turn := said if left == 0 else _turn(battle, WgBattleChoice.use(1))
		assert_bool("wg.battle.taunt.ended.wild" in turn).is_equal(left == 2)
	assert_object(foe.effect(&"taunt")).is_null()
	assert_array(battle.usable_moves(foe)).is_equal([0, 1])


func test_on_one_that_acted_already_this_turn_it_lasts_a_turn_more_as_the_main_games() -> void:
	var battle := _battle([_mon([&"taunt", &"splash"])], [_mon([&"tackle"])], false)
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_int(said.find("wg.battle.used.wild")).is_less(said.find("wg.battle.taunt.fell.wild"))
	for left in 4:
		var turn := said if left == 0 else _turn(battle, WgBattleChoice.use(1))
		assert_bool("wg.battle.taunt.ended.wild" in turn).is_equal(left == 3)
	assert_object(foe.effect(&"taunt")).is_null()


func test_one_taunted_already_or_behind_a_doll() -> void:
	var battle := _battle([_mon([&"taunt"])], [_mon()])
	_turn(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.no_effect.wild"])
	assert_array(said).not_contains(["wg.battle.taunt.fell.wild"])
	var doll := _battle([_mon([&"taunt"])], [_mon()])
	_foe(doll).add_effect(Substitute.new(doll, _foe(doll)))
	assert_array(_turn(doll)).contains(["wg.battle.taunt.fell.wild"])


# --- Its status moves refused --------------------------------------------------------


func test_a_status_move_chosen_is_refused_with_its_words() -> void:
	var battle := _battle([_mon([&"splash", &"tackle"])], [_mon()])
	var own := _own(battle)
	own.add_effect(Taunt.new(3))
	assert_array(battle.usable_moves(own)).is_equal([1])
	var told := World.keys(battle.choose(WgBattleChoice.use(0)))
	assert_array(told).is_equal(["wg.battle.taunt.refused"])
	assert_bool(battle.has_chosen()).is_false()


func test_a_status_move_chosen_before_the_taunt_is_stopped_with_its_words() -> void:
	var battle := _battle([_mon([&"taunt"])], [_mon([&"splash"])])
	var said := _turn(battle)
	var fell := said.find("wg.battle.taunt.fell.wild")
	assert_array(said.slice(fell)).contains(["wg.battle.taunt.refused.wild"])
	assert_array(said.slice(fell)).not_contains(["wg.battle.used.wild"])


func test_taunted_with_only_status_moves_it_struggles() -> void:
	var battle := _battle([_mon([&"taunt", &"splash"])], [_mon([&"splash"])])
	var foe := _foe(battle)
	_turn(battle)
	assert_array(battle.usable_moves(foe)).is_empty()
	_turn(battle, WgBattleChoice.use(1))
	assert_object(foe.last_used().get("move")).is_same(battle.struggle())


func test_the_taunt_leaves_with_its_holder_unsaid() -> void:
	var battle := _battle([_mon([&"splash"]), _mon()], [_mon()])
	var own := _own(battle)
	own.add_effect(Taunt.new(3))
	var said := _turn(battle, WgBattleChoice.switch_to(1))
	assert_object(own.effect(&"taunt")).is_null()
	assert_array(said).not_contains(["wg.battle.taunt.ended"])


func test_a_taunted_pokemon_s_damaging_move_goes_on() -> void:
	var battle := _battle([_mon()], [_mon([&"tackle"])])
	var own := _own(battle)
	_foe(battle).add_effect(Taunt.new(3))
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.used.wild"])
	assert_array(said).not_contains(["wg.battle.taunt.refused.wild"])
	assert_int(own.hp).is_less(own.max_hp)
