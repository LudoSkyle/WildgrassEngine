extends GdUnitTestSuite

# The primal weathers (design 41, batch 30): Desolate Land, Primordial Sea
# and Delta Stream, their weathers at work, how they pass on or end, the
# readers counting them as sun or rain, and the weather felt told.

const World := preload("res://tests/support/battle_world.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const AiWeighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const HealWeather := preload("res://addons/wildgrass/battle/procedures/heal_weather.gd")


## An ability told each change of the weather felt.
class Probe:
	extends WgAbilityEffect

	var told: Array[String] = []

	func on_weather_change(_battle: WgBattle, felt: StringName, last: StringName) -> void:
		told.append("%s<%s" % [felt, last])


var _world: World


func before_test() -> void:
	_world = World.new(self)
	var glare := WgMove.new()
	glare.id = &"water_glare"
	glare.type = &"water"
	glare.category = WgMove.Category.STATUS
	glare.accuracy = 0
	glare.pp = 10
	glare.stat_changes.assign([{"stat": &"attack", "stages": -1}])
	_world.moves.register(glare)
	var frost := glare.duplicate() as WgMove
	frost.id = &"frost_glare"
	frost.type = &"ice"
	_world.moves.register(frost)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(
	ability := &"", moves: Array = [&"splash"], level := 50, species := &"plainmon"
) -> WgPokemon:
	return _world.make(species, moves, level, {"ability": ability})


## A wild battle (a double if `double`), no critical hit; the start's events
## kept in `battle.events`.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.events.append_array(battle.start())
	return battle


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
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


## The HP `battler` lost in `events`.
static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> int:
	var lost := 0
	for event in events:
		if event.kind == &"hp" and event.battler == battler:
			lost += event.from - event.to
	return lost


func _weather_name(battle: WgBattle) -> String:
	return String(battle.weather.name) if battle.weather != null else ""


# --- Coming in -----------------------------------------------------------------------


func test_each_brings_its_weather_for_good_with_its_banner_and_words() -> void:
	for case: Array in [
		[&"desolate_land", "hardsun"],
		[&"primordial_sea", "hardrain"],
		[&"delta_stream", "strong_winds"]
	]:
		var battle := _battle([_mon(case[0])], [_mon()])
		var said := _told(battle.events)
		var banner := said.find("ability %s" % case[0])
		assert_int(banner).is_greater(-1)
		assert_array(said.slice(banner)).contains_exactly(
			["ability %s" % case[0], "wg.battle.%s" % case[1]]
		)
		assert_str(_weather_name(battle)).is_equal(case[1])
		assert_int((battle.weather as Weather).turns).is_equal(-1)
		for _index in 8:
			_turn(battle)
		assert_str(_weather_name(battle)).is_equal(case[1])


func test_its_weather_on_already_it_says_nothing() -> void:
	var battle := _battle([_mon(&"desolate_land")], [_mon()])
	battle.events.clear()
	BattleAbilities.change_ability(battle, battle.sides[1][0], &"desolate_land")
	assert_array(_told(battle.events)).is_empty()


# --- Refusing other weathers ------------------------------------------------------------


func test_a_weather_move_under_a_primal_weather_says_its_words_and_starts_nothing() -> void:
	for case: Array in [
		[&"desolate_land", "hardsun"],
		[&"primordial_sea", "hardrain"],
		[&"delta_stream", "strong_winds"]
	]:
		var battle := _battle([_mon(&"", [&"rain_dance"])], [_mon(case[0])])
		var said := _told(_turn(battle))
		assert_array(said).contains(["wg.battle.%s.refused" % case[1]])
		assert_array(said).not_contains(["wg.battle.failed", "wg.battle.rain"])
		assert_str(_weather_name(battle)).is_equal(case[1])


func test_a_weather_ability_under_a_primal_weather_does_nothing_unsaid() -> void:
	var battle := _battle([_mon(&"primordial_sea")], [_mon()])
	var foe: WgBattler = battle.sides[1][0]
	battle.events.clear()
	BattleAbilities.change_ability(battle, foe, &"drought")
	assert_array(_told(battle.events)).is_empty()
	assert_str(_weather_name(battle)).is_equal("hardrain")
	assert_bool(Weather.appliable(battle, &"sunny")).is_false()
	assert_bool(Weather.appliable(battle, &"hardsun")).is_true()
	assert_bool(Weather.appliable(battle, &"hardrain")).is_false()


func test_another_primal_weather_takes_its_place() -> void:
	var battle := _battle([_mon(&"desolate_land")], [_mon()])
	battle.events.clear()
	BattleAbilities.change_ability(battle, battle.sides[1][0], &"delta_stream")
	assert_array(_told(battle.events)).contains_exactly(
		["ability delta_stream", "wg.battle.strong_winds"]
	)
	assert_str(_weather_name(battle)).is_equal("strong_winds")


func test_the_ai_weighs_a_weather_move_low_under_a_primal_weather() -> void:
	var battle := _battle([_mon(&"", [&"rain_dance"])], [_mon()])
	var move := battle.moves.find(&"rain_dance")
	var own: WgBattler = battle.sides[0][0]
	var free := AiWeighing._weather(battle, move, own, own)
	battle.weather = Weather.new(&"hardsun", -1)
	assert_float(AiWeighing._weather(battle, move, own, own)).is_less(free)


# --- At work -------------------------------------------------------------------------------


func test_extremely_harsh_sunlight_keeps_water_moves_off_and_strengthens_fire() -> void:
	var sunny := _battle([_mon(&"", [&"ember"])], [_mon()])
	sunny.weather = Weather.new(&"sunny", -1)
	var strengthened := _lost(_turn(sunny), sunny.sides[1][0])
	var battle := _battle([_mon(&"", [&"ember", &"water_gun", &"water_glare"])], [_mon()])
	battle.weather = Weather.new(&"hardsun", -1)
	var foe: WgBattler = battle.sides[1][0]
	assert_int(_lost(_turn(battle), foe)).is_equal(strengthened)
	var events := _turn(battle, 1)
	assert_int(_lost(events, foe)).is_equal(0)
	assert_array(_told(events)).contains(["wg.battle.hardsun.evaporated"])
	# A status move of its type too, as the reference's.
	events = _turn(battle, 2)
	assert_array(_told(events)).contains(["wg.battle.hardsun.evaporated"])
	assert_int(foe.stages.get(&"attack", 0)).is_equal(0)


func test_heavy_rain_keeps_fire_moves_off_and_strengthens_water() -> void:
	var rain := _battle([_mon(&"", [&"water_gun"])], [_mon()])
	rain.weather = Weather.new(&"rain", -1)
	var strengthened := _lost(_turn(rain), rain.sides[1][0])
	var battle := _battle([_mon(&"", [&"water_gun", &"ember"])], [_mon()])
	battle.weather = Weather.new(&"hardrain", -1)
	var foe: WgBattler = battle.sides[1][0]
	assert_int(_lost(_turn(battle), foe)).is_equal(strengthened)
	var events := _turn(battle, 1)
	assert_int(_lost(events, foe)).is_equal(0)
	assert_array(_told(events)).contains(["wg.battle.hardrain.fizzled"])


func test_strong_winds_take_a_flying_type_s_weakness_off_with_their_words() -> void:
	(_world.types.find(&"ice") as WgType).damage[&"flying"] = 2.0
	var plain := _battle([_mon(&"", [&"ice_beam"])], [_mon(&"", [&"splash"], 50, &"birdmon")])
	var weak := _lost(_turn(plain), plain.sides[1][0])
	var battle := _battle(
		[_mon(&"delta_stream", [&"ice_beam", &"tackle", &"frost_glare"])],
		[_mon(&"", [&"splash"], 50, &"birdmon")]
	)
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_int(_lost(events, foe)).is_equal(weak / 2)
	assert_array(_told(events)).contains(["wg.battle.strong_winds.weakened"])
	foe.hp = foe.max_hp
	# Not for a move of another type, nor a status move.
	assert_array(_told(_turn(battle, 1))).not_contains(["wg.battle.strong_winds.weakened"])
	assert_array(_told(_turn(battle, 2))).not_contains(["wg.battle.strong_winds.weakened"])
	# On a target that is no Flying type, nothing.
	var other := _battle([_mon(&"", [&"ice_beam"])], [_mon()])
	other.weather = Weather.new(&"strong_winds", -1)
	assert_array(_told(_turn(other))).not_contains(["wg.battle.strong_winds.weakened"])


func test_strong_winds_change_only_a_super_effective_type_on_flying() -> void:
	(_world.types.find(&"ice") as WgType).damage[&"flying"] = 2.0
	(_world.types.find(&"grass") as WgType).damage[&"flying"] = 0.5
	var battle := _battle([_mon(&"delta_stream", [&"ice_beam"])], [_mon()])
	var foe: WgBattler = battle.sides[1][0]
	foe.types.assign([&"flying"])
	assert_float(BattleFormulas.type_factor(battle, &"ice", foe)).is_equal(1.0)
	assert_float(BattleFormulas.type_factor(battle, &"grass", foe)).is_equal(0.5)
	foe.types.assign([&"grass"])
	assert_float(BattleFormulas.type_factor(battle, &"ice", foe)).is_equal(2.0)
	# Another weather leaves Flying's weaknesses, unsaid.
	battle.weather = Weather.new(&"rain", -1)
	foe.types.assign([&"flying"])
	assert_float(BattleFormulas.type_factor(battle, &"ice", foe)).is_equal(2.0)
	assert_array(_told(_turn(battle))).not_contains(["wg.battle.strong_winds.weakened"])


func test_air_lock_stops_the_primal_weathers_at_work_not_their_refusal() -> void:
	var plain := _battle([_mon(&"", [&"water_gun"])], [_mon(&"air_lock")])
	var normal := _lost(_turn(plain), plain.sides[1][0])
	var battle := _battle([_mon(&"", [&"water_gun", &"rain_dance"])], [_mon(&"air_lock")])
	battle.weather = Weather.new(&"hardsun", -1)
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_int(_lost(events, foe)).is_equal(normal)
	assert_array(_told(events)).not_contains(["wg.battle.hardsun.evaporated"])
	assert_array(_told(_turn(battle, 1))).contains(["wg.battle.hardsun.refused"])
	(_world.types.find(&"ice") as WgType).damage[&"flying"] = 2.0
	var winds := _battle(
		[_mon(&"", [&"ice_beam"])], [_mon(&"air_lock", [&"splash"], 50, &"birdmon")]
	)
	winds.weather = Weather.new(&"strong_winds", -1)
	var bird: WgBattler = winds.sides[1][0]
	assert_float(BattleFormulas.type_factor(winds, &"ice", bird)).is_equal(2.0)
	assert_array(_told(_turn(winds))).not_contains(["wg.battle.strong_winds.weakened"])


func test_strong_winds_end_at_an_end_of_turn_with_no_delta_stream_on_the_field() -> void:
	var battle := _battle([_mon()], [_mon()])
	battle.weather = Weather.new(&"strong_winds", -1)
	assert_array(_told(_turn(battle))).contains(["wg.battle.strong_winds.ended"])
	assert_object(battle.weather).is_null()
	# Heavy rain without its holder stays, as the reference's.
	battle.weather = Weather.new(&"hardrain", -1)
	_turn(battle)
	assert_str(_weather_name(battle)).is_equal("hardrain")


# --- Passing on or ending ------------------------------------------------------------------


func test_its_weather_ends_as_its_holder_leaves() -> void:
	var battle := _battle([_mon(&"desolate_land"), _mon()], [_mon()])
	var events := battle.choose(WgBattleChoice.switch_to(1))
	events.append_array(battle.play_turn())
	assert_array(_told(events)).contains(["wg.battle.hardsun.ended"])
	assert_object(battle.weather).is_null()
	# Another weather on as it leaves stays.
	var other := _battle([_mon(&"desolate_land"), _mon()], [_mon()])
	other.weather = Weather.new(&"rain", 5)
	events = other.choose(WgBattleChoice.switch_to(1))
	events.append_array(other.play_turn())
	assert_array(_told(events)).not_contains(["wg.battle.rain.ended"])
	assert_str(_weather_name(other)).is_equal("rain")


func test_its_weather_ends_after_its_holder_s_fainting_words_whatever_felled_it() -> void:
	var battle := _battle([_mon()], [_mon(&"primordial_sea"), _mon()])
	var foe: WgBattler = battle.sides[1][0]
	battle.events.clear()
	battle.hurt(foe, foe.hp)
	var said := _told(battle.events)
	assert_int(said.find("wg.battle.hardrain.ended")).is_greater(
		said.find("wg.battle.fainted.wild")
	)
	assert_object(battle.weather).is_null()


func test_its_weather_ends_as_its_holder_loses_the_ability() -> void:
	var battle := _battle([_mon(&"delta_stream")], [_mon()])
	battle.events.clear()
	BattleAbilities.change_ability(battle, battle.sides[0][0], &"run_away")
	assert_array(_told(battle.events)).contains(["wg.battle.strong_winds.ended"])
	assert_object(battle.weather).is_null()


func test_another_holder_of_the_same_ability_keeps_it_silently() -> void:
	var battle := _battle([_mon(&"desolate_land"), _mon(&"desolate_land")], [_mon(), _mon()], true)
	var first: WgBattler = battle.sides[0][0]
	battle.events.clear()
	battle.hurt(first, first.hp)
	assert_array(_told(battle.events)).not_contains(["wg.battle.hardsun.ended"])
	assert_str(_weather_name(battle)).is_equal("hardsun")
	# Even beside a faster holder of another primal ability.
	var winds := _battle(
		[_mon(&"desolate_land"), _mon(&"desolate_land")],
		[_mon(&"delta_stream", [&"splash"], 60), _mon()],
		true
	)
	assert_str(_weather_name(winds)).is_equal("hardsun")
	var sun: WgBattler = winds.sides[0][0]
	winds.hurt(sun, sun.hp)
	assert_str(_weather_name(winds)).is_equal("hardsun")


func test_the_fastest_holder_of_another_primal_ability_brings_its_own() -> void:
	var battle := _battle(
		[_mon(&"desolate_land", [&"splash"], 50), _mon(&"delta_stream", [&"splash"], 60)],
		[_mon(&"primordial_sea", [&"splash"], 40), _mon()],
		true
	)
	assert_str(_weather_name(battle)).is_equal("hardrain")
	var sea: WgBattler = battle.sides[1][0]
	battle.events.clear()
	battle.hurt(sea, sea.hp)
	var said := _told(battle.events)
	assert_array(said).contains(["ability delta_stream", "wg.battle.strong_winds"])
	assert_array(said).not_contains(["wg.battle.hardrain.ended", "ability desolate_land"])
	assert_str(_weather_name(battle)).is_equal("strong_winds")
	# A faster Pokémon with another ability brings nothing: the weather ends.
	var alone := _battle(
		[_mon(&"intimidate", [&"splash"], 60), _mon()], [_mon(&"primordial_sea"), _mon()], true
	)
	var holder: WgBattler = alone.sides[1][0]
	alone.events.clear()
	alone.hurt(holder, holder.hp)
	assert_array(_told(alone.events)).contains(["wg.battle.hardrain.ended"])
	assert_object(alone.weather).is_null()


# --- Counted as sun or rain ----------------------------------------------------------------


func test_its_readers_count_harsh_sunlight_as_sun_and_heavy_rain_as_rain() -> void:
	var battle := _battle([_mon(&"chlorophyll")], [_mon(&"swift_swim")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.weather = Weather.new(&"hardsun", -1)
	assert_str(String(BattleField.weather_felt(battle))).is_equal("sunny")
	assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(own.basis(&"speed") * 2)
	var ball := battle.moves.find(&"weather_ball")
	var procedure := battle.procedures.procedure_for(ball)
	assert_str(String(procedure.played_move(battle, own, ball).type)).is_equal("fire")
	battle.weather = Weather.new(&"hardrain", -1)
	assert_str(String(BattleField.weather_felt(battle))).is_equal("rain")
	assert_int(BattleFormulas.stat_of(battle, foe, &"speed")).is_equal(foe.basis(&"speed") * 2)
	assert_str(String(procedure.played_move(battle, own, ball).type)).is_equal("water")


func test_strong_winds_leave_weather_ball_normal_at_100_and_heal_as_no_weather() -> void:
	var battle := _battle([_mon(&"", [&"moonlight"])], [_mon(&"", [&"tackle"])])
	var own: WgBattler = battle.sides[0][0]
	battle.weather = Weather.new(&"strong_winds", -1)
	var ball := battle.moves.find(&"weather_ball")
	var played := battle.procedures.procedure_for(ball).played_move(battle, own, ball)
	assert_str(String(played.type)).is_equal("normal")
	assert_int(played.power).is_equal(100)
	var moonlight := battle.moves.find(&"moonlight")
	var heal := battle.procedures.procedure_for(moonlight) as HealWeather
	assert_int(heal.amount_of(battle, own, moonlight)).is_equal(own.max_hp / 2)
	battle.weather = Weather.new(&"hardrain", -1)
	assert_int(heal.amount_of(battle, own, moonlight)).is_equal(own.max_hp / 4)
	battle.weather = Weather.new(&"hardsun", -1)
	assert_int(heal.amount_of(battle, own, moonlight)).is_equal(own.max_hp * 2 / 3)


# --- The weather felt told -----------------------------------------------------------------


func test_the_effects_on_the_field_are_told_each_change_of_the_weather_felt() -> void:
	var battle := _world.battle(
		[_mon(&"probe"), _mon(), _mon(&"air_lock")], [_mon(), _mon()], 1, &"wild"
	)
	battle.setup.double = true
	battle.procedures.register_effect(&"ability", &"probe", Probe)
	battle.start()
	var probe := BattleField.ability_of(battle, battle.sides[0][0]) as Probe
	Weather.start(battle, &"hardsun", null)
	Weather.start(battle, &"hardsun", null)
	Weather.end(battle)
	Weather.start(battle, &"rain", null)
	assert_array(probe.told).contains_exactly(["sunny<", "<sunny", "rain<"])
	# Air Lock coming in masks it; gone, unmasks it; one taken, masks it.
	probe.told.clear()
	var partner: WgBattler = battle.sides[0][1]
	battle.hurt(partner, partner.hp)
	battle.replace(2)
	var lock: WgBattler = battle.sides[0][2]
	battle.hurt(lock, lock.hp)
	BattleAbilities.change_ability(battle, battle.sides[1][0], &"cloud_nine")
	assert_array(probe.told).contains_exactly(["<rain", "rain<", "<rain"])
