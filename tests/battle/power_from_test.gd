extends GdUnitTestSuite

# The moves whose power comes from a stat, the friendship or the held item
# (design 41, batch 3): Electro Ball, Gyro Ball, Return, Frustration,
# Acrobatics.

const World := preload("res://tests/support/battle_world.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"electric_gem", &"leftovers"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit, the damage's random factor at
## 100: the player's plainmon knowing `known` against a flamon of level 100
## splashing about; nothing said yet.
func _battle(known: Array) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", known)], [_world.make(&"flamon", [&"splash"], 100)]
	)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.config.random_max = 100
	battle.start()
	battle.events.clear()
	return battle


## The power of `move_id` from the player's Pokémon on the foe.
func _power(battle: WgBattle, move_id: StringName) -> int:
	var move := _world.moves.find(move_id)
	return battle.procedures.procedure_for(move).power_of(
		battle, battle.sides[0][0], battle.sides[1][0], move
	)


## Sets the Speed basis of the player's Pokémon and the foe's.
static func _speeds(battle: WgBattle, own: int, foe: int) -> void:
	battle.sides[0][0]._basis[&"speed"] = own
	battle.sides[1][0]._basis[&"speed"] = foe


func test_electro_ball_s_power_goes_by_how_many_times_faster_its_user_is() -> void:
	var battle := _battle([&"electro_ball"])
	for case: Array in [
		[400, 100, 150],
		[399, 100, 120],
		[300, 100, 120],
		[299, 100, 80],
		[200, 100, 80],
		[199, 100, 60],
		[100, 100, 60],
		[99, 100, 40],
	]:
		_speeds(battle, case[0], case[1])
		assert_int(_power(battle, &"electro_ball")).is_equal(case[2])


func test_electro_ball_reads_the_speed_with_its_stages() -> void:
	var battle := _battle([&"electro_ball"])
	_speeds(battle, 100, 100)
	battle.sides[0][0].stages[&"speed"] = 6
	assert_int(_power(battle, &"electro_ball")).is_equal(150)


func test_gyro_ball_s_power_is_25_times_the_speeds_ratio_from_1_to_150() -> void:
	var battle := _battle([&"gyro_ball"])
	for case: Array in [
		[100, 100, 25],
		[100, 190, 47],
		[100, 600, 150],
		[100, 700, 150],
		[100, 50, 12],
		[1000, 1, 1],
	]:
		_speeds(battle, case[0], case[1])
		assert_int(_power(battle, &"gyro_ball")).is_equal(case[2])


func test_gyro_ball_from_a_user_of_no_speed_has_150() -> void:
	var battle := _battle([&"gyro_ball"])
	_speeds(battle, 0, 100)
	assert_int(_power(battle, &"gyro_ball")).is_equal(150)


func test_gyro_ball_reads_the_speed_with_its_stages() -> void:
	var battle := _battle([&"gyro_ball"])
	_speeds(battle, 100, 100)
	battle.sides[1][0].stages[&"speed"] = 2
	assert_int(_power(battle, &"gyro_ball")).is_equal(50)


func test_return_s_power_is_the_friendship_over_2_5_at_least_1() -> void:
	var battle := _battle([&"return"])
	var pokemon: WgPokemon = battle.sides[0][0].pokemon
	for case: Array in [[255, 102], [102, 40], [101, 40], [100, 40], [2, 1], [0, 1]]:
		pokemon.friendship = case[0]
		assert_int(_power(battle, &"return")).is_equal(case[1])


func test_frustration_s_power_is_the_friendship_missing_over_2_5_at_least_1() -> void:
	var battle := _battle([&"frustration"])
	var pokemon: WgPokemon = battle.sides[0][0].pokemon
	for case: Array in [[0, 102], [153, 40], [154, 40], [155, 40], [253, 1], [255, 1]]:
		pokemon.friendship = case[0]
		assert_int(_power(battle, &"frustration")).is_equal(case[1])


func test_acrobatics_doubles_from_a_user_holding_nothing() -> void:
	var battle := _battle([&"acrobatics"])
	var own: WgBattler = battle.sides[0][0]
	assert_int(_power(battle, &"acrobatics")).is_equal(110)
	own.held_item = &"leftovers"
	assert_int(_power(battle, &"acrobatics")).is_equal(55)


func test_acrobatics_doubles_with_a_gem_it_uses_up() -> void:
	var battle := _battle([&"acrobatics"])
	_world.moves.find(&"acrobatics").type = &"electric"
	var own: WgBattler = battle.sides[0][0]
	own.held_item = &"electric_gem"
	assert_int(_power(battle, &"acrobatics")).is_equal(110)
	_world.moves.find(&"acrobatics").type = &"flying"
	assert_int(_power(battle, &"acrobatics")).is_equal(55)


func test_acrobatics_doesn_t_double_from_a_klutz_holding_an_item() -> void:
	var battle := _battle([&"acrobatics"])
	_world.moves.find(&"acrobatics").type = &"electric"
	var own: WgBattler = battle.sides[0][0]
	own.held_item = &"electric_gem"
	own.ability = &"klutz"
	assert_int(_power(battle, &"acrobatics")).is_equal(55)


func test_a_power_from_its_move_is_the_blow_s() -> void:
	var battle := _battle([&"return"])
	battle.sides[0][0].pokemon.friendship = 255
	var move := _world.moves.find(&"return")
	var foe: WgBattler = battle.sides[1][0]
	var expected := BattleFormulas.damage(battle, battle.sides[0][0], foe, move, false, 102)
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	var lost := events.filter(
		func(event: WgBattleEvent) -> bool: return event.kind == &"hp" and event.battler == foe
	)
	assert_int(lost[0].from - lost[0].to).is_equal(expected)
