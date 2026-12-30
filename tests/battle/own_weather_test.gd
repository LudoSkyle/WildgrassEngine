extends GdUnitTestSuite

# A weather of the game's own, by `register_effect()`: started by a move of
# its name, by the map or in code; its turns, its words, its effect.

const World := preload("res://tests/support/battle_world.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const BattleScenery := preload("res://addons/wildgrass/battle/battle_scenery.gd")
const Weighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")

var _world: World


## 7 HP lost by each at each end of turn; Normal moves doubled.
class Ash:
	extends WgBattleEffect

	func on_end_turn_event(battle: WgBattle) -> void:
		for battler in battle.fighting():
			battle.hurt(battler, 7)

	func mod1_multiplier(
		_user: WgBattler, _target: WgBattler, move: WgMove, _critical: bool
	) -> float:
		return 2.0 if move.type == &"normal" else 1.0


func before_test() -> void:
	_world = World.new(self)
	_world.battles.register_effect(&"weather", &"ash", Ash)
	_world._move(&"ash", &"fire", WgMove.Category.STATUS, 0, {"effect": &"weather", "accuracy": 0})


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(moves: Array = [&"splash"], more := {}) -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, more)


## A started battle, no critical hit, no random factor, `weather` the map's.
func _battle(own: WgPokemon, foe: WgPokemon, weather := &"") -> WgBattle:
	var battle := _world.battle([own], [foe])
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.setup.weather = weather
	battle.start()
	battle.active(0).stages[&"speed"] = 6
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return World.said(events)


func _lost(battle: WgBattle) -> int:
	return battle.active(1).max_hp - battle.active(1).hp


func test_a_move_of_its_name_starts_it_for_five_turns_its_effect_acting_but_on_the_last() -> void:
	var battle := _battle(_mon([&"ash", &"splash"]), _mon())
	assert_array(_turn(battle)).contains(["wg.battle.ash"])
	assert_that(battle.weather.name).is_equal(&"ash")
	var own: WgBattleEffect = battle.weather.get("own")
	assert_that(own.name).is_equal(&"ash")
	assert_object(own.holder).is_null()
	assert_object(own.current_battle).is_same(battle)
	assert_int(_lost(battle)).is_equal(7)
	# On already: it fails.
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	_turn(battle, 1)
	assert_array(_turn(battle, 1)).not_contains(["wg.battle.ash.ended"])
	assert_int(_lost(battle)).is_equal(28)
	assert_array(_turn(battle, 1)).contains(["wg.battle.ash.ended"])
	assert_object(battle.weather).is_null()
	assert_int(_lost(battle)).is_equal(28)
	assert_array(_world.logged).is_empty()


func test_the_map_s_lasts_the_whole_battle_unsaid() -> void:
	var battle := _battle(_mon(), _mon(), &"ash")
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.ash"])
	for turn in 7:
		_turn(battle)
	assert_int(_lost(battle)).is_equal(49)
	assert_that(battle.weather.name).is_equal(&"ash")


func test_a_map_weather_s_category_may_be_its_name() -> void:
	var map := WgMap.new()
	map.outside = true
	_world.maps.current = map
	_world.battles.weather = _world.weather
	var found: Array[String] = []
	for category: StringName in [&"ash", &"unheard"]:
		var shown := WgWeather.new()
		shown.id = StringName("of_" + category)
		shown.category = category
		_world.weather.register(shown)
		map.weather = shown.id
		found.append(String(BattleScenery.map_weather(_world.battles)))
	_world.maps.current = null
	map.free()
	assert_array(found).is_equal(["ash", ""])


func test_its_factor_counts_but_not_under_air_lock_its_turns_going_on() -> void:
	var lost: Array[int] = []
	for case: Array in [[&"", &""], [&"ash", &""], [&"ash", &"air_lock"]]:
		var battle := _battle(_mon([&"tackle"], {"ability": case[1]}), _mon(), case[0])
		_turn(battle)
		lost.append(_lost(battle))
	assert_int(lost[1] - 7).is_between(lost[0] * 2 - 3, lost[0] * 2)
	assert_int(lost[2]).is_equal(lost[0])
	var locked := _battle(_mon([&"splash"], {"ability": &"air_lock"}), _mon())
	locked.start_weather(&"ash")
	for turn in 5:
		_turn(locked)
	assert_object(locked.weather).is_null()
	assert_int(_lost(locked)).is_equal(0)


func test_start_weather_follows_the_rules_of_a_move() -> void:
	var battle := _battle(_mon(), _mon())
	battle.events.clear()
	assert_bool(battle.start_weather(&"ash")).is_true()
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.ash"])
	assert_bool(battle.start_weather(&"ash")).is_false()
	# Another takes its place, its effect gone.
	var own: WgBattleEffect = battle.weather.get("own")
	assert_bool(battle.start_weather(&"rain")).is_true()
	assert_bool(own.is_dead()).is_true()
	assert_that(battle.weather.name).is_equal(&"rain")
	# A primal one refuses it, with its words.
	battle.start_weather(&"hardsun")
	battle.events.clear()
	battle.start_weather(&"ash")
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.hardsun.refused"])
	assert_that(battle.weather.name).is_equal(&"hardsun")
	assert_array(_world.logged).is_empty()


func test_start_weather_logs_one_no_one_knows() -> void:
	var battle := _battle(_mon(), _mon())
	assert_bool(battle.start_weather(&"unheard")).is_false()
	assert_object(battle.weather).is_null()
	assert_int(_world.logged.size()).is_equal(1)
	assert_str(_world.logged[0]).contains("unheard")


func test_no_rock_lengthens_it_nor_an_empty_hand() -> void:
	var turns: Array[int] = []
	for case: Array in [[&"ash", &""], [&"ash", &"damp_rock"], [&"rain", &"damp_rock"]]:
		var battle := _battle(_mon([&"splash"], {"held_item": case[1]}), _mon())
		battle.start_weather(case[0], battle.active(0))
		turns.append(battle.weather.get("turns"))
	assert_array(turns).is_equal([5, 5, 8])


func test_a_game_s_sandstorm_takes_the_place_of_the_engine_s_its_readers_going_on() -> void:
	_world.battles.register_effect(&"weather", &"sandstorm", Ash)
	_world.battles.register_effect(&"weather", &"rain", Ash)
	var battle := _battle(_mon(), _mon())
	battle.start_weather(&"sandstorm")
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.sandstorm.raging"])
	assert_int(_lost(battle)).is_equal(7)
	# Rain's Water and Fire factors fall; Swift Swim still reads its name.
	battle.start_weather(&"rain")
	var water := WgMove.new()
	water.type = &"water"
	battle.each_effects(battle.fighting())
	var raw := battle.weather as Weather
	assert_float(raw.mod1_multiplier(null, null, water, false)).is_equal(1.0)
	var swimmer := _battle(_mon([&"splash"], {"ability": &"swift_swim"}), _mon(), &"rain")
	var ability := swimmer.active(0).ability_effect
	assert_float(ability.stat_modifier(&"speed")).is_equal(2.0)


func test_the_ai_weighs_its_move_low_once_it_is_on() -> void:
	var battle := _battle(_mon(), _mon([&"ash"]))
	var move := battle.moves.find(&"ash")
	var foe := battle.active(1)
	assert_float(Weighing._weather(battle, move, foe, foe)).is_equal(0.8)
	battle.start_weather(&"ash")
	assert_float(Weighing._weather(battle, move, foe, foe)).is_less(0.8)
