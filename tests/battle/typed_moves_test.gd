extends GdUnitTestSuite

# Types set outright (design 41, batch 21): Camouflage, Soak, Conversion,
# Conversion 2, Reflect Type.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const ConversionTwo := preload("res://addons/wildgrass/battle/procedures/conversion_2.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")

var _world: World
var _said: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var own := {"accuracy": 0, "target": &"user"}
	_world._move(&"camouflage", &"normal", status, 0, own.merged({"effect": &"camouflage"}))
	_world._move(&"conversion", &"normal", status, 0, own.merged({"effect": &"conversion"}))
	_world._move(&"conversion_2", &"normal", status, 0, {"effect": &"conversion2", "accuracy": 0})
	var copy := {"effect": &"reflect_type", "accuracy": 0, "flags": [&"protectable"]}
	_world._move(&"reflect_type", &"normal", status, 0, copy)
	var soak := {"effect": &"change_type", "flags": [&"protectable", &"reflectable"]}
	_world._move(&"soak", &"water", status, 0, soak)
	_world._move(&"magic_powder", &"psychic", status, 0, soak)
	_world._move(&"odd_powder", &"normal", status, 0, soak)
	_world._move(&"wyrm_breath", &"dragon", WgMove.Category.SPECIAL, 40)
	_world._move(&"blank", &"", WgMove.Category.PHYSICAL, 40)
	_world._move(&"struggle", &"normal", WgMove.Category.PHYSICAL, 50)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, species := &"plainmon", more := {}) -> WgPokemon:
	return _world.make(species, known, 50, more)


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
	_said = events
	return World.keys(events)


## The values of the first event said with `key`, by `battle` or in the
## last turn.
func _values(battle: WgBattle, key: String) -> Dictionary:
	for event in battle.events + _said:
		if event.key == key:
			return event.values
	return {}


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	for id: StringName in [&"camouflage", &"change_type", &"conversion", &"conversion2"]:
		var move := WgMove.new()
		move.effect = id
		var made := _world.battles.procedure_for(move)
		assert_object(made.get_script()).is_same(MoreProcedures.PROCEDURES[id])
	var copy := WgMove.new()
	copy.effect = &"reflect_type"
	var copying := _world.battles.procedure_for(copy)
	assert_object(copying.get_script()).is_same(MoreProcedures.PROCEDURES[&"reflect_type"])


# --- The type set --------------------------------------------------------------


func test_retype_sets_one_type_its_added_one_gone_or_kept_saying_so() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.add_type(&"ghost")
	_world.types.find(&"fire").name = "Fire"
	BattleField.retype(battle, own, &"fire")
	assert_array(own.types).is_equal([&"fire"])
	assert_dict(_values(battle, "wg.battle.type_changed")).is_equal(
		{"pokemon": own.name(), "type": "Fire"}
	)
	own.add_type(&"ghost")
	BattleField.retype(battle, own, &"water", true)
	assert_array(own.types).is_equal([&"water", &"ghost"])
	assert_str(String(own.added_type)).is_equal("ghost")
	BattleField.retype(battle, _foe(battle), &"")
	assert_array(_foe(battle).types).is_empty()
	assert_dict(_values(battle, "wg.battle.type_changed.wild")).is_equal(
		{"pokemon": _foe(battle).name(), "type": ""}
	)


# --- Camouflage ----------------------------------------------------------------


func test_camouflage_takes_the_place_s_type() -> void:
	var battle := _battle([_mon([&"camouflage"])], [_mon([&"splash"])])
	battle.setup.place = &"cave"
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.type_changed"])
	assert_array(_own(battle).types).is_equal([&"rock"])


func test_camouflage_reads_the_terrain_first_and_regular_ground_by_default() -> void:
	var battle := _battle([_mon([&"camouflage"])], [_mon([&"splash"])], false)
	_own(battle).set_types([&"fire"])
	_turn(battle)
	assert_array(_own(battle).types).is_equal([&"normal"])
	battle.setup.place = &"cave"
	battle.terrain = Terrain.new(&"electric_terrain", 5, battle)
	_turn(battle)
	assert_array(_own(battle).types).is_equal([&"electric"])


func test_camouflage_on_a_place_with_no_type_changes_nothing_unsaid() -> void:
	var battle := _battle([_mon([&"camouflage"])], [_mon([&"splash"])])
	battle.setup.place = &"nowhere"
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.type_changed"])
	assert_array(_own(battle).types).is_equal([&"normal"])


func test_camouflage_s_types_are_the_reference_s() -> void:
	var types := WgBattleConfig.new().camouflage_types
	assert_int(types.size()).is_equal(18)
	assert_str(types["grass"]).is_equal("grass")
	assert_str(types["ultra_space"]).is_equal("dragon")


# --- Soak ----------------------------------------------------------------------


func test_soak_makes_its_target_water_alone_till_it_leaves() -> void:
	var battle := _battle([_mon([&"soak"])], [_mon([&"splash"], &"crowmon")])
	var foe := _foe(battle)
	foe.add_type(&"ghost")
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.type_changed.wild"])
	assert_array(foe.types).is_equal([&"water"])
	assert_object(foe.effect(&"change_type")).is_not_null()


func test_soak_gives_each_move_its_type() -> void:
	var battle := _battle([_mon([&"magic_powder", &"odd_powder"])], [_mon([&"splash"])])
	_turn(battle)
	assert_array(_foe(battle).types).is_equal([&"psychic"])
	_foe(battle).effect(&"change_type").kill()
	_turn(battle, 1)
	assert_array(_foe(battle).types).is_empty()


func test_soak_fails_on_a_target_left_out() -> void:
	var water := _battle([_mon([&"soak"])], [_mon([&"splash"], &"aquamon")])
	assert_array(_turn(water)).contains(["wg.battle.failed"])
	var kept := _battle(
		[_mon([&"soak"])], [_mon([&"splash"], &"plainmon", {"ability": &"multitype"})]
	)
	assert_array(_turn(kept)).contains(["wg.battle.failed"])
	assert_array(_foe(kept).types).is_equal([&"normal"])
	var marked := _battle([_mon([&"soak"])], [_mon([&"splash"])])
	var mark := WgBattleEffect.new()
	mark.name = &"change_type"
	_foe(marked).add_effect(mark)
	assert_array(_turn(marked)).contains(["wg.battle.failed"])
	var doll := _battle([_mon([&"soak"])], [_mon([&"splash"])])
	_foe(doll).add_effect(Substitute.new(doll, _foe(doll)))
	assert_array(_turn(doll)).contains(["wg.battle.failed"])
	assert_array(_foe(doll).types).is_equal([&"normal"])


func test_soak_on_a_water_type_with_another_works() -> void:
	var battle := _battle([_mon([&"soak"])], [_mon([&"splash"], &"bushmon")])
	_turn(battle)
	assert_array(_foe(battle).types).is_equal([&"water"])


func test_soak_leaves_out_only_the_targets_left_out() -> void:
	var battle := _world.battle(
		[_mon([&"splash"]), _mon([&"splash"])], [_mon([&"splash"]), _mon([&"splash"], &"aquamon")]
	)
	battle.setup.double = true
	battle.start()
	var own := _own(battle)
	var targets: Array[WgBattler] = [battle.sides[1][0], battle.sides[1][1]]
	var procedure := _world.battles.procedure_for(_world.moves.find(&"soak"))
	procedure.deal_effect(battle, own, _world.moves.find(&"soak"), targets)
	assert_object(targets[0].effect(&"change_type")).is_not_null()
	assert_object(targets[1].effect(&"change_type")).is_null()


# --- Conversion ----------------------------------------------------------------


func test_conversion_takes_its_first_move_s_type_its_added_one_kept() -> void:
	var battle := _battle([_mon([&"ember", &"conversion"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.add_type(&"ghost")
	var said := _turn(battle, 1)
	assert_array(said).contains(["wg.battle.type_changed"])
	assert_array(own.types).is_equal([&"fire", &"ghost"])


func test_conversion_with_a_typeless_first_move_leaves_its_user_typeless() -> void:
	var battle := _battle([_mon([&"blank", &"conversion"])], [_mon([&"splash"])])
	_turn(battle, 1)
	assert_array(_own(battle).types).is_empty()


# --- Conversion 2 --------------------------------------------------------------


func test_conversion_2_takes_a_type_resisting_its_target_s_last_move() -> void:
	var battle := _battle([_mon([&"conversion_2"])], [_mon([&"thunder_shock"])], false)
	var own := _own(battle)
	own.add_type(&"fire")
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.type_changed"])
	assert_int(own.types.size()).is_equal(2)
	assert_bool(own.types[0] in [&"electric", &"ground"]).is_true()
	assert_str(String(own.added_type)).is_equal("fire")


func test_conversion_2_draws_among_every_resisting_type() -> void:
	var drawn := {}
	for seed in 12:
		var battle := _battle([_mon([&"conversion_2"])], [_mon([&"tackle"])], false)
		battle.random.seed = seed
		_turn(battle)
		drawn[_own(battle).types[0]] = true
	assert_array(drawn.keys()).contains_exactly_in_any_order([&"ghost", &"rock"])


func test_conversion_2_reads_the_target_that_moved_last() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	own.remember(_world.moves.find(&"thunder_shock"), 3, true)
	foe.remember(_world.moves.find(&"tackle"), 2, true)
	var targets: Array[WgBattler] = [foe, own]
	var procedure := _world.battles.procedure_for(_world.moves.find(&"conversion_2"))
	procedure.deal_effect(battle, foe, _world.moves.find(&"conversion_2"), targets)
	assert_bool(foe.types[0] in [&"electric", &"ground"]).is_true()
	own.history.clear()
	targets.assign([own, foe])
	procedure.deal_effect(battle, foe, _world.moves.find(&"conversion_2"), targets)
	assert_bool(foe.types[0] in [&"ghost", &"rock"]).is_true()
	own.remember(_world.moves.find(&"thunder_shock"), 3, true)
	foe.remember(_world.moves.find(&"struggle"), 4, true)
	targets.assign([foe, own])
	procedure.deal_effect(battle, foe, _world.moves.find(&"conversion_2"), targets)
	assert_bool(foe.types[0] in [&"electric", &"ground"]).is_true()


func test_conversion_2_fails_on_a_move_it_cannot_read() -> void:
	var none := _battle([_mon([&"conversion_2"])], [_mon([&"splash"])])
	assert_object(ConversionTwo._read(_foe(none))).is_null()
	assert_array(_turn(none)).contains(["wg.battle.failed"])
	_foe(none).history.clear()
	_foe(none).remember(_world.moves.find(&"struggle"), 1, true)
	assert_object(ConversionTwo._read(_foe(none))).is_null()
	_foe(none).remember(_world.moves.find(&"blank"), 1, true)
	assert_object(ConversionTwo._read(_foe(none))).is_null()
	_foe(none).remember(_world.moves.find(&"tackle"), 1, true)
	assert_object(ConversionTwo._read(_foe(none))).is_not_null()


func test_conversion_2_on_a_type_none_resists_changes_nothing() -> void:
	var battle := _battle([_mon([&"conversion_2"])], [_mon([&"wyrm_breath"])], false)
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.type_changed", "wg.battle.failed"])
	assert_array(_own(battle).types).is_equal([&"normal"])


# --- Reflect Type --------------------------------------------------------------


func test_reflect_type_copies_its_target_s_types_its_added_one_too() -> void:
	var battle := _battle([_mon([&"reflect_type"])], [_mon([&"splash"], &"crowmon")])
	var own := _own(battle)
	_foe(battle).add_type(&"ghost")
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.reflect_type.at_wild"])
	assert_array(own.types).is_equal([&"normal", &"flying", &"ghost"])
	assert_str(String(own.added_type)).is_equal("ghost")
	assert_dict(_values(battle, "wg.battle.reflect_type.at_wild")).is_equal(
		{"pokemon": own.name(), "target": _foe(battle).name()}
	)


func test_reflect_type_on_a_target_with_its_added_type_alone_gives_normal() -> void:
	var battle := _battle([_mon([&"reflect_type"])], [_mon([&"splash"])])
	_foe(battle).set_types([])
	_foe(battle).add_type(&"ghost")
	_own(battle).set_types([&"fire"])
	_turn(battle)
	assert_array(_own(battle).types).is_equal([&"normal", &"ghost"])


func test_reflect_type_changes_nothing_on_a_typeless_target_or_arceus() -> void:
	var battle := _battle([_mon([&"reflect_type"])], [_mon([&"splash"])])
	_own(battle).set_types([&"fire"])
	_foe(battle).set_types([])
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.reflect_type.at_wild", "wg.battle.failed"])
	assert_array(_own(battle).types).is_equal([&"fire"])
	_foe(battle).set_types([&"grass"])
	_foe(battle).pokemon.species = &"arceus"
	_turn(battle)
	assert_array(_own(battle).types).is_equal([&"fire"])
