extends GdUnitTestSuite

# Switches in the middle of a turn (feature 33, step 5f): U-turn and Volt
# Switch, Roar and Whirlwind, Dragon Tail and Circle Throw.

const World := preload("res://tests/support/battle_world.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit, the damage's random factor at 100,
## the player's Pokémon faster unless `own_first` is false.
func _battle(own: Array, foe: Array, kind := &"wild", own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6 if own_first else -6
	return battle


## `count` plainmons knowing `moves`.
func _party(moves: Array, count: int, level := 50) -> Array:
	var party := []
	for _index in count:
		party.append(_world.make(&"plainmon", moves, level))
	return party


## A turn: the player's move `slot` chosen; the keys said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return World.keys(events)


# --- U-turn -----------------------------------------------------------------


func test_u_turn_first_the_player_chooses_who_comes_then_the_foe_acts() -> void:
	var battle := _battle(_party([&"u_turn"], 3), _party([&"growl"], 1))
	var own: WgBattler = battle.sides[0][0]
	var next: WgBattler = battle.sides[0][1]
	(battle.sides[0][2] as WgBattler).pokemon.steps_left = 10
	var foe: WgBattler = battle.sides[1][0]
	var keys := _turn(battle)
	assert_bool(foe.hp < foe.max_hp).is_true()
	assert_array(keys).not_contains(["wg.battle.used.wild"])
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	assert_int(battle.turn).is_equal(1)
	# Paused: nothing else is played.
	assert_array(battle.choose(WgBattleChoice.use(0))).is_empty()
	assert_array(battle.choose(WgBattleChoice.run())).is_empty()
	assert_bool(battle.is_over()).is_false()
	assert_array(battle.play_turn()).is_empty()
	assert_array(battle.replace(0)).is_empty()
	# An egg can't come.
	assert_array(battle.replace(2)).is_empty()
	assert_array(battle.replace(5)).is_empty()
	keys = World.keys(battle.replace(1))
	var gone := keys.find_custom(
		func(key: String) -> bool: return key.begins_with("wg.battle.come_back")
	)
	assert_int(gone).is_greater(-1)
	assert_int(keys.find("wg.battle.used.wild")).is_greater(gone)
	assert_bool(own.on_field()).is_false()
	assert_bool(next.on_field()).is_true()
	# Growl on the one that came.
	assert_int(next.stages[&"attack"]).is_equal(-1)
	assert_int(own.stages[&"attack"]).is_equal(0)
	assert_int(battle.turn).is_equal(1)
	assert_str(String(battle.needs()["kind"])).is_equal("choice")
	_turn(battle)
	assert_int(battle.turn).is_equal(2)


func test_u_turn_second_the_end_of_turn_comes_once_after_the_choice() -> void:
	var battle := _battle(_party([&"u_turn"], 2), _party([&"growl"], 1), &"wild", false)
	battle.weather = Weather.new(&"sandstorm", 5)
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.used.wild", "wg.battle.used"])
	assert_array(keys).not_contains(["wg.battle.sandstorm.raging"])
	keys = World.keys(battle.replace(1))
	assert_int(keys.count("wg.battle.sandstorm.raging")).is_equal(1)
	assert_int(battle.weather.get(&"turns")).is_equal(4)


func test_u_turn_knocking_out_the_last_foe_switches_nothing() -> void:
	var battle := _battle(_party([&"u_turn"], 2), [_world.make(&"plainmon", [&"growl"], 5)])
	battle.sides[1][0].hp = 1
	_turn(battle)
	assert_str(String(battle.result)).is_equal("won")
	assert_bool((battle.sides[0][0] as WgBattler).on_field()).is_true()


func test_u_turn_with_no_one_to_come_stays() -> void:
	var battle := _battle(_party([&"u_turn"], 1), _party([&"growl"], 1))
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.used.wild"])
	assert_str(String(battle.needs()["kind"])).is_equal("choice")
	# A fainted one or an egg can't come.
	battle = _battle(_party([&"u_turn"], 3), _party([&"growl"], 1))
	(battle.sides[0][1] as WgBattler).hp = 0
	(battle.sides[0][2] as WgBattler).pokemon.steps_left = 10
	_turn(battle)
	assert_str(String(battle.needs()["kind"])).is_equal("choice")


func test_u_turn_leaves_even_held_by_mean_look() -> void:
	var battle := _battle(_party([&"u_turn"], 2), _party([&"mean_look"], 1), &"wild", false)
	_turn(battle)
	assert_str(String(battle.needs()["kind"])).is_equal("replace")


func test_volt_switch_kept_off_leaves_not() -> void:
	var battle := _battle(_party([&"volt_switch"], 2), [_world.make(&"mudmon", [&"growl"])])
	assert_array(_turn(battle)).contains(["wg.battle.no_effect.wild"])
	assert_str(String(battle.needs()["kind"])).is_equal("choice")


func test_a_trainer_s_u_turn_draws_who_comes_at_once() -> void:
	var battle := _battle(_party([&"growl"], 1), _party([&"u_turn"], 3), &"trainer", false)
	var first: WgBattler = battle.sides[1][0]
	var keys := _turn(battle)
	assert_bool(first.on_field()).is_false()
	var came := battle.active(1)
	assert_object(came).is_not_same(first)
	assert_str(String(battle.needs()["kind"])).is_equal("choice")
	# The player's Growl on the one that came.
	assert_array(keys).contains(["wg.battle.used"])
	assert_int(came.stages[&"attack"]).is_equal(-1)


# --- Roar and Dragon Tail ---------------------------------------------------


func test_roar_blows_a_wild_foe_of_a_level_not_above_away() -> void:
	for level: int in [50, 49]:
		var battle := _battle(_party([&"roar"], 1), [_world.make(&"plainmon", [&"growl"], level)])
		_turn(battle)
		assert_str(String(battle.result)).is_equal("blown_away")


func test_roar_fails_on_a_wild_foe_of_a_higher_level() -> void:
	var battle := _battle(_party([&"roar"], 1), [_world.make(&"plainmon", [&"growl"], 51)])
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.failed"])
	assert_bool(battle.is_over()).is_false()
	assert_bool((battle.sides[0][0] as WgBattler).last_used()["success"]).is_false()


func test_roar_drags_a_trainer_s_pokemon_out_held_or_not() -> void:
	var battle := _battle(_party([&"mean_look", &"roar"], 1), _party([&"growl"], 2), &"trainer")
	var first: WgBattler = battle.sides[1][0]
	_turn(battle)
	var keys := _turn(battle, 1)
	assert_array(keys).contains(["wg.battle.dragged_out.foe"])
	assert_bool(first.on_field()).is_false()
	assert_object(battle.active(1)).is_same(battle.sides[1][1])
	# None left to come: it fails; an egg can't come either.
	first.pokemon.steps_left = 10
	keys = _turn(battle, 1)
	assert_array(keys).contains(["wg.battle.failed"])
	first.pokemon.steps_left = 0
	first.hp = 0
	keys = _turn(battle, 1)
	assert_array(keys).contains(["wg.battle.failed"])


func test_a_wild_foe_s_roar_among_several_drags_one_of_the_player_s_out() -> void:
	var battle := _battle(_party([&"growl"], 3), _party([&"roar"], 2))
	var own: WgBattler = battle.sides[0][0]
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.dragged_out"])
	assert_bool(own.on_field()).is_false()
	assert_object(battle.active(0)).is_not_same(own)
	assert_str(String(battle.needs()["kind"])).is_equal("choice")
	# Alone: it fails.
	battle = _battle(_party([&"growl"], 1), _party([&"roar"], 2))
	assert_array(_turn(battle)).contains(["wg.battle.failed"])


func test_the_one_dragged_out_is_drawn_by_the_battle_s_seed() -> void:
	var drawn: Array[int] = []
	for seed: int in [1, 2, 3, 4, 5, 6, 7, 8]:
		var battle := _world.battle(_party([&"growl"], 4), _party([&"roar"], 2), seed)
		battle.config.critical_rates.assign([0])
		battle.start()
		battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
		drawn.append(battle.active(0).party_index)
	assert_bool(drawn.all(func(index: int) -> bool: return index in [1, 2, 3])).is_true()
	assert_bool(drawn.any(func(index: int) -> bool: return index != drawn[0])).is_true()


func test_dragon_tail_hits_then_blows_a_wild_foe_away() -> void:
	var battle := _battle(_party([&"dragon_tail"], 1), _party([&"growl"], 1))
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_bool(foe.hp < foe.max_hp).is_true()
	assert_str(String(battle.result)).is_equal("blown_away")


func test_dragon_tail_on_a_higher_level_only_hits_said_nothing_more() -> void:
	var battle := _battle(_party([&"circle_throw"], 1), [_world.make(&"plainmon", [&"growl"], 60)])
	var keys := _turn(battle)
	assert_array(keys).not_contains(["wg.battle.failed"])
	assert_bool(battle.is_over()).is_false()


func test_dragon_tail_knocking_out_drags_no_one() -> void:
	var battle := _battle(_party([&"dragon_tail"], 1), _party([&"growl"], 2), &"trainer")
	var first: WgBattler = battle.sides[1][0]
	first.hp = 1
	var keys := _turn(battle)
	assert_array(keys).not_contains(["wg.battle.dragged_out.foe"])


func test_a_lone_wild_foe_s_roar_or_whirlwind_ends_the_battle() -> void:
	for id: StringName in [&"roar", &"whirlwind"]:
		var battle := _battle(_party([&"growl"], 3), _party([id], 1))
		_turn(battle)
		assert_str(String(battle.result)).is_equal("blown_away")
		# The player's Pokémon of a higher level: it fails.
		battle = _battle(_party([&"growl"], 3, 51), _party([id], 1))
		assert_array(_turn(battle)).contains(["wg.battle.failed"])
		assert_bool(battle.is_over()).is_false()
	# Dragon Tail from a lone wild foe still drags one of the player's out.
	var tail := _battle(_party([&"growl"], 3), _party([&"dragon_tail"], 1))
	var own: WgBattler = tail.sides[0][0]
	assert_array(_turn(tail)).contains(["wg.battle.dragged_out"])
	assert_bool(tail.is_over()).is_false()
	assert_bool(own.on_field()).is_false()


func test_the_player_s_roar_or_whirlwind_fails_among_several_wild_foes() -> void:
	for id: StringName in [&"roar", &"whirlwind"]:
		var battle := _battle(_party([id], 1), _party([&"growl"], 2))
		assert_array(_turn(battle)).contains(["wg.battle.failed"])
		assert_bool(battle.is_over()).is_false()
	# Dragon Tail still blows a wild foe away.
	var tail := _battle(_party([&"dragon_tail"], 1), _party([&"growl"], 2))
	_turn(tail)
	assert_str(String(tail.result)).is_equal("blown_away")


func test_suction_cups_or_ingrain_keep_a_pokemon_from_leaving() -> void:
	var cups := {"ability": &"suction_cups"}
	for id: StringName in [&"roar", &"whirlwind", &"dragon_tail", &"circle_throw"]:
		var foes := [_world.make(&"plainmon", [&"growl"], 50, cups), _world.make(&"plainmon")]
		var battle := _battle(_party([id], 1), foes, &"trainer")
		var first: WgBattler = battle.sides[1][0]
		var keys := _turn(battle)
		assert_bool(first.on_field()).is_true()
		assert_array(keys).not_contains(["wg.battle.dragged_out.foe"])
		if id in [&"roar", &"whirlwind"]:
			assert_array(keys).contains(["wg.battle.failed"])
		else:
			assert_bool(first.hp < first.max_hp).is_true()
	# Rooted by Ingrain, the same.
	var rooted := _battle(_party([&"roar"], 1), _party([&"growl"], 2), &"trainer")
	var ingrain := WgBattleEffect.new()
	ingrain.name = &"ingrain"
	(rooted.sides[1][0] as WgBattler).add_effect(ingrain)
	assert_array(_turn(rooted)).contains(["wg.battle.failed"])
	# A lone wild one with Suction Cups is not blown away.
	var wild := _battle(_party([&"roar"], 1), [_world.make(&"plainmon", [&"growl"], 50, cups)])
	assert_array(_turn(wild)).contains(["wg.battle.failed"])
	assert_bool(wild.is_over()).is_false()
	# Mold Breaker drags it out.
	var breaker := {"ability": &"mold_breaker"}
	var broken := _battle(
		[_world.make(&"plainmon", [&"roar"], 50, breaker)],
		[_world.make(&"plainmon", [&"growl"], 50, cups), _world.make(&"plainmon")],
		&"trainer"
	)
	assert_array(_turn(broken)).contains(["wg.battle.dragged_out.foe"])
