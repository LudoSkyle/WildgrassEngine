extends GdUnitTestSuite

# Pay Day (design 39, batch 1): the coins a Pokémon of the player's party
# scatters, and their payment as the battle ends, with a trainer's money or
# picked up after a wild battle.

const World := preload("res://tests/support/battle_world.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const StudioBattleTexts := preload("res://addons/wildgrass/studio/studio_battle_texts.gd")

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
		trainer.title = "Youngster"
		trainer.name = "Joey"
		trainer.money = money
		battle.setup.trainers.assign([trainer])
	battle.setup.player = "Red"
	battle.start()
	return battle


## The player's Pokémon of `level` knowing Pay Day, holding `item`.
func _payer(level := 20, item := &"") -> WgPokemon:
	return _world.make(&"plainmon", [&"pay_day"], level, {"held_item": item})


## A foe the blows don't knock out.
func _sturdy() -> WgPokemon:
	return _world.make(&"plainmon", [&"splash"], 100)


## A double beside Lou, whose Pokémon knows Pay Day, the player's only
## Splash, against Amy's two the blows don't knock out; started.
func _beside_lou() -> WgBattle:
	var own := [_world.make(&"plainmon", [&"splash"], 50)]
	var setup := WgBattleSetup.wild(own + [_payer(50)], [_sturdy(), _sturdy()])
	setup.kind = &"trainer"
	setup.double = true
	setup.player = "Red"
	for name: String in ["Amy", "Lou"]:
		var trainer := WgTrainer.new()
		trainer.id = StringName(name.to_lower())
		trainer.name = name
		(setup.trainers if name == "Amy" else setup.allies).append(trainer)
	setup.trainer_bags.assign([{}])
	setup.ally_bags.assign([{}])
	setup.trainer_indexes[0].assign([0, 1])
	var battle := _world.battles.create(setup)
	battle.seed_all(1)
	battle.config.random_min = 100
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	return events


func _message(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


# --- The coins scattered -------------------------------------------------------------


func test_each_use_scatters_its_user_s_level_times_five_and_says_so() -> void:
	var battle := _battle([_payer(20)], [_sturdy()])
	var keys := World.keys(_turn(battle))
	assert_int(keys.count("wg.battle.pay_day.scattered")).is_equal(1)
	assert_int(battle.coins).is_equal(20 * 5)
	_turn(battle)
	assert_int(battle.coins).is_equal(2 * 20 * 5)


func test_a_foe_s_or_an_ally_trainer_s_pay_day_scatters_none_and_says_nothing() -> void:
	var foe_s := _battle([_world.make(&"plainmon", [&"splash"], 100)], [_payer(20)])
	assert_array(World.keys(_turn(foe_s))).not_contains(["wg.battle.pay_day.scattered"])
	assert_int(foe_s.coins).is_equal(0)
	var ally_s := _beside_lou()
	var events := _turn(ally_s)
	var foes: Array[WgBattler] = [ally_s.active(1, 0), ally_s.active(1, 1)]
	assert_bool(foes.any(func(foe: WgBattler) -> bool: return foe.hp < foe.max_hp)).is_true()
	assert_array(World.keys(events)).not_contains(["wg.battle.pay_day.scattered"])
	assert_int(ally_s.coins).is_equal(0)


func test_a_blow_a_doll_took_scatters_none() -> void:
	var battle := _battle([_payer(20)], [_sturdy()])
	var foe: WgBattler = battle.sides[1][0]
	foe.add_effect(Substitute.new(battle, foe))
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.substitute.took.wild"])
	assert_array(keys).not_contains(["wg.battle.pay_day.scattered"])
	assert_int(battle.coins).is_equal(0)


# --- Their payment -------------------------------------------------------------------


func test_a_wild_battle_won_picks_them_up_after_the_experience() -> void:
	var battle := _battle([_payer(20)], [_world.make(&"plainmon", [&"splash"], 5)])
	battle.sides[1][0].hp = 1
	var events := _turn(battle)
	assert_str(battle.result).is_equal("won")
	var keys := World.keys(events)
	assert_str(keys.back()).is_equal("wg.battle.pay_day.picked_up")
	assert_int(keys.find("wg.battle.pay_day.picked_up")).is_greater(
		keys.find("wg.battle.pay_day.scattered")
	)
	assert_dict(_message(events, "wg.battle.pay_day.picked_up").values).is_equal(
		{"player": "Red", "money": 20 * 5}
	)
	assert_int(battle.prize).is_equal(20 * 5)


func test_a_wild_battle_pays_them_won_its_foe_fled_or_caught_not_run_from_lost_or_roared_away(
) -> void:
	for case: Array in [
		[&"won", 100],
		[&"foe_fled", 100],
		[&"caught", 100],
		[&"fled", 0],
		[&"lost", 0],
		[&"blown_away", 0],
	]:
		var battle := _battle([_payer(20)], [_sturdy()])
		battle.coins = 100
		battle.events.clear()
		BattleEnd.finish(battle, case[0])
		var said := World.keys(battle.events).has("wg.battle.pay_day.picked_up")
		assert_int(battle.prize).override_failure_message(str(case)).is_equal(case[1])
		assert_bool(said).override_failure_message(str(case)).is_equal(case[1] > 0)


func test_no_coins_nothing_picked_up_nor_said() -> void:
	var battle := _battle([_payer(20)], [_sturdy()])
	BattleEnd.finish(battle, &"won")
	assert_int(battle.prize).is_equal(0)
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.pay_day.picked_up"])


func test_a_trainer_s_battle_adds_them_to_its_money_before_an_amulet_coin_doubles_it() -> void:
	for case: Array in [[&"", 20 * 7 + 10 * 5], [&"amulet_coin", (20 * 7 + 10 * 5) * 2]]:
		var battle := _battle(
			[_payer(10, case[0])], [_world.make(&"flamon", [&"splash"], 7)], &"trainer"
		)
		battle.sides[1][0].hp = 1
		var events := _turn(battle)
		assert_str(battle.result).is_equal("won")
		assert_int(battle.prize).override_failure_message(str(case)).is_equal(case[1])
		assert_int(_message(events, "wg.battle.trainer.prize").values["money"]).is_equal(case[1])
		assert_array(World.keys(events)).not_contains(["wg.battle.pay_day.picked_up"])


func test_a_trainer_of_no_money_still_gives_the_coins() -> void:
	var battle := _battle([_payer(10)], [_world.make(&"flamon", [&"splash"], 7)], &"trainer", 0)
	battle.sides[1][0].hp = 1
	var events := _turn(battle)
	assert_int(battle.prize).is_equal(10 * 5)
	assert_object(_message(events, "wg.battle.trainer.prize")).is_not_null()


func test_an_amulet_coin_doubles_the_coins_picked_up_as_the_main_games() -> void:
	var battle := _battle([_payer(20, &"amulet_coin")], [_world.make(&"plainmon", [&"splash"], 5)])
	battle.sides[1][0].hp = 1
	var events := _turn(battle)
	assert_int(battle.prize).is_equal(20 * 5 * 2)
	assert_int(_message(events, "wg.battle.pay_day.picked_up").values["money"]).is_equal(200)


func test_studio_s_pay_day_lines_are_one_each_about_no_pokemon() -> void:
	var labels := StudioBattleTexts.labels()
	assert_str(labels["wg.battle.pay_day.scattered"]).is_equal("100018:128")
	assert_str(labels["wg.battle.pay_day.picked_up"]).is_equal("100018:61")
	for key: String in ["wg.battle.pay_day.scattered", "wg.battle.pay_day.picked_up"]:
		assert_bool(labels.has(key + ".wild") or labels.has(key + ".foe")).is_false()
