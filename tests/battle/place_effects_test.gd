extends GdUnitTestSuite

# A place's effects (feature 33): whoever stands at a side's position feels
# them, the Pokémon beside it not; they stay when its Pokémon is switched,
# and count down at the turn's end after the sides', before the battlers'.

const World := preload("res://tests/support/battle_world.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")


## Doubles the attack of whoever it is felt by.
class Doubling:
	extends WgBattleEffect

	func stat_modifier(stat: StringName) -> float:
		return 2.0 if stat == &"attack" else 1.0


## Writes its name in `ended` as it ends.
class Ending:
	extends WgBattleEffect

	var ended: Array[StringName]

	func _init(effect_name: StringName, record: Array[StringName]) -> void:
		name = effect_name
		ended = record
		counter = 1

	func on_delete(_battle: WgBattle) -> void:
		ended.append(name)


var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _attack(battle: WgBattle, battler: WgBattler) -> int:
	return BattleFormulas.stat_of(battle, battler, &"attack")


func test_a_place_s_effect_is_felt_by_whoever_stands_there_only() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])],
		[_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])]
	)
	battle.setup.double = true
	battle.start()
	var first: WgBattler = battle.active(0, 0)
	var second: WgBattler = battle.active(0, 1)
	var was := [_attack(battle, first), _attack(battle, second)]
	battle.place_effects_at(0, 0).append(Doubling.new())
	assert_int(_attack(battle, first)).is_equal(was[0] * 2)
	assert_int(_attack(battle, second)).is_equal(was[1])
	assert_int(_attack(battle, battle.active(1, 0))).is_equal(was[0])


func test_it_stays_when_its_pokemon_is_switched_the_one_gone_feels_none() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])],
		[_world.make(&"plainmon", [&"splash"])]
	)
	battle.start()
	var first: WgBattler = battle.active(0, 0)
	var was := _attack(battle, first)
	battle.place_effects_at(0, 0).append(Doubling.new())
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	var second: WgBattler = battle.active(0, 0)
	assert_object(second).is_not_same(first)
	assert_int(_attack(battle, second)).is_equal(was * 2)
	# Off the field, no place's effects.
	battle.place_effects_at(0, 2).append(Doubling.new())
	assert_int(_attack(battle, first)).is_equal(was)
	assert_int(battle.place_effects_at(0, 0).size()).is_equal(1)


func test_it_counts_down_after_the_sides_effects_before_the_battlers() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash"])], [_world.make(&"plainmon", [&"splash"])]
	)
	battle.start()
	var ended: Array[StringName] = []
	battle.active(0, 0).add_effect(Ending.new(&"battler", ended))
	battle.place_effects_at(0, 0).append(Ending.new(&"place", ended))
	battle.side_effects[0].append(Ending.new(&"side", ended))
	battle.field_effects.append(Ending.new(&"field", ended))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_array(ended).is_equal([&"field", &"side", &"place", &"battler"])
	assert_array(battle.place_effects_at(0, 0)).is_empty()
