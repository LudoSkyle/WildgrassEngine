extends GdUnitTestSuite

# Happy Hour (design 39): on the field till the battle ends, it doubles the
# money won, a trainer's with Pay Day's coins or the coins picked up after a
# wild battle, and once more with an Amulet Coin.

const World := preload("res://tests/support/battle_world.gd")
const MagicRoom := preload("res://addons/wildgrass/battle/effects/magic_room.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A battle of `kind` started, the player "Red", no critical hit; a
## trainer's battle against Joey, of `money`.
func _battle(own: Array, foe: Array, kind := &"wild", money := 20) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	if kind == &"trainer":
		var trainer := WgTrainer.new()
		trainer.id = &"joey"
		trainer.name = "Joey"
		trainer.money = money
		battle.setup.trainers.assign([trainer])
	battle.setup.player = "Red"
	battle.start()
	return battle


## The player's Pokémon of level 10 knowing Happy Hour, then `move`, holding
## `item`.
func _host(move := &"tackle", item := &"") -> WgPokemon:
	return _world.make(&"plainmon", [&"happy_hour", move], 10, {"held_item": item})


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	return events


## Happy Hour used, then the foe at 1 HP knocked out with the second move.
func _won(battle: WgBattle) -> Array[WgBattleEvent]:
	_turn(battle)
	battle.sides[1][0].hp = 1
	var events := _turn(battle, WgBattleChoice.use(1))
	assert_str(battle.result).is_equal("won")
	return events


func _message(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


func _hours(battle: WgBattle) -> int:
	return (
		battle
		. field_effects
		. filter(func(effect: WgBattleEffect) -> bool: return effect.name == &"happy_hour")
		. size()
	)


func test_it_comes_on_the_field_with_its_words_till_the_battle_ends() -> void:
	var battle := _battle([_host()], [_world.make(&"plainmon", [&"splash"], 100)])
	var keys := World.keys(_turn(battle))
	assert_int(keys.find("wg.battle.happy_hour")).is_equal(keys.find("wg.battle.used") + 1)
	assert_int(_hours(battle)).is_equal(1)
	for i in 8:
		_turn(battle, WgBattleChoice.use(1))
	assert_int(_hours(battle)).is_equal(1)


func test_used_again_it_does_nothing_more() -> void:
	var battle := _battle([_host()], [_world.make(&"plainmon", [&"splash"], 100)])
	assert_bool(_moved(battle, _turn(battle))).is_true()
	var events := _turn(battle)
	var keys := World.keys(events)
	assert_bool(keys.has("wg.battle.used")).is_true()
	assert_array(keys).not_contains(["wg.battle.happy_hour", "wg.battle.failed"])
	assert_bool(_moved(battle, events)).is_false()
	assert_int(_hours(battle)).is_equal(1)


## Whether the player's Pokémon's move went through (a `moved` event).
func _moved(battle: WgBattle, events: Array[WgBattleEvent]) -> bool:
	var own: WgBattler = battle.sides[0][0]
	return events.any(
		func(event: WgBattleEvent) -> bool: return event.kind == &"moved" and event.battler == own
	)


func test_a_trainer_s_money_is_doubled_and_doubled_again_by_an_amulet_coin() -> void:
	for case: Array in [[&"", 20 * 7 * 2], [&"amulet_coin", 20 * 7 * 4]]:
		var battle := _battle(
			[_host(&"tackle", case[0])], [_world.make(&"flamon", [&"splash"], 7)], &"trainer"
		)
		var events := _won(battle)
		assert_int(battle.prize).override_failure_message(str(case)).is_equal(case[1])
		assert_int(_message(events, "wg.battle.trainer.prize").values["money"]).is_equal(case[1])


func test_pay_day_s_coins_are_doubled_with_a_trainer_s_money() -> void:
	var battle := _battle([_host(&"pay_day")], [_world.make(&"flamon", [&"splash"], 7)], &"trainer")
	_won(battle)
	assert_int(battle.prize).is_equal((20 * 7 + 10 * 5) * 2)


func test_the_coins_picked_up_after_a_wild_battle_are_not_doubled_as_the_reference() -> void:
	for case: Array in [[&"", 10 * 5], [&"amulet_coin", 10 * 5 * 2]]:
		var battle := _battle(
			[_host(&"pay_day", case[0])], [_world.make(&"plainmon", [&"splash"], 5)]
		)
		var events := _won(battle)
		var said := _message(events, "wg.battle.pay_day.picked_up")
		assert_int(battle.prize).override_failure_message(str(case)).is_equal(case[1])
		assert_int(said.values["money"]).is_equal(case[1])


func test_the_foe_s_use_doubles_it_too() -> void:
	var foe := _world.make(&"flamon", [&"happy_hour"], 7)
	var own := _world.make(&"plainmon", [&"splash", &"tackle"], 10)
	var battle := _battle([own], [foe], &"trainer")
	var keys := World.keys(_turn(battle))
	assert_bool(keys.has("wg.battle.happy_hour")).is_true()
	battle.sides[1][0].hp = 1
	_turn(battle, WgBattleChoice.use(1))
	assert_str(battle.result).is_equal("won")
	assert_int(battle.prize).is_equal(20 * 7 * 2)


func test_without_it_the_money_is_not_doubled() -> void:
	var battle := _battle([_host()], [_world.make(&"flamon", [&"splash"], 7)], &"trainer")
	battle.sides[1][0].hp = 1
	_turn(battle, WgBattleChoice.use(1))
	assert_int(battle.prize).is_equal(20 * 7)


func test_another_field_effect_neither_doubles_it_nor_holds_it_back() -> void:
	var foe := _world.make(&"flamon", [&"splash"], 7)
	var battle := _battle([_host()], [foe], &"trainer")
	battle.field_effects.append(MagicRoom.new(50))
	var keys := World.keys(_turn(battle))
	assert_bool(keys.has("wg.battle.happy_hour")).is_true()
	assert_int(_hours(battle)).is_equal(1)
	var plain := _battle([_host()], [_world.make(&"flamon", [&"splash"], 7)], &"trainer")
	plain.field_effects.append(MagicRoom.new(50))
	plain.sides[1][0].hp = 1
	_turn(plain, WgBattleChoice.use(1))
	assert_int(plain.prize).is_equal(20 * 7)
