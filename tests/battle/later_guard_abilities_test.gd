extends "res://tests/support/ability_suite.gd"

# The later games' abilities keeping something off their holder, or giving
# it something back: Good as Gold, Purifying Salt, Guard Dog, Ball Fetch,
# Cud Chew.

const BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func _ball(id: StringName, consumed := true) -> void:
	var item := WgItem.new()
	item.id = id
	item.kind = &"ball"
	item.name = String(id).capitalize()
	item.battle_usable = true
	item.consumed = consumed
	# Never caught.
	item.data = {"catch_rate": 0.0}
	_world.items.register(item)
	_world.bag.add(id, 5 if consumed else 1)
	_world.species.find(&"plainmon").forms[0].catch_rate = 45


func _sitrus() -> WgItem:
	var item := WgItem.new()
	item.id = &"sitrus_berry"
	item.name = "Sitrus Berry"
	item.data = {"berry": {}}
	return item


func _throw(battle: WgBattle, ball: StringName) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use_item(ball))
	events.append_array(battle.play_turn())
	return _told(events)


func _fetcher(held := &"") -> WgPokemon:
	return _world.make(&"plainmon", [&"splash"], 50, {"ability": &"ball_fetch", "held_item": held})


func test_good_as_gold_keeps_a_status_move_off() -> void:
	var battle := _battle([_mon(&"", [&"growl"])], [_mon(&"good_as_gold")])
	assert_array(_turn(battle)).contains(["ability 1 good_as_gold", "wg.battle.no_effect.wild"])
	assert_int(battle.active(1).stages[&"attack"]).is_equal(0)


func test_good_as_gold_lets_a_blow_and_its_own_move_through() -> void:
	_world._move(&"sharpen_all", &"normal", WgMove.Category.STATUS, 0, {"target": &"user"})
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"good_as_gold", [&"sharpen_all"])])
	assert_array(_turn(battle)).not_contains(["ability 1 good_as_gold"])
	assert_int(battle.active(1).hp).is_less(battle.active(1).max_hp)


func test_good_as_gold_lets_a_move_on_all_and_a_mold_breaker_s_through() -> void:
	_change(&"growl", {"target": &"all_pokemon"})
	var all := _battle([_mon(&"", [&"growl"])], [_mon(&"good_as_gold")])
	_turn(all)
	assert_int(all.active(1).stages[&"attack"]).is_equal(-1)
	_change(&"growl", {"target": &"adjacent_all_foe"})
	var broken := _battle([_mon(&"mold_breaker", [&"growl"])], [_mon(&"good_as_gold")])
	_turn(broken)
	assert_int(broken.active(1).stages[&"attack"]).is_equal(-1)


func test_good_as_gold_keeps_memento_s_user_standing() -> void:
	_world._move(
		&"memento",
		&"dark",
		WgMove.Category.STATUS,
		0,
		{"effect": &"memento", "stat_changes": [{"stat": &"attack", "stages": -2}]}
	)
	var battle := _battle([_mon(&"", [&"memento"])], [_mon(&"good_as_gold")])
	_turn(battle)
	assert_bool(battle.active(0).is_alive()).is_true()
	assert_int(battle.active(1).stages[&"attack"]).is_equal(0)


func test_purifying_salt_keeps_every_major_status_off() -> void:
	var battle := _battle([_mon()], [_mon(&"purifying_salt")])
	var foe := battle.active(1)
	for status: StringName in [&"poison", &"toxic", &"burn", &"paralysis", &"freeze", &"sleep"]:
		battle.events.clear()
		assert_bool(BattleStatuses.give_status(battle, foe, status, battle.active(0))).is_false()
		assert_str(foe.status).is_empty()
		assert_array(_told(battle.events)).contains(["ability 1 purifying_salt"])
	assert_bool(BattleStatuses.give_status(battle, battle.active(0), &"burn", foe)).is_true()


func test_purifying_salt_does_not_keep_a_mold_breaker_s_off_nor_cure_it() -> void:
	var battle := _battle([_mon(&"mold_breaker")], [_mon(&"purifying_salt")])
	var foe := battle.active(1)
	assert_bool(BattleStatuses.give_status(battle, foe, &"burn", battle.active(0))).is_true()
	_turn(battle)
	assert_str(foe.status).is_equal("burn")


## The HP a `type` blow of `user` takes from a holder of `ability`.
func _lost(type: StringName, user: StringName, ability: StringName) -> int:
	_world._move(&"blow", type, WgMove.Category.SPECIAL, 80)
	var battle := _battle([_mon(user, [&"blow"])], [_mon(ability, [&"splash"], &"flamon")])
	_turn(battle)
	return battle.active(1).max_hp - battle.active(1).hp


func test_purifying_salt_halves_a_ghost_blow_s_attack() -> void:
	var usual := _lost(&"ghost", &"", &"")
	assert_int(_lost(&"ghost", &"", &"purifying_salt")).is_between(
		int(usual * 0.45), int(usual * 0.55)
	)
	assert_int(_lost(&"ghost", &"mold_breaker", &"purifying_salt")).is_equal(usual)
	assert_int(_lost(&"ghost", &"purifying_salt", &"")).is_equal(usual)
	assert_int(_lost(&"normal", &"", &"purifying_salt")).is_equal(_lost(&"normal", &"", &""))


func test_purifying_salt_makes_rest_fail() -> void:
	_world._move(
		&"rest", &"psychic", WgMove.Category.STATUS, 0, {"effect": &"rest", "target": &"user"}
	)
	var battle := _battle([_mon(&"purifying_salt", [&"rest"])], [_mon()])
	battle.active(0).hp = 1
	assert_array(_turn(battle)).contains(["ability 0 purifying_salt", "wg.battle.rest.stays_awake"])
	assert_int(battle.active(0).hp).is_equal(1)


func test_guard_dog_gains_attack_from_intimidate() -> void:
	var battle := _battle([_mon(), _mon(&"intimidate")], [_mon(&"guard_dog")])
	battle.choose(WgBattleChoice.switch_to(1))
	assert_array(_told(battle.play_turn())).contains(["ability 1 guard_dog"])
	assert_int(battle.active(1).stages[&"attack"]).is_equal(1)
	var usual := _battle([_mon(), _mon(&"intimidate")], [_mon(&"own_tempo")])
	usual.choose(WgBattleChoice.switch_to(1))
	usual.play_turn()
	assert_int(usual.active(1).stages[&"attack"]).is_equal(0)


func test_guard_dog_is_not_made_to_leave() -> void:
	_change(&"roar", {"target": &"adjacent_pokemon"})
	for user: StringName in [&"", &"mold_breaker"]:
		var battle := _world.battle(
			[_mon(user, [&"roar"])], [_mon(&"guard_dog"), _mon()], 1, &"trainer"
		)
		battle.start()
		var first: WgBattler = battle.sides[1][0]
		battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
		assert_bool(first.on_field()).is_equal(user.is_empty())


func test_ball_fetch_takes_back_the_first_ball_lost_once() -> void:
	_ball(&"poke_ball")
	_ball(&"great_ball")
	var battle := _battle([_fetcher(&"oran_berry")], [_mon()])
	var own := battle.active(0)
	_throw(battle, &"poke_ball")
	assert_str(own.held_item).is_equal("oran_berry")
	BattleItems.change_item(battle, own, &"", null, null)
	assert_array(_throw(battle, &"great_ball")).contains(["ability 0 ball_fetch"])
	assert_str(own.held_item).is_equal("poke_ball")
	assert_str(own.kept_item).is_equal("poke_ball")
	BattleItems.change_item(battle, own, &"", null, null)
	_throw(battle, &"great_ball")
	assert_str(own.held_item).is_empty()


func test_ball_fetch_does_nothing_with_no_ball_lost_nor_to_a_foe() -> void:
	_ball(&"poke_ball")
	_ball(&"kept_ball", false)
	var battle := _battle([_fetcher()], [_fetcher()])
	assert_array(_turn(battle)).not_contains(["ability 0 ball_fetch"])
	_throw(battle, &"kept_ball")
	assert_str(battle.active(0).held_item).is_empty()
	_throw(battle, &"poke_ball")
	assert_str(battle.active(0).held_item).is_equal("poke_ball")
	var foe_s := _battle([_mon()], [_fetcher()])
	assert_array(_throw(foe_s, &"poke_ball")).not_contains(["ability 1 ball_fetch"])
	assert_str(foe_s.active(1).held_item).is_empty()


## A holder of Cud Chew that has just eaten a Sitrus Berry, at 1 HP.
func _chewer() -> WgBattle:
	var berry := {"ability": &"cud_chew", "held_item": &"sitrus_berry"}
	_world.items.register(_sitrus())
	var battle := _battle([_world.make(&"plainmon", [&"splash"], 50, berry), _mon()], [_mon()])
	battle.active(0).hp = 1
	return battle


func test_cud_chew_eats_its_berry_again_at_the_end_of_the_next_turn_once() -> void:
	var battle := _chewer()
	var own := battle.active(0)
	@warning_ignore("integer_division")
	var part := own.max_hp / 4
	assert_array(_turn(battle)).not_contains(["ability 0 cud_chew"])
	assert_int(own.hp).is_equal(1 + part)
	assert_array(_turn(battle)).contains(["ability 0 cud_chew"])
	assert_int(own.hp).is_equal(1 + 2 * part)
	for turn in 2:
		assert_array(_turn(battle)).not_contains(["ability 0 cud_chew"])
	assert_int(own.hp).is_equal(1 + 2 * part)


func test_cud_chew_waits_for_the_next_turn_after_a_berry_eaten_in_this_one() -> void:
	var battle := _chewer()
	var own := battle.active(0)
	@warning_ignore("integer_division")
	own.hp = own.max_hp / 2 + 1
	battle.active(1).moves[0].move = &"tackle"
	assert_array(_turn(battle)).not_contains(["ability 0 cud_chew"])
	assert_str(own.held_item).is_empty()
	assert_array(_turn(battle)).contains(["ability 0 cud_chew"])


func test_cud_chew_forgets_its_berry_as_it_leaves() -> void:
	var battle := _chewer()
	_turn(battle)
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	battle.choose(WgBattleChoice.switch_to(0))
	assert_array(_told(battle.play_turn())).not_contains(["ability 0 cud_chew"])
	assert_array(_turn(battle)).not_contains(["ability 0 cud_chew"])
