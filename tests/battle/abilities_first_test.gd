extends GdUnitTestSuite

# The abilities of step 6c (feature 33): Mold Breaker, those acting on
# entering or at the end of turn, the multipliers, the stats, the
# absorbing ones and the guards.

const World := preload("res://tests/support/battle_world.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const MoldBreaker := preload("res://addons/wildgrass/battle/abilities/mold_breaker.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"], level := 50) -> WgPokemon:
	return _world.make(species, moves, level, more)


## A wild battle started, no critical hit, the damage's random factor at
## 100; `weather` on (none if empty).
func _battle(own: Array, foe: Array, weather := &"") -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	if not weather.is_empty():
		battle.weather = Weather.new(weather, 5)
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
		elif event.kind in [&"ability", &"item"]:
			found.append("%s %s" % [event.kind, event.battler.pokemon.species])
	return found


func _move(battle: WgBattle, id: StringName) -> WgMove:
	return battle.moves.find(id)


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


## What `hook` adds to the battle's events.
func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


# --- Mold Breaker --------------------------------------------------------------------


func test_mold_breaker_and_its_kind_break_the_mold_on_entering() -> void:
	for breaker: StringName in [&"mold_breaker", &"teravolt", &"turboblaze"]:
		var battle := _world.battle([_mon()], [_mon(&"flamon", {"ability": breaker})], 1, &"wild")
		var told := _told(battle.start())
		assert_array(told.slice(2)).is_equal(["ability flamon", "wg.battle.mold_breaker.wild"])
		var own: WgBattler = battle.sides[0][0]
		var effect := _ability(battle, battle.sides[1][0])
		assert_array(_told_by(battle, effect.on_switch_event.bind(battle, own, own))).is_empty()


func test_mold_breaker_s_banner_shows_once_a_move_when_an_ability_asks() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"mold_breaker"})], [_mon()])
	var breaker: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _move(battle, &"tackle")
	var asked := func() -> void:
		assert_bool(BattleAbilities.breaks_the_mold(battle, breaker)).is_true()
	assert_array(_told_by(battle, asked)).is_equal(["ability plainmon"])
	assert_array(_told_by(battle, asked)).is_empty()
	# Another's move doesn't clear it; its own next move does.
	var effect := _ability(battle, breaker)
	effect.on_move_prevention_user(battle, foe, [breaker], tackle)
	assert_array(_told_by(battle, asked)).is_empty()
	effect.on_move_prevention_user(battle, breaker, [foe], tackle)
	assert_array(_told_by(battle, asked)).is_equal(["ability plainmon"])
	# No launcher, another ability, no battle: no breaking.
	assert_bool(BattleAbilities.breaks_the_mold(battle, null)).is_false()
	assert_bool(BattleAbilities.breaks_the_mold(battle, foe)).is_false()
	assert_bool(BattleAbilities.breaks_the_mold(null, breaker)).is_true()


func test_a_move_of_one_breaking_the_mold_shows_its_banner_once() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"mold_breaker"}, [&"ember"])],
		[_mon(&"plainmon", {"ability": &"thick_fat"})]
	)
	var told := _told(_turn(battle))
	assert_int(told.count("ability plainmon")).is_equal(1)
	told = _told(_turn(battle))
	assert_int(told.count("ability plainmon")).is_equal(1)


# --- On entering ---------------------------------------------------------------------


func test_anticipation_shudders_at_a_super_effective_or_one_hit_ko_move() -> void:
	for case: Array in [
		[[&"water_gun"], true],
		[[&"tackle", &"water_gun"], true],
		[[&"guillotine"], true],
		[[&"tackle"], false],
		[[&"ember"], false],
	]:
		var battle := _world.battle(
			[_mon(&"flamon", {"ability": &"anticipation"})],
			[_mon(&"plainmon", {}, case[0])],
			1,
			&"wild"
		)
		# A move the battle doesn't know, first: passed over.
		var foe: WgBattler = battle.sides[1][0]
		foe.moves.push_front(WgMoveSlot.of(&"unknown", 10))
		var told := _told(battle.start()).slice(2)
		var want: Array = ["ability flamon", "wg.battle.shuddered"] if case[1] else []
		assert_array(told).override_failure_message(str(case)).is_equal(want)
		var effect := _ability(battle, battle.sides[0][0])
		assert_array(_told_by(battle, effect.on_switch_event.bind(battle, foe, foe))).is_empty()


func test_frisk_finds_the_first_foe_s_held_item() -> void:
	var battle := _world.battle([_mon()], [_mon(&"flamon", {"ability": &"frisk"})], 1, &"wild")
	var own: WgBattler = battle.sides[0][0]
	own.held_item = &"leftovers"
	var events := battle.start()
	assert_array(_told(events).slice(2)).is_equal(["ability flamon", "wg.battle.frisked.wild"])
	var said: WgBattleEvent
	for event in events:
		if event.key == "wg.battle.frisked.wild":
			said = event
	var foe: WgBattler = battle.sides[1][0]
	assert_str(str(said.values["target"])).is_equal(own.name())
	assert_str(str(said.values["pokemon"])).is_equal(foe.name())
	assert_bool(str(said.values["item"]).is_empty()).is_false()
	var effect := _ability(battle, foe)
	assert_array(_told_by(battle, effect.on_switch_event.bind(battle, own, own))).is_empty()
	var empty := _world.battle([_mon()], [_mon(&"flamon", {"ability": &"frisk"})], 1, &"wild")
	assert_array(_told(empty.start()).slice(2)).is_empty()


func test_regenerator_gives_a_third_back_on_leaving_not_fainted() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"regenerator"}), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.hp = 10
	battle.choose(WgBattleChoice.switch_to(1))
	var told := _told(battle.play_turn())
	assert_int(own.hp).is_equal(10 + own.max_hp / 3)
	assert_array(told).not_contains(["ability plainmon"])
	# Near full: up to its most. Fainted, or entering: nothing.
	var effect := _ability(battle, own)
	own.hp = own.max_hp - 1
	effect.on_switch_event(battle, own, battle.sides[0][1])
	assert_int(own.hp).is_equal(own.max_hp)
	own.hp = 0
	effect.on_switch_event(battle, own, battle.sides[0][1])
	assert_int(own.hp).is_equal(0)
	own.hp = 10
	effect.on_switch_event(battle, own, own)
	var other: WgBattler = battle.sides[0][1]
	other.hp = 10
	effect.on_switch_event(battle, other, own)
	assert_int(own.hp).is_equal(10)
	assert_int(other.hp).is_equal(10)


# --- At the end of turn -------------------------------------------------------------


func test_shed_skin_cures_when_the_draw_is_0_66_or_more_drawing_only_with_a_status() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"shed_skin"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var effect := _ability(battle, own)
	var state := battle.random.state
	effect.on_end_turn_event(battle)
	assert_int(battle.random.state).is_equal(state)
	var seen := {}
	for seed_value in 40:
		battle.random.seed = seed_value
		Statuses.give_status(battle, own, &"burn")
		state = battle.random.state
		var cured := battle.random.randf() >= 0.66
		battle.random.state = state
		var told := _told_by(battle, effect.on_end_turn_event.bind(battle))
		assert_bool(own.status.is_empty()).is_equal(cured)
		if cured:
			assert_array(told).is_equal(["ability plainmon", "wg.battle.cured.burn"])
		else:
			assert_array(told).is_empty()
		battle.cure(own)
		seen[cured] = true
	assert_int(seen.size()).is_equal(2)
	# A draw from 0.66: cured.
	var found := -1
	for seed_value in 100000:
		battle.random.seed = seed_value
		var drawn := battle.random.randf()
		if drawn >= 0.66 and drawn < 0.665:
			found = seed_value
			break
	battle.random.seed = found
	Statuses.give_status(battle, own, &"burn")
	effect.on_end_turn_event(battle)
	assert_str(String(own.status)).is_empty()
	# Fainted: nothing, no draw.
	Statuses.give_status(battle, own, &"burn")
	own.hp = 0
	state = battle.random.state
	effect.on_end_turn_event(battle)
	assert_int(battle.random.state).is_equal(state)


func test_hydration_cures_in_the_rain_felt() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"hydration"})], [_mon()], &"rain")
	var own: WgBattler = battle.sides[0][0]
	var effect := _ability(battle, own)
	Statuses.give_status(battle, own, &"paralysis")
	var told := _told_by(battle, effect.on_end_turn_event.bind(battle))
	assert_array(told).is_equal(["ability plainmon", "wg.battle.cured.paralysis"])
	assert_str(String(own.status)).is_empty()
	for weather: StringName in [&"sunny", &""]:
		battle.weather = Weather.new(weather, 5) if not weather.is_empty() else null
		Statuses.give_status(battle, own, &"paralysis")
		effect.on_end_turn_event(battle)
		assert_str(String(own.status)).is_equal("paralysis")
		battle.cure(own)
	var locked := _battle(
		[_mon(&"plainmon", {"ability": &"hydration"})],
		[_mon(&"plainmon", {"ability": &"cloud_nine"})],
		&"rain"
	)
	Statuses.give_status(locked, locked.sides[0][0], &"paralysis")
	_ability(locked, locked.sides[0][0]).on_end_turn_event(locked)
	assert_str(String(locked.sides[0][0].status)).is_equal("paralysis")


func test_rain_dish_gives_a_16th_back_in_the_rain_felt_not_at_full_hp() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"rain_dish"})], [_mon()], &"rain")
	var own: WgBattler = battle.sides[0][0]
	var effect := _ability(battle, own)
	own.hp = 10
	var told := _told_by(battle, effect.on_end_turn_event.bind(battle))
	assert_array(told).is_equal(["ability plainmon", "wg.battle.hp_restored"])
	assert_int(own.hp).is_equal(10 + own.max_hp / 16)
	own.hp = own.max_hp
	assert_array(_told_by(battle, effect.on_end_turn_event.bind(battle))).is_empty()
	own.hp = 10
	battle.weather = Weather.new(&"sunny", 5)
	assert_array(_told_by(battle, effect.on_end_turn_event.bind(battle))).is_empty()
	assert_int(own.hp).is_equal(10)
	battle.weather = null
	assert_array(_told_by(battle, effect.on_end_turn_event.bind(battle))).is_empty()
	own.hp = 0
	battle.weather = Weather.new(&"rain", 5)
	assert_array(_told_by(battle, effect.on_end_turn_event.bind(battle))).is_empty()


func test_speed_boost_raises_speed_at_each_end_of_turn_but_its_coming_out_s() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"speed_boost"}), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var told := _told(_turn(battle))
	assert_int(own.stages[&"speed"]).is_equal(1)
	assert_array(told).contains(["ability plainmon", "wg.battle.stat.speed.rose"])
	own.stages[&"speed"] = 6
	told = _told(_turn(battle))
	assert_array(told).not_contains(["ability plainmon"])
	own.stages[&"speed"] = 0
	own.hp = 0
	var boost := _ability(battle, own)
	assert_array(_told_by(battle, boost.on_end_turn_event.bind(battle))).is_empty()
	assert_int(own.stages[&"speed"]).is_equal(0)
	# Sent out by a switch this turn: not this turn's, the next.
	var other := _battle([_mon(), _mon(&"plainmon", {"ability": &"speed_boost"})], [_mon()])
	var coming: WgBattler = other.sides[0][1]
	other.choose(WgBattleChoice.switch_to(1))
	other.play_turn()
	assert_int(coming.stages[&"speed"]).is_equal(0)
	_turn(other)
	assert_int(coming.stages[&"speed"]).is_equal(1)


func test_speed_boost_spares_u_turn_and_roar_s_coming_out_not_a_faint_s_replacement() -> void:
	# U-turn: the one it brings is spared that turn, boosted the next.
	var boost := {"ability": &"speed_boost"}
	var turned := _battle([_mon(&"plainmon", {}, [&"u_turn"]), _mon(&"plainmon", boost)], [_mon()])
	var coming: WgBattler = turned.sides[0][1]
	_turn(turned)
	turned.replace(1)
	assert_bool(coming.on_field()).is_true()
	assert_int(coming.stages[&"speed"]).is_equal(0)
	_turn(turned)
	assert_int(coming.stages[&"speed"]).is_equal(1)
	# Dragged out by a foe's Roar: spared that turn.
	var roared := _battle(
		[_mon(), _mon(&"plainmon", boost)], [_mon(&"plainmon", {}, [&"roar"]), _mon()]
	)
	var dragged: WgBattler = roared.sides[0][1]
	_turn(roared)
	assert_bool(dragged.on_field()).is_true()
	assert_int(dragged.stages[&"speed"]).is_equal(0)
	# No Roar left: it struggles.
	(roared.sides[1][0] as WgBattler).moves[0].pp = 0
	_turn(roared)
	assert_int(dragged.stages[&"speed"]).is_equal(1)
	# Sent after a faint at the end of the turn: its first at the next.
	var fainted := _battle(
		[_mon(&"plainmon", {}, [&"splash"], 1), _mon(&"plainmon", boost)],
		[_mon(&"plainmon", {}, [&"tackle"], 100)]
	)
	var replacing: WgBattler = fainted.sides[0][1]
	_turn(fainted)
	assert_str(String(fainted.needs()["kind"])).is_equal("replace")
	fainted.replace(1)
	assert_int(replacing.stages[&"speed"]).is_equal(0)
	# No Tackle left: it struggles.
	(fainted.sides[1][0] as WgBattler).moves[0].pp = 0
	_turn(fainted)
	assert_int(replacing.stages[&"speed"]).is_equal(1)


func test_solar_power_strengthens_special_attack_and_costs_an_8th_in_the_sun() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"solar_power"})], [_mon()], &"sunny")
	var own: WgBattler = battle.sides[0][0]
	var effect := _ability(battle, own)
	assert_float(effect.stat_modifier(&"special_attack")).is_equal(1.5)
	assert_float(effect.stat_modifier(&"attack")).is_equal(1.0)
	var told := _told_by(battle, effect.on_end_turn_event.bind(battle))
	assert_array(told).is_equal(["ability plainmon"])
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 8)
	own.max_hp = 7
	own.hp = 7
	effect.on_end_turn_event(battle)
	assert_int(own.hp).is_equal(6)
	battle.weather = Weather.new(&"rain", 5)
	assert_float(effect.stat_modifier(&"special_attack")).is_equal(1.0)
	assert_array(_told_by(battle, effect.on_end_turn_event.bind(battle))).is_empty()
	own.hp = 0
	battle.weather = Weather.new(&"sunny", 5)
	assert_array(_told_by(battle, effect.on_end_turn_event.bind(battle))).is_empty()


# --- The multipliers -----------------------------------------------------------------


func test_blaze_and_its_kind_strengthen_their_type_at_a_third_of_hp_or_less() -> void:
	for case: Array in [
		[&"blaze", &"ember"],
		[&"overgrow", &"vine_whip"],
		[&"torrent", &"water_gun"],
		[&"swarm", &"bug_bite"],
	]:
		var battle := _battle([_mon(&"plainmon", {"ability": case[0]})], [_mon()])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var effect := _ability(battle, own)
		var move := _move(battle, case[1])
		own.max_hp = 150
		own.hp = 51
		assert_float(effect.base_power_multiplier(own, foe, move, 40)).is_equal(1.0)
		own.hp = 50
		(
			assert_float(effect.base_power_multiplier(own, foe, move, 40))
			. override_failure_message(str(case))
			. is_equal(1.5)
		)
		assert_float(effect.base_power_multiplier(own, foe, _move(battle, &"tackle"), 40)).is_equal(
			1.0
		)
		foe.max_hp = 150
		foe.hp = 50
		assert_float(effect.base_power_multiplier(foe, own, move, 40)).is_equal(1.0)


func test_steelworker_strengthens_steel_always() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"steelworker"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var effect := _ability(battle, own)
	assert_float(effect.base_power_multiplier(own, foe, _move(battle, &"iron_head"), 40)).is_equal(
		1.5
	)
	assert_float(effect.base_power_multiplier(own, foe, _move(battle, &"tackle"), 40)).is_equal(1.0)
	var plain := _battle([_mon()], [_mon()])
	var iron_head := _move(battle, &"iron_head")
	assert_int(BattleFormulas.damage(battle, own, foe, iron_head, false)).is_greater(
		BattleFormulas.damage(plain, plain.sides[0][0], plain.sides[1][0], iron_head, false)
	)


func test_iron_fist_strengthens_punches() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"iron_fist"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var effect := _ability(battle, own)
	var punch := _move(battle, &"mega_punch")
	assert_float(effect.base_power_multiplier(own, foe, punch, 40)).is_equal(1.2)
	assert_float(effect.base_power_multiplier(own, foe, _move(battle, &"tackle"), 40)).is_equal(1.0)
	assert_float(effect.base_power_multiplier(foe, own, punch, 40)).is_equal(1.0)


func test_sand_force_strengthens_steel_rock_ground_in_a_sandstorm_felt() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"sand_force"})], [_mon()], &"sandstorm")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var effect := _ability(battle, own)
	for id: StringName in [&"iron_head", &"rock_throw", &"earthquake"]:
		assert_float(effect.base_power_multiplier(own, foe, _move(battle, id), 40)).is_equal(1.3)
	assert_float(effect.base_power_multiplier(own, foe, _move(battle, &"tackle"), 40)).is_equal(1.0)
	var rock := _move(battle, &"rock_throw")
	assert_float(effect.base_power_multiplier(foe, own, rock, 40)).is_equal(1.0)
	battle.weather = Weather.new(&"hail", 5)
	assert_float(effect.base_power_multiplier(own, foe, rock, 40)).is_equal(1.0)
	var locked := _battle(
		[_mon(&"plainmon", {"ability": &"sand_force"})],
		[_mon(&"plainmon", {"ability": &"air_lock"})],
		&"sandstorm"
	)
	var held := _ability(locked, locked.sides[0][0])
	(
		assert_float(held.base_power_multiplier(locked.sides[0][0], locked.sides[1][0], rock, 40))
		. is_equal(1.0)
	)


func test_thick_fat_halves_fire_and_ice_unless_the_mold_is_broken() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"thick_fat"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var effect := _ability(battle, foe)
	for id: StringName in [&"ember", &"ice_beam"]:
		assert_float(effect.base_power_multiplier(own, foe, _move(battle, id), 40)).is_equal(0.5)
	assert_float(effect.base_power_multiplier(own, foe, _move(battle, &"tackle"), 40)).is_equal(1.0)
	assert_float(effect.base_power_multiplier(foe, own, _move(battle, &"ember"), 40)).is_equal(1.0)
	own.ability = &"mold_breaker"
	var told := _told_by(
		battle,
		func() -> void:
			(
				assert_float(effect.base_power_multiplier(own, foe, _move(battle, &"ember"), 40))
				. is_equal(1.0)
			)
	)
	assert_array(told).is_equal(["ability plainmon"])
	# A move not of its types: the mold isn't asked.
	(_ability(battle, own) as MoldBreaker).shown = false
	told = _told_by(
		battle, effect.base_power_multiplier.bind(own, foe, _move(battle, &"tackle"), 40)
	)
	assert_array(told).is_empty()


# --- The stats ------------------------------------------------------------------------


func test_swift_swim_and_chlorophyll_double_speed_in_their_weather_felt() -> void:
	for case: Array in [[&"swift_swim", &"rain"], [&"chlorophyll", &"sunny"]]:
		var battle := _battle(
			[_mon(&"plainmon", {"ability": case[0]}, [&"splash"], 40)],
			[_mon(&"plainmon", {}, [&"splash"], 60)],
			case[1]
		)
		var own: WgBattler = battle.sides[0][0]
		var speed := own.basis(&"speed")
		assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(speed * 2)
		var effect := _ability(battle, own)
		assert_float(effect.stat_modifier(&"attack")).is_equal(1.0)
		# The slower first, as faster.
		_turn(battle)
		assert_int(own.attack_order).is_equal(0)
		battle.weather = Weather.new(&"sandstorm", 5)
		assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(speed)
	var locked := _battle(
		[_mon(&"plainmon", {"ability": &"swift_swim"})],
		[_mon(&"plainmon", {"ability": &"air_lock"})],
		&"rain"
	)
	var held: WgBattler = locked.sides[0][0]
	assert_int(BattleFormulas.stat_of(locked, held, &"speed")).is_equal(held.basis(&"speed"))


func test_guts_strengthens_attack_with_a_status() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"guts"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var effect := _ability(battle, own)
	assert_float(effect.stat_modifier(&"attack")).is_equal(1.0)
	Statuses.give_status(battle, own, &"poison")
	assert_float(effect.stat_modifier(&"attack")).is_equal(1.5)
	assert_float(effect.stat_modifier(&"special_attack")).is_equal(1.0)


func test_marvel_scale_strengthens_defense_with_a_status_unless_the_mold_is_broken() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"marvel_scale"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _move(battle, &"tackle")
	var water_gun := _move(battle, &"water_gun")
	var before := BattleFormulas.damage(battle, own, foe, tackle, false)
	var special := BattleFormulas.damage(battle, own, foe, water_gun, false)
	Statuses.give_status(battle, foe, &"poison")
	assert_int(BattleFormulas.damage(battle, own, foe, tackle, false)).is_less(before)
	assert_int(BattleFormulas.damage(battle, own, foe, water_gun, false)).is_equal(special)
	var effect := _ability(battle, foe)
	(
		assert_float(effect.defense_multiplier(own, foe, _move(battle, &"psyshock"), &"defense"))
		. is_equal(1.5)
	)
	assert_float(effect.defense_multiplier(foe, own, tackle, &"defense")).is_equal(1.0)
	own.ability = &"mold_breaker"
	assert_int(BattleFormulas.damage(battle, own, foe, tackle, false)).is_equal(before)


# --- Taking a move -------------------------------------------------------------------


func test_water_and_volt_absorb_take_their_type_and_heal_a_quarter() -> void:
	for case: Array in [
		[&"water_absorb", &"water_gun"],
		[&"volt_absorb", &"thunder_shock"],
		[&"volt_absorb", &"thunder_wave"],
	]:
		var battle := _battle(
			[_mon(&"plainmon", {}, [case[1]])], [_mon(&"plainmon", {"ability": case[0]})]
		)
		var foe: WgBattler = battle.sides[1][0]
		foe.hp = 10
		var told := _told(_turn(battle))
		assert_int(foe.hp).override_failure_message(str(case)).is_equal(10 + foe.max_hp / 4)
		assert_str(String(foe.status)).is_empty()
		assert_array(told).contains(["ability plainmon", "wg.battle.hp_restored.wild"])
		assert_array(told).not_contains(["wg.battle.super_effective"])
		foe.hp = foe.max_hp
		told = _told(_turn(battle))
		assert_array(told).contains(["ability plainmon", "wg.battle.hp_full.wild"])
	# Not its type, its own move, or the mold broken: hit.
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"mold_breaker"}, [&"water_gun"])],
		[_mon(&"plainmon", {"ability": &"water_absorb"})]
	)
	_turn(battle)
	assert_int(battle.sides[1][0].hp).is_less(battle.sides[1][0].max_hp)
	var foe: WgBattler = battle.sides[1][0]
	var effect := _ability(battle, foe)
	var gun := _move(battle, &"water_gun")
	assert_bool(effect.on_move_prevention_target(battle, foe, foe, gun)).is_false()
	var other: WgBattler = battle.sides[0][0]
	other.ability = &""
	var tackle := _move(battle, &"tackle")
	assert_bool(effect.on_move_prevention_target(battle, other, foe, tackle)).is_false()
	assert_bool(effect.on_move_prevention_target(battle, foe, other, gun)).is_false()
	assert_bool(effect.on_move_prevention_target(battle, other, other, gun)).is_false()


func test_sap_sipper_takes_grass_moves_but_aromatherapy_for_a_stage_of_attack() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"vine_whip"])], [_mon(&"plainmon", {"ability": &"sap_sipper"})]
	)
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_int(foe.stages[&"attack"]).is_equal(1)
	assert_array(told).contains(["ability plainmon", "wg.battle.stat.attack.rose.wild"])
	var effect := _ability(battle, foe)
	var own: WgBattler = battle.sides[0][0]
	(
		assert_bool(
			effect.on_move_prevention_target(battle, own, foe, _move(battle, &"aromatherapy"))
		)
		. is_false()
	)
	(
		assert_bool(effect.on_move_prevention_target(battle, own, foe, _move(battle, &"tackle")))
		. is_false()
	)
	(
		assert_bool(effect.on_move_prevention_target(battle, foe, foe, _move(battle, &"vine_whip")))
		. is_false()
	)
	var whip := _move(battle, &"vine_whip")
	assert_bool(effect.on_move_prevention_target(battle, own, own, whip)).is_false()
	own.ability = &"mold_breaker"
	(
		assert_bool(effect.on_move_prevention_target(battle, own, foe, _move(battle, &"vine_whip")))
		. is_false()
	)


# --- The guards ----------------------------------------------------------------------


func test_clear_body_keeps_stats_from_being_lowered_by_another() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"growl"])], [_mon(&"plainmon", {"ability": &"clear_body"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_int(foe.stages[&"attack"]).is_equal(0)
	assert_array(told).contains(["ability plainmon", "wg.battle.stats_not_lowered.wild"])
	# With no launcher (Sticky Web) too; not by itself; not the mold broken.
	assert_bool(Statuses.change_stage(battle, foe, &"defense", -1)).is_false()
	assert_bool(Statuses.change_stage(battle, foe, &"defense", -1, foe)).is_true()
	own.ability = &"mold_breaker"
	assert_bool(Statuses.change_stage(battle, foe, &"defense", -1, own)).is_true()
	var guard := _ability(battle, foe)
	(
		assert_str(
			String(guard.on_stat_decrease_prevention(battle, own, &"attack", -1, null, null))
		)
		. is_empty()
	)
	# Intimidate too.
	var scared := _world.battle(
		[_mon(&"plainmon", {"ability": &"intimidate"})],
		[_mon(&"plainmon", {"ability": &"clear_body"})],
		1,
		&"wild"
	)
	assert_array(_told(scared.start())).contains(["wg.battle.stats_not_lowered.wild"])
	assert_int(scared.sides[1][0].stages[&"attack"]).is_equal(0)


func test_shield_dust_keeps_off_a_damaging_move_s_added_effects_but_confusion() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"shield_dust"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var bite := _move(battle, &"bite")
	var mud_slap := _move(battle, &"mud_slap")
	var told := _told_by(
		battle,
		func() -> void:
			assert_bool(Statuses.give_status(battle, foe, &"flinch", own, bite)).is_false()
	)
	assert_array(told).is_equal(["ability plainmon"])
	assert_bool(Statuses.change_stage(battle, foe, &"accuracy", -1, own, mud_slap)).is_false()
	assert_bool(Statuses.give_status(battle, foe, &"confusion", own, bite)).is_true()
	(
		assert_bool(
			Statuses.give_status(battle, foe, &"paralysis", own, _move(battle, &"thunder_wave"))
		)
		. is_true()
	)
	battle.cure(foe)
	assert_bool(Statuses.give_status(battle, foe, &"burn")).is_true()
	battle.cure(foe)
	assert_bool(Statuses.give_status(battle, foe, &"burn", foe, bite)).is_true()
	battle.cure(foe)
	var dust := _ability(battle, foe)
	assert_str(String(dust.on_status_prevention(battle, own, &"burn", null, bite))).is_empty()
	own.ability = &"mold_breaker"
	assert_bool(Statuses.give_status(battle, foe, &"burn", own, bite)).is_true()


func test_inner_focus_keeps_flinching_off_with_a_launcher() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"inner_focus"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var bite := _move(battle, &"bite")
	var told := _told_by(
		battle,
		func() -> void:
			assert_bool(Statuses.give_status(battle, foe, &"flinch", own, bite)).is_false()
	)
	assert_array(told).is_equal(["ability plainmon"])
	assert_bool(Statuses.give_status(battle, foe, &"confusion", own, bite)).is_true()
	# With no launcher: let through.
	var effect := _ability(battle, foe)
	assert_str(String(effect.on_status_prevention(battle, foe, &"flinch", null, bite))).is_empty()
	assert_str(String(effect.on_status_prevention(battle, own, &"flinch", foe, bite))).is_empty()


func test_own_tempo_keeps_confusion_off_even_with_no_launcher() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"own_tempo"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	for launcher: WgBattler in [own, null, foe]:
		var told := _told_by(
			battle,
			func() -> void:
				assert_bool(Statuses.give_status(battle, foe, &"confusion", launcher)).is_false()
		)
		assert_array(told).is_equal(["ability plainmon", "wg.battle.cannot_be_confused.wild"])
	assert_bool(Statuses.give_status(battle, foe, &"burn", own)).is_true()
	var tempo := _ability(battle, foe)
	assert_str(String(tempo.on_status_prevention(battle, own, &"confusion", foe, null))).is_empty()
	own.ability = &"mold_breaker"
	assert_bool(Statuses.give_status(battle, foe, &"confusion", own)).is_true()


func test_leaf_guard_keeps_every_major_status_off_in_the_sun_felt() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"leaf_guard"})], &"sunny")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	for case: Array in [
		[&"poison", "wg.battle.cannot.poison.wild"],
		[&"toxic", "wg.battle.cannot.poison.wild"],
		[&"sleep", "wg.battle.stays_awake.wild"],
		[&"freeze", "wg.battle.cannot.freeze.wild"],
		[&"paralysis", "wg.battle.cannot.paralysis.wild"],
		[&"burn", "wg.battle.cannot.burn.wild"],
	]:
		var told := _told_by(
			battle,
			func() -> void: assert_bool(Statuses.give_status(battle, foe, case[0], own)).is_false()
		)
		assert_array(told).is_equal(["ability plainmon", case[1]])
	var leaf := _ability(battle, foe)
	assert_str(String(leaf.on_status_prevention(battle, own, &"burn", foe, null))).is_empty()
	# No launcher (Toxic Spikes), itself (Rest): kept too.
	assert_bool(Statuses.give_status(battle, foe, &"poison")).is_false()
	assert_bool(Statuses.give_status(battle, foe, &"sleep", foe)).is_false()
	assert_bool(Statuses.give_status(battle, foe, &"confusion", own)).is_true()
	foe.effect(&"confusion").kill()
	own.ability = &"mold_breaker"
	assert_bool(Statuses.give_status(battle, foe, &"burn", own)).is_true()
	battle.cure(foe)
	own.ability = &""
	battle.weather = Weather.new(&"rain", 5)
	assert_bool(Statuses.give_status(battle, foe, &"burn", own)).is_true()
	battle.cure(foe)
	battle.weather = Weather.new(&"sunny", 5)
	own.ability = &"cloud_nine"
	assert_bool(Statuses.give_status(battle, foe, &"burn", own)).is_true()


func test_sweet_veil_keeps_its_side_awake_with_a_launcher() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"sweet_veil"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told_by(
		battle,
		func() -> void: assert_bool(Statuses.give_status(battle, foe, &"sleep", own)).is_false()
	)
	assert_array(told).is_equal(["ability plainmon", "wg.battle.sweet_veil.wild"])
	assert_bool(Statuses.give_status(battle, foe, &"paralysis", own)).is_true()
	battle.cure(foe)
	assert_bool(Statuses.give_status(battle, foe, &"sleep")).is_true()
	battle.cure(foe)
	# Not the other side's.
	var effect := _ability(battle, foe)
	assert_str(String(effect.on_status_prevention(battle, own, &"sleep", foe, null))).is_empty()
	own.ability = &"mold_breaker"
	assert_bool(Statuses.give_status(battle, foe, &"sleep", own)).is_true()
