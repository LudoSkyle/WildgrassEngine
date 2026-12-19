extends GdUnitTestSuite

# Curse (design 39): a Ghost type cuts half its HP and curses its target,
# which loses a quarter of its HP at each end of turn; another type's
# Speed falls, its Attack and Defense rise.

const World := preload("res://tests/support/battle_world.gd")
const Curse := preload("res://addons/wildgrass/battle/effects/curse.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


## A battle of `kind`, started, nothing said yet: the player's `own` (made,
## or a spookmon knowing Curse and Splash), faster, against a leafmon
## knowing `foe_moves`, with `foe_ability`.
func _battle(
	own: Array = [], foe_moves: Array = [&"splash"], foe_ability := &"", kind := &"wild"
) -> WgBattle:
	if own.is_empty():
		own = [_world.make(&"spookmon", [&"curse", &"splash"])]
	var foe := _world.make(&"leafmon", foe_moves, 50, {"ability": foe_ability})
	var battle := _world.battle(own, [foe], 1, kind)
	battle.start()
	battle.active(0).stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's `choice`: its events.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## The messages in `events` whose key begins with `start`.
static func _said(events: Array[WgBattleEvent], start: String) -> Array[WgBattleEvent]:
	return events.filter(
		func(event: WgBattleEvent) -> bool:
			return event.kind == &"message" and event.key.begins_with(start)
	)


func test_a_ghost_cuts_half_its_hp_and_curses_a_quarter_each_turn_end() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	var events := _turn(battle)
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 2)
	var cursed := _said(events, "wg.battle.curse")
	assert_int(cursed.size()).is_equal(1)
	assert_str(cursed[0].key).is_equal("wg.battle.curse.at_wild")
	assert_dict(cursed[0].values).is_equal({"pokemon": own.name(), "target": foe.name()})
	# Its HP lost first, then its words.
	var lost := events.find_custom(
		func(event: WgBattleEvent) -> bool: return event.kind == &"hp" and event.battler == own
	)
	assert_int(lost).is_less(events.find(cursed[0]))
	var afflicted := _said(events, "wg.battle.afflicted")
	assert_int(afflicted.size()).is_equal(1)
	assert_str(afflicted[0].key).is_equal("wg.battle.afflicted.wild")
	assert_dict(afflicted[0].values).is_equal({"pokemon": foe.name()})
	assert_int(foe.hp).is_equal(foe.max_hp - foe.max_hp / 4)
	_turn(battle, WgBattleChoice.use(1))
	assert_int(foe.hp).is_equal(foe.max_hp - 2 * (foe.max_hp / 4))


func test_a_trainer_s_ghost_curses_the_player_s() -> void:
	var own := [_world.make(&"leafmon", [&"splash"])]
	var battle := _world.battle(own, [_world.make(&"spookmon", [&"curse"])], 1, &"trainer")
	battle.start()
	battle.events.clear()
	var events := _turn(battle)
	(
		assert_array(
			_said(events, "wg.battle.curse").map(func(e: WgBattleEvent) -> String: return e.key)
		)
		. is_equal(["wg.battle.curse.foe"])
	)
	(
		assert_array(
			_said(events, "wg.battle.afflicted").map(func(e: WgBattleEvent) -> String: return e.key)
		)
		. is_equal(["wg.battle.afflicted"])
	)


func test_it_fails_on_a_cursed_target_its_user_keeping_its_hp() -> void:
	var battle := _battle()
	var own := battle.active(0)
	battle.active(1).add_effect(Curse.new())
	var events := _turn(battle)
	(
		assert_array(events.map(func(e: WgBattleEvent) -> String: return e.key))
		. contains(["wg.battle.failed"])
	)
	assert_int(own.hp).is_equal(own.max_hp)
	assert_array(_said(events, "wg.battle.curse")).is_empty()


func test_its_user_fainting_of_it_curses_all_the_same_one_hp_at_least() -> void:
	var battle := _battle()
	var own := battle.active(0)
	own.max_hp = 1
	own.hp = 1
	_turn(battle)
	assert_bool(own.is_alive()).is_false()
	assert_object(battle.active(1).effect(&"curse")).is_not_null()


func test_a_quarter_is_one_hp_at_least() -> void:
	var battle := _battle([_world.make(&"plainmon", [&"splash"])])
	var foe := battle.active(1)
	foe.add_effect(Curse.new())
	foe.max_hp = 3
	foe.hp = 3
	_turn(battle)
	assert_int(foe.hp).is_equal(2)


func test_magic_guard_keeps_the_curse_s_hurt_off() -> void:
	var battle := _battle([], [&"splash"], &"magic_guard")
	var foe := battle.active(1)
	var events := _turn(battle)
	assert_object(foe.effect(&"curse")).is_not_null()
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_array(_said(events, "wg.battle.afflicted")).is_empty()


func test_a_doll_does_not_keep_it_off() -> void:
	var battle := _battle()
	var foe := battle.active(1)
	foe.add_effect(Substitute.new(battle, foe))
	_turn(battle)
	assert_object(foe.effect(&"curse")).is_not_null()


func test_a_prankster_ghost_s_does_not_affect_a_dark_type() -> void:
	var battle := _battle([_world.make(&"spookmon", [&"curse"], 50, {"ability": &"prankster"})])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.add_type(&"dark")
	var events := _turn(battle)
	assert_array(_said(events, "wg.battle.no_effect")).has_size(1)
	assert_object(foe.effect(&"curse")).is_null()
	assert_int(own.hp).is_equal(own.max_hp)


func test_another_type_s_speed_falls_then_its_attack_and_defense_rise_whatever_its_target() -> void:
	var battle := _battle([_world.make(&"plainmon", [&"curse"], 50, {"ability": &"prankster"})])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.add_type(&"dark")
	var events := _turn(battle)
	var stats := _said(events, "wg.battle.stat.").map(
		func(event: WgBattleEvent) -> String: return event.key.split(".")[3]
	)
	assert_array(stats).is_equal(["speed", "attack", "defense"])
	assert_int(own.stages[&"speed"]).is_equal(0)
	assert_int(own.stages[&"attack"]).is_equal(1)
	assert_int(own.stages[&"defense"]).is_equal(1)
	assert_int(own.hp).is_equal(own.max_hp)
	assert_object(foe.effect(&"curse")).is_null()
	assert_array(_said(events, "wg.battle.no_effect")).is_empty()


func test_baton_pass_passes_it() -> void:
	var own := [_world.make(&"plainmon", [&"baton_pass"]), _world.make(&"aquamon", [&"splash"])]
	var battle := _battle(own)
	var curse := Curse.new()
	battle.active(0).add_effect(curse)
	_turn(battle)
	battle.replace(1)
	var next := battle.active(0)
	var passed := next.effect(&"curse")
	assert_object(passed).is_not_null()
	assert_object(passed).is_not_same(curse)
	assert_int(next.hp).is_equal(next.max_hp - next.max_hp / 4)
