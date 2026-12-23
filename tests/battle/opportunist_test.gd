extends "res://tests/support/ability_suite.gd"

# Opportunist: a foe's rises, and its focus, taken too.

const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const BANNER := "ability 1 opportunist"


## The words and banners told, the foe's words as any.
static func _heard(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for told in _told(events):
		found.append(told.trim_suffix(".wild").trim_suffix(".foe"))
	return found


static func _heard_turn(battle: WgBattle) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	return _heard(events)


func before_test() -> void:
	super()
	var status := WgMove.Category.STATUS
	var both := [{"stat": &"attack", "stages": 1}, {"stat": &"speed", "stages": 2}]
	_world._move(
		&"shift",
		&"normal",
		status,
		0,
		{"accuracy": 0, "effect": &"self_stat", "stat_changes": both}
	)
	var focus := {"accuracy": 0, "target": &"user", "effect": &"focus_energy"}
	_world._move(&"focus_energy", &"normal", status, 0, focus)
	var cheer := {"accuracy": 0, "target": &"adjacent_ally", "effect": &"dragon_cheer"}
	_world._move(&"dragon_cheer", &"dragon", status, 0, cheer)


## A battle, the player's stages at 0, the foe an Opportunist.
func _facing(move: StringName, ability := &"") -> WgBattle:
	var battle := _battle([_mon(ability, [move])], [_mon(&"opportunist")])
	battle.active(0).stages[&"speed"] = 0
	battle.active(0).set_basis(&"speed", 900)
	return battle


func test_each_rise_is_taken_once_the_move_is_over() -> void:
	var battle := _facing(&"shift")
	var told := _heard_turn(battle)
	assert_int(battle.active(1).stages[&"attack"]).is_equal(1)
	assert_int(battle.active(1).stages[&"speed"]).is_equal(2)
	assert_int(told.count(BANNER)).is_equal(1)
	assert_array(told.slice(told.find(BANNER) - 2, told.find(BANNER) + 3)).is_equal(
		[
			"wg.battle.stat.attack.rose",
			"wg.battle.stat.speed.rose_sharply",
			BANNER,
			"wg.battle.stat.attack.rose",
			"wg.battle.stat.speed.rose_sharply"
		]
	)


func test_two_opportunists_do_not_copy_each_other() -> void:
	var battle := _facing(&"shift", &"opportunist")
	_turn(battle)
	assert_int(battle.active(0).stages[&"attack"]).is_equal(1)
	assert_int(battle.active(1).stages[&"attack"]).is_equal(1)
	assert_bool(battle.active(1).copying_rises).is_false()


func test_outside_an_action_at_once_and_not_a_fall() -> void:
	var battle := _facing(&"splash")
	Statuses.change_stage(battle, battle.active(0), &"defense", 1)
	assert_int(battle.active(1).stages[&"defense"]).is_equal(1)
	battle.events.clear()
	Statuses.change_stage(battle, battle.active(0), &"defense", -1)
	assert_int(battle.active(1).stages[&"defense"]).is_equal(1)
	assert_array(_heard(battle.events)).not_contains([BANNER])


func test_the_rises_of_one_stat_add_up() -> void:
	var battle := _facing(&"splash")
	battle._acting = battle.active(0)
	Statuses.change_stage(battle, battle.active(0), &"defense", 1)
	Statuses.change_stage(battle, battle.active(0), &"defense", 2)
	assert_int(battle.active(1).stages[&"defense"]).is_equal(0)
	battle._acting = null
	battle.events.clear()
	for effect in battle.each_effects([battle.active(1)]):
		effect.on_post_action_event(battle)
	assert_int(battle.active(1).stages[&"defense"]).is_equal(3)
	assert_int(_heard(battle.events).size()).is_equal(2)


func test_an_ally_s_rise_is_not_taken() -> void:
	var battle := _battle([_mon(), _mon()], [_mon(&"opportunist"), _mon()], true)
	Statuses.change_stage(battle, battle.sides[1][1], &"defense", 1)
	assert_int(battle.active(1).stages[&"defense"]).is_equal(0)


func test_focus_energy_is_taken_unless_focused_already() -> void:
	var battle := _facing(&"focus_energy", &"opportunist")
	var told := _heard_turn(battle)
	assert_int(told.count("wg.battle.focused")).is_equal(2)
	assert_int(told.count(BANNER)).is_equal(1)
	assert_int(_critical(battle)).is_equal(2)
	battle = _facing(&"focus_energy")
	_turn(battle)
	battle.active(0).effects.clear()
	assert_array(_heard_turn(battle)).not_contains([BANNER])
	battle.active(1).effects.clear()
	battle.events.clear()
	battle.active(1).ability_effect.on_post_action_event(battle)
	assert_array(_heard(battle.events)).is_empty()


func test_a_focus_taken_by_copying_is_not_taken() -> void:
	var battle := _battle(
		[_mon(&"", [&"focus_energy"]), _mon(&"opportunist")], [_mon(&"opportunist"), _mon()], true
	)
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(_critical(battle)).is_equal(2)
	assert_object((battle.sides[0][1] as WgBattler).effect(&"focus_energy")).is_null()


func test_dragon_cheer_is_taken_by_the_holder_s_own_type() -> void:
	var battle := _battle(
		[_mon(&"", [&"dragon_cheer"]), _mon()], [_mon(&"opportunist"), _mon()], true
	)
	(battle.sides[0][1] as WgBattler).set_types([&"dragon"] as Array[StringName])
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(_critical(battle)).is_equal(1)


func test_one_fainted_takes_nothing() -> void:
	var battle := _facing(&"splash")
	battle.active(1).hp = 0
	Statuses.change_stage(battle, battle.active(0), &"defense", 1)
	battle.active(1).ability_effect.on_foe_stat_rise(battle, battle.active(0), &"defense", 1)
	assert_array(_heard(battle.events)).not_contains([BANNER])
	assert_int(battle.active(1).stages[&"defense"]).is_equal(0)


static func _critical(battle: WgBattle) -> int:
	var foe := battle.active(1)
	return foe.effect(&"focus_energy").critical_count_modifier(foe, null, null)
