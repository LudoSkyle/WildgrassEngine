extends GdUnitTestSuite

# Snow in battle (wave 4), apart from hail: from the map, by Snowscape and
# Chilly Reception, its shield on Ice types, and what reads it as hail.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleScenery := preload("res://addons/wildgrass/battle/battle_scenery.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(species, moves, 50, more)


## A battle started, no critical hit, no random factor, the player's
## faster; `weather` on for `turns` (none if empty).
func _battle(own: Array, foe: Array, weather := &"", turns := 5, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	if not weather.is_empty():
		battle.weather = Weather.new(weather, turns)
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


func _damage(battle: WgBattle, id: StringName) -> int:
	var target: WgBattler = battle.sides[1][0]
	return BattleFormulas.damage(battle, battle.sides[0][0], target, _world.moves.find(id), false)


func _turns(battle: WgBattle) -> int:
	return (battle.weather as Weather).turns


# --- The weather ----------------------------------------------------------------


func test_a_map_of_the_snow_category_gives_snow_one_of_hail_still_hail() -> void:
	var map := WgMap.new()
	map.outside = true
	_world.maps.current = map
	_world.battles.weather = _world.weather
	for category: StringName in [&"snow", &"hail"]:
		var shown := WgWeather.new()
		shown.id = StringName("white_" + category)
		shown.category = category
		_world.weather.register(shown)
		map.weather = shown.id
		assert_str(String(BattleScenery.map_weather(_world.battles))).is_equal(String(category))
	_world.maps.current = null
	map.free()


func test_snowscape_brings_5_turns_of_snow_8_with_an_icy_rock_and_fails_on_snow() -> void:
	for case: Array in [[&"", 4], [&"icy_rock", 7]]:
		var user := _mon(&"plainmon", {"held_item": case[0]}, [&"snowscape"])
		var battle := _battle([user], [_mon()])
		assert_array(World.keys(_turn(battle))).contains(["wg.battle.snow"])
		assert_str(String(battle.weather.name)).is_equal("snow")
		assert_int(_turns(battle)).is_equal(case[1])
		assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
		assert_int(_turns(battle)).is_equal(case[1] - 1)


func test_snow_and_hail_take_each_other_s_place() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"snowscape", &"hail"])], [_mon()], &"hail")
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.snow"])
	assert_array(World.keys(_turn(battle, 1))).contains(["wg.battle.hail"])
	assert_str(String(battle.weather.name)).is_equal("hail")


func test_snow_hurts_no_one_and_says_only_its_end() -> void:
	var battle := _battle([_mon()], [_mon()], &"snow", 2)
	var first: WgBattler = battle.fighting()[0]
	var events := _turn(battle)
	var about_snow := World.keys(events).filter(func(key: String) -> bool: return "snow" in key)
	assert_array(about_snow).is_empty()
	var rows: Array = []
	for event in events:
		if event.kind == &"animation" and event.values.has("table"):
			rows.append([event.values["table"], event.what, event.battler])
	assert_array(rows).is_equal([[&"effects", &"snow", first]])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.snow.ended"])
	assert_object(battle.weather).is_null()
	for battler in battle.fighting():
		assert_int(battler.hp).is_equal(battler.max_hp)


func test_snow_raises_an_ice_type_s_defense_by_half_not_its_special_defense() -> void:
	var battle := _battle([_mon()], [_mon(&"icemon")])
	var physical := _damage(battle, &"tackle")
	var special := _damage(battle, &"water_gun")
	battle.weather = Weather.new(&"hail", 5)
	assert_int(_damage(battle, &"tackle")).is_equal(physical)
	battle.weather = Weather.new(&"snow", 5)
	assert_int(_damage(battle, &"tackle")).is_less(physical)
	assert_int(_damage(battle, &"water_gun")).is_equal(special)
	var snow := battle.weather as Weather
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	# The stat the blow meets counts, not the move's category (Psyshock).
	var gun := _world.moves.find(&"water_gun")
	assert_float(snow.defense_multiplier(own, foe, gun, &"defense")).is_equal(1.5)
	assert_float(snow.defense_multiplier(own, foe, gun, &"special_defense")).is_equal(1.0)
	assert_float(snow.defense_multiplier(foe, own, gun, &"defense")).is_equal(1.0)
	# Air Lock takes it off.
	own.ability = &"air_lock"
	assert_int(_damage(battle, &"tackle")).is_equal(physical)


# --- What reads snow as hail ----------------------------------------------------


func test_snow_is_felt_as_hail_too_hail_not_as_snow() -> void:
	var battle := _battle([_mon()], [_mon()], &"snow")
	assert_str(String(BattleField.weather_felt(battle))).is_equal("snow")
	assert_bool(BattleField.feels(battle, &"snow")).is_true()
	assert_bool(BattleField.feels(battle, &"hail")).is_true()
	assert_bool(BattleField.feels(battle, &"rain")).is_false()
	battle.weather = Weather.new(&"hail", 5)
	assert_bool(BattleField.feels(battle, &"hail")).is_true()
	assert_bool(BattleField.feels(battle, &"snow")).is_false()


func test_the_moves_that_read_hail_read_snow() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"aurora_veil"])], [_mon()], &"snow", 9)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var blizzard := _world.moves.find(&"blizzard")
	var aimed := battle.procedures.procedure_for(blizzard)
	assert_float(aimed.chance_of_hit(battle, own, foe, blizzard)).is_equal(-1.0)
	var ball := _world.moves.find(&"weather_ball")
	var played := battle.procedures.procedure_for(ball).played_move(battle, own, ball)
	assert_array([played.type, played.power]).is_equal([&"ice", 100])
	var beam := _world.moves.find(&"solar_beam")
	assert_int(battle.procedures.procedure_for(beam).power_of(battle, own, foe, beam)).is_equal(60)
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.aurora_veil"])


func test_the_abilities_that_read_hail_read_snow() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.stages[&"speed"] = 0
	own.ability = &"slush_rush"
	foe.ability = &"snow_cloak"
	var speed := BattleFormulas.stat_of(battle, own, &"speed")
	var tackle := _world.moves.find(&"tackle")
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, tackle)).is_equal(100.0)
	battle.weather = Weather.new(&"snow", 9)
	assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(speed * 2)
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, tackle)).is_equal_approx(80.0, 0.01)
	foe.ability = &"ice_body"
	@warning_ignore("integer_division")
	var part := foe.max_hp / 16
	foe.hp = 10
	_turn(battle)
	assert_int(foe.hp).is_equal(10 + part)


func test_the_ai_raises_aurora_veil_in_snow() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {}, [&"aurora_veil"])], &"rain")
	var weigh: Callable = battle.procedures.ai_weighing_of(&"reflect", 1)["weigh"]
	var veil := _world.moves.find(&"aurora_veil")
	var foe: WgBattler = battle.sides[1][0]
	assert_float(weigh.call(battle, veil, foe, foe)).is_equal(0.0)
	battle.weather = Weather.new(&"snow", 5)
	assert_float(weigh.call(battle, veil, foe, foe)).is_greater_equal(0.8)


# --- Chilly Reception -----------------------------------------------------------


func test_chilly_reception_brings_snow_then_its_user_leaves() -> void:
	for case: Array in [[&"", 5], [&"icy_rock", 8]]:
		var user := _mon(&"plainmon", {"held_item": case[0]}, [&"chilly_reception"])
		var battle := _battle([user, _mon(&"aquamon")], [_mon()])
		assert_array(World.keys(_turn(battle))).contains(["wg.battle.snow"])
		assert_int(_turns(battle)).is_equal(case[1])
		# The player chooses who comes, in the middle of the turn.
		assert_object(battle._leaving).is_same(battle.sides[0][0])
		battle.replace(1)
		assert_str(String(battle.active(0).pokemon.species)).is_equal("aquamon")


func test_chilly_reception_on_snow_keeps_its_turns_and_still_leaves_even_held() -> void:
	var team := [_mon(&"plainmon", {}, [&"chilly_reception"]), _mon(&"aquamon")]
	var battle := _battle(team, [_mon(&"plainmon", {"ability": &"shadow_tag"})], &"snow", 3)
	var said := World.keys(_turn(battle))
	assert_array(said).not_contains(["wg.battle.snow"])
	assert_array(said).not_contains(["wg.battle.failed"])
	assert_int(_turns(battle)).is_equal(3)
	assert_object(battle._leaving).is_same(battle.sides[0][0])


func test_chilly_reception_alone_only_brings_snow() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"chilly_reception"])], [_mon()])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.snow"])
	assert_object(battle._leaving).is_null()
	assert_int(_turns(battle)).is_equal(4)


func test_chilly_reception_under_a_primal_weather_says_its_words_and_leaves() -> void:
	var team := [_mon(&"plainmon", {}, [&"chilly_reception"]), _mon(&"aquamon")]
	var battle := _battle(team, [_mon()], &"hardrain", -1)
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.hardrain.refused"])
	assert_str(String(battle.weather.name)).is_equal("hardrain")
	assert_object(battle._leaving).is_same(battle.sides[0][0])


func test_the_ai_weighs_chilly_reception_low_only_when_it_would_do_nothing() -> void:
	var foes := [_mon(&"plainmon", {}, [&"chilly_reception"]), _mon(&"aquamon")]
	var battle := _battle([_mon()], foes, &"", 5, &"trainer")
	var weigh: Callable = battle.procedures.ai_weighing_of(&"chilly_reception", 1)["weigh"]
	var move := _world.moves.find(&"chilly_reception")
	var foe: WgBattler = battle.sides[1][0]
	assert_float(weigh.call(battle, move, foe, foe)).is_equal(0.8)
	battle.weather = Weather.new(&"snow", 5)
	assert_float(weigh.call(battle, move, foe, foe)).is_equal(0.8)
	battle.sides[1][1].hp = 0
	assert_float(weigh.call(battle, move, foe, foe)).is_between(0.2, 0.4)
	battle.weather = null
	assert_float(weigh.call(battle, move, foe, foe)).is_equal(0.8)
