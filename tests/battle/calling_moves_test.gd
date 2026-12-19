extends GdUnitTestSuite

# Moves calling another (design 41, batch 17): Metronome, Assist, Sleep
# Talk, Nature Power, Me First; the calling helper and its tables.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Calling := preload("res://addons/wildgrass/battle/procedures/calling.gd")
const MeFirst := preload("res://addons/wildgrass/battle/procedures/me_first.gd")
const MeFirstMark := preload("res://addons/wildgrass/battle/effects/me_first.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const MirrorMove := preload("res://addons/wildgrass/battle/procedures/mirror_move.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	_world._move(&"metronome", &"normal", status, 0, {"effect": &"metronome", "accuracy": 0})
	var assist := {"effect": &"assist", "accuracy": 0, "target": &"user"}
	_world._move(&"assist", &"normal", status, 0, assist)
	_world._move(&"sleep_talk", &"normal", status, 0, {"effect": &"sleep_talk", "accuracy": 0})
	var nature := {"effect": &"nature_power", "accuracy": 0}
	_world._move(&"nature_power", &"normal", status, 0, nature)
	var first := {"effect": &"me_first", "accuracy": 0, "target": &"adjacent_foe"}
	first["flags"] = [&"protectable"]
	_world._move(&"me_first", &"normal", status, 0, first)
	_world._move(&"energy_ball", &"grass", WgMove.Category.SPECIAL, 90)
	_world._move(&"thunderbolt", &"electric", WgMove.Category.SPECIAL, 90)
	var tap := {"target": &"adjacent_ally"}
	_world._move(&"ally_tap", &"normal", WgMove.Category.PHYSICAL, 40, tap)
	var boost := {"accuracy": 0, "target": &"user_or_adjacent_ally", "effect": &"stat"}
	boost["stat_changes"] = [{"stat": &"attack", "stages": 1}]
	_world._move(&"boost", &"normal", status, 0, boost)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A plainmon knowing `known`, as `more` says.
func _mon(known: Array, more := {}) -> WgPokemon:
	return _world.make(&"plainmon", known, 50, more)


## A wild battle started, no critical hit, the calling lists fresh: the
## player's `own` against the `foe`, two on each side if `double`.
func _battle(own: Array, foe: Array, double := false, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.config.calling = WgCallingConfig.new()
	battle.start()
	battle.events.clear()
	return battle


## A turn, the player's first Pokémon using its move in `slot` (its
## partner's too in a double): the events.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	if battle.setup.double:
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return events


## Metronome draws only `kept`: every other move of the data left out.
func _only(battle: WgBattle, kept: Array) -> void:
	battle.config.calling.metronome_excluded.clear()
	for id in battle.moves.ids():
		if not id in kept:
			battle.config.calling.metronome_excluded.append(String(id))


## The moves `battler` remembers, in order.
func _used(battler: WgBattler) -> Array:
	return battler.history.map(func(entry: Dictionary) -> StringName: return entry["move"].id)


## The values of the message `key` said; empty if none.
func _values(events: Array[WgBattleEvent], key: String) -> Dictionary:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event.values
	return {}


## The HP `battler` lost so far.
func _lost(battler: WgBattler) -> int:
	return battler.max_hp - battler.hp


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


# --- The procedures' table -----------------------------------------------------


func test_the_calling_procedures_are_given_to_the_service() -> void:
	for id: StringName in MoreProcedures.PROCEDURES:
		var move := WgMove.new()
		move.effect = id
		var made := _world.battles.procedure_for(move)
		assert_object(made.get_script()).is_same(MoreProcedures.PROCEDURES[id])


# --- Metronome -----------------------------------------------------------------


func test_metronome_uses_a_move_of_the_data_said_in_place_of_used() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])])
	_only(battle, [&"jab"])
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = 6
	var events := _turn(battle)
	var keys := World.keys(events)
	var said := keys.find("wg.battle.metronome")
	assert_int(said).is_equal(keys.find("wg.battle.used") + 1)
	assert_str(String(_values(events, "wg.battle.metronome")["move"])).is_equal("Jab")
	assert_int(_lost(battle.sides[1][0])).is_greater(0)
	assert_int(own.moves[0].pp).is_equal(9)
	assert_array(_used(own)).is_equal([&"jab", &"metronome"])
	assert_bool(own.history[0]["called"]).is_true()
	assert_bool(own.history[1]["success"]).is_true()


func test_metronome_draws_among_the_moves_left_only() -> void:
	var drawn := {}
	for seed in range(1, 9):
		var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])], false, seed)
		_only(battle, [&"jab", &"tackle"])
		_turn(battle)
		drawn[(battle.sides[0][0] as WgBattler).history[0]["move"].id] = true
	assert_array(drawn.keys()).contains_exactly_in_any_order([&"jab", &"tackle"])


func test_metronome_fails_with_every_move_left_out() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])])
	_only(battle, [])
	var own: WgBattler = battle.sides[0][0]
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	assert_array(_used(own)).is_equal([&"metronome"])
	assert_bool(own.history[0]["success"]).is_false()


func test_metronome_s_move_of_two_turns_plays_its_second_without_pp() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])])
	_only(battle, [&"fly"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.charge.fly"])
	assert_int(_lost(foe)).is_equal(0)
	battle.events.clear()
	battle.play_turn()
	assert_int(_lost(foe)).is_greater(0)
	assert_int(own.moves[0].pp).is_equal(9)


func test_metronome_is_usable_its_move_looked_for_as_it_plays() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])])
	_only(battle, [])
	assert_bool(Calling.new().usable(battle, battle.sides[0][0], _move(&"metronome"))).is_true()


func test_a_caller_keeps_the_tests_of_every_move() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])])
	_only(battle, [&"jab"])
	battle.config.one_species_moves["metronome"] = "flamon"
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	assert_int(_lost(battle.sides[1][0])).is_equal(0)


func test_metronome_s_lists_spell_destiny_bond() -> void:
	var calling := WgCallingConfig.new()
	assert_array(calling.metronome_excluded).contains(["destiny_bond"])
	assert_array(calling.assist_excluded).contains(["destiny_bond"])
	assert_array(calling.metronome_excluded).not_contains(["destiny_bound"])
	assert_array(calling.assist_excluded).not_contains(["destiny_bound"])


# --- The calling helper --------------------------------------------------------


func test_a_move_called_aims_at_a_foe_drawn_never_the_ally() -> void:
	var hit := {}
	for seed in range(1, 9):
		var battle := _battle(
			[_mon([&"metronome"]), _mon([&"splash"])],
			[_mon([&"splash"]), _mon([&"splash"])],
			true,
			seed
		)
		_only(battle, [&"jab"])
		_turn(battle)
		assert_int(_lost(battle.sides[0][1])).is_equal(0)
		for foe: WgBattler in battle.sides[1]:
			if _lost(foe) > 0:
				hit[foe.position] = true
	assert_array(hit.keys()).contains_exactly_in_any_order([0, 1])


func test_a_move_called_on_its_user_s_side_reaches_its_user() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])])
	_only(battle, [&"swords_dance"])
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_int(own.stages.get(&"attack", 0)).is_equal(2)


func test_a_move_called_on_an_ally_alone_aims_at_a_foe_in_a_single_battle() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])])
	_only(battle, [&"ally_tap"])
	_turn(battle)
	assert_int(_lost(battle.sides[1][0])).is_greater(0)


func test_a_move_called_on_its_user_or_an_ally_draws_either() -> void:
	var raised := {}
	for seed in range(1, 9):
		var battle := _battle(
			[_mon([&"metronome"]), _mon([&"splash"])],
			[_mon([&"splash"]), _mon([&"splash"])],
			true,
			seed
		)
		_only(battle, [&"boost"])
		_turn(battle)
		for own: WgBattler in battle.sides[0]:
			if own.stages.get(&"attack", 0) > 0:
				raised[own.position] = true
	assert_array(raised.keys()).contains_exactly_in_any_order([0, 1])


func test_a_move_called_with_one_target_draws_nothing() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])])
	var state := battle.random.state
	Calling.call_move(battle, battle.sides[0][0], _move(&"swords_dance"))
	assert_int(battle.random.state).is_equal(state)


func test_a_move_called_keeps_its_own_conditions() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"splash"])])
	_only(battle, [&"fling"])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	assert_int(_lost(battle.sides[1][0])).is_equal(0)


func test_the_move_last_tried_is_the_one_called_that_turn_only() -> void:
	var battle := _battle([_mon([&"jab"])], [_mon([&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	own.remember(_move(&"jab"), 1, true)
	own.remember(_move(&"tackle"), 1, true)
	assert_object(MirrorMove._last_tried(own)["move"]).is_same(_move(&"tackle"))
	own.remember(_move(&"jab"), 2, true, true)
	own.remember(_move(&"copycat"), 3, true)
	assert_object(MirrorMove._last_tried(own)["move"]).is_same(_move(&"copycat"))
	own.remember(_move(&"jab"), 4, true, true)
	own.remember(_move(&"metronome"), 4, true)
	assert_object(MirrorMove._last_tried(own)["move"]).is_same(_move(&"jab"))


func test_copycat_copies_the_move_metronome_called_not_metronome() -> void:
	var battle := _battle([_mon([&"metronome"])], [_mon([&"copycat"])])
	_only(battle, [&"jab"])
	battle.sides[0][0].stages[&"speed"] = 6
	_turn(battle)
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_used(foe)).is_equal([&"jab", &"copycat"])
	assert_int(_lost(battle.sides[0][0])).is_greater(0)


func test_mirror_move_after_a_call_still_copies_its_target_s_last_move() -> void:
	var battle := _battle([_mon([&"mirror_move"])], [_mon([&"jab"])])
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = -6
	_turn(battle)
	assert_array(_used(own)).is_equal([&"jab", &"mirror_move"])
	assert_int(_lost(battle.sides[1][0])).is_greater(0)


# --- Assist --------------------------------------------------------------------


func test_assist_uses_a_move_of_another_of_its_party() -> void:
	var battle := _battle([_mon([&"assist"]), _mon([&"assist", &"jab"])], [_mon([&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	assert_int(World.keys(events).count("wg.battle.used")).is_equal(2)
	assert_array(_used(own)).is_equal([&"jab", &"assist"])
	assert_int(_lost(battle.sides[1][0])).is_greater(0)
	assert_int(own.moves[0].pp).is_equal(9)


func test_assist_draws_from_a_fainted_one_too() -> void:
	var battle := _battle([_mon([&"assist"]), _mon([&"jab"])], [_mon([&"splash"])])
	(battle.sides[0][1] as WgBattler).hp = 0
	_turn(battle)
	assert_array(_used(battle.sides[0][0])).is_equal([&"jab", &"assist"])


func test_assist_fails_with_none_of_its_party_s_moves_to_call() -> void:
	var alone := _battle([_mon([&"assist", &"jab"])], [_mon([&"splash"])])
	assert_array(World.keys(_turn(alone))).contains(["wg.battle.failed"])
	assert_bool(Calling.new().usable(alone, alone.sides[0][0], _move(&"assist"))).is_false()
	var excluded := _battle([_mon([&"assist"]), _mon([&"metronome"])], [_mon([&"splash"])])
	assert_array(World.keys(_turn(excluded))).contains(["wg.battle.failed"])
	var other := _battle([_mon([&"assist"]), _mon([&"jab"])], [_mon([&"splash"])])
	(other.sides[0][1] as WgBattler).trainer_index = 1
	assert_array(World.keys(_turn(other))).contains(["wg.battle.failed"])


func test_assist_counts_a_move_known_twice_once() -> void:
	var battle := _battle(
		[_mon([&"assist"]), _mon([&"jab"]), _mon([&"jab", &"tackle"])], [_mon([&"splash"])]
	)
	var found := Calling.new().callable_moves(battle, battle.sides[0][0], _move(&"assist"))
	assert_array(found).is_equal([_move(&"jab"), _move(&"tackle")])


func test_assist_without_the_moves_service_calls_nothing() -> void:
	var battle := _battle([_mon([&"assist"]), _mon([&"jab"])], [_mon([&"splash"])])
	battle.moves = null
	var found := Calling.new().callable_moves(battle, battle.sides[0][0], _move(&"assist"))
	assert_array(found).is_empty()


# --- Sleep Talk ----------------------------------------------------------------


func test_sleep_talk_uses_one_of_its_user_s_moves_while_asleep() -> void:
	var battle := _battle([_mon([&"sleep_talk", &"jab"])], [_mon([&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"sleep", own)
	own.status_count = 5
	_turn(battle)
	assert_array(_used(own)).is_equal([&"jab", &"sleep_talk"])
	assert_int(_lost(battle.sides[1][0])).is_greater(0)
	assert_str(own.status).is_equal("sleep")
	assert_int(own.moves[1].pp).is_equal(10)


func test_sleep_talk_fails_from_a_user_awake_or_with_none_to_call() -> void:
	var awake := _battle([_mon([&"sleep_talk", &"jab"])], [_mon([&"splash"])])
	var own: WgBattler = awake.sides[0][0]
	assert_bool(Calling.new().usable(awake, own, _move(&"sleep_talk"))).is_false()
	assert_array(World.keys(_turn(awake))).contains(["wg.battle.failed"])
	var excluded := _battle([_mon([&"sleep_talk", &"metronome"])], [_mon([&"splash"])])
	own = excluded.sides[0][0]
	BattleStatuses.give_status(excluded, own, &"sleep", own)
	own.status_count = 5
	assert_array(World.keys(_turn(excluded))).contains(["wg.battle.failed"])


func test_rest_called_by_sleep_talk_fails_its_user_asleep() -> void:
	var battle := _battle([_mon([&"sleep_talk", &"rest"])], [_mon([&"jab"])])
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"sleep", own)
	own.status_count = 5
	own.hp = own.max_hp / 2
	var keys := World.keys(_turn(battle))
	assert_array(_used(own)).is_equal([&"rest", &"sleep_talk"])
	assert_array(keys).contains(["wg.battle.failed"])
	assert_array(keys).not_contains(["wg.battle.rest.healthy"])
	assert_int(own.hp).is_less(own.max_hp / 2 + 1)


func test_sleep_talk_works_from_a_user_of_comatose() -> void:
	var battle := _battle(
		[_mon([&"sleep_talk", &"jab"], {"ability": &"comatose"})], [_mon([&"splash"])]
	)
	_turn(battle)
	assert_array(_used(battle.sides[0][0])).is_equal([&"jab", &"sleep_talk"])


# --- Nature Power --------------------------------------------------------------


func test_nature_power_turns_into_the_move_of_the_battle_s_place() -> void:
	var battle := _battle([_mon([&"nature_power"])], [_mon([&"splash"])])
	battle.setup.place = &"grass"
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	assert_str(String(_values(events, "wg.battle.nature_power")["move"])).is_equal("Energy Ball")
	assert_int(World.keys(events).count("wg.battle.used")).is_equal(1)
	assert_array(_used(own)).is_equal([&"energy_ball", &"nature_power"])
	assert_int(_lost(battle.sides[1][0])).is_greater(0)


func test_nature_power_on_plain_ground_or_a_terrain() -> void:
	var plain := _battle([_mon([&"nature_power"])], [_mon([&"splash"])])
	_turn(plain)
	assert_array(_used(plain.sides[0][0])).is_equal([&"tri_attack", &"nature_power"])
	var charged := _battle([_mon([&"nature_power"])], [_mon([&"splash"])])
	charged.setup.place = &"grass"
	charged.terrain = Terrain.new(&"electric_terrain", 5, charged)
	_turn(charged)
	assert_array(_used(charged.sides[0][0])).is_equal([&"thunderbolt", &"nature_power"])


func test_nature_power_fails_in_a_place_not_in_its_table() -> void:
	var battle := _battle([_mon([&"nature_power"])], [_mon([&"splash"])])
	battle.setup.place = &"nowhere"
	assert_bool(Calling.new().usable(battle, battle.sides[0][0], _move(&"nature_power"))).is_false()
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	assert_int(_lost(battle.sides[1][0])).is_equal(0)


# --- Me First ------------------------------------------------------------------


func test_me_first_uses_its_target_s_move_first_one_and_a_half_times_as_hard() -> void:
	var plain := _battle([_mon([&"jab"])], [_mon([&"splash"])])
	_turn(plain)
	var once := _lost(plain.sides[1][0])
	var battle := _battle([_mon([&"me_first"])], [_mon([&"jab"])])
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = 6
	_turn(battle)
	assert_int(_lost(battle.sides[1][0])).is_equal(floori(once * 1.5))
	assert_array(_used(own)).is_equal([&"jab", &"me_first"])
	assert_int(_lost(own)).is_greater(0)
	assert_object(own.effect(&"me_first")).is_null()


func test_me_first_s_move_never_misses() -> void:
	for seed in range(1, 7):
		var battle := _battle([_mon([&"me_first"])], [_mon([&"jab"])], false, seed)
		battle.sides[0][0].stages[&"speed"] = 6
		battle.sides[1][0].stages[&"evasion"] = 6
		_turn(battle)
		assert_int(_lost(battle.sides[1][0])).is_greater(0)


func test_me_first_fails_once_its_target_moved_or_on_a_move_left_out() -> void:
	var slow := _battle([_mon([&"me_first"])], [_mon([&"jab"])])
	slow.sides[0][0].stages[&"speed"] = -6
	assert_array(World.keys(_turn(slow))).contains(["wg.battle.failed"])
	assert_array(_used(slow.sides[0][0])).is_equal([&"me_first"])
	assert_bool(slow.sides[0][0].history[0]["success"]).is_false()
	var left_out := _battle([_mon([&"me_first"])], [_mon([&"jab"])])
	left_out.sides[0][0].stages[&"speed"] = 6
	left_out.config.calling.me_first_excluded.append("jab")
	assert_array(World.keys(_turn(left_out))).contains(["wg.battle.failed"])
	assert_int(_lost(left_out.sides[1][0])).is_equal(0)


func test_me_first_copies_a_status_move_as_the_reference() -> void:
	var battle := _battle([_mon([&"me_first"])], [_mon([&"growl"])])
	battle.sides[0][0].stages[&"speed"] = 6
	_turn(battle)
	assert_array(_used(battle.sides[0][0])).is_equal([&"growl", &"me_first"])
	var foe: WgBattler = battle.sides[1][0]
	assert_int(foe.stages.get(&"attack", 0)).is_equal(-1)


func test_me_first_without_a_target_copies_nothing() -> void:
	var battle := _battle([_mon([&"me_first"])], [_mon([&"jab"])])
	var none: Array[WgBattler] = []
	assert_object(MeFirst.copied_move(battle, none)).is_null()


func test_me_first_s_mark_multiplies_the_damage() -> void:
	var mark := MeFirstMark.new()
	assert_float(mark.mod2_multiplier(null, null, null)).is_equal(1.5)
