extends GdUnitTestSuite

# Moves over several turns (feature 33, step 5): two-turn moves, a
# recharge, a rampage, an attack foreseen; the action an effect forces.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit, the player's Pokémon faster.
func _battle(own: Array, foe: Array, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	return battle


## A battle of a plainmon knowing `moves` against a plainmon of level 100
## knowing `foe_moves`.
func _plain(moves: Array, foe_moves: Array = [&"splash"]) -> WgBattle:
	return _battle([_world.make(&"plainmon", moves)], [_world.make(&"plainmon", foe_moves, 100)])


## A turn: the player's move `slot` chosen, unless an effect chooses.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler:
			found.append(event.from - event.to)
	return found


func test_a_two_turn_move_charges_then_hits_chosen_by_no_one() -> void:
	var battle := _plain([&"fly"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_array(World.keys(events)).contains(["wg.battle.used", "wg.battle.charge.fly"])
	assert_array(_lost(events, foe)).is_empty()
	assert_int(own.moves[0].pp).is_equal(9)
	assert_bool(battle.has_chosen()).is_true()
	events = battle.play_turn()
	assert_array(World.keys(events)).contains(["wg.battle.used"])
	assert_array(World.keys(events)).not_contains(["wg.battle.charge.fly"])
	assert_array(_lost(events, foe)).has_size(1)
	assert_int(own.moves[0].pp).is_equal(9)
	assert_bool(battle.has_chosen()).is_false()
	assert_bool(own.last_used(true)["move"].id == &"fly").is_true()


func test_a_two_turn_move_s_user_is_out_of_reach_of_most_moves() -> void:
	var battle := _plain([&"fly"], [&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	assert_array(_lost(events, own)).is_empty()
	assert_array(World.keys(events)).contains(["wg.battle.avoided"])
	# Back on the ground after its blow.
	events = battle.play_turn()
	assert_array(_lost(events, own)).has_size(1)


func test_some_moves_reach_a_pokemon_out_of_reach() -> void:
	var battle := _plain([&"dig"], [&"earthquake"])
	var own: WgBattler = battle.sides[0][0]
	assert_array(_lost(_turn(battle), own)).has_size(1)
	# Skull Bash charges in plain sight.
	battle = _plain([&"skull_bash"], [&"tackle"])
	own = battle.sides[0][0]
	var events := _turn(battle)
	assert_array(_lost(events, own)).has_size(1)
	assert_int(own.stages.get(&"defense", 0)).is_equal(1)
	assert_array(World.keys(events)).contains(["wg.battle.charge.skull_bash"])


func test_a_charge_kept_from_its_blow_is_lost() -> void:
	var battle := _plain([&"fly"], [&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	battle.config.sleep_min = 5
	battle.config.sleep_max = 5
	_turn(battle)
	BattleStatuses.give_status(battle, own, &"sleep")
	var events := battle.play_turn()
	assert_array(_lost(events, battle.sides[1][0])).is_empty()
	assert_array(_lost(events, own)).has_size(1)
	assert_bool(battle.has_chosen()).is_false()


func test_a_wild_pokemon_s_two_turn_move_is_forced_too() -> void:
	var battle := _plain([&"splash"], [&"fly"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	var events := _turn(battle)
	assert_array(_lost(events, own)).has_size(1)
	assert_int(foe.moves[0].pp).is_equal(9)


func test_a_recharging_move_costs_the_next_turn() -> void:
	var battle := _plain([&"hyper_beam"], [&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_lost(_turn(battle), foe)).has_size(1)
	assert_bool(battle.has_chosen()).is_true()
	var events := battle.play_turn()
	var keys := World.keys(events)
	assert_array(keys).contains(["wg.battle.must_recharge"])
	assert_array(keys).not_contains(["wg.battle.used"])
	assert_array(_lost(events, foe)).is_empty()
	assert_array(_lost(events, own)).has_size(1)
	assert_int(own.moves[0].pp).is_equal(9)
	assert_bool(battle.has_chosen()).is_false()


func test_a_recharging_move_that_missed_needs_no_recharge() -> void:
	var battle := _plain([&"hyper_beam"])
	_world.moves.find(&"hyper_beam").accuracy = 1
	battle.sides[1][0].stages[&"evasion"] = 6
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.avoided.wild"])
	assert_bool(battle.has_chosen()).is_false()


func test_a_rampage_lasts_its_turns_then_confuses() -> void:
	var battle := _plain([&"outrage"])
	battle.config.rampage_turns.assign([3])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var hits := 0
	var keys: Array[String] = []
	for turn in 3:
		var events := _turn(battle)
		hits += _lost(events, foe).size()
		keys.append_array(World.keys(events))
	assert_int(hits).is_equal(3)
	assert_int(keys.count("wg.battle.confused")).is_equal(1)
	assert_int(keys.find("wg.battle.confused")).is_greater(keys.rfind("wg.battle.used"))
	assert_int(own.moves[0].pp).is_equal(9)
	assert_bool(battle.has_chosen()).is_false()


func test_thrash_rampages_as_outrage() -> void:
	var battle := _plain([&"thrash"])
	battle.config.rampage_turns.assign([2])
	var foe: WgBattler = battle.sides[1][0]
	var first := _turn(battle)
	assert_int(_lost(first, foe).size()).is_equal(1)
	assert_bool(battle.has_chosen()).is_true()
	var second := battle.play_turn()
	assert_int(_lost(second, foe).size()).is_equal(1)
	assert_array(World.keys(second)).contains(["wg.battle.confused"])
	assert_int(battle.sides[0][0].moves[0].pp).is_equal(9)
	assert_bool(battle.has_chosen()).is_false()


func test_a_rampage_drawn_short_confuses_at_once() -> void:
	var battle := _plain([&"outrage"])
	battle.config.rampage_turns.assign([1])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.confused"])
	assert_bool(battle.has_chosen()).is_false()


func test_a_rampage_s_turns_are_drawn() -> void:
	var lengths := {}
	for seed in 10:
		var battle := _battle(
			[_world.make(&"plainmon", [&"outrage"])],
			[_world.make(&"plainmon", [&"splash"], 100)],
			seed
		)
		var turns := 1
		_turn(battle)
		while battle.has_chosen():
			battle.play_turn()
			turns += 1
		lengths[turns] = true
	assert_array(lengths.keys()).contains_exactly_in_any_order([2, 3])


func test_a_rampage_leaves_one_already_confused_as_it_is() -> void:
	var battle := _plain([&"outrage"])
	battle.config.rampage_turns.assign([2])
	battle.config.confusion_min = 5
	battle.config.confusion_max = 5
	battle.config.confusion_chance = 0
	_turn(battle)
	BattleStatuses.give_status(battle, battle.sides[0][0], &"confusion")
	# Only the confusion given here is said.
	var keys := World.keys(_turn(battle))
	assert_int(keys.count("wg.battle.confused")).is_equal(1)
	assert_array(keys).not_contains(["wg.battle.already.confusion"])


func test_a_pokemon_out_of_reach_keeps_off_only_what_aims_at_it() -> void:
	var battle := _plain([&"fly"], [&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	var away := own.effect(&"out_of_reach")
	var tackle := _world.moves.find(&"tackle")
	assert_bool(away.on_move_prevention_target(battle, foe, foe, tackle)).is_false()
	assert_bool(away.on_move_prevention_target(battle, foe, own, tackle)).is_true()


func test_a_rampage_stopped_before_its_last_turn_does_not_confuse() -> void:
	var battle := _plain([&"outrage"])
	battle.config.rampage_turns.assign([3])
	_turn(battle)
	_world.moves.find(&"outrage").accuracy = 1
	battle.sides[1][0].stages[&"evasion"] = 6
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.avoided.wild"])
	assert_array(keys).not_contains(["wg.battle.confused"])
	assert_bool(battle.has_chosen()).is_false()


func test_a_rampage_stopped_at_its_last_turn_confuses() -> void:
	var battle := _plain([&"outrage"])
	battle.config.rampage_turns.assign([2])
	_turn(battle)
	_world.moves.find(&"outrage").accuracy = 1
	battle.sides[1][0].stages[&"evasion"] = 6
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.confused"])


func test_a_foreseen_attack_falls_two_turns_later() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"future_sight"], 100)],
		[_world.make(&"plainmon", [&"tackle"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_array(World.keys(events)).contains(["wg.battle.foresaw"])
	assert_array(_lost(events, foe)).is_empty()
	# An effect of the foe's place.
	assert_int(battle.place_effects_at(1, 0).size()).is_equal(1)
	assert_array(battle.side_effects[1]).is_empty()
	events = _turn(battle)
	assert_array(World.keys(events)).contains(["wg.battle.failed"])
	assert_array(World.keys(events)).not_contains(["wg.battle.foresaw"])
	assert_array(_lost(events, foe)).is_empty()
	events = _turn(battle)
	var keys := World.keys(events)
	assert_int(keys.count("wg.battle.took_attack.wild")).is_equal(1)
	assert_array(_lost(events, foe)).has_size(1)
	for event in events:
		if event.key == "wg.battle.took_attack.wild":
			assert_str(event.values["move"]).is_equal("Future Sight")


func test_a_foreseen_attack_counts_its_accuracy_when_it_falls() -> void:
	var battle := _plain([&"future_sight", &"splash"])
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	foe.stages[&"evasion"] = 6
	_world.moves.find(&"future_sight").accuracy = 1
	_turn(battle, 1)
	var events := _turn(battle, 1)
	assert_array(World.keys(events)).contains(["wg.battle.avoided.wild"])
	assert_array(_lost(events, foe)).is_empty()


func test_explosion_kept_from_its_user_spares_it() -> void:
	var battle := _plain([&"explosion"])
	battle.config.paralysis_chance = 100
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"paralysis")
	_turn(battle)
	assert_bool(own.is_alive()).is_true()


func test_wrong_turn_numbers_are_reset() -> void:
	var own := WgBattleConfig.new()
	own.rampage_turns.assign([0])
	own.future_turns = 0
	var config := WgBattleConfig.new()
	assert_int(config.take_from(own, WgBattleConfig.new()).size()).is_equal(2)
	assert_array(config.rampage_turns).is_equal([2, 3])
	assert_int(config.future_turns).is_equal(3)
	own = WgBattleConfig.new()
	own.rampage_turns.assign([])
	config = WgBattleConfig.new()
	assert_int(config.take_from(own, WgBattleConfig.new()).size()).is_equal(1)


func test_nothing_is_forced_before_the_battle_starts() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"fly"])], [_world.make(&"plainmon", [&"splash"])]
	)
	assert_bool(battle.has_chosen()).is_false()


## What a foe's `by` takes from the player's Pokémon hidden by `hide`, then
## from one in sight; no random factor.
func _hidden_and_seen(hide: StringName, by: StringName) -> Array[int]:
	var found: Array[int] = []
	for used: StringName in [hide, &"splash"]:
		var battle := _battle([_world.make(&"plainmon", [used])], [_world.make(&"plainmon", [by])])
		battle.config.random_min = 100
		var lost := _lost(_turn(battle), battle.sides[0][0])
		found.append(lost[0] if not lost.is_empty() else 0)
	return found


func test_some_moves_deal_twice_their_damage_to_a_pokemon_out_of_reach() -> void:
	for pair: Array in [
		[&"dig", &"earthquake"],
		[&"fly", &"gust"],
		[&"bounce", &"twister"],
		[&"dive", &"surf"],
		[&"dive", &"whirlpool"],
	]:
		var lost := _hidden_and_seen(pair[0], pair[1])
		assert_int(lost[1]).is_greater(0)
		assert_int(lost[0]).override_failure_message(str(pair, lost)).is_equal(2 * lost[1])
	# Earthquake does not reach a flyer; Thunder does, its damage its own.
	assert_int(_hidden_and_seen(&"fly", &"earthquake")[0]).is_equal(0)
	_world.moves.find(&"thunder").accuracy = 0
	var reached := _hidden_and_seen(&"fly", &"thunder")
	assert_int(reached[0]).is_greater(0)
	assert_int(reached[0]).is_equal(reached[1])
