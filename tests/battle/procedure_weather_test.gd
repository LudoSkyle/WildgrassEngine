extends GdUnitTestSuite

# Weather and terrain (feature 33, step 5e): Rain Dance and its kind,
# Electric Terrain and its kind, Moonlight and its kind, the Pledges.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
const Sport := preload("res://addons/wildgrass/battle/effects/sport.gd")

var _world: World


## An effect on a battler that says it ends.
class _Ending:
	extends WgBattleEffect

	func on_delete(battle: WgBattle) -> void:
		battle.say("wg.battle.nothing")


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit, the damage's random factor at 100,
## the player's Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	return battle


## A plainmon knowing `moves` against one knowing `foe_moves`.
func _plain(moves: Array, foe_moves: Array = [&"splash"]) -> WgBattle:
	return _battle([_world.make(&"plainmon", moves)], [_world.make(&"plainmon", foe_moves)])


## A turn: the player's move `slot` chosen.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return World.keys(events)


## The HP `battler` lost in the turn (a gain: negative).
func _lost_in_turn(battle: WgBattle, battler: WgBattler, slot := 0) -> int:
	var before := battler.hp
	_turn(battle, slot)
	return before - battler.hp


# --- The weather ------------------------------------------------------------


func test_rain_dance_starts_the_rain_for_5_turns_counting_its_own() -> void:
	var battle := _plain([&"rain_dance", &"tackle"])
	assert_array(_turn(battle)).contains(["wg.battle.rain"])
	var rain := battle.weather
	assert_str(String(rain.name)).is_equal("rain")
	assert_array(battle.each_effects([])).contains([rain])
	for _turns in 3:
		assert_array(_turn(battle, 1)).not_contains(["wg.battle.rain.ended"])
	var keys := _turn(battle, 1)
	assert_array(keys).contains(["wg.battle.rain.ended"])
	assert_object(battle.weather).is_null()
	assert_bool(rain.is_dead()).is_true()
	# Once.
	assert_array(_turn(battle, 1)).not_contains(["wg.battle.rain.ended"])


func test_a_sandstorm_or_hail_rages_at_each_end_of_turn_but_its_last() -> void:
	for kind: StringName in [&"sandstorm", &"hail"]:
		var battle := _plain([kind, &"tackle"])
		var raging := "wg.battle.%s.raging" % kind
		var keys := _turn(battle)
		assert_array(keys).contains(["wg.battle." + kind, raging])
		assert_int(keys.find(raging)).is_greater(keys.find("wg.battle." + kind))
		for _turns in 3:
			assert_array(_turn(battle, 1)).contains([raging])
		keys = _turn(battle, 1)
		assert_array(keys).contains(["wg.battle.%s.ended" % kind])
		assert_array(keys).not_contains([raging])


func test_the_rain_or_the_sun_never_rages() -> void:
	for kind: StringName in [&"rain_dance", &"sunny_day"]:
		var keys := _turn(_plain([kind]))
		for key in keys:
			assert_bool(key.ends_with(".raging")).is_false()


func test_the_same_weather_again_fails_its_turns_kept() -> void:
	var battle := _plain([&"sunny_day"])
	_turn(battle)
	var sun := battle.weather
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.failed"])
	assert_array(keys).not_contains(["wg.battle.sunny"])
	assert_object(battle.weather).is_same(sun)
	assert_int(sun.get(&"turns")).is_equal(3)
	assert_bool((battle.sides[0][0] as WgBattler).last_used()["success"]).is_false()


func test_another_weather_takes_its_place_with_its_own_words_only() -> void:
	var battle := _plain([&"rain_dance", &"hail"])
	_turn(battle)
	var rain := battle.weather
	var keys := _turn(battle, 1)
	assert_array(keys).contains(["wg.battle.hail"])
	assert_array(keys).not_contains(["wg.battle.rain.ended"])
	assert_bool(rain.is_dead()).is_true()
	assert_str(String(battle.weather.name)).is_equal("hail")
	assert_int(battle.weather.get(&"turns")).is_equal(4)


func test_its_rock_makes_a_weather_last_8_turns() -> void:
	var battle := _plain([&"rain_dance"])
	var own: WgBattler = battle.sides[0][0]
	own.held_item = &"damp_rock"
	_turn(battle)
	assert_int(battle.weather.get(&"turns")).is_equal(7)
	# Another weather's rock: 5.
	battle.weather = null
	own.held_item = &"heat_rock"
	_turn(battle)
	assert_int(battle.weather.get(&"turns")).is_equal(4)
	battle.config.weather_turns = 2
	battle.config.weather_rock_turns = 3
	battle.weather = null
	_turn(battle)
	assert_int(battle.weather.get(&"turns")).is_equal(1)
	battle.weather = null
	own.held_item = &"damp_rock"
	_turn(battle)
	assert_int(battle.weather.get(&"turns")).is_equal(2)


func test_a_weather_move_is_not_kept_off_by_a_foe_out_of_reach() -> void:
	var battle := _plain([&"sandstorm"], [&"fly"])
	battle.sides[0][0].stages[&"speed"] = 0
	battle.sides[1][0].stages[&"speed"] = 6
	assert_array(_turn(battle)).contains(["wg.battle.sandstorm"])
	assert_str(String(battle.weather.name)).is_equal("sandstorm")


func test_nothing_rages_once_the_battle_is_over() -> void:
	var battle := _plain([&"tackle"])
	battle.weather = Weather.new(&"sandstorm", 5)
	battle.sides[1][0].hp = 1
	assert_array(_turn(battle)).not_contains(["wg.battle.sandstorm.raging"])


# --- The terrain ------------------------------------------------------------


func test_electric_terrain_lasts_5_turns_even_on_a_foe_it_cannot_hurt() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"electric_terrain", &"tackle"])],
		[_world.make(&"mudmon", [&"splash"])]
	)
	assert_array(_turn(battle)).contains(["wg.battle.electric_terrain"])
	assert_str(String(battle.terrain.name)).is_equal("electric_terrain")
	assert_array(battle.each_effects([])).contains([battle.terrain])
	for _turns in 3:
		assert_array(_turn(battle, 1)).not_contains(["wg.battle.electric_terrain.ended"])
	assert_array(_turn(battle, 1)).contains(["wg.battle.electric_terrain.ended"])
	assert_object(battle.terrain).is_null()


func test_each_terrain_has_its_words() -> void:
	for id: StringName in [&"grassy_terrain", &"misty_terrain", &"psychic_terrain"]:
		var battle := _plain([id])
		battle.config.terrain_turns = 1
		var keys := _turn(battle)
		assert_array(keys).contains(["wg.battle." + id, "wg.battle.%s.ended" % id])


func test_another_terrain_ends_the_one_before_then_starts() -> void:
	var battle := _plain([&"grassy_terrain", &"misty_terrain"])
	_turn(battle)
	var grass := battle.terrain
	var keys := _turn(battle, 1)
	var ended := keys.find("wg.battle.grassy_terrain.ended")
	assert_int(ended).is_greater(-1)
	assert_int(keys.find("wg.battle.misty_terrain")).is_greater(ended)
	assert_bool(grass.is_dead()).is_true()
	assert_str(String(battle.terrain.name)).is_equal("misty_terrain")
	assert_int(battle.terrain.get(&"turns")).is_equal(4)


func test_the_same_terrain_again_fails_said() -> void:
	var battle := _plain([&"psychic_terrain"])
	_turn(battle)
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.failed"])
	assert_array(keys).not_contains(["wg.battle.psychic_terrain"])
	assert_int(battle.terrain.get(&"turns")).is_equal(3)
	assert_bool((battle.sides[0][0] as WgBattler).last_used()["success"]).is_false()


func test_a_terrain_extender_makes_a_terrain_last_8_turns() -> void:
	var battle := _plain([&"grassy_terrain"])
	battle.sides[0][0].held_item = &"terrain_extender"
	_turn(battle)
	assert_int(battle.terrain.get(&"turns")).is_equal(7)
	battle.config.terrain_extender_turns = 2
	battle.terrain = null
	_turn(battle)
	assert_int(battle.terrain.get(&"turns")).is_equal(1)
	battle.sides[0][0].held_item = &""
	battle.config.terrain_turns = 3
	battle.terrain = null
	_turn(battle)
	assert_int(battle.terrain.get(&"turns")).is_equal(2)


# --- The end of turn's order ------------------------------------------------


func test_the_weather_ends_then_the_terrain_the_field_s_the_sides_the_battlers_as_the_reference(
) -> void:
	var battle := _plain([&"growl"], [&"growl"])
	battle.weather = Weather.new(&"rain", 1)
	battle.terrain = Terrain.new(&"grassy_terrain", 1)
	var sport := Sport.new(battle, &"mud_sport", &"electric")
	sport.counter = 1
	battle.field_effects.append(sport)
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"reflect", 0, 1))
	var ending := _Ending.new()
	ending.counter = 1
	(battle.sides[0][0] as WgBattler).effects.append(ending)
	var keys := _turn(battle)
	var order: Array[int] = []
	for key: String in [
		"wg.battle.rain.ended",
		"wg.battle.grassy_terrain.ended",
		"wg.battle.mud_sport.ended",
		"wg.battle.reflect.ended",
		"wg.battle.nothing",
	]:
		order.append(keys.find(key))
	assert_int(order[0]).is_greater(-1)
	for index in range(1, order.size()):
		assert_int(order[index]).is_greater(order[index - 1])


# --- Moonlight and its kind -------------------------------------------------


func test_moonlight_gives_back_by_the_weather() -> void:
	var battle := _plain([&"moonlight"])
	var own: WgBattler = battle.sides[0][0]
	@warning_ignore("integer_division")
	var cases := [
		[null, own.max_hp / 2],
		[&"sunny", own.max_hp * 2 / 3],
		[&"rain", own.max_hp / 4],
		[&"sandstorm", own.max_hp / 4],
		[&"hail", own.max_hp / 4],
	]
	for case: Array in cases:
		battle.weather = Weather.new(case[0], 9) if case[0] != null else null
		own.hp = 1
		assert_int(-_lost_in_turn(battle, own)).is_equal(case[1])


func test_moonlight_s_parts_from_the_config() -> void:
	var battle := _plain([&"synthesis"])
	var own: WgBattler = battle.sides[0][0]
	battle.config.heal_weather_part = Vector2i(1, 3)
	battle.config.heal_weather_sun_part = Vector2i(3, 4)
	battle.config.heal_weather_other_part = Vector2i(1, 8)
	for case: Array in [[null, 3, 1], [&"sunny", 4, 3], [&"rain", 8, 1]]:
		battle.weather = Weather.new(case[0], 9) if case[0] != null else null
		own.hp = 1
		@warning_ignore("integer_division")
		assert_int(-_lost_in_turn(battle, own)).is_equal(own.max_hp * case[2] / case[1])


func test_morning_sun_at_full_hp_fails_as_recover() -> void:
	var battle := _plain([&"morning_sun"])
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.hp_full"])
	assert_bool((battle.sides[0][0] as WgBattler).last_used()["success"]).is_false()


# --- The Pledges ------------------------------------------------------------


func test_a_pledge_alone_is_a_plain_special_move_of_80() -> void:
	for id: StringName in [&"fire_pledge", &"grass_pledge", &"water_pledge"]:
		var battle := _plain([id])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var move := _world.moves.find(id)
		var expected := battle.damage(own, foe, move, false)
		assert_int(_lost_in_turn(battle, foe)).is_equal(expected)
	var warned := _world.logged.filter(
		func(line: String) -> bool: return line.contains("no move procedure")
	)
	assert_array(warned).is_empty()


# --- Aurora Veil ------------------------------------------------------------


func test_aurora_veil_still_fails_in_hail_studio_having_no_words_for_it() -> void:
	var battle := _plain([&"aurora_veil"])
	battle.weather = Weather.new(&"hail", 5)
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_array(battle.side_effects[0]).is_empty()


# --- The config -------------------------------------------------------------


func test_the_config_s_weather_numbers_are_checked() -> void:
	var own := WgBattleConfig.new()
	own.weather_turns = 0
	own.weather_rock_turns = 0
	own.terrain_turns = 0
	own.terrain_extender_turns = 0
	own.heal_weather_part = Vector2i(0, 2)
	own.heal_weather_sun_part = Vector2i(3, 2)
	own.heal_weather_other_part = Vector2i(1, 0)
	var config := WgBattleConfig.new()
	assert_int(config.take_from(own, WgBattleConfig.new()).size()).is_equal(7)
	(
		assert_array(
			[
				config.weather_turns,
				config.weather_rock_turns,
				config.terrain_turns,
				config.terrain_extender_turns
			]
		)
		. is_equal([5, 8, 5, 8])
	)
	(
		assert_array(
			[config.heal_weather_part, config.heal_weather_sun_part, config.heal_weather_other_part]
		)
		. is_equal([Vector2i(1, 2), Vector2i(2, 3), Vector2i(1, 4)])
	)
	# A part of the whole is right.
	own = WgBattleConfig.new()
	own.heal_weather_part = Vector2i(1, 1)
	assert_array(config.take_from(own, WgBattleConfig.new())).is_empty()
