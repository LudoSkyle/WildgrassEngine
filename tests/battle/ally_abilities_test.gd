extends GdUnitTestSuite

# Abilities that guard or power the allies (design 41, batch 32): Battery,
# Friend Guard, Flower Veil, Queenly Majesty and Dazzling.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", species := &"plainmon", moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(species, moves, 50, {"ability": ability})


## A wild battle (a double if `double`) started; its events cleared.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.setup.double = double
	battle.start()
	battle.events.clear()
	return battle


## The factor the effects asked give the Special Attack `id` of `user`
## hits `target` with.
static func _attack(battle: WgBattle, user: WgBattler, target: WgBattler, id: StringName) -> float:
	var move := battle.moves.find(id)
	var factor := 1.0
	for effect in battle.each_effects([user, target]):
		factor *= effect.attack_multiplier(user, target, move, &"special_attack")
	return factor


## The factor the effects asked give `id`'s power from `user` on `target`.
static func _power(battle: WgBattle, user: WgBattler, target: WgBattler, id: StringName) -> float:
	var move := battle.moves.find(id)
	var factor := 1.0
	for effect in battle.each_effects([user, target]):
		factor *= effect.base_power_multiplier(user, target, move, move.power)
	return factor


## True if an effect keeps `move` of `user` off `target`, as a move asks.
static func _kept_off(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	for effect in battle.each_effects([user, target]):
		if effect.on_move_prevention_target(battle, user, target, move):
			return true
	return false


## The messages' keys and the banners ("ability battery").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


# --- Battery ----------------------------------------------------------------------------


func test_battery_strengthens_an_ally_s_special_move() -> void:
	var battle := _battle([_mon(), _mon(&"battery")], [_mon(), _mon()], true)
	var ally: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_attack(battle, ally, foe, &"water_gun")).is_equal_approx(1.3, 0.0001)
	assert_float(_attack(battle, ally, foe, &"tackle")).is_equal(1.0)


func test_battery_leaves_its_holder_s_and_a_foe_s_moves_alone() -> void:
	var battle := _battle([_mon(), _mon(&"battery")], [_mon(), _mon()], true)
	var ally: WgBattler = battle.sides[0][0]
	var battery: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_attack(battle, battery, foe, &"water_gun")).is_equal(1.0)
	assert_float(_attack(battle, foe, battery, &"water_gun")).is_equal(1.0)
	assert_float(_attack(battle, foe, ally, &"water_gun")).is_equal(1.0)


# --- Friend Guard -----------------------------------------------------------------------


func test_friend_guard_weakens_the_moves_on_its_side_its_holder_too() -> void:
	var battle := _battle([_mon(), _mon(&"friend_guard")], [_mon(), _mon()], true)
	var ally: WgBattler = battle.sides[0][0]
	var guard: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_power(battle, foe, ally, &"tackle")).is_equal(0.75)
	assert_float(_power(battle, foe, guard, &"water_gun")).is_equal(0.75)
	assert_float(_power(battle, ally, foe, &"tackle")).is_equal(1.0)


func test_friend_guard_does_not_hold_against_a_mold_breaker() -> void:
	var battle := _battle([_mon(), _mon(&"friend_guard")], [_mon(&"mold_breaker")], true)
	var ally: WgBattler = battle.sides[0][0]
	var breaker: WgBattler = battle.sides[1][0]
	assert_float(_power(battle, breaker, ally, &"tackle")).is_equal(1.0)


# --- Flower Veil ------------------------------------------------------------------------


func test_flower_veil_keeps_a_grass_pokemon_s_stats_from_being_lowered() -> void:
	var battle := _battle([_mon(&"", &"leafmon"), _mon(&"flower_veil")], [_mon(), _mon()], true)
	var leaf: WgBattler = battle.sides[0][0]
	var veil: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(BattleStatuses.change_stage(battle, leaf, &"attack", -1, foe)).is_false()
	assert_int(leaf.stages[&"attack"]).is_equal(0)
	assert_array(_told(battle.events)).contains_exactly(
		["ability flower_veil", "wg.battle.stats_not_lowered"]
	)
	assert_str(battle.events[1].values["pokemon"]).is_equal(veil.name())
	# Its own move's too (Close Combat), as the reference's.
	assert_bool(BattleStatuses.change_stage(battle, leaf, &"defense", -1, leaf)).is_false()


func test_flower_veil_lets_a_stat_be_lowered_otherwise() -> void:
	var battle := _battle([_mon(&"", &"leafmon"), _mon(&"flower_veil")], [_mon(), _mon()], true)
	var leaf: WgBattler = battle.sides[0][0]
	var veil: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(BattleStatuses.change_stage(battle, veil, &"attack", -1, foe)).is_true()
	assert_bool(BattleStatuses.change_stage(battle, leaf, &"attack", -1)).is_true()
	assert_bool(BattleStatuses.change_stage(battle, leaf, &"attack", 1, foe)).is_true()
	var foes := _battle([_mon(&"flower_veil")], [_mon(&"", &"leafmon")])
	var own: WgBattler = foes.sides[0][0]
	var leaf_foe: WgBattler = foes.sides[1][0]
	assert_bool(BattleStatuses.change_stage(foes, leaf_foe, &"attack", -1, own)).is_true()


func test_flower_veil_keeps_a_status_off_a_grass_pokemon() -> void:
	var battle := _battle([_mon(&"", &"leafmon"), _mon(&"flower_veil")], [_mon(), _mon()], true)
	var leaf: WgBattler = battle.sides[0][0]
	var veil: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(BattleStatuses.give_status(battle, leaf, &"paralysis", foe)).is_false()
	assert_array(_told(battle.events)).contains_exactly(
		["ability flower_veil", "wg.battle.flower_veil"]
	)
	assert_str(battle.events[1].values["pokemon"]).is_equal(veil.name())
	assert_bool(BattleStatuses.give_status(battle, leaf, &"confusion", foe)).is_false()
	assert_bool(BattleStatuses.give_status(battle, veil, &"paralysis", foe)).is_true()


func test_flower_veil_lets_a_pokemon_give_itself_a_status_or_none_given() -> void:
	var battle := _battle([_mon(&"", &"leafmon"), _mon(&"flower_veil")], [_mon(), _mon()], true)
	var leaf: WgBattler = battle.sides[0][0]
	assert_bool(BattleStatuses.give_status(battle, leaf, &"sleep", leaf)).is_true()
	var other := _battle([_mon(&"", &"leafmon"), _mon(&"flower_veil")], [_mon(), _mon()], true)
	assert_bool(BattleStatuses.give_status(other, other.sides[0][0], &"poison")).is_true()


func test_flower_veil_does_not_hold_against_a_mold_breaker() -> void:
	var battle := _battle(
		[_mon(&"", &"leafmon"), _mon(&"flower_veil")], [_mon(&"mold_breaker"), _mon()], true
	)
	var leaf: WgBattler = battle.sides[0][0]
	var breaker: WgBattler = battle.sides[1][0]
	assert_bool(BattleStatuses.change_stage(battle, leaf, &"attack", -1, breaker)).is_true()
	assert_bool(BattleStatuses.give_status(battle, leaf, &"paralysis", breaker)).is_true()


# --- Queenly Majesty and Dazzling -------------------------------------------------------


func test_queenly_majesty_keeps_a_foe_s_priority_move_off_its_holder() -> void:
	var battle := _battle([_mon(&"queenly_majesty")], [_mon(&"", &"plainmon", [&"aqua_jet"])])
	var queen: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	assert_int(queen.hp).is_equal(queen.max_hp)
	var told := _told(events)
	var banner := told.find("ability queenly_majesty")
	assert_int(banner).is_greater_equal(0)
	assert_str(told[banner + 1]).is_equal("wg.battle.cannot_use.wild")
	for event in events:
		if event.key == "wg.battle.cannot_use.wild":
			assert_str(event.values["pokemon"]).is_equal(foe.name())
			assert_str(event.values["move"]).is_equal("Aqua Jet")


func test_queenly_majesty_lets_other_moves_through() -> void:
	var battle := _battle([_mon(&"dazzling")], [_mon()])
	var queen: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(_kept_off(battle, foe, queen, battle.moves.find(&"aqua_jet"))).is_true()
	assert_bool(_kept_off(battle, foe, queen, battle.moves.find(&"tackle"))).is_false()
	# Quick Attack has no "protectable" here: Protect would not stop it.
	assert_bool(_kept_off(battle, foe, queen, battle.moves.find(&"quick_attack"))).is_false()
	var tackle := (battle.moves.find(&"tackle") as WgMove).duplicate() as WgMove
	tackle.flags.append(&"protectable")
	assert_bool(_kept_off(battle, foe, queen, tackle)).is_false()
	# Its holder's own on a foe.
	assert_bool(_kept_off(battle, queen, foe, battle.moves.find(&"aqua_jet"))).is_false()


func test_queenly_majesty_reads_the_priority_its_user_s_effects_give() -> void:
	var growl := (_world.moves.find(&"growl") as WgMove).duplicate() as WgMove
	growl.flags.append(&"protectable")
	var battle := _battle([_mon(&"queenly_majesty")], [_mon(&"prankster")])
	var queen: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(_kept_off(battle, foe, queen, growl)).is_true()
	assert_bool(_kept_off(battle, queen, foe, growl)).is_false()


func test_queenly_majesty_does_not_reach_allies_nor_hold_against_a_mold_breaker() -> void:
	var battle := _battle([_mon(), _mon(&"queenly_majesty")], [_mon(), _mon()], true)
	var ally: WgBattler = battle.sides[0][0]
	var queen: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var jet := battle.moves.find(&"aqua_jet")
	assert_bool(_kept_off(battle, foe, ally, jet)).is_false()
	# Its holder's own on an ally, as the reference's.
	assert_bool(_kept_off(battle, queen, ally, jet)).is_true()
	var broken := _battle([_mon(&"queenly_majesty")], [_mon(&"mold_breaker")])
	var holder: WgBattler = broken.sides[0][0]
	assert_bool(_kept_off(broken, broken.sides[1][0], holder, jet)).is_false()
