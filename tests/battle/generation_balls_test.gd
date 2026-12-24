extends GdUnitTestSuite

# The balls' rates by generation (feature 54).

const World := preload("res://tests/support/battle_world.gd")
const Generation := preload("res://tests/support/generation.gd")
const Catch := preload("res://addons/wildgrass/battle/battle_catch.gd")

## Each rule, then its factor without a generation, and in 4 to 9.
const RATES := {
	&"net": [3.0, 3.0, 3.0, 3.0, 3.5, 3.5, 3.5],
	&"repeat": [3.0, 3.0, 3.0, 3.0, 3.5, 3.5, 3.5],
	&"dusk": [3.5, 3.5, 3.5, 3.5, 3.0, 3.0, 3.0],
	&"lure": [3.0, 3.0, 3.0, 3.0, 5.0, 3.0, 3.0],
	&"quick": [5.0, 4.0, 5.0, 5.0, 5.0, 5.0, 5.0],
	&"dream": [4.0, 4.0, 1.0, 1.0, 1.0, 4.0, 4.0],
}

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.species.find(&"aquamon").forms[0].catch_rate = 45


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _battle(generation: int) -> WgBattle:
	Generation.follow(_world, generation)
	var battle := _world.battle(
		[_world.make(&"plainmon")], [_world.make(&"aquamon", [&"splash"])], 1
	)
	battle.start()
	return battle


## The species' rate, 45, through a ball of `rule`.
func _rate(battle: WgBattle, rule: StringName) -> float:
	var ball := WgItem.new()
	ball.data = {"catch_rule": rule}
	return Catch.species_rate(battle, battle.active(1), ball, _world.battles.catch_rules())


func test_each_ball_s_rate_by_generation() -> void:
	for index: int in 7:
		var generation := 0 if index == 0 else index + 3
		var battle := _battle(generation)
		var foe := battle.active(1)
		# Neither rule met: the species' own rate.
		foe.types.assign([&"fire"])
		battle.turn = 1
		for rule: StringName in RATES:
			assert_float(_rate(battle, rule)).is_equal(45.0)
		foe.types.assign([&"water"])
		foe.status = &"sleep"
		battle.turn = 0
		battle.setup.night = true
		battle.setup.fishing = true
		battle.setup.caught = func(_species: StringName) -> bool: return true
		for rule: StringName in RATES:
			(
				assert_float(_rate(battle, rule))
				. override_failure_message("%s, %d" % [rule, generation])
				. is_equal(45.0 * float(RATES[rule][index]))
			)


func test_the_timer_ball_rises_slower_in_the_fourth() -> void:
	for case: Array in [[0, 1229.0 / 4096.0], [4, 0.1], [5, 1229.0 / 4096.0], [9, 1229.0 / 4096.0]]:
		var battle := _battle(case[0])
		battle.turn = 5
		assert_float(_rate(battle, &"timer")).is_equal_approx(45.0 * (1.0 + 5 * case[1]), 0.001)
		battle.turn = 40
		assert_float(_rate(battle, &"timer")).is_equal(180.0)


func test_the_heavy_ball_adds_by_other_weights_from_the_seventh() -> void:
	var engine := [[99.9, -20], [204.7, -20], [204.8, 20], [307.2, 30], [409.6, 40]]
	var newer := [[99.9, -20], [100.0, 0], [199.9, 0], [200.0, 20], [300.0, 30], [500.0, 30]]
	for case: Array in [[0, engine], [4, engine], [6, engine], [7, newer], [9, newer]]:
		var battle := _battle(case[0])
		for pair: Array in case[1]:
			battle.active(1).pokemon.form_data().weight = pair[0]
			assert_float(_rate(battle, &"heavy")).is_equal(45.0 + pair[1])


func test_a_safari_stage_changes_the_rate_before_the_ball_s_rule() -> void:
	for case: Array in [[0, 70.0], [7, 90.0]]:
		Generation.follow(_world, case[0])
		var setup := WgBattleSetup.wild([_world.make(&"plainmon")], [_world.make(&"aquamon")])
		setup.safari = true
		var battle := _world.battles.create(setup)
		battle.start()
		battle.active(1).pokemon.form_data().weight = 100.0
		battle.safari.catch_stage = 2
		# Twice 45, then what the ball adds: -20, or 0 from the seventh.
		assert_float(_rate(battle, &"heavy")).is_equal(case[1])
