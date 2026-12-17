extends GdUnitTestSuite

# The abilities of step 6d (feature 33): reaching (Hustle, Sand Veil, Keen
# Eye), critical hits (Shell Armor, Sniper), priority (Gale Wings),
# running away (Run Away), the abilities' immunities (Levitate, Sturdy,
# Oblivious), Water Veil, Storm Drain and Dry Skin.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const Protect := preload("res://addons/wildgrass/battle/effects/protect.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")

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
		elif event.kind == &"hp":
			found.append("hp %s" % event.battler.pokemon.species)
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


func _chance(battle: WgBattle, user: WgBattler, target: WgBattler, id: StringName) -> float:
	return BattleFormulas.chance_of_hit(battle, user, target, _move(battle, id))


# --- Reaching ------------------------------------------------------------------------


func test_hustle_strengthens_attack_and_its_physical_moves_miss_more() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"hustle"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var hustle := _ability(battle, own)
	assert_float(hustle.stat_modifier(&"attack")).is_equal(1.5)
	assert_float(hustle.stat_modifier(&"special_attack")).is_equal(1.0)
	assert_float(_chance(battle, own, foe, &"tackle")).is_equal_approx(80.0, 0.001)
	assert_float(_chance(battle, own, foe, &"water_gun")).is_equal(100.0)
	# Not the moves against it.
	assert_float(_chance(battle, foe, own, &"tackle")).is_equal(100.0)
	assert_float(hustle.chance_of_hit_multiplier(foe, own, _move(battle, &"tackle"))).is_equal(1.0)
	var plain := BattleFormulas.damage(battle, own, foe, _move(battle, &"tackle"), false)
	own.ability = &""
	assert_int(plain).is_greater(
		BattleFormulas.damage(battle, own, foe, _move(battle, &"tackle"), false)
	)


func test_sand_veil_makes_moves_miss_it_more_in_a_sandstorm() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"sand_veil"})], &"sandstorm")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_chance(battle, own, foe, &"tackle")).is_equal_approx(80.0, 0.001)
	assert_float(_chance(battle, foe, own, &"tackle")).is_equal(100.0)
	var veil := _ability(battle, foe)
	assert_float(veil.chance_of_hit_multiplier(foe, own, _move(battle, &"tackle"))).is_equal(1.0)
	battle.weather = Weather.new(&"hail", 5)
	assert_float(_chance(battle, own, foe, &"tackle")).is_equal(100.0)
	battle.weather = Weather.new(&"sandstorm", 5)
	own.ability = &"mold_breaker"
	var told := _told_by(
		battle, func() -> void: assert_float(_chance(battle, own, foe, &"tackle")).is_equal(100.0)
	)
	assert_array(told).is_equal(["ability plainmon"])


func test_a_move_that_can_t_miss_isn_t_made_to_miss() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"hustle"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var sure := _move(battle, &"tackle").duplicate() as WgMove
	sure.accuracy = 0
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, sure)).is_equal(-1.0)


func test_keen_eye_keeps_its_accuracy_and_ignores_the_target_s_evasion() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"sand_attack"])], [_mon(&"plainmon", {"ability": &"keen_eye"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_int(foe.stages[&"accuracy"]).is_equal(0)
	assert_array(told).contains(["ability plainmon", "wg.battle.accuracy_not_lowered.wild"])
	# No launcher, itself, another stat, a mold broken: lowered.
	assert_bool(Statuses.change_stage(battle, foe, &"accuracy", -1)).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"accuracy", -1, foe)).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, own)).is_true()
	var eye := _ability(battle, foe)
	# Not another's accuracy.
	(
		assert_str(String(eye.on_stat_decrease_prevention(battle, own, &"accuracy", -1, own, null)))
		. is_empty()
	)
	(
		assert_str(String(eye.on_stat_decrease_prevention(battle, own, &"accuracy", -1, foe, null)))
		. is_empty()
	)
	own.ability = &"mold_breaker"
	assert_bool(Statuses.change_stage(battle, foe, &"accuracy", -1, own)).is_true()
	# Its moves: the target's evasion counts for nothing, raised or lowered.
	foe.stages[&"accuracy"] = 0
	for evasion: int in [6, -6]:
		own.stages[&"evasion"] = evasion
		assert_float(_chance(battle, foe, own, &"tackle")).is_equal(100.0)
	own.ability = &""
	assert_float(_chance(battle, own, foe, &"tackle")).is_equal(100.0)
	foe.stages[&"evasion"] = 6
	assert_float(_chance(battle, own, foe, &"tackle")).is_less(100.0)


# --- Critical hits -------------------------------------------------------------------


func test_shell_armor_keeps_critical_hits_off_and_draws_none() -> void:
	for armor: StringName in [&"shell_armor", &"battle_armor"]:
		var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": armor})])
		battle.config.critical_rates.assign([100000, 100000])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var tackle := _move(battle, &"tackle")
		var drawn := battle.critical_random.state
		assert_bool(BattleFormulas.is_critical(battle, own, foe, tackle)).is_false()
		assert_int(battle.critical_random.state).is_equal(drawn)
		var always := battle.procedures.procedure_for(_move(battle, &"full_crit"))
		assert_bool(always.is_critical(battle, own, foe, _move(battle, &"full_crit"))).is_false()
		# Its own moves can be.
		assert_bool(BattleFormulas.is_critical(battle, foe, own, tackle)).is_true()
		own.ability = &"mold_breaker"
		assert_bool(BattleFormulas.is_critical(battle, own, foe, tackle)).is_true()
		assert_bool(always.is_critical(battle, own, foe, _move(battle, &"full_crit"))).is_true()


func test_sniper_s_critical_hits_hit_harder_once_more() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"sniper"})], [_mon(&"plainmon", {}, [], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var slash := _move(battle, &"tackle")
	var sniped := BattleFormulas.damage(battle, own, foe, slash, true)
	var plain_hit := BattleFormulas.damage(battle, own, foe, slash, false)
	own.ability = &""
	var critical := BattleFormulas.damage(battle, own, foe, slash, true)
	assert_int(BattleFormulas.damage(battle, own, foe, slash, false)).is_equal(plain_hit)
	assert_int(sniped).is_equal(floori(critical * 1.5))


# --- Priority ------------------------------------------------------------------------


func test_gale_wings_gives_flying_moves_priority_at_full_hp() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"gale_wings"}, [&"wing_attack", &"tackle"], 5)],
		[_mon(&"plainmon", {}, [&"tackle"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var wing := _move(battle, &"wing_attack")
	assert_int(BattleField.priority_of(battle, own, wing)).is_equal(1)
	assert_int(BattleField.priority_of(battle, own, _move(battle, &"tackle"))).is_equal(0)
	assert_int(_ability(battle, own).move_priority(foe, wing, 0)).is_equal(0)
	own.hp = own.max_hp - 1
	assert_int(BattleField.priority_of(battle, own, wing)).is_equal(0)


func test_a_gale_wings_move_first_in_the_turn_and_stopped_by_quick_guard() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"gale_wings"}, [&"wing_attack"], 5)],
		[_mon(&"plainmon", {}, [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	# Slower, it moves first.
	var events := _turn(battle)
	var first := events.find_custom(
		func(event: WgBattleEvent) -> bool:
			return event.kind == &"message" and event.key.contains("used")
	)
	assert_object(events[first].battler).is_same(own)
	var guard := Protect.new(&"quick_guard")
	assert_bool(guard.stops(battle, own, _move(battle, &"wing_attack"))).is_true()
	own.hp -= 1
	assert_bool(guard.stops(battle, own, _move(battle, &"wing_attack"))).is_false()


func test_psychic_terrain_keeps_a_gale_wings_move_off_the_grounded() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"gale_wings"}, [&"wing_attack"])], [_mon()]
	)
	battle.terrain = Terrain.new(&"psychic_terrain", 5, battle)
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_told(_turn(battle))).contains(["wg.battle.psychic_terrain.protected.wild"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	# Once hurt, no priority: it hits.
	battle.sides[0][0].hp -= 1
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)


# --- Running away --------------------------------------------------------------------


func test_run_away_always_gets_away_drawing_nothing() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"run_away"}, [&"tackle"], 5)],
		[_mon(&"plainmon", {}, [&"tackle"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.add_effect(Held.new(foe))
	var drawn := battle.random.state
	var told := _told(battle.choose(WgBattleChoice.run()))
	assert_array(told).is_equal(["ability plainmon", "wg.battle.fled"])
	assert_str(battle.result).is_equal("fled")
	assert_int(battle.random.state).is_equal(drawn)
	assert_int(battle.flee_tries).is_equal(0)
	assert_bool(_ability(battle, own).on_flee_passthrough(battle, foe)).is_false()


func test_run_away_still_can_t_run_from_a_trainer() -> void:
	var battle := _world.battle(
		[_mon(&"plainmon", {"ability": &"run_away"})], [_mon()], 1, &"trainer"
	)
	battle.start()
	assert_array(World.keys(battle.choose(WgBattleChoice.run()))).is_equal(["wg.battle.no_running"])
	var closed := _battle([_mon(&"plainmon", {"ability": &"run_away"})], [_mon()])
	closed.setup.can_flee = false
	assert_array(World.keys(closed.choose(WgBattleChoice.run()))).is_equal(
		["wg.battle.cannot_escape"]
	)


# --- The abilities' immunities -------------------------------------------------------


func test_levitate_keeps_ground_moves_off_but_status_ones() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"earthquake", &"sand_attack"])],
		[_mon(&"plainmon", {"ability": &"levitate"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_array(told).contains(["wg.battle.no_effect.wild"])
	assert_array(told).not_contains(["ability plainmon", "hp plainmon"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	_turn(battle, 1)
	assert_int(foe.stages[&"accuracy"]).is_equal(-1)
	var levitate := _ability(battle, foe)
	var quake := _move(battle, &"earthquake")
	assert_bool(levitate.on_move_ability_immunity(battle, own, foe, quake)).is_true()
	assert_bool(levitate.on_move_ability_immunity(battle, foe, own, quake)).is_false()
	var tackle := _move(battle, &"tackle")
	assert_bool(levitate.on_move_ability_immunity(battle, own, foe, tackle)).is_false()
	own.ability = &"mold_breaker"
	assert_bool(levitate.on_move_ability_immunity(battle, own, foe, quake)).is_false()


func test_an_ability_s_immunity_isn_t_asked_of_a_move_on_its_user() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"oblivious"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var taunt := _move(battle, &"taunt")
	var procedure := battle.procedures.procedure_for(taunt)
	assert_str(String(procedure.reach(battle, own, own, taunt))).is_empty()
	var foe: WgBattler = battle.sides[1][0]
	assert_str(String(procedure.reach(battle, foe, own, taunt))).is_equal("immunity")


func test_sturdy_keeps_one_hit_ko_moves_off() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"guillotine"])], [_mon(&"plainmon", {"ability": &"sturdy"})]
	)
	battle.config.ohko_chance = 100
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_array(told).contains(["ability plainmon", "wg.battle.no_effect.wild"])
	assert_bool(foe.is_alive()).is_true()
	var sturdy := _ability(battle, foe)
	var guillotine := _move(battle, &"guillotine")
	assert_bool(sturdy.on_move_ability_immunity(battle, foe, own, guillotine)).is_false()
	(
		assert_bool(sturdy.on_move_ability_immunity(battle, own, foe, _move(battle, &"tackle")))
		. is_false()
	)
	own.ability = &"mold_breaker"
	_turn(battle)
	assert_bool(foe.is_alive()).is_false()


func test_sturdy_leaves_1_hp_from_full_its_words_after_the_hp() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"tackle"], 100)],
		[_mon(&"plainmon", {"ability": &"sturdy"}, [&"splash"], 2)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_int(foe.hp).is_equal(1)
	var hp_at := told.find("hp plainmon")
	assert_int(told.find("ability plainmon")).is_greater(hp_at)
	assert_int(told.find("wg.battle.endured.wild")).is_greater(told.find("ability plainmon"))
	# Not from 1 HP; not by itself, nor with no move; not a mold broken.
	var sturdy := _ability(battle, foe)
	var said: Array[WgBattleEvent] = []
	var tackle := _move(battle, &"tackle")
	assert_int(sturdy.damage_from_move(battle, foe, 500, own, tackle, said)).is_equal(500)
	foe.hp = foe.max_hp
	assert_int(sturdy.damage_from_move(battle, foe, 500, foe, tackle, said)).is_equal(500)
	assert_int(sturdy.damage_from_move(battle, foe, 500, own, null, said)).is_equal(500)
	assert_int(sturdy.damage_from_move(battle, own, 500, foe, tackle, said)).is_equal(500)
	assert_int(sturdy.damage_from_move(battle, own, 500, own, tackle, said)).is_equal(500)
	assert_int(sturdy.damage_from_move(battle, foe, foe.hp - 1, own, tackle, said)).is_equal(
		foe.hp - 1
	)
	assert_array(said).is_empty()
	assert_int(sturdy.damage_from_move(battle, foe, foe.hp, own, tackle, said)).is_equal(foe.hp - 1)
	own.ability = &"mold_breaker"
	assert_int(sturdy.damage_from_move(battle, foe, 500, own, tackle, said)).is_equal(500)


func test_oblivious_keeps_attract_captivate_and_taunt_off_not_encore() -> void:
	var moves := [&"attract", &"captivate", &"taunt", &"encore"]
	var lover := _mon(&"plainmon", {}, moves)
	var loved := _mon(&"plainmon", {"ability": &"oblivious"})
	lover.gender = WgPokemon.Gender.MALE
	loved.gender = WgPokemon.Gender.FEMALE
	var battle := _battle([lover], [loved])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var oblivious := _ability(battle, foe)
	for slot in 3:
		var told := _told(_turn(battle, slot))
		assert_array(told).contains(["ability plainmon", "wg.battle.no_effect.wild"])
	assert_array(_told(_turn(battle, 3))).not_contains(["wg.battle.no_effect.wild"])
	var taunt := _move(battle, &"taunt")
	assert_bool(oblivious.on_move_ability_immunity(battle, foe, own, taunt)).is_false()
	own.ability = &"mold_breaker"
	assert_bool(oblivious.on_move_ability_immunity(battle, own, foe, taunt)).is_false()


# --- Water Veil ----------------------------------------------------------------------


func test_water_veil_keeps_burns_off_with_or_without_a_launcher() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"will_o_wisp"])], [_mon(&"plainmon", {"ability": &"water_veil"})]
	)
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_str(String(foe.status)).is_empty()
	assert_array(told).contains(["ability plainmon", "wg.battle.cannot.burn.wild"])
	assert_bool(Statuses.give_status(battle, foe, &"burn")).is_false()
	assert_bool(Statuses.give_status(battle, foe, &"poison")).is_true()


func test_water_veil_burnt_all_the_same_is_cured_after_the_action_and_on_entering() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"mold_breaker"}, [&"will_o_wisp"])],
		[_mon(&"plainmon", {"ability": &"water_veil"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_str(String(foe.status)).is_empty()
	var burnt := told.find("wg.battle.status.burn.wild")
	assert_int(burnt).is_greater(-1)
	assert_int(told.find("wg.battle.cured.burn.wild")).is_greater(burnt)
	var veil := _ability(battle, foe)
	assert_bool(Statuses.give_status(battle, foe, &"burn", own)).is_true()
	assert_array(_told_by(battle, veil.on_switch_event.bind(battle, foe, own))).is_empty()
	var cured := _told_by(battle, veil.on_switch_event.bind(battle, own, foe))
	assert_array(cured).is_equal(["ability plainmon", "wg.battle.cured.burn.wild"])
	assert_array(_told_by(battle, veil.on_post_action_event.bind(battle))).is_empty()
	# Another status stays; another's burn is no business of its.
	foe.status = &"poison"
	assert_array(_told_by(battle, veil.on_post_action_event.bind(battle))).is_empty()
	assert_str(String(foe.status)).is_equal("poison")
	assert_str(String(veil.on_status_prevention(battle, own, &"burn", foe, null))).is_empty()
	foe.status = &"burn"
	foe.hp = 0
	foe.status = &"burn"
	assert_array(_told_by(battle, veil.on_post_action_event.bind(battle))).is_empty()


# --- Storm Drain and Dry Skin --------------------------------------------------------


func test_storm_drain_takes_water_moves_status_ones_too() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"water_gun", &"soak"])],
		[_mon(&"plainmon", {"ability": &"storm_drain"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_array(told).contains(["ability plainmon", "wg.battle.stat.special_attack.rose.wild"])
	assert_int(foe.stages[&"special_attack"]).is_equal(1)
	_turn(battle, 1)
	assert_int(foe.stages[&"special_attack"]).is_equal(2)
	var drain := _ability(battle, foe)
	var water_gun := _move(battle, &"water_gun")
	assert_bool(drain.on_move_prevention_target(battle, foe, foe, water_gun)).is_false()
	(
		assert_bool(drain.on_move_prevention_target(battle, own, foe, _move(battle, &"tackle")))
		. is_false()
	)
	own.ability = &"mold_breaker"
	assert_bool(drain.on_move_prevention_target(battle, own, foe, water_gun)).is_false()


func test_dry_skin_heals_from_water_and_takes_more_from_fire() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"water_gun"])], [_mon(&"plainmon", {"ability": &"dry_skin"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 1
	var told := _told(_turn(battle))
	assert_int(foe.hp).is_equal(1 + foe.max_hp / 4)
	assert_array(told).contains(["ability plainmon", "wg.battle.hp_restored.wild"])
	var skin := _ability(battle, foe)
	var ember := _move(battle, &"ember")
	assert_float(skin.base_power_multiplier(own, foe, ember, 40)).is_equal(1.25)
	assert_float(skin.base_power_multiplier(own, foe, _move(battle, &"water_gun"), 40)).is_equal(
		1.0
	)
	assert_float(skin.base_power_multiplier(foe, own, ember, 40)).is_equal(1.0)
	own.ability = &"mold_breaker"
	assert_float(skin.base_power_multiplier(own, foe, ember, 40)).is_equal(1.0)


func test_dry_skin_heals_in_the_rain_and_hurts_in_the_sun_at_the_end_of_turn() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"dry_skin"})], &"rain")
	var foe: WgBattler = battle.sides[1][0]
	var skin := _ability(battle, foe)
	foe.hp = 10
	var told := _told_by(battle, skin.on_end_turn_event.bind(battle))
	assert_array(told).is_equal(["ability plainmon", "hp plainmon", "wg.battle.hp_restored.wild"])
	assert_int(foe.hp).is_equal(10 + foe.max_hp / 8)
	foe.hp = foe.max_hp
	assert_array(_told_by(battle, skin.on_end_turn_event.bind(battle))).is_empty()
	battle.weather = Weather.new(&"sunny", 5)
	told = _told_by(battle, skin.on_end_turn_event.bind(battle))
	assert_array(told).is_equal(["ability plainmon", "hp plainmon"])
	assert_int(foe.hp).is_equal(foe.max_hp - foe.max_hp / 8)
	battle.weather = null
	assert_array(_told_by(battle, skin.on_end_turn_event.bind(battle))).is_empty()
	battle.weather = Weather.new(&"sunny", 5)
	foe.hp = 0
	assert_array(_told_by(battle, skin.on_end_turn_event.bind(battle))).is_empty()
