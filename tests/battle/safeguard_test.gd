extends GdUnitTestSuite

# Safeguard (design 39): no status given to a Pokémon on its side but by
# itself, for 5 turns.

const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Safeguard := preload("res://addons/wildgrass/battle/effects/safeguard.gd")
const Drowsiness := preload("res://addons/wildgrass/battle/effects/drowsiness.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


func _mon(moves: Array = [&"splash"], ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability})


## A wild battle, started, nothing said yet, the player's Pokémon faster;
## `double` two on each side.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.active(0, 0).stages[&"speed"] = 1
	battle.events.clear()
	return battle


## Safeguard raised on `side`.
static func _guard(battle: WgBattle, side: int) -> Safeguard:
	var guard := Safeguard.new(side)
	Statuses.add_side_effect(battle, side, guard)
	return guard


## A turn, the player's Pokémon choosing its move `slot` on the first foe;
## what is said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot, 1, 0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_it_guards_its_user_s_side_for_5_turns_then_ends_with_its_words() -> void:
	var battle := _battle([_mon([&"safeguard", &"splash"])], [_mon([&"confuse_ray"])])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.safeguard", "wg.battle.safeguard.protected"])
	assert_object(battle.active(0).effect(&"confusion")).is_null()
	for turn in 3:
		said = _turn(battle, 1)
		assert_array(said).contains(["wg.battle.safeguard.protected"])
		assert_array(said).not_contains(["wg.battle.safeguard.ended"])
	said = _turn(battle, 1)
	assert_str(said[said.size() - 1]).is_equal("wg.battle.safeguard.ended")
	assert_object(Statuses.side_effect(battle, 0, &"safeguard")).is_null()


func test_a_foe_s_raised_with_its_words_and_again_while_up_it_fails() -> void:
	var battle := _battle([_mon()], [_mon([&"safeguard"])])
	assert_array(_turn(battle)).contains(["wg.battle.safeguard.foe"])
	var guard := Statuses.side_effect(battle, 1, &"safeguard")
	assert_object(guard).is_not_null()
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.safeguard.foe"])
	assert_object(Statuses.side_effect(battle, 1, &"safeguard")).is_same(guard)
	guard.kill()
	guard.on_delete(battle)
	assert_str(World.said(battle.events).back()).is_equal("wg.battle.safeguard.ended.foe")


func test_a_foe_s_an_ally_s_or_no_one_s_status_is_kept_off_its_own_is_not() -> void:
	var battle := _battle([_mon(), _mon()], [_mon(), _mon()], true)
	var own := battle.active(0, 0)
	var ally := battle.active(0, 1)
	var foe := battle.active(1, 0)
	_guard(battle, 0)
	for launcher: WgBattler in [foe, ally, null]:
		battle.events.clear()
		assert_bool(Statuses.give_status(battle, own, &"burn", launcher)).is_false()
		assert_array(World.said(battle.events)).contains(["wg.battle.safeguard.protected"])
	assert_bool(Statuses.give_status(battle, own, &"confusion", foe)).is_false()
	assert_str(String(own.status)).is_empty()
	assert_bool(Statuses.give_status(battle, own, &"confusion", own)).is_true()
	assert_bool(Statuses.give_status(battle, foe, &"burn", own)).is_true()


func test_a_damaging_move_s_status_or_flinch_is_kept_off_unsaid() -> void:
	for move: StringName in [&"fire_fang", &"astonish"]:
		var battle := _battle([_mon([&"splash"])], [_mon([move])])
		battle.active(0).stages[&"speed"] = -1
		_guard(battle, 0)
		var said := _turn(battle)
		assert_array(said).not_contains(["wg.battle.safeguard.protected"])
		assert_str(String(battle.active(0).status)).is_empty()
		assert_object(battle.active(0).effect(&"flinch")).is_null()
		assert_array(said).contains(["wg.battle.used"])


func test_yawn_fails_on_its_target_s_side_but_an_infiltrator_s() -> void:
	for ability: StringName in [&"", &"infiltrator"]:
		var battle := _battle([_mon([&"yawn"], ability)], [_mon()])
		_guard(battle, 1)
		var said := _turn(battle)
		var drowsy := battle.active(1).effect(&"drowsiness")
		if ability.is_empty():
			assert_array(said).contains(["wg.battle.failed"])
			assert_object(drowsy).is_null()
		else:
			assert_object(drowsy).is_not_null()


func test_yawn_s_sleep_once_due_goes_through_other_sleep_does_not() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := battle.active(0)
	var foe := battle.active(1)
	_guard(battle, 1)
	var drowsiness := Drowsiness.new(own)
	foe.add_effect(drowsiness)
	assert_bool(Statuses.give_status(battle, foe, &"sleep", own)).is_false()
	drowsiness.due = true
	assert_bool(Statuses.give_status(battle, foe, &"paralysis", own)).is_false()
	assert_bool(Statuses.give_status(battle, foe, &"sleep", own)).is_true()


func test_yawn_before_it_still_puts_its_target_to_sleep() -> void:
	var battle := _battle([_mon([&"yawn", &"splash"])], [_mon([&"safeguard"])])
	assert_array(_turn(battle)).contains(["wg.battle.yawn.drowsy.wild", "wg.battle.safeguard.foe"])
	_turn(battle, 1)
	assert_str(String(battle.active(1).status)).is_equal("sleep")


func test_an_infiltrator_goes_past_it_its_banner_shown() -> void:
	var battle := _battle([_mon([&"splash"], &"infiltrator")], [_mon()])
	var own := battle.active(0)
	_guard(battle, 1)
	assert_bool(Statuses.give_status(battle, battle.active(1), &"burn", own)).is_true()
	var banners := battle.events.filter(
		func(event: WgBattleEvent) -> bool: return event.kind == &"ability"
	)
	assert_int(banners.size()).is_equal(1)
	assert_object(banners[0].battler).is_same(own)
	assert_str(String(banners[0].what)).is_equal("infiltrator")
	assert_array(World.said(battle.events)).not_contains(["wg.battle.safeguard.protected"])


func test_rest_and_a_rampage_s_fatigue_go_through() -> void:
	var battle := _battle([_mon([&"rest"])], [_mon()])
	_guard(battle, 0)
	battle.active(0).hp = 1
	_turn(battle)
	assert_str(String(battle.active(0).status)).is_equal("sleep")
	for turns: int in [1, 2]:
		battle = _battle([_mon([&"outrage"])], [_mon()])
		battle.config.rampage_turns.assign([turns])
		battle.active(1).hp = 10000
		_guard(battle, 0)
		for turn in turns:
			_turn(battle)
		assert_object(battle.active(0).effect(&"confusion")).is_not_null()


func test_court_change_takes_it_across_guarding_its_new_side() -> void:
	var battle := _battle([_mon([&"court_change"])], [_mon()])
	var guard := _guard(battle, 1)
	_turn(battle)
	assert_int(guard.side).is_equal(0)
	(
		assert_bool(Statuses.give_status(battle, battle.active(0), &"burn", battle.active(1)))
		. is_false()
	)
	assert_bool(Statuses.give_status(battle, battle.active(1), &"burn", battle.active(0))).is_true()
