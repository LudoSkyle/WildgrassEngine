extends "res://tests/support/ability_suite.gd"

# The types' immunities, the weather and the held items by generation
# (feature 54): each rule in the generations around its change.

const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const CenterOfAttention := preload("res://addons/wildgrass/battle/effects/center_of_attention.gd")
const Generation := preload("res://tests/support/generation.gd")
const HealingBerry := preload("res://addons/wildgrass/battle/items/healing_berry.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")


## A battle by the rules of `generation`.
func _by(generation: int, own: Array, foe: Array, double := false) -> WgBattle:
	Generation.follow(_world, generation)
	return _battle(own, foe, double)


func _item(battle: WgBattle, item: StringName, species := &"plainmon") -> WgBattleEffect:
	var own := battle.active(0)
	own.held_item = item
	own.pokemon.species = species
	return BattleField.item_of(battle, own)


# --- The types -----------------------------------------------------------------


func test_an_electric_type_is_paralysed_up_to_the_fifth() -> void:
	for case: Array in [[0, false], [4, true], [5, true], [6, false], [9, false]]:
		var battle := _by(case[0], [_mon()], [_mon(&"", [&"splash"], &"sparkmon")])
		var foe := battle.active(1)
		assert_bool(BattleStatuses.can_have(battle, foe, &"paralysis")).is_equal(case[1])
		assert_bool(BattleStatuses.give_status(battle, foe, &"paralysis")).is_equal(case[1])
	# The other types keep theirs, and Thunder Wave does nothing to a Ground type.
	var fifth := _by(5, [_mon()], [_mon(&"", [&"splash"], &"toximon")])
	assert_bool(BattleStatuses.can_have(fifth, fifth.active(1), &"poison")).is_false()
	fifth = _by(5, [_mon()], [_mon(&"", [&"splash"], &"mudmon")])
	var wave := _world.moves.find(&"thunder_wave")
	(
		assert_bool(
			BattleStatuses.give_status(fifth, fifth.active(1), &"paralysis", fifth.active(0), wave)
		)
		. is_false()
	)


func test_a_powder_reaches_a_grass_type_up_to_the_fifth() -> void:
	for case: Array in [[0, false], [4, true], [5, true], [6, false], [9, false]]:
		var battle := _by(case[0], [_mon(&"", [&"cotton_spore"])], [_mon(&"", [], &"leafmon")])
		var said := _turn(battle)
		assert_int(battle.active(1).stages[&"speed"]).is_equal(-2 if case[1] else 0)
		assert_bool("wg.battle.no_effect.wild" in said).is_equal(not case[1])
		var powder := _world.moves.find(&"sleep_powder")
		var given := BattleStatuses.give_status(
			battle, battle.active(1), &"sleep", battle.active(0), powder
		)
		assert_bool(given).is_equal(case[1])


func test_effect_spore_and_rage_powder_follow_the_powders() -> void:
	for case: Array in [[0, false], [5, true], [6, false]]:
		var battle := _by(case[0], [_mon(&"", [&"scratch"], &"leafmon")], [_mon(&"effect_spore")])
		var own := battle.active(0)
		var spore := BattleField.ability_of(battle, battle.active(1))
		var seen := false
		for draw in 60:
			own.status = &""
			own.status_effect = null
			spore.on_post_damage(battle, battle.active(1), 1, own, _world.moves.find(&"scratch"))
			seen = seen or not own.status.is_empty()
		assert_bool(seen).is_equal(case[1])
		var rage := WgMove.new()
		rage.flags.assign([&"powder"])
		var drawn := CenterOfAttention.new(rage).draws(battle, own, _world.moves.find(&"tackle"))
		assert_bool(drawn).is_equal(case[1])


func test_a_ghost_is_held_in_up_to_the_fifth() -> void:
	for case: Array in [[0, false], [4, true], [5, true], [6, false], [9, false]]:
		var battle := _by(
			case[0], [_mon(&"", [&"splash"], &"spookmon"), _mon()], [_mon(&"", [&"mean_look"])]
		)
		var own := battle.active(0)
		_turn(battle)
		assert_bool(own.effect(&"cant_escape") != null).is_equal(case[1])
		if not case[1]:
			own.add_effect(Held.new(battle.active(1)))
		assert_bool(BattleAi.held_unsaid(battle, own)).is_equal(case[1])
		battle.choose(WgBattleChoice.switch_to(1))
		assert_bool(battle.has_chosen()).is_equal(not case[1])


func test_a_ghost_runs_away_by_its_speed_up_to_the_fifth() -> void:
	for case: Array in [[0, true], [5, false], [6, true]]:
		var battle := _by(
			case[0],
			[_world.make(&"spookmon", [&"splash"], 2)],
			[_world.make(&"plainmon", [&"splash"], 100)]
		)
		battle.config.flee_speed = 0
		battle.config.flee_try = 0
		battle.choose(WgBattleChoice.run())
		assert_bool(battle.is_over()).is_equal(case[1])


func test_no_retreat_holds_a_ghost_up_to_the_fifth() -> void:
	var more := {"accuracy": 0, "target": &"user", "effect": &"no_retreat"}
	_world._move(&"no_retreat", &"fighting", WgMove.Category.STATUS, 0, more)
	for case: Array in [[0, false], [5, true], [6, false]]:
		var battle := _by(case[0], [_mon(&"", [&"no_retreat"], &"spookmon")], [_mon()])
		_turn(battle)
		assert_bool(battle.active(0).effect(&"no_retreat") != null).is_equal(case[1])


# --- The weather ---------------------------------------------------------------


func test_an_ability_s_weather_has_no_end_up_to_the_fifth() -> void:
	for case: Array in [[0, 5], [4, -1], [5, -1], [6, 5], [9, 5]]:
		for ability: StringName in [&"drizzle", &"drought", &"sand_stream", &"snow_warning"]:
			Generation.follow(_world, case[0])
			var battle := _world.battle([_mon(ability)], [_mon()], 1, &"wild")
			battle.start()
			assert_int((battle.weather as Weather).turns).is_equal(case[1])
	# Its rock changes nothing to it; a move's weather still ends.
	var fifth := _by(5, [_world.make(&"plainmon", [], 50, {"held_item": &"damp_rock"})], [_mon()])
	Weather.start(fifth, &"rain", fifth.active(0), "", true)
	assert_int((fifth.weather as Weather).turns).is_equal(-1)
	Weather.start(fifth, &"sunny", fifth.active(0))
	assert_int((fifth.weather as Weather).turns).is_equal(5)


func test_orichalcum_pulse_and_sand_spit_s_weather_follow_the_rule() -> void:
	for case: Array in [[0, 5], [5, -1]]:
		Generation.follow(_world, case[0])
		var battle := _world.battle([_mon(&"orichalcum_pulse")], [_mon()], 1, &"wild")
		battle.start()
		assert_str(battle.weather.name).is_equal("sunny")
		assert_int((battle.weather as Weather).turns).is_equal(case[1])
		battle = _by(case[0], [_mon(&"", [&"tackle"])], [_mon(&"sand_spit")])
		battle.active(1).ability_effect = null
		var spit := BattleField.ability_of(battle, battle.active(1))
		spit.on_post_damage(
			battle, battle.active(1), 1, battle.active(0), _world.moves.find(&"tackle")
		)
		assert_str(battle.weather.name).is_equal("sandstorm")
		assert_int((battle.weather as Weather).turns).is_equal(case[1])


# --- The held items ------------------------------------------------------------


func test_a_gem_is_stronger_in_the_fifth() -> void:
	for case: Array in [[0, 1.3], [4, 1.3], [5, 1.5], [6, 1.3], [9, 1.3]]:
		var battle := _by(case[0], [_mon()], [_mon()])
		var gem := _item(battle, &"normal_gem")
		var move := _world.moves.find(&"tackle")
		assert_float(gem.mod3_multiplier(battle.active(0), battle.active(1), move, 1.0)).is_equal(
			case[1]
		)


func test_soul_dew_raises_both_special_stats_of_the_two_up_to_the_sixth() -> void:
	for case: Array in [[0, false], [4, true], [6, true], [7, false], [9, false]]:
		var battle := _by(case[0], [_mon()], [_mon()])
		var own := battle.active(0)
		for species: StringName in [&"latios", &"latias", &"plainmon"]:
			var dew := _item(battle, &"soul_dew", species)
			var raised := 1.5 if case[1] and species != &"plainmon" else 1.0
			assert_float(dew.stat_modifier(&"special_attack")).is_equal(raised)
			assert_float(dew.stat_modifier(&"special_defense")).is_equal(raised)
			assert_float(dew.stat_modifier(&"attack")).is_equal(1.0)
			var stronger := 1.2 if not case[1] and species == &"latios" else 1.0
			var move := _world.moves.find(&"psybeam")
			move.type = &"psychic"
			assert_float(dew.base_power_multiplier(own, battle.active(1), move, 65)).is_equal(
				stronger
			)
		_item(battle, &"soul_dew", &"latias")
		var stat := BattleFormulas.stat_of(battle, own, &"special_attack")
		assert_int(stat).is_equal(floori(own.basis(&"special_attack") * (1.5 if case[1] else 1.0)))


func test_figy_berry_gives_and_is_eaten_by_generation() -> void:
	for case: Array in [
		[0, 3, 0.25], [4, 8, 0.5], [6, 8, 0.5], [7, 2, 0.25], [8, 3, 0.25], [9, 3, 0.25]
	]:
		var battle := _by(case[0], [_mon()], [_mon()])
		var own := battle.active(0)
		for id: StringName in HealingBerry.FLAVORS:
			own.ability = &""
			var berry := _item(battle, id) as HealingBerry
			assert_int(berry.healed()).is_equal(own.max_hp / int(case[1]))
			assert_float(berry.trigger()).is_equal(case[2])
			own.ability = &"gluttony"
			assert_float(berry.trigger()).is_equal(0.5)
		var sitrus := _item(battle, &"sitrus_berry") as HealingBerry
		assert_int(sitrus.healed()).is_equal(own.max_hp / 4)
