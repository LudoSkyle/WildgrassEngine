extends GdUnitTestSuite

# The moves that read the move history (design 41, batch 5): Stomping
# Tantrum, Last Resort, Fusion Flare and Fusion Bolt, and the public
# `usable()` check of a procedure.

const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit, the damage's random factor at
## 100: the player's flamon knowing `known` against a plainmon of level 100
## knowing `foe_known`; nothing said yet.
func _battle(known: Array, foe_known: Array = [&"splash"]) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"flamon", known)], [_world.make(&"plainmon", foe_known, 100)]
	)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.config.random_max = 100
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## The power of `move_id` from `user` on `target`.
func _power(battle: WgBattle, move_id: StringName, user: WgBattler, target: WgBattler) -> int:
	var move := _move(move_id)
	return battle.procedures.procedure_for(move).power_of(battle, user, target, move)


## True if `user` may use `move_id` (`usable()` of its procedure).
func _usable(battle: WgBattle, move_id: StringName, user: WgBattler) -> bool:
	var move := _move(move_id)
	return battle.procedures.procedure_for(move).usable(battle, user, move)


## A turn, the player's move in slot `slot` chosen: its events.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## The HP `battler` lost in `events`.
static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> int:
	var lost := 0
	for event in events:
		if event.kind == &"hp" and event.battler == battler and event.to < event.from:
			lost += event.from - event.to
	return lost


# --- Stomping Tantrum ---------------------------------------------------------


func test_stomping_tantrum_doubles_after_its_user_s_last_use_failed() -> void:
	var battle := _battle([&"stomping_tantrum", &"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var found := {"none": _power(battle, &"stomping_tantrum", own, foe)}
	own.remember(_move(&"tackle"), 1, true)
	found["success"] = _power(battle, &"stomping_tantrum", own, foe)
	own.remember(_move(&"tackle"), 2, false)
	found["failure"] = _power(battle, &"stomping_tantrum", own, foe)
	assert_dict(found).is_equal({"none": 75, "success": 75, "failure": 150})


func test_stomping_tantrum_reads_the_whole_turn_of_its_user_s_last_use() -> void:
	# Two uses on a turn (a move calling another): one success that turn is
	# enough, as the reference's.
	var battle := _battle([&"stomping_tantrum", &"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.remember(_move(&"tackle"), 1, false)
	own.remember(_move(&"tackle"), 2, true)
	own.remember(_move(&"splash"), 2, false)
	assert_int(_power(battle, &"stomping_tantrum", own, foe)).is_equal(75)


func test_stomping_tantrum_doubles_after_a_turn_its_user_slept() -> void:
	var battle := _battle([&"stomping_tantrum"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	Statuses.give_status(battle, own, &"sleep", foe)
	own.status_count = 2
	_turn(battle)
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_bool(own.last_failed()).is_true()
	assert_int(_power(battle, &"stomping_tantrum", own, foe)).is_equal(150)


# --- Last Resort --------------------------------------------------------------


func test_last_resort_fails_till_its_user_used_each_of_its_other_moves() -> void:
	var battle := _battle([&"last_resort", &"tackle", &"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var keys := World.keys(_turn(battle))
	assert_bool(keys.has("wg.battle.failed")).is_true()
	assert_int(foe.hp).is_equal(foe.max_hp)
	_turn(battle, 1)
	assert_bool(_usable(battle, &"last_resort", own)).is_false()
	# A use that failed counts too.
	own.remember(_move(&"splash"), battle.turn, false)
	assert_bool(_usable(battle, &"last_resort", own)).is_true()
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)


func test_last_resort_fails_as_its_user_s_only_move_or_one_it_doesn_t_know() -> void:
	var battle := _battle([&"last_resort"])
	var own: WgBattler = battle.sides[0][0]
	own.remember(_move(&"last_resort"), 1, false)
	var found := {"only": _usable(battle, &"last_resort", own)}
	var other := _battle([&"tackle", &"splash"])
	var caller: WgBattler = other.sides[0][0]
	caller.remember(_move(&"tackle"), 1, true)
	caller.remember(_move(&"splash"), 2, true)
	found["unknown"] = _usable(other, &"last_resort", caller)
	assert_dict(found).is_equal({"only": false, "unknown": false})


func test_last_resort_doesn_t_count_a_move_another_called() -> void:
	var battle := _battle([&"last_resort", &"tackle"])
	var own: WgBattler = battle.sides[0][0]
	# Mirror Move's way: a move nothing stops, its user's history marking it.
	battle.use_move(own, _move(&"tackle"), -1, 1, 0, false)
	assert_bool(own.history[-1]["called"]).is_true()
	assert_bool(_usable(battle, &"last_resort", own)).is_false()
	battle.use_move(own, _move(&"tackle"), 1, 1, 0)
	assert_bool(own.history[-1]["called"]).is_false()
	assert_bool(_usable(battle, &"last_resort", own)).is_true()
	# Called with no target left: marked too.
	(battle.sides[1][0] as WgBattler).hp = 0
	battle.use_move(own, _move(&"tackle"), -1, 1, 0, false)
	assert_bool(own.history[-1]["called"]).is_true()
	assert_bool(own.history[-1]["success"]).is_false()


func test_last_resort_keeps_the_base_tests_of_a_move() -> void:
	var battle := _battle([&"last_resort", &"tackle"])
	var own: WgBattler = battle.sides[0][0]
	own.remember(_move(&"tackle"), 1, true)
	assert_bool(_usable(battle, &"last_resort", own)).is_true()
	battle.config.one_species_moves.assign({"last_resort": "plainmon"})
	assert_bool(_usable(battle, &"last_resort", own)).is_false()


# --- Fusion Flare and Fusion Bolt ---------------------------------------------


## The battle of turn 1 under way: the foe chose `planned` and acts
## `foe_order`, the player's flamon `own_order`; the foe's history `used`
## (`[move id, success]` each, on turn 1).
func _fusion(planned: StringName, foe_order: int, own_order: int, used: Array) -> WgBattle:
	var battle := _battle([&"fusion_flare", &"fusion_bolt"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.turn = 1
	foe.last_battle_turn = 1
	foe.planned_move = _move(planned) if not planned.is_empty() else null
	foe.attack_order = foe_order
	own.attack_order = own_order
	for each: Array in used:
		foe.remember(_move(each[0]), 1, each[1])
	return battle


## Fusion Flare's power from the player's flamon in `battle`.
func _flare(battle: WgBattle) -> int:
	return _power(battle, &"fusion_flare", battle.sides[0][0], battle.sides[1][0])


func test_fusion_flare_doubles_right_after_fusion_bolt_this_turn() -> void:
	var found := {
		"after": _flare(_fusion(&"fusion_bolt", 0, 1, [[&"fusion_bolt", true]])),
		"not right after": _flare(_fusion(&"fusion_bolt", 0, 2, [[&"fusion_bolt", true]])),
		"before": _flare(_fusion(&"fusion_bolt", 2, 1, [[&"fusion_bolt", true]])),
		"another move": _flare(_fusion(&"tackle", 0, 1, [[&"fusion_bolt", true]])),
		"no move": _flare(_fusion(&"", -1, 0, [[&"fusion_bolt", true]])),
	}
	(
		assert_dict(found)
		. is_equal(
			{
				"after": 200,
				"not right after": 100,
				"before": 100,
				"another move": 100,
				"no move": 100,
			}
		)
	)


func test_fusion_flare_reads_the_last_success_of_the_pokemon_before() -> void:
	# Its Fusion Bolt failed this turn, its last success still Fusion Bolt:
	# doubled, as the reference's.
	var found := {
		"failed after one":
		_flare(_fusion(&"fusion_bolt", 0, 1, [[&"fusion_bolt", true], [&"fusion_bolt", false]])),
		"other success":
		_flare(_fusion(&"fusion_bolt", 0, 1, [[&"tackle", true], [&"fusion_bolt", false]])),
		"none": _flare(_fusion(&"fusion_bolt", 0, 1, [[&"fusion_bolt", false]])),
	}
	assert_dict(found).is_equal({"failed after one": 200, "other success": 100, "none": 100})


func test_fusion_flare_reads_a_pokemon_of_this_turn_fainted_since() -> void:
	var battle := _fusion(&"fusion_bolt", 0, 1, [[&"fusion_bolt", true]])
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 0
	assert_int(_flare(battle)).is_equal(200)
	foe.last_battle_turn = 0
	assert_int(_flare(battle)).is_equal(100)


func test_fusion_bolt_doubles_right_after_fusion_flare() -> void:
	var battle := _fusion(&"fusion_flare", 0, 1, [[&"fusion_flare", true]])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_int(_power(battle, &"fusion_bolt", own, foe)).is_equal(200)
	assert_int(_flare(battle)).is_equal(100)
	var bolt := _fusion(&"fusion_bolt", 0, 1, [[&"fusion_bolt", true]])
	assert_int(_power(bolt, &"fusion_bolt", bolt.sides[0][0], bolt.sides[1][0])).is_equal(100)


func test_fusion_flare_hits_twice_as_hard_after_the_foe_s_fusion_bolt() -> void:
	# The foe's Fusion Bolt first and weak, its user standing.
	_move(&"fusion_flare").priority = -1
	_move(&"fusion_bolt").power = 1
	var lost := {}
	for foe_move: StringName in [&"fusion_bolt", &"splash"]:
		var battle := _battle([&"fusion_flare"], [foe_move])
		var foe: WgBattler = battle.sides[1][0]
		lost[foe_move] = _lost(_turn(battle), foe)
	assert_int(lost[&"fusion_bolt"]).is_greater(lost[&"splash"] * 3 / 2)
