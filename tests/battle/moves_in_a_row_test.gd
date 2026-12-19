extends GdUnitTestSuite

# The moves whose power or stage comes from uses in a row (design 41, batch
# 6): Fury Cutter, Echoed Voice, Rage.

const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const FuryCutter := preload("res://addons/wildgrass/battle/effects/fury_cutter.gd")
const Rage := preload("res://addons/wildgrass/battle/effects/rage.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit, the damage's random factor at
## 100: the player's flamon of level `level` knowing `known` against a
## plainmon of level 100 knowing `foe_known`; nothing said yet.
func _battle(known: Array, foe_known: Array = [&"splash"], level := 50) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"flamon", known, level)], [_world.make(&"plainmon", foe_known, 100)]
	)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.config.random_max = 100
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## The power of the player's `move_id` on the next turn.
func _next_power(battle: WgBattle, move_id: StringName) -> int:
	var move := _move(move_id)
	battle.turn += 1
	var power := battle.procedures.procedure_for(move).power_of(
		battle, battle.sides[0][0], battle.sides[1][0], move
	)
	battle.turn -= 1
	return power


## A turn, the player's move in slot `slot` chosen: its events.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


# --- Fury Cutter --------------------------------------------------------------


func test_fury_cutter_doubles_with_each_success_in_a_row_up_to_160() -> void:
	var battle := _battle([&"fury_cutter"])
	var foe: WgBattler = battle.sides[1][0]
	var found: Array[int] = [_next_power(battle, &"fury_cutter")]
	for each in 3:
		foe.hp = foe.max_hp
		_turn(battle)
		found.append(_next_power(battle, &"fury_cutter"))
	assert_array(found).is_equal([40, 80, 160, 160])


func test_fury_cutter_s_row_holds_through_mirror_move_and_ends_on_a_miss_or_another() -> void:
	var battle := _battle([&"fury_cutter"])
	var own: WgBattler = battle.sides[0][0]
	var row := FuryCutter.new(&"fury_cutter")
	own.add_effect(row)
	row.uses = 2
	var found := {}
	own.remember(_move(&"fury_cutter"), 1, true)
	battle.turn = 1
	found["in a row"] = _next_power(battle, &"fury_cutter")
	own.remember(_move(&"mirror_move"), 2, true)
	battle.turn = 2
	found["mirror move"] = _next_power(battle, &"fury_cutter")
	own.remember(_move(&"fury_cutter"), 3, false)
	battle.turn = 3
	found["missed"] = _next_power(battle, &"fury_cutter")
	own.remember(_move(&"tackle"), 4, true)
	battle.turn = 4
	found["another"] = _next_power(battle, &"fury_cutter")
	(
		assert_dict(found)
		. is_equal(
			{
				"in a row": 160,
				"mirror move": 160,
				"missed": 40,
				"another": 40,
			}
		)
	)
	# Reading its power changes nothing.
	assert_int(row.uses).is_equal(2)


func test_fury_cutter_s_broken_row_starts_again_on_a_blow_its_doll_took() -> void:
	var battle := _battle([&"fury_cutter", &"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	for slot: int in [0, 0, 1]:
		foe.hp = foe.max_hp
		_turn(battle, slot)
	var row := own.effect(&"fury_cutter") as FuryCutter
	assert_int(row.uses).is_equal(2)
	foe.add_effect(Substitute.new(battle, foe))
	_turn(battle)
	# Its doll took the blow: no success added, the row started again.
	assert_int(row.uses).is_equal(0)
	assert_int(_next_power(battle, &"fury_cutter")).is_equal(40)


# --- Echoed Voice -------------------------------------------------------------


func test_echoed_voice_grows_40_each_turn_in_a_row_up_to_200() -> void:
	var battle := _battle([&"echoed_voice"])
	var foe: WgBattler = battle.sides[1][0]
	var found: Array[int] = [_next_power(battle, &"echoed_voice")]
	for each in 5:
		foe.hp = foe.max_hp
		_turn(battle)
		found.append(_next_power(battle, &"echoed_voice"))
	assert_array(found).is_equal([40, 80, 120, 160, 200, 200])


func test_echoed_voice_s_echo_ends_on_a_turn_none_uses_it() -> void:
	var battle := _battle([&"echoed_voice", &"tackle"])
	_turn(battle)
	_turn(battle)
	assert_int(_next_power(battle, &"echoed_voice")).is_equal(120)
	_turn(battle, 1)
	assert_int(_next_power(battle, &"echoed_voice")).is_equal(40)


func test_echoed_voice_counts_a_foe_s_use_and_a_use_its_user_slept_through() -> void:
	var foe_s := _battle([&"splash"], [&"echoed_voice"])
	_turn(foe_s)
	assert_int(_next_power(foe_s, &"echoed_voice")).is_equal(80)
	var asleep := _battle([&"echoed_voice"])
	var own: WgBattler = asleep.sides[0][0]
	Statuses.give_status(asleep, own, &"sleep", asleep.sides[1][0])
	own.status_count = 3
	_turn(asleep)
	assert_int(asleep.sides[1][0].hp).is_equal(asleep.sides[1][0].max_hp)
	assert_int(_next_power(asleep, &"echoed_voice")).is_equal(80)


# --- Rage ---------------------------------------------------------------------


func test_rage_raises_its_user_s_attack_on_each_blow_it_takes() -> void:
	# The foe's Tackle after its Rage.
	_move(&"tackle").priority = -1
	var battle := _battle([&"rage"], [&"tackle"], 100)
	var own: WgBattler = battle.sides[0][0]
	var keys := World.keys(_turn(battle))
	assert_bool(keys.has("wg.battle.rage")).is_true()
	assert_int(own.stages[&"attack"]).is_equal(1)
	_turn(battle)
	assert_int(own.stages[&"attack"]).is_equal(2)
	var rages := own.effects.filter(
		func(effect: WgBattleEffect) -> bool: return effect.name == &"rage"
	)
	assert_int(rages.size()).is_equal(1)


func test_rage_holds_through_a_missed_rage_and_ends_after_another_success() -> void:
	var battle := _battle([&"rage"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var rage := Rage.new()
	own.add_effect(rage)
	own.remember(_move(&"rage"), 1, true)
	own.remember(_move(&"rage"), 2, false)
	rage.on_post_damage(battle, own, 5, foe, _move(&"tackle"))
	assert_int(own.stages[&"attack"]).is_equal(1)
	# Not a move's blow, nor one on another: nothing.
	rage.on_post_damage(battle, own, 5, null, null)
	rage.on_post_damage(battle, own, 5, null, _move(&"tackle"))
	rage.on_post_damage(battle, foe, 5, own, _move(&"tackle"))
	assert_int(own.stages[&"attack"]).is_equal(1)
	assert_bool(rage.is_dead()).is_false()
	own.remember(_move(&"tackle"), 3, true)
	rage.on_post_damage(battle, own, 5, foe, _move(&"tackle"))
	assert_int(own.stages[&"attack"]).is_equal(1)
	assert_bool(rage.is_dead()).is_true()
