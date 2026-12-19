extends GdUnitTestSuite

# A Pokémon out of reach is hidden on the screen (feature 33, step 5), as
# the reference's: a `reach` event, `out` once it went (Fly, Bounce, Dig,
# Dive, Sky Drop's carrier and the one it carries), `back` once it comes
# back; the screen's side:
# out_of_reach_screen_test.gd.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


## A started battle, nothing said yet, no critical hit: the player's
## plainmon knowing `moves`, faster, against a leafmon of level 100 knowing
## `foe_moves`.
func _battle(moves: Array, foe_moves: Array = [&"splash"], foe_level := 100) -> WgBattle:
	var own := [_world.make(&"plainmon", moves)]
	var battle := _world.battle(own, [_world.make(&"leafmon", foe_moves, foe_level)])
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.active(0).stages[&"speed"] = 6
	battle.events.clear()
	return battle


## A turn, the player's move `slot` used unless forced: what is said and
## shown, a `reach` event as `out`/`back` and its species.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return _said(events)


static func _said(events: Array[WgBattleEvent]) -> Array[String]:
	var found := World.said(events)
	for at in events.size():
		if events[at].kind == &"reach":
			found[at] = "%s %s" % [events[at].what, events[at].battler.pokemon.species]
	return found


## `said`'s lines of `kept` only.
static func _only(said: Array[String], kept: Array) -> Array[String]:
	var found: Array[String] = []
	for line in said:
		if line in kept:
			found.append(line)
	return found


func test_each_move_out_of_reach_hides_its_user_after_its_words_and_shows_it_before_its_blow(
) -> void:
	for move: StringName in [&"fly", &"bounce", &"dig", &"dive"]:
		var battle := _battle([move])
		var charge := "wg.battle.charge." + String(move)
		var kept := [charge, "out plainmon", "back plainmon", "wg.battle.used", "hp leafmon"]
		assert_array(_only(_turn(battle), kept)).is_equal(
			["wg.battle.used", charge, "out plainmon"]
		)
		assert_bool(battle.active(0).hidden).is_true()
		assert_array(_only(_turn(battle), kept)).is_equal(
			["wg.battle.used", "back plainmon", "hp leafmon"]
		)
		assert_bool(battle.active(0).hidden).is_false()


func test_a_charge_in_plain_sight_hides_nothing() -> void:
	var battle := _battle([&"skull_bash"])
	var said := _turn(battle) + _turn(battle)
	assert_array(said).not_contains(["reach plainmon", "out plainmon", "back plainmon"])


func test_kept_from_its_blow_it_comes_back() -> void:
	var battle := _battle([&"fly"], [&"tackle"])
	battle.config.sleep_min = 5
	battle.config.sleep_max = 5
	_turn(battle)
	BattleStatuses.give_status(battle, battle.active(0), &"sleep")
	var said := _turn(battle)
	assert_array(_only(said, ["back plainmon", "hp plainmon"])).is_equal(
		["back plainmon", "hp plainmon"]
	)
	assert_bool(battle.active(0).hidden).is_false()


func test_brought_down_by_smack_down_it_comes_back_before_it_crashes() -> void:
	var battle := _battle([&"splash", &"smack_down"], [&"fly"])
	assert_array(_only(_turn(battle), ["out leafmon"])).is_equal(["out leafmon"])
	var said := _turn(battle, 1)
	var back := said.find("back leafmon")
	assert_int(back).is_greater(-1)
	assert_int(said.find("hp leafmon")).is_less(back)
	assert_int(said.find("wg.battle.crashed.wild")).is_greater(back)


func test_sky_drop_hides_both_and_shows_each_before_its_part_of_the_blow() -> void:
	var battle := _battle([&"sky_drop"], [&"splash"], 5)
	var kept := [
		"wg.battle.sky_drop.at_wild",
		"out plainmon",
		"out leafmon",
		"back plainmon",
		"back leafmon",
		"wg.battle.freed_from_sky_drop.wild",
		"hp leafmon"
	]
	assert_array(_only(_turn(battle), kept)).is_equal(
		["wg.battle.sky_drop.at_wild", "out plainmon", "out leafmon"]
	)
	assert_array(_only(_turn(battle), kept)).is_equal(
		["back plainmon", "back leafmon", "wg.battle.freed_from_sky_drop.wild", "hp leafmon"]
	)


func test_its_carrier_fainting_the_one_carried_comes_back_before_it_crashes() -> void:
	var battle := _battle([&"sky_drop"], [&"splash"], 5)
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	battle.events.clear()
	battle.hurt(own, own.hp)
	var said := _said(battle.events)
	var back := said.find("back leafmon")
	assert_int(back).is_greater(-1)
	assert_int(said.find("wg.battle.crashed.wild")).is_greater(back)
	assert_array(said).not_contains(["back plainmon"])
	assert_bool(own.hidden).is_false()
	assert_bool(foe.hidden).is_false()


func test_fainting_hidden_it_is_not_shown_back() -> void:
	var own := [_world.make(&"plainmon", [&"dig"]), _world.make(&"plainmon", [&"tackle"])]
	var battle := _world.battle(own, [_world.make(&"leafmon", [&"earthquake"])])
	battle.start()
	var digger := battle.active(0)
	digger.stages[&"speed"] = 6
	digger.hp = 1
	battle.events.clear()
	var said := _turn(battle)
	assert_bool(digger.is_alive()).is_false()
	assert_array(said).contains(["out plainmon", "faint plainmon"])
	assert_array(said).not_contains(["back plainmon"])
	assert_bool(digger.hidden).is_false()
	battle.show_reach()
	assert_array(_said(battle.events)).not_contains(["back plainmon"])


func test_its_carrier_kept_from_its_blow_both_come_back() -> void:
	var battle := _battle([&"sky_drop"], [&"splash"], 5)
	battle.config.sleep_min = 5
	battle.config.sleep_max = 5
	_turn(battle)
	BattleStatuses.give_status(battle, battle.active(0), &"sleep")
	var said := _turn(battle)
	var kept := ["back plainmon", "back leafmon", "wg.battle.used.wild"]
	assert_array(_only(said, kept)).is_equal(kept)


func test_dragged_out_hidden_it_is_not_shown_back_and_the_next_one_is_seen() -> void:
	var foes := [_world.make(&"leafmon", [&"fly"]), _world.make(&"flamon", [&"splash"])]
	var battle := _world.battle([_world.make(&"plainmon", [&"whirlwind"])], foes, 1, &"trainer")
	battle.start()
	var flyer := battle.active(1)
	battle.events.clear()
	var said := _turn(battle)
	assert_array(said).contains(["out leafmon", "recall leafmon"])
	assert_array(said).not_contains(["back leafmon"])
	assert_bool(flyer.hidden).is_false()
	assert_object(battle.active(1)).is_not_same(flyer)
	assert_bool(battle.active(1).hidden).is_false()
