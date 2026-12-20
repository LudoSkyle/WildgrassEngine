extends GdUnitTestSuite

# Effects on the field for turns (design 41, batch 25): Gravity, Trick
# Room, Wonder Room and Ion Deluge; refused or ended when on already.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const FieldRooms := preload("res://addons/wildgrass/battle/procedures/field_rooms.gd")
const Gravity := preload("res://addons/wildgrass/battle/effects/gravity.gd")
const MagnetRise := preload("res://addons/wildgrass/battle/effects/magnet_rise.gd")
const OutOfReach := preload("res://addons/wildgrass/battle/effects/out_of_reach.gd")
const ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")
const BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")
const TrickRoom := preload("res://addons/wildgrass/battle/effects/trick_room.gd")
const WonderRoom := preload("res://addons/wildgrass/battle/effects/wonder_room.gd")

var _world: World
var _said: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	for move: Array in [
		[&"gravity", &"psychic", 0],
		[&"trick_room", &"psychic", -7],
		[&"wonder_room", &"psychic", 0],
		[&"ion_deluge", &"electric", 1],
	]:
		_world._move(
			move[0],
			move[1],
			status,
			0,
			{"accuracy": 0, "target": &"all_pokemon", "effect": move[0], "priority": move[2]}
		)
	_world._move(&"rock_throw", &"rock", WgMove.Category.PHYSICAL, 50, {"accuracy": 60})
	_world._move(
		&"high_jump_kick", &"fighting", WgMove.Category.PHYSICAL, 130, {"flags": [&"gravity"]}
	)
	(_move(&"fly").flags as Array[StringName]).append(&"gravity")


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


## A turn, the player choosing `choice` (its first move): the keys said.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	_said = events
	return World.keys(events)


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## The battlers using a move in the last turn, in their order.
func _users() -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for event in _said:
		if event.key.begins_with("wg.battle.used"):
			found.append(event.battler)
	return found


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	for id: StringName in [&"gravity", &"trick_room", &"wonder_room", &"ion_deluge"]:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(FieldRooms)
		assert_object(MoreProcedures.PROCEDURES[id]).is_same(FieldRooms)


# --- Gravity -------------------------------------------------------------------


func test_gravity_grounds_and_ends_after_5_turns_with_its_words() -> void:
	var battle := _battle([_mon([&"gravity", &"splash"])], [_mon([&"splash"])])
	var said := _turn(battle)
	assert_int(said.find("wg.battle.gravity")).is_greater(said.find("wg.battle.used"))
	assert_bool(BattleField.has_gravity(battle)).is_true()
	var bird: WgBattler = _foe(battle)
	bird.types.assign([&"flying"])
	assert_bool(battle.is_grounded(bird)).is_true()
	for turn in 3:
		assert_array(_turn(battle, WgBattleChoice.use(1))).not_contains(["wg.battle.gravity.ended"])
	said = _turn(battle, WgBattleChoice.use(1))
	assert_int(said.count("wg.battle.gravity.ended")).is_equal(1)
	assert_object(BattleField.on_field(battle, &"gravity")).is_null()
	assert_bool(battle.is_grounded(bird)).is_false()


func test_gravity_used_while_on_fails() -> void:
	var battle := _battle([_mon([&"gravity"])], [_mon([&"splash"])])
	_turn(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.gravity"])
	assert_int(battle.field_effects.size()).is_equal(1)


func test_gravity_raises_accuracy_by_5_thirds() -> void:
	var battle := _battle([_mon([&"rock_throw"])], [_mon([&"splash"])])
	var move := _move(&"rock_throw")
	var procedure := _world.battles.procedure_for(move)
	assert_float(procedure.chance_of_hit(battle, _own(battle), _foe(battle), move)).is_equal(60.0)
	battle.field_effects.append(Gravity.new())
	assert_float(procedure.chance_of_hit(battle, _own(battle), _foe(battle), move)).is_equal_approx(
		100.0, 0.001
	)


func test_gravity_refuses_the_flagged_moves_chosen_or_used() -> void:
	var battle := _battle([_mon([&"high_jump_kick", &"tackle"])], [_mon([&"splash"])])
	var own := _own(battle)
	var kick := _move(&"high_jump_kick")
	assert_array(BattleField.move_refusal(battle, own, kick)).is_empty()
	battle.field_effects.append(Gravity.new())
	var refusal := BattleField.move_refusal(battle, own, kick)
	assert_array(World.keys(refusal)).is_equal(["wg.battle.gravity.refused"])
	assert_dict(refusal[0].values).is_equal({"pokemon": own.name(), "move": kick.name})
	assert_array(BattleField.move_refusal(battle, own, _move(&"tackle"))).is_empty()
	var targets: Array[WgBattler] = [_foe(battle)]
	assert_that(BattleField.prevention(battle, own, targets, kick)).is_equal(WgBattleEffect.PREVENT)
	assert_array(World.keys(battle.events)).contains(["wg.battle.gravity.refused"])
	var foe := _foe(battle)
	battle.events.clear()
	assert_that(BattleField.prevention(battle, foe, targets, kick)).is_equal(WgBattleEffect.PREVENT)
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.gravity.refused.wild"])


func test_gravity_ends_magnet_rise_and_brings_down_a_flying_battler() -> void:
	var battle := _battle([_mon([&"gravity"])], [_mon([&"fly"])])
	var own := _own(battle)
	var foe := _foe(battle)
	foe.set_basis(&"speed", 1000)
	own.add_effect(MagnetRise.new())
	var said := _turn(battle)
	assert_int(said.find("wg.battle.magnet_rise.ended")).is_greater(said.find("wg.battle.gravity"))
	assert_int(said.find("wg.battle.grounded.wild")).is_greater(said.find("wg.battle.gravity"))
	for effect_name: StringName in [&"magnet_rise", &"out_of_reach", &"forced_move"]:
		assert_object(own.effect(effect_name)).is_null()
		assert_object(foe.effect(effect_name)).is_null()


func test_gravity_brings_down_only_one_out_of_reach_by_a_flagged_move() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	own.add_effect(OutOfReach.new([], []))
	foe.add_effect(ForcedMove.new(_move(&"fly"), own, 2))
	Gravity.new().ground(battle)
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.gravity"])
	assert_object(own.effect(&"out_of_reach")).is_not_null()
	assert_object(foe.effect(&"forced_move")).is_not_null()


func test_gravity_leaves_one_gone_by_an_unflagged_move() -> void:
	var battle := _battle([_mon([&"gravity"])], [_mon([&"dig"])])
	var foe := _foe(battle)
	foe.set_basis(&"speed", 1000)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.gravity"])
	assert_array(said).not_contains(["wg.battle.grounded.wild"])
	assert_object(foe.effect(&"out_of_reach")).is_not_null()
	assert_object(foe.effect(&"forced_move")).is_not_null()


# --- Trick Room ----------------------------------------------------------------


func test_trick_room_lets_the_slower_move_first_for_5_turns() -> void:
	var battle := _battle([_mon([&"trick_room", &"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_int(said.find("wg.battle.trick_room")).is_greater(said.find("wg.battle.used"))
	var twisted := _said.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.trick_room"
	)
	assert_dict(twisted[0].values).is_equal({"pokemon": own.name()})
	_turn(battle, WgBattleChoice.use(1))
	assert_array(_users()).is_equal([foe, own])
	for turn in 2:
		_turn(battle, WgBattleChoice.use(1))
	said = _turn(battle, WgBattleChoice.use(1))
	assert_int(said.count("wg.battle.trick_room.ended")).is_equal(1)
	_turn(battle, WgBattleChoice.use(1))
	assert_array(_users()).is_equal([own, foe])


func test_trick_room_used_again_ends_with_its_words_only() -> void:
	var battle := _battle([_mon([&"trick_room"])], [_mon([&"splash"])])
	_turn(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.trick_room.ended"])
	assert_array(said).not_contains(["wg.battle.trick_room"])
	assert_array(battle.field_effects).is_empty()


func test_trick_room_keeps_the_speed_order_off_moves() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	battle.field_effects.append(TrickRoom.new())
	var moving := BattleOrder.action(battle, _own(battle), WgBattleChoice.use(0))
	assert_bool(moving["reversed"]).is_true()
	var switching := BattleOrder.action(battle, _own(battle), WgBattleChoice.switch_to(1))
	assert_bool(switching["reversed"]).is_false()
	var slow := switching.duplicate()
	slow["speed"] = 1
	assert_bool(BattleOrder.before(switching, slow)).is_true()
	# A move against a wild foe's running of the same priority: by speed.
	moving["speed"] = 10
	var running := moving.duplicate()
	running["reversed"] = false
	running["speed"] = 20
	assert_bool(BattleOrder.before(moving, running)).is_false()
	assert_bool(BattleOrder.before(running, moving)).is_true()


func test_a_field_effect_ended_is_not_on_the_field() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	assert_bool(BattleField.has_gravity(null)).is_false()
	var gravity := Gravity.new()
	battle.field_effects.append(gravity)
	assert_object(BattleField.on_field(battle, &"gravity")).is_same(gravity)
	assert_object(BattleField.on_field(battle, &"trick_room")).is_null()
	gravity.kill()
	assert_object(BattleField.on_field(battle, &"gravity")).is_null()
	assert_bool(BattleField.has_gravity(battle)).is_false()


# --- Wonder Room ---------------------------------------------------------------


func test_wonder_room_swaps_the_defences_of_those_on_the_field() -> void:
	var battle := _battle([_mon([&"wonder_room", &"splash"])], [_mon([&"splash"])])
	for battler: WgBattler in [_own(battle), _foe(battle)]:
		battler.set_basis(&"defense", 100)
		battler.set_basis(&"special_defense", 40)
	var said := _turn(battle)
	assert_int(said.find("wg.battle.wonder_room")).is_greater(said.find("wg.battle.used"))
	for battler: WgBattler in [_own(battle), _foe(battle)]:
		assert_int(battler.basis(&"defense")).is_equal(40)
		assert_int(battler.basis(&"special_defense")).is_equal(100)
	for turn in 3:
		_turn(battle, WgBattleChoice.use(1))
	said = _turn(battle, WgBattleChoice.use(1))
	assert_int(said.count("wg.battle.wonder_room.ended")).is_equal(1)
	for battler: WgBattler in [_own(battle), _foe(battle)]:
		assert_int(battler.basis(&"defense")).is_equal(100)
		assert_int(battler.basis(&"special_defense")).is_equal(40)


func test_wonder_room_used_again_swaps_back_with_its_words_only() -> void:
	var battle := _battle([_mon([&"wonder_room"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.set_basis(&"defense", 100)
	own.set_basis(&"special_defense", 40)
	_turn(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.wonder_room.ended"])
	assert_array(said).not_contains(["wg.battle.wonder_room"])
	assert_int(own.basis(&"defense")).is_equal(100)
	assert_array(battle.field_effects).is_empty()


func test_wonder_room_leaves_one_out_of_reach() -> void:
	var battle := _battle([_mon([&"wonder_room"])], [_mon([&"dig"])])
	var foe := _foe(battle)
	foe.set_basis(&"speed", 1000)
	foe.set_basis(&"defense", 100)
	foe.set_basis(&"special_defense", 40)
	_turn(battle)
	assert_int(foe.basis(&"defense")).is_equal(100)


func test_wonder_room_swaps_no_newcomer_nor_one_back_again() -> void:
	var battle := _battle(
		[_mon([&"wonder_room", &"splash"]), _mon([&"splash"])], [_mon([&"splash"])]
	)
	var first := _own(battle)
	var second: WgBattler = battle.sides[0][1]
	var defense := first.basis(&"defense")
	var special := first.basis(&"special_defense")
	first.set_basis(&"defense", 100)
	first.set_basis(&"special_defense", 40)
	second.set_basis(&"defense", 90)
	second.set_basis(&"special_defense", 30)
	_turn(battle)
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_int(second.basis(&"defense")).is_equal(90)
	assert_int(first.basis(&"defense")).is_equal(defense)
	first.set_basis(&"speed", 500)
	_turn(battle, WgBattleChoice.switch_to(0))
	assert_int(first.basis(&"special_defense")).is_equal(special)
	first.set_basis(&"defense", 70)
	first.set_basis(&"special_defense", 20)
	_turn(battle, WgBattleChoice.use(1))
	var said := _turn(battle, WgBattleChoice.use(1))
	assert_array(said).contains(["wg.battle.wonder_room.ended"])
	assert_int(first.basis(&"defense")).is_equal(70)
	assert_int(first.basis(&"special_defense")).is_equal(20)


func test_wonder_room_keeps_one_mega_evolving() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := _own(battle)
	own.set_basis(&"defense", 100)
	own.set_basis(&"special_defense", 40)
	var swapped: Array[WgBattler] = [own]
	var room := WonderRoom.new(swapped)
	room.swap_all(battle)
	room.on_switch_event(battle, own, own)
	room.on_delete(battle)
	assert_int(own.basis(&"defense")).is_equal(100)
	assert_array(World.keys(battle.events)).is_equal(
		["wg.battle.wonder_room", "wg.battle.wonder_room.ended"]
	)


# --- Ion Deluge ----------------------------------------------------------------


func test_ion_deluge_turns_normal_moves_electric_this_turn_and_fails_while_on() -> void:
	var battle := _battle([_mon([&"ion_deluge"])], [_mon([&"splash"])])
	var said := _turn(battle)
	assert_int(said.find("wg.battle.ion_deluge")).is_greater(said.find("wg.battle.used"))
	assert_array(battle.field_effects).is_empty()
	battle.field_effects.append(
		preload("res://addons/wildgrass/battle/effects/ion_deluge.gd").new()
	)
	var targets: Array[WgBattler] = [_foe(battle)]
	var procedure := _world.battles.procedure_for(_move(&"ion_deluge"))
	assert_bool(procedure.proceed(battle, _own(battle), _move(&"ion_deluge"), targets)).is_false()
	assert_array(World.keys(battle.events)).contains(["wg.battle.failed"])
	assert_int(battle.field_effects.size()).is_equal(1)
