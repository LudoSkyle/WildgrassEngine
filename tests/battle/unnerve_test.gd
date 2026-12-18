extends GdUnitTestSuite

# Unnerve and As One (design 39): their words as their holder comes in;
# As One's stage by its form.

const World := preload("res://tests/support/battle_world.gd")

var _world: World
## What the last battle's start said.
var _start_said: Array[String] = []


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle: the player's plainmon with `own_ability` and Tackle,
## against `foes` plainmons of level 2 with `foe_ability`; what its start
## said in `_start_said`.
func _started(own_ability: StringName, foe_ability := &"", kind := &"wild", foes := 1) -> WgBattle:
	var own := _world.make(&"plainmon", [&"tackle"], 100, {"ability": own_ability})
	var others: Array[WgPokemon] = []
	for index in foes:
		others.append(_world.make(&"plainmon", [&"splash"], 2, {"ability": foe_ability}))
	var battle := _world.battle([own], others, 1, kind)
	battle.config.critical_rates.assign([0])
	_start_said = World.said(battle.start())
	return battle


func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_unnerve_says_the_other_team_is_too_nervous_as_its_holder_comes_in() -> void:
	_started(&"unnerve")
	var said := _start_said
	var banner := said.find("ability plainmon")
	assert_int(said.find("wg.battle.unnerve")).is_equal(banner + 1)
	assert_int(said.count("wg.battle.unnerve")).is_equal(1)
	_started(&"", &"unnerve")
	var foe_s := _start_said
	assert_int(foe_s.find("wg.battle.unnerve.foe")).is_equal(foe_s.find("ability plainmon") + 1)
	assert_array(foe_s).not_contains(["wg.battle.unnerve"])


func test_as_one_says_it_has_two_abilities_not_unnerve_s_words() -> void:
	_started(&"", &"as_one")
	var said := _start_said
	var banner := said.find("ability plainmon")
	assert_int(said.find("wg.battle.two_abilities.wild")).is_equal(banner + 1)
	assert_array(said).not_contains(["wg.battle.unnerve.foe"])
	assert_int(said.count("wg.battle.two_abilities.wild")).is_equal(1)


func test_as_one_raises_its_form_s_stat_making_a_foe_faint() -> void:
	for case: Array in [[1, &"attack"], [2, &"special_attack"], [0, &""]]:
		var battle := _started(&"as_one", &"", &"trainer", 2)
		var own := battle.active(0, 0)
		own.form = case[0]
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.fainted.foe"])
		if case[0] == 0:
			assert_array(said).not_contains(["ability plainmon"])
		for stat: StringName in [&"attack", &"special_attack"]:
			assert_int(own.stages[stat]).override_failure_message(str(case)).is_equal(
				1 if stat == case[1] else 0
			)


func test_leaving_says_nothing() -> void:
	for ability: StringName in [&"unnerve", &"as_one"]:
		var own := _world.make(&"plainmon", [&"tackle"], 100, {"ability": ability})
		var next := _world.make(&"plainmon", [&"tackle"], 100)
		var battle := _world.battle([own, next], [_world.make(&"plainmon", [&"splash"], 2)], 1)
		battle.start()
		var events: Array[WgBattleEvent] = []
		events.append_array(battle.choose(WgBattleChoice.switch_to(1)))
		events.append_array(battle.play_turn())
		var said := World.said(events)
		assert_array(said).override_failure_message(str(ability)).not_contains(
			["wg.battle.unnerve", "wg.battle.two_abilities", "ability plainmon"]
		)
