extends GdUnitTestSuite

# Aerilate, Galvanize, Pixilate, Refrigerate and Normalize (design 41,
# batch 33): a Normal move's type turned (every move Normal for
# Normalize), and the power of a Normal move × 1.3.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")


## Tells the type each move is played with, before its accuracy.
class Typing:
	extends WgBattleEffect

	var told: Array[String] = []

	func on_pre_accuracy_check(
		_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], move: WgMove
	) -> void:
		told.append("%s %s" % [move.id, move.type])


var _world: World


func before_test() -> void:
	_world = World.new(self)
	var fairy := WgType.new()
	fairy.id = &"fairy"
	fairy.name = "fairy"
	_world.types.register(fairy)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", moves: Array = [&"splash"], species := &"plainmon") -> WgPokemon:
	return _world.make(species, moves, 50, {"ability": ability})


## A started wild battle, no critical hit, the damage's random factor at
## 100, the player's Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## The type the player's move `slot` is played with.
func _played_type(ability: StringName, move: StringName, weather := &"") -> String:
	var battle := _battle([_mon(ability, [move])], [_mon()])
	if not weather.is_empty():
		battle.weather = Weather.new(weather, 5)
	var typing := Typing.new()
	(battle.sides[0][0] as WgBattler).add_effect(typing)
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	return typing.told[0].get_slice(" ", 1)


func _multiplier(battle: WgBattle, user: WgBattler, target: WgBattler, move: StringName) -> float:
	var holder: WgBattler = battle.sides[0][0]
	return BattleField.ability_of(battle, holder).base_power_multiplier(
		user, target, _world.moves.find(move), 40
	)


# --- The type ---------------------------------------------------------------------------


func test_each_turns_its_holder_s_normal_moves_into_its_type() -> void:
	for case: Array in [
		[&"aerilate", "flying"],
		[&"galvanize", "electric"],
		[&"pixilate", "fairy"],
		[&"refrigerate", "ice"],
	]:
		assert_str(_played_type(case[0], &"tackle")).is_equal(case[1])
		assert_str(_played_type(case[0], &"quick_attack")).is_equal(case[1])
		assert_str(_played_type(case[0], &"water_gun")).is_equal("water")
	assert_str(_played_type(&"", &"tackle")).is_equal("normal")


func test_normalize_turns_every_move_of_its_holder_normal() -> void:
	assert_str(_played_type(&"normalize", &"water_gun")).is_equal("normal")
	assert_str(_played_type(&"normalize", &"thunder_shock")).is_equal("normal")
	assert_str(_played_type(&"normalize", &"tackle")).is_equal("normal")


func test_a_galvanized_tackle_hits_as_electric() -> void:
	var battle := _battle([_mon(&"galvanize", [&"tackle"])], [_mon(&"", [&"splash"], &"mudmon")])
	var foe: WgBattler = battle.sides[1][0]
	var hp := foe.hp
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(foe.hp).is_equal(hp)


func test_a_normalized_move_cannot_touch_a_ghost() -> void:
	var battle := _battle(
		[_mon(&"normalize", [&"water_gun"])], [_mon(&"", [&"splash"], &"spookmon")]
	)
	var foe: WgBattler = battle.sides[1][0]
	var hp := foe.hp
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(foe.hp).is_equal(hp)


func test_a_normalized_thunder_wave_paralyses_a_ground_type() -> void:
	_world.moves.find(&"thunder_wave").accuracy = 0
	for ability: StringName in [&"normalize", &""]:
		var battle := _battle(
			[_mon(ability, [&"thunder_wave"])], [_mon(&"", [&"splash"], &"mudmon")]
		)
		var foe: WgBattler = battle.sides[1][0]
		battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
		assert_str(foe.status).is_equal("paralysis" if ability == &"normalize" else "")


func test_neither_turns_weather_ball() -> void:
	assert_str(_played_type(&"aerilate", &"weather_ball")).is_equal("normal")
	assert_str(_played_type(&"refrigerate", &"weather_ball", &"rain")).is_equal("water")
	assert_str(_played_type(&"normalize", &"weather_ball", &"rain")).is_equal("water")


func test_a_type_kept_by_its_procedure_is_not_turned() -> void:
	var plain := _played_type(&"", &"hidden_power")
	assert_str(_played_type(&"galvanize", &"hidden_power")).is_equal(plain)
	assert_str(_played_type(&"normalize", &"hidden_power")).is_equal(plain)


func test_the_foe_s_moves_are_left_alone() -> void:
	var battle := _battle([_mon(&"", [&"splash"])], [_mon(&"aerilate", [&"tackle"])])
	var typing := Typing.new()
	(battle.sides[1][0] as WgBattler).add_effect(typing)
	(battle.sides[0][0] as WgBattler).ability = &"aerilate"
	(battle.sides[1][0] as WgBattler).ability = &""
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_array(typing.told).contains_exactly(["tackle normal"])


# --- The power --------------------------------------------------------------------------


func test_a_galvanized_tackle_hits_harder_by_3_tenths_than_a_like_electric_move() -> void:
	var lost: Array[int] = []
	for case: Array in [[&"galvanize", &"tackle"], [&"", &"thunder_shock"]]:
		var battle := _battle(
			[_mon(case[0], [case[1]], &"sparkmon")], [_mon(&"", [&"splash"], &"plainmon")]
		)
		var foe: WgBattler = battle.sides[1][0]
		var hp := foe.hp
		battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
		lost.append(hp - foe.hp)
	assert_int(lost[1]).is_greater(0)
	assert_int(lost[0]).is_between(floori(lost[1] * 1.25), ceili(lost[1] * 1.35))


func test_the_boost_reads_the_move_s_data_type_and_its_holder_only() -> void:
	var battle := _battle([_mon(&"pixilate")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_multiplier(battle, own, foe, &"tackle")).is_equal(1.3)
	assert_float(_multiplier(battle, own, foe, &"weather_ball")).is_equal(1.3)
	assert_float(_multiplier(battle, own, foe, &"hidden_power")).is_equal(1.3)
	assert_float(_multiplier(battle, own, foe, &"water_gun")).is_equal(1.0)
	assert_float(_multiplier(battle, foe, own, &"tackle")).is_equal(1.0)
	var played := _world.moves.find(&"tackle").duplicate() as WgMove
	played.type = &"fairy"
	(
		assert_float(
			BattleField.ability_of(battle, own).base_power_multiplier(own, foe, played, 40)
		)
		. is_equal(1.3)
	)


func test_normalize_gives_no_boost() -> void:
	var battle := _battle([_mon(&"normalize")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_multiplier(battle, own, foe, &"tackle")).is_equal(1.0)
	assert_float(_multiplier(battle, own, foe, &"water_gun")).is_equal(1.0)
