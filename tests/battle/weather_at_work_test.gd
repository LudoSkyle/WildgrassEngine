extends GdUnitTestSuite

# The weather at work in battle (feature 33, step 6b): the map's weather,
# a sandstorm's and hail's damage, sand on Rock types, Air Lock and Cloud
# Nine, the abilities that bring a weather, and the moves that read it.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const OutOfReach := preload("res://addons/wildgrass/battle/effects/out_of_reach.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleScenery := preload("res://addons/wildgrass/battle/battle_scenery.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"], level := 50) -> WgPokemon:
	return _world.make(species, moves, level, more)


## A wild battle started, no critical hit, the damage's random factor at
## 100; `weather` on for `turns` (none if empty).
func _battle(own: Array, foe: Array, weather := &"", turns := 5) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	if not weather.is_empty():
		battle.weather = Weather.new(weather, turns)
	return battle


## A turn: the player's move `slot` chosen; the events.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## The messages' keys and the banners ("ability plainmon").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"ability", &"item"]:
			found.append("%s %s" % [event.kind, event.battler.pokemon.species])
	return found


func _move(battle: WgBattle, id: StringName) -> WgMove:
	return battle.moves.find(id)


func _procedure(battle: WgBattle, id: StringName) -> WgMoveProcedure:
	return battle.procedures.procedure_for(_move(battle, id))


# --- The map's weather -------------------------------------------------------------


func test_the_setup_s_weather_is_on_for_the_whole_battle_unsaid() -> void:
	var battle := _world.battle([_mon()], [_mon()], 1, &"wild")
	battle.setup.weather = &"rain"
	var said := World.said(battle.start())
	assert_array(said).not_contains(["wg.battle.rain"])
	assert_str(String(battle.weather.name)).is_equal("rain")
	for _turn_index in 10:
		_turn(battle)
	assert_str(String(battle.weather.name)).is_equal("rain")
	assert_int((battle.weather as Weather).turns).is_equal(-1)
	# One already on stays.
	var other := _world.battle([_mon()], [_mon()], 1, &"wild")
	other.setup.weather = &"rain"
	var sun := Weather.new(&"sunny", 5)
	other.weather = sun
	other.start()
	assert_object(other.weather).is_same(sun)


func test_play_takes_the_weather_shown_on_a_map_outside_or_inside_if_drawn_there() -> void:
	var map := WgMap.new()
	map.outside = true
	_world.maps.current = map
	var battles: WgBattlesService = _world.battles
	battles.weather = _world.weather
	for category: StringName in [&"rain", &"sun", &"sandstorm", &"hail", &"fog", &"none"]:
		var shown := WgWeather.new()
		shown.id = StringName("shown_" + category)
		shown.category = category
		_world.weather.register(shown)
		map.weather = shown.id
		assert_str(String(BattleScenery.map_weather(battles))).is_equal(
			(
				{
					&"rain": "rain",
					&"sun": "sunny",
					&"sandstorm": "sandstorm",
					&"hail": "hail",
					&"fog": "fog"
				}
				. get(category, "")
			)
		)
	map.weather = &"shown_rain"
	map.outside = false
	assert_str(String(BattleScenery.map_weather(battles))).is_empty()
	# A game whose weather falls inside too: its battles' as well.
	_world.weather.config().outside_only = false
	assert_str(String(BattleScenery.map_weather(battles))).is_equal("rain")
	_world.weather.config().outside_only = true
	map.outside = true
	battles.weather = null
	assert_str(String(BattleScenery.map_weather(battles))).is_empty()
	_world.maps.current = null
	map.free()


# --- A sandstorm and hail ----------------------------------------------------------


func test_a_sandstorm_rages_then_hurts_each_it_can_a_16th_with_its_words() -> void:
	var battle := _battle([_mon()], [_mon()], &"sandstorm")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var said := World.said(_turn(battle))
	var raging := said.find("wg.battle.sandstorm.raging")
	assert_int(raging).is_greater(-1)
	assert_array(said.slice(raging + 1, raging + 5)).contains_exactly_in_any_order(
		[
			"wg.battle.sandstorm.buffeted",
			"hp plainmon",
			"wg.battle.sandstorm.buffeted.wild",
			"hp plainmon"
		]
	)
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 16)
	assert_int(foe.hp).is_equal(foe.max_hp - foe.max_hp / 16)


func test_a_sandstorm_hurts_at_least_1_and_can_end_the_battle() -> void:
	var battle := _battle([_mon()], [_mon()], &"sandstorm")
	var foe: WgBattler = battle.sides[1][0]
	foe.max_hp = 10
	foe.hp = 1
	_turn(battle)
	assert_int(foe.hp).is_equal(0)
	assert_bool(battle.is_over()).is_true()


func test_a_sandstorm_spares_rock_ground_steel_its_abilities_goggles_and_out_of_reach() -> void:
	for spared: Array in [
		[&"mudmon", {}],
		[&"ironmon", {}],
		[&"shademon", {}],
		[&"plainmon", {"ability": &"magic_guard"}],
		[&"plainmon", {"ability": &"sand_veil"}],
		[&"plainmon", {"ability": &"sand_rush"}],
		[&"plainmon", {"ability": &"sand_force"}],
		[&"plainmon", {"ability": &"overcoat"}],
		[&"plainmon", {"held_item": &"safety_goggles"}],
	]:
		var battle := _battle([_mon(spared[0], spared[1])], [_mon()], &"sandstorm")
		var own: WgBattler = battle.sides[0][0]
		_turn(battle)
		assert_int(own.hp).override_failure_message(str(spared)).is_equal(own.max_hp)
	var reached := _battle([_mon()], [_mon()], &"sandstorm")
	var away: WgBattler = reached.sides[0][0]
	away.add_effect(OutOfReach.new([], []))
	assert_bool((reached.weather as Weather).spares(reached, away)).is_true()
	assert_bool((reached.weather as Weather).spares(reached, reached.sides[1][0])).is_false()


func test_hail_spares_ice_types_and_its_abilities_but_not_rock() -> void:
	for spared: Array in [
		[&"icemon", {}],
		[&"plainmon", {"ability": &"magic_guard"}],
		[&"plainmon", {"ability": &"ice_body"}],
		[&"plainmon", {"ability": &"snow_cloak"}],
		[&"plainmon", {"ability": &"overcoat"}],
		[&"plainmon", {"held_item": &"safety_goggles"}],
	]:
		var battle := _battle([_mon(spared[0], spared[1])], [_mon()], &"hail")
		var own: WgBattler = battle.sides[0][0]
		var said := World.said(_turn(battle))
		assert_int(own.hp).override_failure_message(str(spared)).is_equal(own.max_hp)
		assert_array(said).contains(["wg.battle.hail.raging", "wg.battle.hail.buffeted.wild"])
	var rock := _battle([_mon(&"shademon")], [_mon()], &"hail")
	_turn(rock)
	assert_int(rock.sides[0][0].hp).is_less(rock.sides[0][0].max_hp)
	# Out of reach (Fly, Dig…), spared as by a sandstorm.
	var reached := _battle([_mon()], [_mon()], &"hail")
	var away: WgBattler = reached.sides[0][0]
	away.add_effect(OutOfReach.new([], []))
	assert_bool((reached.weather as Weather).spares(reached, away)).is_true()
	assert_bool((reached.weather as Weather).spares(reached, reached.sides[1][0])).is_false()


func test_rain_and_sun_hurt_no_one_and_the_last_turn_says_only_its_end() -> void:
	var battle := _battle([_mon()], [_mon()], &"rain")
	_turn(battle)
	assert_int(battle.sides[0][0].hp).is_equal(battle.sides[0][0].max_hp)
	var ending := _battle([_mon()], [_mon()], &"sandstorm", 1)
	var said := World.said(_turn(ending))
	assert_array(said).contains(["wg.battle.sandstorm.ended"])
	assert_array(said).not_contains(["wg.battle.sandstorm.raging"])
	assert_int(ending.sides[0][0].hp).is_equal(ending.sides[0][0].max_hp)


func test_a_sandstorm_makes_a_rock_type_s_special_defense_1_5() -> void:
	var battle := _battle([_mon()], [_mon(&"shademon")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var special := _move(battle, &"water_gun")
	var physical := _move(battle, &"tackle")
	var before := BattleFormulas.damage(battle, own, foe, special, false)
	var hit := BattleFormulas.damage(battle, own, foe, physical, false)
	battle.weather = Weather.new(&"sandstorm", 5)
	assert_int(BattleFormulas.damage(battle, own, foe, special, false)).is_less(before)
	assert_int(BattleFormulas.damage(battle, own, foe, physical, false)).is_equal(hit)
	var sand := battle.weather as Weather
	assert_float(sand.defense_multiplier(own, foe, special, &"special_defense")).is_equal(1.5)
	assert_float(sand.defense_multiplier(foe, own, special, &"special_defense")).is_equal(1.0)
	assert_float(sand.defense_multiplier(own, foe, physical, &"defense")).is_equal(1.0)
	(
		assert_float(
			Weather.new(&"hail", 5).defense_multiplier(own, foe, special, &"special_defense")
		)
		. is_equal(1.0)
	)
	sand.felt = false
	assert_float(sand.defense_multiplier(own, foe, special, &"special_defense")).is_equal(1.0)


# --- Air Lock and Cloud Nine -------------------------------------------------------


func test_air_lock_says_the_weather_is_gone_even_with_none() -> void:
	for lock: StringName in [&"air_lock", &"cloud_nine"]:
		var battle := _world.battle([_mon(&"plainmon", {"ability": lock})], [_mon()], 1, &"wild")
		assert_array(_told(battle.start()).slice(2)).is_equal(
			["ability plainmon", "wg.battle.weather_gone"]
		)


func test_under_air_lock_the_weather_counts_its_turns_and_does_nothing_else() -> void:
	var battle := _battle(
		[_mon()], [_mon(&"plainmon", {"ability": &"cloud_nine"})], &"sandstorm", 2
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_object(BattleField.weather_effect(battle)).is_null()
	assert_str(String(BattleField.weather_felt(battle))).is_empty()
	var said := World.said(_turn(battle))
	assert_array(said).not_contains(["wg.battle.sandstorm.raging"])
	assert_int(own.hp).is_equal(own.max_hp)
	said = World.said(_turn(battle))
	assert_array(said).contains(["wg.battle.sandstorm.ended"])
	# Rain's factors neither.
	var rain := _battle([_mon()], [_mon(&"plainmon", {"ability": &"air_lock"})], &"rain")
	var water := _move(rain, &"water_gun")
	var under := BattleFormulas.damage(rain, rain.sides[0][0], rain.sides[1][0], water, false)
	rain.weather = null
	(
		assert_int(BattleFormulas.damage(rain, rain.sides[0][0], rain.sides[1][0], water, false))
		. is_equal(under)
	)
	# Its holder fainted: the weather is felt again.
	var held := _battle([_mon()], [_mon(&"plainmon", {"ability": &"air_lock"})], &"rain")
	held.sides[1][0].hp = 0
	assert_str(String(BattleField.weather_felt(held))).is_equal("rain")
	# A weather ended: none.
	held.weather.kill()
	assert_object(BattleField.weather_effect(held)).is_null()


# --- The abilities that bring a weather ---------------------------------------------


func test_each_weather_ability_shows_its_banner_and_brings_its_weather_5_turns() -> void:
	for ability: Array in [
		[&"drizzle", "rain"],
		[&"drought", "sunny"],
		[&"sand_stream", "sandstorm"],
		[&"snow_warning", "hail"],
	]:
		var battle := _world.battle(
			[_mon()], [_mon(&"plainmon", {"ability": ability[0]})], 1, &"wild"
		)
		assert_array(_told(battle.start()).slice(2)).is_equal(
			["ability plainmon", "wg.battle." + ability[1]]
		)
		assert_str(String(battle.weather.name)).is_equal(ability[1])
		assert_int((battle.weather as Weather).turns).is_equal(5)


func test_a_weather_ability_with_its_rock_8_turns_the_same_weather_nothing_said() -> void:
	var rock := _world.battle(
		[_mon(&"plainmon", {"ability": &"drought", "held_item": &"heat_rock"})],
		[_mon()],
		1,
		&"wild"
	)
	rock.start()
	assert_int((rock.weather as Weather).turns).is_equal(8)
	var same := _world.battle([_mon(&"plainmon", {"ability": &"drizzle"})], [_mon()], 1, &"wild")
	same.setup.weather = &"rain"
	assert_array(_told(same.start()).slice(2)).is_empty()
	assert_int((same.weather as Weather).turns).is_equal(-1)
	# Another weather: replaced, only the new one said.
	var other := _world.battle([_mon(&"plainmon", {"ability": &"drizzle"})], [_mon()], 1, &"wild")
	other.setup.weather = &"sunny"
	assert_array(_told(other.start()).slice(2)).is_equal(["ability plainmon", "wg.battle.rain"])


func test_two_weather_abilities_the_slower_s_weather_stays() -> void:
	var battle := _world.battle(
		[_mon(&"plainmon", {"ability": &"drizzle"}, [&"splash"], 40)],
		[_mon(&"plainmon", {"ability": &"drought"}, [&"splash"], 60)],
		1,
		&"wild"
	)
	battle.start()
	assert_str(String(battle.weather.name)).is_equal("rain")


func test_a_weather_ability_entering_after_a_switch_brings_it_too() -> void:
	var battle := _battle(
		[_mon(), _mon(&"plainmon", {"ability": &"sand_stream"}, [&"splash"])], [_mon()]
	)
	battle.choose(WgBattleChoice.switch_to(1))
	assert_array(World.said(battle.play_turn())).contains(["wg.battle.sandstorm"])
	assert_str(String(battle.weather.name)).is_equal("sandstorm")


func test_a_weather_ability_leaving_the_field_says_nothing() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"drizzle"}), _mon()], [_mon()])
	battle.weather = Weather.new(&"sunny", 5)
	battle.choose(WgBattleChoice.switch_to(1))
	var told := _told(battle.play_turn())
	assert_array(told).not_contains(["ability plainmon", "wg.battle.rain"])
	assert_str(String(battle.weather.name)).is_equal("sunny")


# --- The moves that read the weather -------------------------------------------------


func test_rain_dance_lasts_8_turns_with_its_rock_and_fails_on_its_own_weather() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"held_item": &"damp_rock"}, [&"rain_dance"])], [_mon()]
	)
	_turn(battle)
	assert_int((battle.weather as Weather).turns).is_equal(7)
	assert_array(World.said(_turn(battle))).contains(["wg.battle.failed"])


func test_solar_beam_hits_at_once_in_the_sun_and_with_half_power_in_rain_sand_hail() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"solar_beam"])], [_mon()], &"sunny")
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
	var beam := _procedure(battle, &"solar_beam")
	var own: WgBattler = battle.sides[0][0]
	var move := _move(battle, &"solar_beam")
	assert_int(beam.power_of(battle, own, foe, move)).is_equal(120)
	for weather: StringName in [&"rain", &"sandstorm", &"hail"]:
		battle.weather = Weather.new(weather, 5)
		assert_int(beam.power_of(battle, own, foe, move)).is_equal(60)
	battle.weather = null
	assert_int(beam.power_of(battle, own, foe, move)).is_equal(120)
	# With no sun, it charges first.
	var charging := _battle([_mon(&"plainmon", {}, [&"solar_beam"])], [_mon()], &"rain")
	_turn(charging)
	assert_int(charging.sides[1][0].hp).is_equal(charging.sides[1][0].max_hp)


func test_solar_blade_charges_and_is_halved_as_solar_beam_its_half_rounded_down() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"solar_blade"])], [_mon()], &"sunny")
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
	var blade := _procedure(battle, &"solar_blade")
	var own: WgBattler = battle.sides[0][0]
	var move := _move(battle, &"solar_blade")
	assert_int(blade.power_of(battle, own, foe, move)).is_equal(125)
	for weather: StringName in [&"rain", &"sandstorm", &"hail"]:
		battle.weather = Weather.new(weather, 5)
		assert_int(blade.power_of(battle, own, foe, move)).is_equal(62)
	var charging := _battle([_mon(&"plainmon", {}, [&"solar_blade"])], [_mon()], &"rain")
	_turn(charging)
	assert_int(charging.sides[1][0].hp).is_equal(charging.sides[1][0].max_hp)


func test_thunder_and_hurricane_never_miss_in_rain_50_in_the_sun() -> void:
	for id: StringName in [&"thunder", &"hurricane"]:
		var battle := _battle([_mon(&"plainmon", {}, [id])], [_mon()])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var move := _move(battle, id)
		var procedure := _procedure(battle, id)
		assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal(70.0)
		battle.weather = Weather.new(&"rain", 5)
		assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal(-1.0)
		battle.weather = Weather.new(&"sunny", 5)
		assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal(50.0)
		foe.stages[&"evasion"] = 1
		assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal_approx(37.5, 0.01)
		foe.ability = &"air_lock"
		assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal_approx(52.5, 0.01)


func test_blizzard_never_misses_in_hail() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"blizzard"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var move := _move(battle, &"blizzard")
	var procedure := _procedure(battle, &"blizzard")
	assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal(70.0)
	battle.weather = Weather.new(&"hail", 5)
	assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal(-1.0)
	battle.weather = Weather.new(&"rain", 5)
	assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal(70.0)
	var tackle := _move(battle, &"tackle")
	battle.weather = Weather.new(&"hail", 5)
	assert_float(procedure.chance_of_hit(battle, own, foe, tackle)).is_equal(100.0)


func test_weather_ball_takes_the_weather_s_type_and_power_100() -> void:
	var hit := {}
	for weather: StringName in [&"", &"sunny", &"rain", &"hail", &"sandstorm"]:
		var battle := _battle(
			[_mon(&"plainmon", {}, [&"weather_ball"])], [_mon(&"leafmon")], weather
		)
		var foe: WgBattler = battle.sides[1][0]
		_turn(battle)
		hit[weather] = foe.max_hp - foe.hp
	# Power 100: fire on grass x2 and x1.5 in the sun; ice on grass x2;
	# rock on grass x1; water on grass x0.5 (and x1.5 in rain). With no
	# weather: Normal, 50, with its user's STAB.
	assert_int(hit[&"sunny"]).is_greater(hit[&"hail"])
	assert_int(hit[&"hail"]).is_greater(hit[&"sandstorm"])
	assert_int(hit[&"sandstorm"]).is_greater(hit[&"rain"])
	assert_int(hit[&"sandstorm"]).is_greater(hit[&""])
	# A Ghost is immune to it with no weather, not in the sun.
	var ghost := _battle([_mon(&"plainmon", {}, [&"weather_ball"])], [_mon(&"spookmon")])
	_turn(ghost)
	assert_int(ghost.sides[1][0].hp).is_equal(ghost.sides[1][0].max_hp)
	var sunny := _battle([_mon(&"plainmon", {}, [&"weather_ball"])], [_mon(&"spookmon")], &"sunny")
	_turn(sunny)
	assert_int(sunny.sides[1][0].hp).is_less(sunny.sides[1][0].max_hp)
	assert_str(String(_move(sunny, &"weather_ball").type)).is_equal("normal")


func test_growth_raises_two_stages_in_the_sun_one_otherwise() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"growth"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_int(own.stages[&"attack"]).is_equal(1)
	assert_int(own.stages[&"special_attack"]).is_equal(1)
	battle.weather = Weather.new(&"sunny", 5)
	_turn(battle)
	assert_int(own.stages[&"attack"]).is_equal(3)
	assert_int(own.stages[&"special_attack"]).is_equal(3)


func test_moonlight_under_air_lock_heals_as_with_no_weather() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"moonlight"])],
		[_mon(&"plainmon", {"ability": &"air_lock"})],
		&"sunny"
	)
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	_turn(battle)
	var part := battle.config.heal_weather_part
	assert_int(own.hp).is_equal(1 + own.max_hp * part.x / part.y)


# --- Fog -----------------------------------------------------------------------------


func test_fog_lasts_the_battle_unsaid_hurting_no_one_nor_changing_accuracy() -> void:
	var battle := _world.battle([_mon(&"plainmon", {}, [&"thunder"])], [_mon()], 1, &"wild")
	battle.setup.weather = &"fog"
	var said := World.said(battle.start())
	assert_array(said).not_contains(["wg.battle.fog"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var thunder := _procedure(battle, &"thunder")
	assert_float(thunder.chance_of_hit(battle, own, foe, _move(battle, &"thunder"))).is_equal(70.0)
	for _turn_index in 3:
		said = World.said(_turn(battle))
		assert_array(said).not_contains(["wg.battle.fog.ended"])
	assert_str(String(battle.weather.name)).is_equal("fog")
	assert_int(own.hp).is_equal(own.max_hp)
	# Started by a game: its words.
	var started := _battle([_mon()], [_mon()])
	assert_bool(Weather.start(started, &"fog", null)).is_true()
	assert_array(World.said(started.events)).contains(["wg.battle.fog"])


func test_in_fog_moonlight_heals_a_quarter_and_weather_ball_hits_at_100_normal() -> void:
	var battle := _battle([_mon(&"plainmon", {}, [&"moonlight"])], [_mon()], &"fog", -1)
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	_turn(battle)
	var part := battle.config.heal_weather_other_part
	assert_int(own.hp).is_equal(1 + own.max_hp * part.x / part.y)
	var ball := _battle([_mon(&"plainmon", {}, [&"weather_ball"])], [_mon()], &"fog", -1)
	var user: WgBattler = ball.sides[0][0]
	var played := _procedure(ball, &"weather_ball").played_move(
		ball, user, _move(ball, &"weather_ball")
	)
	assert_str(String(played.type)).is_equal("normal")
	assert_int(played.power).is_equal(100)
