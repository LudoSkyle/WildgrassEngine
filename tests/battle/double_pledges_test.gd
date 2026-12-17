extends GdUnitTestSuite

# The Pledges joined in a double battle, Telepathy, Plus and Minus (feature
# 33, step 8).

const World := preload("res://tests/support/battle_world.gd")
const PledgeField := preload("res://addons/wildgrass/battle/effects/pledge_field.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var special := WgMove.Category.SPECIAL
	for type: StringName in [&"fire", &"water", &"grass"]:
		_add(StringName("%s_pledge" % type), type, special, 80, {"effect": &"pledge"})
	_add(&"boom", &"normal", special, 40, {"target": &"adjacent_all_pokemon"})


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _add(
	id: StringName, type: StringName, category: WgMove.Category, power: int, more := {}
) -> void:
	var move := WgMove.new()
	move.id = id
	move.name = String(id).capitalize()
	move.type = type
	move.category = category
	move.power = power
	move.accuracy = 0
	move.pp = 10
	for key: String in more:
		move.set(key, more[key])
	_world.moves.register(move)


## A wild double, its random factor and critical hits out: the player's two
## (`own`, species and the moves each knows) against two Plainmon
## splashing, unless said.
func _double(own: Array, known: Array, foe: Array = [&"plainmon", &"plainmon"]) -> WgBattle:
	var made := []
	for index in own.size():
		made.append(_world.make(own[index], known[index]))
	var foes := []
	for id: StringName in foe:
		foes.append(_world.make(id, [&"splash"]))
	var battle := _world.battle(made, foes)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## A turn: each of the player's uses its first move on the foe in front.
func _turn(battle: WgBattle) -> Array[WgBattleEvent]:
	battle.choose(WgBattleChoice.use(0, 1, 0))
	if battle.active(0, 1) != null and battle.active(0, 1).is_alive():
		battle.choose(WgBattleChoice.use(0, 1, 0))
	return battle.play_turn()


## The HP `battler` lost in `events`, each time.
static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler and event.to < event.from:
			found.append(event.from - event.to)
	return found


# --- The Pledges --------------------------------------------------------------


func test_two_pledges_join_the_first_waits_the_second_hits_with_150() -> void:
	var battle := _double(
		[&"plainmon", &"crowmon"], [[&"fire_pledge", &"splash"], [&"water_pledge", &"splash"]]
	)
	var events := _turn(battle)
	var keys := World.keys(events)
	var waiting := keys.find("wg.battle.pledge.waiting")
	assert_int(waiting).is_greater(-1)
	assert_int(keys.find("wg.battle.pledge.joined")).is_greater(waiting)
	assert_int(keys.find("wg.battle.rainbow")).is_greater(keys.find("wg.battle.pledge.joined"))
	var first := battle.active(0, 0)
	var second := battle.active(0, 1)
	if first.attack_order > second.attack_order:
		var swapped := first
		first = second
		second = swapped
	for event in events:
		if event.key == "wg.battle.pledge.waiting":
			var values := {"pokemon": first.name(), "other": second.name()}
			assert_dict(event.values).is_equal(values)
	assert_object(first.last_used(true)["move"]).is_equal(_world.moves.find(first.moves[0].move))
	assert_int(first.last_used(true)["turn"]).is_equal(battle.turn)
	# The first did not go through, the second did.
	var moved := events.filter(func(event: WgBattleEvent) -> bool: return event.kind == &"moved")
	var by := func(battler: WgBattler) -> bool:
		return moved.any(func(event: WgBattleEvent) -> bool: return event.battler == battler)
	assert_bool(by.call(first)).is_false()
	assert_bool(by.call(second)).is_true()
	var target := battle.active(1, 0)
	var joined := _world.moves.find(second.moves[0].move)
	assert_array(_lost(events, target)).is_equal(
		[BattleFormulas.damage(battle, second, target, joined, false, 150)]
	)
	assert_object(BattleStatuses.side_effect(battle, 0, &"rainbow")).is_not_null()
	# Its power its own again, the AI weighing it.
	var procedure := battle.procedures.procedure_for(joined)
	assert_int(procedure.power_of(battle, second, target, joined)).is_equal(80)


func test_fire_and_grass_leave_a_sea_of_fire_on_the_target_s_side_for_4_turns() -> void:
	var battle := _double(
		[&"plainmon", &"crowmon"],
		[[&"fire_pledge", &"splash"], [&"grass_pledge", &"splash"]],
		[&"plainmon", &"flamon"]
	)
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.sea_of_fire.foe"])
	assert_int(keys.count("wg.battle.sea_of_fire.hurt.wild")).is_equal(1)
	var plain := battle.active(1, 0)
	var fire := battle.active(1, 1)
	@warning_ignore("integer_division")
	var part := maxi(plain.max_hp / 8, 1)
	for turn in 3:
		battle.choose(WgBattleChoice.use(1))
		battle.choose(WgBattleChoice.use(1))
		var events := battle.play_turn()
		assert_array(_lost(events, plain)).is_equal([part])
		assert_array(_lost(events, fire)).is_empty()
		assert_array(_lost(events, battle.active(0, 0))).is_empty()
		var ended := World.keys(events).has("wg.battle.sea_of_fire.ended.foe")
		assert_bool(ended).is_equal(turn == 2)
	assert_object(BattleStatuses.side_effect(battle, 1, &"sea_of_fire")).is_null()


func test_a_sea_of_fire_spares_a_magic_guard() -> void:
	var battle := _double([&"plainmon"], [[&"splash"]])
	BattleStatuses.add_side_effect(battle, 1, PledgeField.new(&"sea_of_fire", 1))
	battle.active(1, 0).ability = &"magic_guard"
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	assert_array(_lost(events, battle.active(1, 0))).is_empty()
	assert_array(_lost(events, battle.active(1, 1))).is_not_empty()


func test_grass_and_water_leave_a_swamp_its_side_s_speed_a_quarter() -> void:
	var battle := _double(
		[&"plainmon", &"crowmon"], [[&"grass_pledge", &"splash"], [&"water_pledge", &"splash"]]
	)
	var foe := battle.active(1, 0)
	var speed := BattleFormulas.stat_of(battle, foe, &"speed")
	var events := _turn(battle)
	var keys := World.keys(events)
	assert_array(keys).contains(["wg.battle.swamp.foe"])
	assert_array(_lost(events, battle.active(1, 1))).is_empty()
	assert_int(BattleFormulas.stat_of(battle, foe, &"speed")).is_equal(floori(speed * 0.25))
	var own_speed := BattleFormulas.stat_of(battle, battle.active(0, 0), &"speed")
	assert_int(own_speed).is_equal(speed)


func test_a_rainbow_makes_added_effects_twice_as_likely_a_flinch_too() -> void:
	var rainbow := PledgeField.new(&"rainbow", 0)
	var moves := _world.moves
	assert_float(rainbow.effect_chance_modifier(moves.find(&"ember"))).is_equal(2.0)
	assert_float(rainbow.effect_chance_modifier(moves.find(&"bite"))).is_equal(2.0)
	var swamp := PledgeField.new(&"swamp", 0)
	assert_float(swamp.effect_chance_modifier(moves.find(&"ember"))).is_equal(1.0)
	assert_float(rainbow.stat_modifier(&"speed")).is_equal(1.0)
	assert_float(swamp.stat_modifier(&"attack")).is_equal(1.0)
	assert_str(rainbow.said_coming()).is_equal("wg.battle.rainbow")
	assert_str(PledgeField.new(&"swamp", 1).said_coming()).is_equal("wg.battle.swamp.foe")


func test_a_field_already_there_is_not_laid_again() -> void:
	var battle := _double(
		[&"plainmon", &"crowmon"], [[&"fire_pledge", &"splash"], [&"water_pledge", &"splash"]]
	)
	var rainbow := PledgeField.new(&"rainbow", 0)
	rainbow.counter = 2
	BattleStatuses.add_side_effect(battle, 0, rainbow)
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.pledge.joined"])
	assert_array(keys).not_contains(["wg.battle.rainbow"])
	assert_int(battle.side_effects[0].size()).is_equal(1)


func test_two_pledges_of_a_kind_another_move_or_a_single_battle_do_not_join() -> void:
	var pairs := [
		[[&"fire_pledge"], [&"fire_pledge"]],
		[[&"fire_pledge"], [&"boom"]],
	]
	for pair: Array in pairs:
		var battle := _double([&"plainmon", &"crowmon"], pair)
		var keys := World.keys(_turn(battle))
		assert_array(keys).not_contains(["wg.battle.pledge.waiting"])
		assert_array(keys).not_contains(["wg.battle.pledge.joined"])
		assert_array(battle.side_effects[0] + battle.side_effects[1]).is_empty()
	var single := _double([&"plainmon"], [[&"fire_pledge"]])
	single.setup.double = false
	var keys := World.keys(_turn(single))
	assert_array(keys).not_contains(["wg.battle.pledge.waiting"])
	assert_array(keys).not_contains(["wg.battle.pledge.joined"])


# --- Telepathy, Plus and Minus ------------------------------------------------


func test_telepathy_avoids_an_ally_s_damaging_move_not_a_foe_s() -> void:
	var battle := _double([&"plainmon", &"crowmon"], [[&"splash"], [&"boom"]])
	var holder := battle.active(0, 0)
	holder.ability = &"telepathy"
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	assert_array(_lost(events, holder)).is_empty()
	assert_array(_lost(events, battle.active(1, 0))).is_not_empty()
	assert_array(World.said(events)).contains(["ability plainmon", "wg.battle.telepathy"])
	# Its own move hits its ally.
	battle.events.clear()
	battle.use_move(holder, _world.moves.find(&"boom"), -1, 1, 0)
	assert_array(_lost(battle.events, battle.active(0, 1))).is_not_empty()
	# A foe's move hits it.
	var foe := battle.active(1, 0)
	battle.events.clear()
	battle.use_move(foe, _world.moves.find(&"boom"), -1, 0, 0)
	assert_array(_lost(battle.events, holder)).is_not_empty()


func test_telepathy_lets_a_status_move_and_a_mold_breaker_s_through() -> void:
	var battle := _double([&"plainmon", &"crowmon"], [[&"splash"], [&"boom"]])
	var holder := battle.active(0, 0)
	var ally := battle.active(0, 1)
	holder.ability = &"telepathy"
	holder.hp = 10
	battle.use_move(ally, _world.moves.find(&"heal_pulse"), -1, 0, 0)
	assert_int(holder.hp).is_greater(10)
	ally.ability = &"mold_breaker"
	battle.events.clear()
	battle.use_move(ally, _world.moves.find(&"boom"), -1, 0, 0)
	assert_array(_lost(battle.events, holder)).is_not_empty()


func test_plus_and_minus_raise_each_other_s_special_attack() -> void:
	var battle := _double([&"plainmon", &"crowmon"], [[&"splash"], [&"splash"]])
	var plus := battle.active(0, 0)
	var other := battle.active(0, 1)
	var base := BattleFormulas.stat_of(battle, plus, &"special_attack")
	plus.ability = &"plus"
	assert_int(BattleFormulas.stat_of(battle, plus, &"special_attack")).is_equal(base)
	var attack := BattleFormulas.stat_of(battle, plus, &"attack")
	for pair: Array in [[&"plus", &"plus"], [&"plus", &"minus"], [&"minus", &"plus"]]:
		plus.ability = pair[0]
		other.ability = pair[1]
		var raised := BattleFormulas.stat_of(battle, plus, &"special_attack")
		assert_int(raised).is_equal(floori(base * 1.5))
	assert_int(BattleFormulas.stat_of(battle, plus, &"attack")).is_equal(attack)
	# A foe's Plus raises nothing.
	other.ability = &""
	battle.active(1, 0).ability = &"minus"
	assert_int(BattleFormulas.stat_of(battle, plus, &"special_attack")).is_equal(base)


func test_a_pledge_joins_no_ally_that_plans_none_or_came_out_since() -> void:
	var battle := _double(
		[&"plainmon", &"crowmon", &"leafmon"],
		[[&"fire_pledge"], [&"water_pledge"], [&"water_pledge"]]
	)
	var user := battle.active(0, 0)
	battle.use_move(user, _world.moves.find(&"fire_pledge"), -1, 1, 0)
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.pledge.joined"])
	# The one coming in keeps no move planned before.
	var bench: WgBattler = battle.sides[0][2]
	bench.planned_move = _world.moves.find(&"water_pledge")
	battle.events.clear()
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.choose(WgBattleChoice.switch_to(2))
	var keys := World.keys(battle.play_turn())
	assert_array(keys).not_contains(["wg.battle.pledge.waiting"])
	assert_array(keys).not_contains(["wg.battle.pledge.joined"])
