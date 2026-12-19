extends GdUnitTestSuite

# Magnet Rise (design 39): its user floats till the end of the fifth turn,
# Ground moves not affecting it.

const World := preload("res://tests/support/battle_world.gd")
const MagnetRise := preload("res://addons/wildgrass/battle/effects/magnet_rise.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


## A wild battle, started, nothing said yet: the player's `own` (made, or a
## plainmon knowing Magnet Rise and Splash), faster, against a mudmon of
## level 10 knowing `foe_moves`.
func _battle(own: Array = [], foe_moves: Array = [&"earthquake"]) -> WgBattle:
	if own.is_empty():
		own = [_world.make(&"plainmon", [&"magnet_rise", &"splash"])]
	var battle := _world.battle(own, [_world.make(&"mudmon", foe_moves, 10)], 1)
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


## The keys of the messages in `events`.
static func _keys(events: Array[WgBattleEvent]) -> Array:
	return (
		events
		. filter(func(event: WgBattleEvent) -> bool: return event.kind == &"message")
		. map(func(event: WgBattleEvent) -> String: return event.key)
	)


func test_it_floats_five_turns_ground_moves_not_affecting_it() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var events := _turn(battle)
	var risen := events.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.magnet_rise"
	)
	assert_int(risen.size()).is_equal(1)
	assert_dict(risen[0].values).is_equal({"pokemon": own.name()})
	assert_array(_keys(events)).contains(["wg.battle.no_effect"])
	assert_int(own.hp).is_equal(own.max_hp)
	for turn in 3:
		_turn(battle, WgBattleChoice.use(1))
	assert_int(own.hp).is_equal(own.max_hp)
	# The fifth turn's end: its words, then the Ground move hits.
	events = _turn(battle, WgBattleChoice.use(1))
	assert_int(own.hp).is_equal(own.max_hp)
	var ended := events.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.magnet_rise.ended"
	)
	assert_int(ended.size()).is_equal(1)
	assert_dict(ended[0].values).is_equal({"pokemon": own.name()})
	assert_object(own.effect(&"magnet_rise")).is_null()
	_turn(battle, WgBattleChoice.use(1))
	assert_int(own.hp).is_less(own.max_hp)


func test_a_wild_one_s_words() -> void:
	var battle := _battle([_world.make(&"plainmon", [&"splash"])], [&"magnet_rise"])
	assert_array(_keys(_turn(battle))).contains(["wg.battle.magnet_rise.wild"])
	assert_object(battle.active(1).effect(&"magnet_rise")).is_not_null()


func test_it_fails_on_a_user_held_down_or_under_gravity() -> void:
	for held: StringName in [&"magnet_rise", &"ingrain", &"smack_down", &"iron_ball", &"gravity"]:
		var battle := _battle([], [&"splash"])
		var own := battle.active(0)
		if held == &"iron_ball":
			own.held_item = &"iron_ball"
		elif held == &"gravity":
			var gravity := WgBattleEffect.new()
			gravity.name = &"gravity"
			battle.field_effects.append(gravity)
		else:
			var effect := WgBattleEffect.new()
			effect.name = held
			own.add_effect(effect)
		var keys := _keys(_turn(battle))
		assert_array(keys).contains(["wg.battle.failed"])
		assert_array(keys).not_contains(["wg.battle.magnet_rise"])


func test_an_iron_ball_that_works_not_lets_it_float() -> void:
	var own := _world.make(
		&"plainmon", [&"magnet_rise"], 50, {"ability": &"klutz", "held_item": &"iron_ball"}
	)
	var battle := _battle([own], [&"splash"])
	assert_array(_keys(_turn(battle))).contains(["wg.battle.magnet_rise"])


func test_held_down_after_it_floats_a_ground_move_hits() -> void:
	var battle := _battle([_world.make(&"plainmon", [&"splash"])])
	var own := battle.active(0)
	own.add_effect(MagnetRise.new())
	own.held_item = &"iron_ball"
	_turn(battle)
	assert_int(own.hp).is_less(own.max_hp)


func test_a_ground_status_move_still_affects_it() -> void:
	var battle := _battle([_world.make(&"plainmon", [&"splash"])], [&"sand_attack"])
	var own := battle.active(0)
	own.add_effect(MagnetRise.new())
	_turn(battle)
	assert_int(own.stages[&"accuracy"]).is_equal(-1)


func test_smack_down_and_thousand_arrows_bring_it_down_its_float_ended_first() -> void:
	for id: StringName in [&"smack_down", &"thousand_arrows"]:
		var battle := _battle([_world.make(&"plainmon", [&"splash"])], [id])
		var own := battle.active(0)
		own.add_effect(MagnetRise.new())
		var keys := _keys(_turn(battle))
		assert_int(own.hp).is_less(own.max_hp)
		var ended := keys.find("wg.battle.magnet_rise.ended")
		assert_int(ended).is_greater(-1)
		assert_int(keys.find("wg.battle.fell_down")).is_greater(ended)
		assert_object(own.effect(&"magnet_rise")).is_null()
		assert_bool(battle.is_grounded(own)).is_true()


func test_baton_pass_passes_it_anew() -> void:
	var own := [_world.make(&"plainmon", [&"baton_pass"]), _world.make(&"aquamon", [&"splash"])]
	var battle := _battle(own, [&"splash"])
	var rise := MagnetRise.new()
	battle.active(0).add_effect(rise)
	rise.counter = 1
	_turn(battle)
	battle.replace(1)
	# Five turns anew, one less at this turn's end.
	assert_int(battle.active(0).effect(&"magnet_rise").counter).is_equal(4)
