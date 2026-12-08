extends GdUnitTestSuite

# Honey Gather (feature 33, step 6g): Honey kept as a battle ends, but in a
# defeat (`gather_honey()` of `battle_items.gd`).

const World := preload("res://tests/support/battle_world.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


func _mon(item := &"", moves: Array = [&"tackle"], ability := &"honey_gather") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability, "held_item": item})


func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func test_honey_gather_keeps_honey_below_half_its_level_in_a_hundred() -> void:
	var battle := _battle([_mon()], [_mon(&"", [&"splash"], &"")])
	var own: WgBattler = battle.sides[0][0]
	var edges := {}
	var found := 0
	for draw in 3000:
		if edges.size() == 2:
			break
		own.kept_item = &""
		var probe := RandomNumberGenerator.new()
		probe.seed = battle.random.seed
		probe.state = battle.random.state
		var drawn := probe.randi_range(0, 99)
		if drawn in [24, 25]:
			edges[drawn] = true
		Items.gather_honey(battle)
		assert_str(own.kept_item).is_equal("honey" if drawn < 25 else "")
		found += 1 if drawn < 25 else 0
	assert_int(edges.size()).is_equal(2)
	assert_int(found).is_greater(0)


func test_honey_gather_draws_nothing_holding_an_item_or_without_the_ability() -> void:
	var battle := _battle(
		[_mon(&"potion"), _mon(&"", [&"tackle"], &"run_away")], [_mon(&"", [&"splash"])]
	)
	battle.sides[0][1].pokemon.ability = &"run_away"
	var state := battle.random.state
	Items.gather_honey(battle)
	assert_int(battle.random.state).is_equal(state)
	assert_str(battle.sides[0][0].kept_item).is_equal("potion")
	assert_str(battle.sides[0][1].kept_item).is_equal("")
	assert_str(battle.sides[1][0].kept_item).is_equal("")


func test_honey_gather_reads_the_pokemon_s_own_ability() -> void:
	var battle := _battle([_mon(&"", [&"tackle"], &"run_away")], [_mon(&"", [&"splash"], &"")])
	var own: WgBattler = battle.sides[0][0]
	own.ability = &"honey_gather"
	own.level = 200
	Items.gather_honey(battle)
	assert_str(own.kept_item).is_equal("")
	own.pokemon.ability = &"honey_gather"
	own.ability = &"run_away"
	Items.gather_honey(battle)
	assert_str(own.kept_item).is_equal("honey")


func test_an_egg_draws_but_finds_no_honey() -> void:
	var battle := _battle([_mon(), _mon()], [_mon(&"", [&"splash"], &"")])
	var egg: WgBattler = battle.sides[0][1]
	egg.level = 200
	egg.pokemon.steps_left = 100
	assert_bool(egg.pokemon.is_egg()).is_true()
	battle.sides[0][0].kept_item = &"potion"
	var state := battle.random.state
	Items.gather_honey(battle)
	assert_int(battle.random.state).is_not_equal(state)
	assert_str(egg.kept_item).is_equal("")


func test_honey_comes_with_a_won_battle_not_a_lost_one() -> void:
	var won := _battle([_mon()], [_mon(&"", [&"splash"], &"")])
	won.sides[0][0].level = 200
	won.sides[1][0].hp = 1
	won.sides[0][0].stages[&"speed"] = 1
	won.choose(WgBattleChoice.use(0))
	won.play_turn()
	assert_str(won.result).is_equal("won")
	assert_str(won.sides[0][0].pokemon.held_item).is_equal("honey")
	var lost := _battle([_mon(&"", [&"splash"])], [_mon(&"", [&"tackle"], &"")])
	lost.sides[0][0].level = 200
	lost.sides[0][0].hp = 1
	lost.choose(WgBattleChoice.use(0))
	lost.play_turn()
	assert_str(lost.result).is_equal("lost")
	assert_str(lost.sides[0][0].pokemon.held_item).is_equal("")
