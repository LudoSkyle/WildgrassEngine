extends GdUnitTestSuite

# Two Pokémon of a side changing places (feature 33): a triple's Shift, an
# end's Pokémon to the middle and the middle's to that end, ordered as a
# move of priority 0; both moving to the middle once one is left on each
# side, two places apart; Ally Switch.

const World := preload("res://tests/support/battle_world.gd")
const BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")
const BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var cheer := WgMove.new()
	cheer.id = &"cheer"
	cheer.name = "Cheer"
	cheer.type = &"normal"
	cheer.category = WgMove.Category.STATUS
	cheer.target = &"adjacent_ally"
	_world.moves.register(cheer)
	var ally_switch := WgMove.new()
	ally_switch.id = &"ally_switch"
	ally_switch.name = "Ally Switch"
	ally_switch.type = &"psychic"
	ally_switch.category = WgMove.Category.STATUS
	ally_switch.priority = 2
	ally_switch.target = &"user"
	ally_switch.effect = &"ally_switch"
	ally_switch.pp = 15
	_world.moves.register(ally_switch)
	var blast := WgMove.new()
	blast.id = &"blast"
	blast.name = "Blast"
	blast.type = &"normal"
	blast.category = WgMove.Category.SPECIAL
	blast.power = 40
	blast.pp = 10
	blast.target = &"all_foe"
	_world.moves.register(blast)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _team(species: Array, known: Array = [&"splash"], level := 50) -> Array:
	var made := []
	for id: StringName in species:
		made.append(_world.make(id, known, level))
	return made


## A wild triple, started: `own` against `foe`.
func _triple(own: Array, foe: Array, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed)
	battle.setup.triple = true
	battle.start()
	return battle


## Plainmon, Leafmon, Birdmon against Flamon, Aquamon, Icemon.
func _started() -> WgBattle:
	return _triple(
		_team([&"plainmon", &"leafmon", &"birdmon"]), _team([&"flamon", &"aquamon", &"icemon"])
	)


static func _at(battle: WgBattle, side: int) -> Array[String]:
	var found: Array[String] = []
	for position in battle.places():
		var battler := battle.active(side, position)
		found.append(String(battler.pokemon.species) if battler != null else "")
	return found


func test_an_end_shifts_to_the_middle_and_the_middle_to_that_end() -> void:
	var battle := _started()
	battle.choose(WgBattleChoice.shift())
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	assert_array(_at(battle, 0)).is_equal(["leafmon", "plainmon", "birdmon"])
	var said := World.said(events)
	assert_array(said).contains(["wg.battle.shift", "swap plainmon"])
	var message: WgBattleEvent = events[said.find("wg.battle.shift")]
	assert_dict(message.values).is_equal({"pokemon": "Plainmon"})
	var swap: WgBattleEvent = events[said.find("swap plainmon")]
	assert_object(swap.what).is_equal(&"shift")
	assert_object(swap.values["other"]).is_same(battle.active(0, 0))
	# The far end too, back from the other side of the middle.
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.shift())
	battle.play_turn()
	assert_array(_at(battle, 0)).is_equal(["leafmon", "birdmon", "plainmon"])


func test_both_have_just_shifted_until_the_turn_s_end() -> void:
	var battle := _started()
	var plainmon := battle.active(0, 0)
	var leafmon := battle.active(0, 1)
	BattleShift.shift(battle, plainmon)
	assert_bool(plainmon.shifted).is_true()
	assert_bool(leafmon.shifted).is_true()
	assert_bool(battle.active(0, 2).shifted).is_false()
	BattleShift.end_turn(battle, false)
	assert_bool(plainmon.shifted).is_false()
	assert_bool(leafmon.shifted).is_false()


func test_a_foe_s_shift_and_a_wild_one_s_is_the_opposing_one_s() -> void:
	var battle := _started()
	var flamon := battle.active(1, 0)
	BattleShift.shift(battle, flamon)
	assert_array(_at(battle, 1)).is_equal(["aquamon", "flamon", "icemon"])
	var said := World.said(battle.events)
	var message: WgBattleEvent = battle.events[said.rfind("wg.battle.shift.foe")]
	assert_str(message.key).is_equal("wg.battle.shift.foe")
	assert_dict(message.values).is_equal({"pokemon": "Flamon"})


func test_only_an_end_of_a_triple_not_held_may_shift() -> void:
	var battle := _started()
	assert_bool(battle.can_shift(battle.active(0, 0))).is_true()
	assert_bool(battle.can_shift(battle.active(0, 2))).is_true()
	assert_bool(battle.can_shift(battle.active(0, 1))).is_false()
	# Held in, it may not, and nothing is said asking.
	var held := battle.active(0, 2)
	held.add_effect(Held.new(battle.active(1, 1)))
	var said := battle.events.size()
	assert_bool(battle.can_shift(held)).is_false()
	assert_int(battle.events.size()).is_equal(said)
	# Fainted, or off the field, neither.
	var first := battle.active(0, 0)
	first.hp = 0
	assert_bool(battle.can_shift(first)).is_false()
	# The middle's choice refused: it chooses again.
	battle.active(0, 0).hp = battle.active(0, 0).max_hp
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.shift())
	assert_bool(battle._choices.has(battle.active(0, 1))).is_false()
	# Not in a double.
	var double := _world.battle(_team([&"plainmon", &"leafmon"]), _team([&"flamon", &"aquamon"]))
	double.setup.double = true
	double.start()
	assert_bool(double.can_shift(double.active(0, 0))).is_false()
	assert_bool(double.can_shift(double.active(0, 1))).is_false()


func test_a_shift_goes_after_a_switch_before_any_move_two_by_speed() -> void:
	var battle := _started()
	var own := battle.active(0, 0)
	var foe := battle.active(1, 0)
	var shift := BattleOrder.action(battle, own, WgBattleChoice.shift())
	assert_int(shift["priority"]).is_equal(7)
	var switch := BattleOrder.action(battle, foe, WgBattleChoice.switch_to(0))
	assert_bool(BattleOrder.before(switch, shift)).is_true()
	assert_bool(BattleOrder.before(shift, switch)).is_false()
	# Before a move of any priority, however fast.
	var quick := BattleOrder.action(battle, foe, WgBattleChoice.use(0))
	quick["priority"] = 5
	quick["speed"] = shift["speed"] + 100
	assert_bool(BattleOrder.before(shift, quick)).is_true()
	assert_bool(BattleOrder.before(quick, shift)).is_false()
	var other := BattleOrder.action(battle, battle.active(0, 2), WgBattleChoice.shift())
	other["speed"] = shift["speed"] + 1
	assert_bool(BattleOrder.before(other, shift)).is_true()
	assert_bool(BattleOrder.before(shift, other)).is_false()
	# Played: the shift before a foe's faster move.
	var played := _started()
	played.active(1, 0).pokemon.moves.assign(_team([&"flamon"], [&"quick_attack"])[0].moves)
	played.choose(WgBattleChoice.shift())
	played.choose(WgBattleChoice.use(0))
	played.choose(WgBattleChoice.use(0))
	var said := World.said(played.play_turn())
	assert_int(said.find("wg.battle.shift")).is_less(said.find("wg.battle.used"))


func test_a_fainted_one_does_not_shift_with_the_middle_fainted_it_does() -> void:
	var battle := _started()
	var plainmon := battle.active(0, 0)
	plainmon.hp = 0
	var said := battle.events.size()
	BattleShift.shift(battle, plainmon)
	assert_int(battle.events.size()).is_equal(said)
	assert_int(plainmon.position).is_equal(0)
	plainmon.hp = plainmon.max_hp
	var leafmon := battle.active(0, 1)
	leafmon.hp = 0
	BattleShift.shift(battle, plainmon)
	assert_int(plainmon.position).is_equal(1)
	assert_int(leafmon.position).is_equal(0)
	assert_bool(leafmon.shifted).is_true()


func test_one_just_shifted_aims_at_no_one_at_its_own_new_place() -> void:
	var battle := _started()
	var cheer := _world.moves.find(&"cheer")
	var middle := battle.active(0, 1)
	assert_int(battle._targets(middle, cheer, 0, 1).size()).is_equal(1)
	middle.shifted = true
	assert_array(battle._targets(middle, cheer, 0, 1)).is_empty()
	# Elsewhere, aimed as ever.
	assert_int(battle._targets(middle, cheer, 0, 2).size()).is_equal(1)
	assert_int(battle._targets(middle, _world.moves.find(&"tackle"), 1, 1).size()).is_equal(1)


func test_one_left_on_each_side_two_places_apart_both_shift_to_the_middle() -> void:
	var battle := _triple(_team([&"plainmon"]), _team([&"flamon"]))
	var own := battle.active(0, 0)
	var foe := battle.active(1, 0)
	foe.position = 2
	battle.choose(WgBattleChoice.use(0))
	var said := World.said(battle.play_turn())
	assert_int(own.position).is_equal(1)
	assert_int(foe.position).is_equal(1)
	var player := said.find("wg.battle.shift")
	assert_int(player).is_greater(-1)
	assert_int(said.find("wg.battle.shift.foe")).is_greater(player)
	# Just shifted until the next turn's end.
	assert_bool(own.shifted).is_true()
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_bool(own.shifted).is_false()


func test_one_place_apart_or_more_than_one_on_a_side_none_moves() -> void:
	var near := _triple(_team([&"plainmon"]), _team([&"flamon"]))
	near.active(1, 0).position = 1
	near.choose(WgBattleChoice.use(0))
	near.play_turn()
	assert_int(near.active(0, 0).position).is_equal(0)
	assert_int(near.active(1, 1).position).is_equal(1)
	var two := _triple(_team([&"plainmon", &"leafmon"]), _team([&"flamon"]))
	two.active(1, 0).position = 2
	BattleShift.end_turn(two, false)
	assert_int(two.sides[0][0].position).is_equal(0)
	# Not in a double, nor while the player has one to send in.
	var waiting := _triple(_team([&"plainmon"]), _team([&"flamon"]))
	waiting.active(1, 0).position = 2
	BattleShift.end_turn(waiting, true)
	assert_int(waiting.sides[0][0].position).is_equal(0)
	var double := _world.battle(_team([&"plainmon"]), _team([&"flamon"]))
	double.setup.double = true
	double.start()
	double.active(1, 0).position = 2
	BattleShift.end_turn(double, false)
	assert_int(double.sides[0][0].position).is_equal(0)


func test_ally_switch_swaps_its_user_and_the_one_ally_beside_it() -> void:
	var battle := _world.battle(
		_team([&"plainmon", &"leafmon"], [&"ally_switch"]), _team([&"flamon", &"aquamon"])
	)
	battle.setup.double = true
	battle.start()
	var plainmon := battle.active(0, 0)
	var leafmon := battle.active(0, 1)
	plainmon.attack_order = 0
	leafmon.attack_order = 1
	battle.use_move(plainmon, _world.moves.find(&"ally_switch"), -1, 0, 0)
	assert_int(plainmon.position).is_equal(1)
	assert_int(leafmon.position).is_equal(0)
	var said := World.said(battle.events)
	assert_array(said).contains(["swap plainmon", "wg.battle.ally_switch"])
	var message: WgBattleEvent = battle.events[said.rfind("wg.battle.ally_switch")]
	assert_dict(message.values).is_equal({"pokemon": "Plainmon", "other": "Leafmon"})
	assert_object(battle.events[said.rfind("swap plainmon")].what).is_equal(&"ally_switch")
	# Not having just shifted.
	assert_bool(plainmon.shifted).is_false()
	# A foe's: the opposing one's words.
	var flamon := battle.active(1, 0)
	battle.use_move(flamon, _world.moves.find(&"ally_switch"), -1, 1, 0)
	assert_array(World.said(battle.events)).contains(["wg.battle.ally_switch.wild"])


func test_ally_switch_fails_from_a_triple_s_middle_or_alone() -> void:
	var battle := _triple(
		_team([&"plainmon", &"leafmon", &"birdmon"], [&"ally_switch"]),
		_team([&"flamon", &"aquamon", &"icemon"])
	)
	var ally_switch := _world.moves.find(&"ally_switch")
	var middle := battle.active(0, 1)
	battle.use_move(middle, ally_switch, -1, 0, 1)
	assert_int(middle.position).is_equal(1)
	assert_array(World.said(battle.events)).contains(["wg.battle.failed"])
	assert_array(World.said(battle.events)).not_contains(["wg.battle.ally_switch"])
	# From an end, with the middle.
	var birdmon := battle.active(0, 2)
	battle.use_move(birdmon, ally_switch, -1, 0, 2)
	assert_array(_at(battle, 0)).is_equal(["plainmon", "birdmon", "leafmon"])
	# Alone.
	var alone := _world.battle(
		_team([&"plainmon", &"leafmon"], [&"ally_switch"]), _team([&"flamon"])
	)
	alone.setup.double = true
	alone.start()
	alone.active(0, 1).hp = 0
	var said := alone.events.size()
	alone.use_move(alone.active(0, 0), ally_switch, -1, 0, 0)
	assert_array(World.said(alone.events.slice(said))).contains(["wg.battle.failed"])
	assert_int(alone.active(0, 0).position).is_equal(0)


func test_while_the_player_has_one_to_send_in_none_shifts_at_the_turn_s_end() -> void:
	var own := _team([&"plainmon", &"leafmon", &"birdmon", &"mudmon"], [&"splash"], 100)
	var battle := _triple(own, _team([&"flamon"], [&"blast"], 100))
	battle.active(1, 0).position = 2
	battle.active(0, 1).hp = 1
	battle.active(0, 2).hp = 1
	for place in 3:
		battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_bool(battle.active(0, 0).is_alive()).is_true()
	assert_bool(battle.active(0, 1).is_alive()).is_false()
	# Its next one comes before any would: none has moved.
	assert_str(battle.needs()["kind"]).is_equal("replace")
	assert_int(battle.sides[0][0].position).is_equal(0)
	assert_int(battle.sides[1][0].position).is_equal(2)


func test_the_player_s_next_one_sent_in_then_both_shift_to_the_middle() -> void:
	var own := _team([&"plainmon", &"leafmon", &"birdmon", &"mudmon"], [&"splash"], 5)
	var battle := _triple(own, _team([&"flamon"], [&"blast"], 100))
	battle.active(1, 0).position = 2
	for gone: WgBattler in [battle.active(0, 1), battle.active(0, 2)]:
		gone.hp = 0
		gone.position = -1
	var plainmon := battle.active(0, 0)
	plainmon.hp = 1
	battle.choose(WgBattleChoice.use(0))
	var turn := World.said(battle.play_turn())
	assert_bool(plainmon.is_alive()).is_false()
	assert_array(turn).not_contains(["wg.battle.shift"])
	assert_str(battle.needs()["kind"]).is_equal("replace")
	var said := World.said(battle.replace(3))
	var mudmon: WgBattler = battle.sides[0][3]
	assert_int(mudmon.position).is_equal(1)
	assert_int(battle.sides[1][0].position).is_equal(1)
	assert_array(said).contains(["wg.battle.shift", "wg.battle.shift.foe"])


func test_two_of_the_player_s_to_send_in_none_shifts_before_both_are() -> void:
	var own := _team([&"plainmon", &"leafmon", &"birdmon", &"mudmon", &"aquamon"], [&"splash"], 5)
	var battle := _triple(own, _team([&"flamon"], [&"blast"], 100))
	battle.active(1, 0).position = 2
	var leafmon := battle.active(0, 1)
	leafmon.hp = 0
	leafmon.position = -1
	battle.active(0, 0).hp = 1
	battle.active(0, 2).hp = 1
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	var mudmon: WgBattler = battle.sides[0][3]
	battle.replace(3)
	assert_int(mudmon.position).is_equal(0)
	assert_int(battle.sides[1][0].position).is_equal(2)
	assert_str(battle.needs()["kind"]).is_equal("replace")
	battle.replace(4)
	assert_int(mudmon.position).is_equal(0)
	assert_int(battle.sides[0][4].position).is_equal(2)
