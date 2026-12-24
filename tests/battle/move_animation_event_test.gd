extends GdUnitTestSuite

# The move animations' event (feature 47): written by a move's procedure
# after the accuracy, before the damage; again for each blow after the
# first; none for a status move with nothing left to apply, nor for a move
# that missed; a two-turn move's first turn writes its `charge` part; the
# field's moves write it once they can work.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


func _use(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## Each animation event of `user`: `[move, targets, part]`.
static func _animations(events: Array[WgBattleEvent], user: WgBattler) -> Array:
	var found := []
	for event in events:
		if event.kind == &"animation" and event.battler == user and "part" in event.values:
			found.append([event.what, event.values["targets"], event.values["part"]])
	return found


## Where the first event of `kind` concerning `battler` is, -1 if none.
static func _at(events: Array[WgBattleEvent], kind: StringName, battler: WgBattler) -> int:
	for at in events.size():
		if events[at].kind == kind and events[at].battler == battler:
			return at
	return -1


func test_a_move_s_animation_comes_after_its_words_and_before_its_damage() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"])], [_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var events := _use(battle)
	assert_array(_animations(events, own)).is_equal([[&"tackle", [foe], &""]])
	var used := -1
	for at in events.size():
		if events[at].key == "wg.battle.used" and events[at].battler == own:
			used = at
			break
	var shown := _at(events, &"animation", own)
	assert_int(shown).is_greater(used)
	assert_int(shown).is_less(_at(events, &"hp", foe))
	assert_int(used).is_greater_equal(0)


func test_a_move_that_reaches_none_has_no_animation() -> void:
	# Tackle on a Ghost.
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"])], [_world.make(&"spookmon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var events := _use(battle)
	assert_int(_at(events, &"hp", battle.sides[1][0])).is_equal(-1)
	assert_array(_animations(events, own)).is_empty()
	assert_int(_animations(events, battle.sides[1][0]).size()).is_equal(1)


func test_each_blow_after_the_first_plays_it_again() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"double_slap"])], [_world.make(&"flamon", [&"splash"])]
	)
	battle.config.multi_hit_counts.assign([3])
	var own: WgBattler = battle.sides[0][0]
	var events := _use(battle)
	assert_int(_animations(events, own).size()).is_equal(3)
	# Each one before its blow.
	var blows := 0
	var shown := 0
	for event in events:
		if event.kind == &"animation" and event.battler == own:
			shown += 1
		elif event.kind == &"hp" and event.battler == battle.sides[1][0]:
			blows += 1
			assert_int(shown).is_equal(blows)


func test_a_status_move_with_nothing_left_to_apply_has_none() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"growl"])], [_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_animations(_use(battle), own)).is_equal([[&"growl", [foe], &""]])
	foe.stages[&"attack"] = -WgBattler.MOST_STAGE
	assert_array(_animations(_use(battle), own)).is_empty()


func test_a_status_move_with_neither_status_nor_stage_plays_it() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"splash"])], [_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	assert_int(_animations(_use(battle), own).size()).is_equal(1)


func test_a_two_turn_move_charges_then_strikes() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"skull_bash"])], [_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_animations(_use(battle), own)).is_equal([[&"skull_bash", [foe], &"charge"]])
	var second := battle.play_turn()
	assert_array(_animations(second, own)).is_equal([[&"skull_bash", [foe], &""]])


func test_a_weather_move_plays_it_unless_its_weather_is_on() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"rain_dance"])], [_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	assert_int(_animations(_use(battle), own).size()).is_equal(1)
	assert_array(_animations(_use(battle), own)).is_empty()


func test_a_side_s_guard_plays_it_only_once_it_works() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"protect"])], [_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	assert_array(_animations(_use(battle), own)).is_equal([[&"protect", [own], &""]])


func test_triple_kick_and_beat_up_play_it_before_each_blow() -> void:
	_world.moves.find(&"triple_kick").accuracy = 0
	var battle := _battle(
		[_world.make(&"plainmon", [&"triple_kick"])], [_world.make(&"flamon", [&"splash"])]
	)
	var foe: WgBattler = battle.sides[1][0]
	foe.max_hp = 999
	foe.hp = 999
	assert_int(_animations(_use(battle), battle.sides[0][0]).size()).is_equal(3)
	_world._move(
		&"beat_up", &"normal", WgMove.Category.PHYSICAL, 0, {"accuracy": 0, "effect": &"beat_up"}
	)
	var party := [
		_world.make(&"plainmon", [&"beat_up"]), _world.make(&"plainmon"), _world.make(&"plainmon")
	]
	battle = _battle(party, [_world.make(&"flamon", [&"splash"])])
	foe = battle.sides[1][0]
	foe.max_hp = 999
	foe.hp = 999
	assert_int(_animations(_use(battle), battle.sides[0][0]).size()).is_equal(3)


func test_a_status_given_plays_it_unless_the_target_has_one() -> void:
	_world.moves.find(&"thunder_wave").accuracy = 0
	var battle := _battle(
		[_world.make(&"plainmon", [&"thunder_wave"])], [_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.status = &"burn"
	assert_array(_animations(_use(battle), own)).is_empty()
	foe.status = &""
	assert_int(_animations(_use(battle), own).size()).is_equal(1)


func test_a_room_brought_or_taken_away_plays_it_and_a_lock_too() -> void:
	var status := WgMove.Category.STATUS
	_world._move(
		&"trick_room",
		&"psychic",
		status,
		0,
		{"accuracy": 0, "target": &"all_pokemon", "effect": &"trick_room", "priority": -7}
	)
	_world._move(
		&"fairy_lock", &"fairy", status, 0, {"target": &"all_pokemon", "effect": &"cantflee"}
	)
	var battle := _battle(
		[_world.make(&"plainmon", [&"trick_room", &"fairy_lock"])],
		[_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	# Brought, then taken away.
	assert_int(_animations(_use(battle), own).size()).is_equal(1)
	assert_int(_animations(_use(battle), own).size()).is_equal(1)
	assert_int(_animations(_use(battle, 1), own).size()).is_equal(1)


func test_a_calling_move_plays_its_own_then_the_called_one_s() -> void:
	var status := WgMove.Category.STATUS
	_world._move(&"metronome", &"normal", status, 0, {"effect": &"metronome", "accuracy": 0})
	var battle := _battle(
		[_world.make(&"plainmon", [&"metronome"])], [_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var shown := _animations(_use(battle), own)
	assert_int(shown.size()).is_greater_equal(1)
	assert_str(String(shown[0][0])).is_equal("metronome")


func test_sky_drop_lifting_plays_its_charge_on_the_one_lifted() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"sky_drop"])], [_world.make(&"flamon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_animations(_use(battle), own)).is_equal([[&"sky_drop", [foe], &"charge"]])


func test_bide_plays_it_only_as_it_is_unleashed() -> void:
	_world._move(
		&"bide", &"normal", WgMove.Category.PHYSICAL, 0, {"accuracy": 0, "effect": &"bide"}
	)
	var battle := _battle(
		[_world.make(&"plainmon", [&"bide"], 50)], [_world.make(&"plainmon", [&"tackle"], 50)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_animations(_use(battle), own)).is_equal([[&"bide", [foe], &"charge"]])
	assert_array(_animations(battle.play_turn(), own)).is_equal([[&"bide", [foe], &"charge"]])
	assert_array(_animations(battle.play_turn(), own)).is_equal([[&"bide", [foe], &""]])


func test_a_foreseen_attack_plays_it_as_it_falls() -> void:
	_world.moves.find(&"future_sight").accuracy = 0
	var battle := _battle(
		[_world.make(&"plainmon", [&"future_sight"], 100)],
		[_world.make(&"plainmon", [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_animations(_use(battle), own)).is_equal([[&"future_sight", [foe], &"charge"]])
	# Foreseen already: it fails, nothing played.
	assert_array(_animations(_use(battle), own)).is_empty()
	var falls := _use(battle)
	assert_array(_animations(falls, own)).is_equal([[&"future_sight", [foe], &""]])
	assert_int(_at(falls, &"animation", own)).is_less(_at(falls, &"hp", foe))


func test_a_move_that_only_fails_has_none() -> void:
	_world._move(
		&"encore", &"normal", WgMove.Category.STATUS, 0, {"accuracy": 0, "effect": &"encore"}
	)
	var battle := _battle(
		[_world.make(&"plainmon", [&"encore"], 100)], [_world.make(&"flamon", [&"splash"], 5)]
	)
	var own: WgBattler = battle.sides[0][0]
	# The foe has used no move yet.
	var events := _use(battle)
	assert_array(World.keys(events)).contains(["wg.battle.failed"])
	assert_array(_animations(events, own)).is_empty()
	assert_int(_animations(_use(battle), own).size()).is_equal(1)
