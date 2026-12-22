extends "res://tests/support/ability_suite.gd"

# The Treasures of Ruin's abilities, Orichalcum Pulse and Hadron Engine.

const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Ruin := preload("res://addons/wildgrass/battle/abilities/ruin.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

const STATS: Dictionary[StringName, StringName] = {
	&"tablets_of_ruin": &"attack",
	&"sword_of_ruin": &"defense",
	&"vessel_of_ruin": &"special_attack",
	&"beads_of_ruin": &"special_defense",
}


## What the player's first Pokémon's first move takes from the foe in a
## turn, no critical hit nor random factor.
func _lost(own: WgPokemon, foe: WgPokemon) -> int:
	var battle := _battle([own], [foe])
	battle.config.random_min = 100
	_turn(battle)
	return battle.active(1).max_hp - battle.active(1).hp


## The factor the effects asked give the attack of `user` on `target`.
static func _attack(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove, stat: StringName
) -> float:
	var factor := 1.0
	for effect in battle.each_effects([user, target]):
		factor *= effect.attack_multiplier(user, target, move, stat)
	return factor


func test_ruin_says_its_words_as_it_comes_in() -> void:
	for ability in STATS:
		var battle := _world.battle([_mon(ability), _mon()], [_mon()], 1, &"wild")
		assert_array(_told(battle.start())).contains(
			["ability 0 %s" % ability, "wg.battle.%s" % ability]
		)
		battle.events.clear()
		battle._switch(battle.active(0), battle.sides[0][1])
		assert_array(_told(battle.events)).not_contains(["ability 0 %s" % ability])


func test_ruin_weakens_every_other_s_stat_by_a_quarter_not_twice() -> void:
	for ability in STATS:
		var battle := _battle([_mon(ability), _mon()], [_mon(), _mon()], true)
		for stat: StringName in STATS.values():
			var told := 0.75 if stat == STATS[ability] else 1.0
			assert_float(Ruin.factor(battle, battle.active(0, 0), stat)).is_equal(1.0)
			assert_float(Ruin.factor(battle, battle.active(0, 1), stat)).is_equal(told)
			assert_float(Ruin.factor(battle, battle.active(1, 0), stat)).is_equal(told)
		battle.active(1, 1).ability = ability
		assert_float(Ruin.factor(battle, battle.active(1, 0), STATS[ability])).is_equal(0.75)
		assert_float(Ruin.factor(battle, battle.active(1, 1), STATS[ability])).is_equal(1.0)


func test_ruin_ends_as_its_holder_leaves() -> void:
	var battle := _battle([_mon(&"sword_of_ruin"), _mon()], [_mon()])
	battle._switch(battle.active(0), battle.sides[0][1])
	assert_float(Ruin.factor(battle, battle.active(1), &"defense")).is_equal(1.0)


func test_ruin_counts_in_a_blow_s_damage() -> void:
	var plain := _lost(_mon(&"", [&"slash"]), _mon())
	assert_int(_lost(_mon(&"sword_of_ruin", [&"slash"]), _mon())).is_between(
		floori(plain * 1.25), ceili(plain * 1.4)
	)
	assert_int(_lost(_mon(&"", [&"slash"]), _mon(&"tablets_of_ruin"))).is_between(
		floori(plain * 0.7), ceili(plain * 0.8)
	)


# --- Orichalcum Pulse and Hadron Engine -----------------------------------------------


func test_orichalcum_pulse_brings_the_sun_and_strikes_harder_in_it() -> void:
	var battle := _world.battle([_mon(&"orichalcum_pulse")], [_mon()], 1, &"wild")
	var told := _told(battle.start())
	assert_array(told).contains(["ability 0 orichalcum_pulse", "wg.battle.orichalcum_pulse"])
	assert_array(told).not_contains(["wg.battle.sunny"])
	assert_str(battle.weather.name).is_equal("sunny")
	assert_int((battle.weather as Weather).turns).is_equal(battle.config.weather_turns)
	var own := battle.active(0)
	var foe := battle.active(1)
	var tackle := _world.moves.find(&"tackle")
	assert_float(_attack(battle, own, foe, tackle, &"attack")).is_equal_approx(1.333, 0.001)
	assert_float(_attack(battle, own, foe, tackle, &"special_attack")).is_equal(1.0)
	assert_float(_attack(battle, foe, own, tackle, &"attack")).is_equal(1.0)
	Weather.start(battle, &"rain", null)
	assert_float(_attack(battle, own, foe, tackle, &"attack")).is_equal(1.0)


func test_orichalcum_pulse_basks_in_a_sun_on_already_and_is_silent_in_a_primal_rain() -> void:
	for weather: StringName in [&"sunny", &"hardsun", &"hardrain"]:
		var battle := _battle([_mon(), _mon(&"orichalcum_pulse")], [_mon()])
		battle.weather = Weather.new(weather, -1)
		battle._switch(battle.active(0), battle.sides[0][1])
		var told := _told(battle.events)
		assert_bool(told.has("wg.battle.orichalcum_pulse.already")).is_equal(weather != &"hardrain")
		assert_bool(told.has("ability 0 orichalcum_pulse")).is_equal(weather != &"hardrain")
		assert_str(battle.weather.name).is_equal(weather)


func test_hadron_engine_brings_electric_terrain_and_strikes_harder_on_it() -> void:
	var battle := _battle([_mon(), _mon(&"hadron_engine")], [_mon()])
	battle._switch(battle.active(0), battle.sides[0][1])
	var told := _told(battle.events)
	assert_array(told).contains(["ability 0 hadron_engine", "wg.battle.hadron_engine"])
	assert_array(told).not_contains(["wg.battle.electric_terrain"])
	assert_str(battle.terrain.name).is_equal("electric_terrain")
	var own := battle.active(0)
	var gun := _world.moves.find(&"water_gun")
	var foe := battle.active(1)
	assert_float(_attack(battle, own, foe, gun, &"special_attack")).is_equal_approx(1.333, 0.001)
	assert_float(_attack(battle, own, foe, gun, &"attack")).is_equal(1.0)
	battle.events.clear()
	battle._switch(own, battle.sides[0][0])
	battle._switch(battle.active(0), own)
	assert_array(_told(battle.events)).contains(["wg.battle.hadron_engine.already"])
	Terrain.start(battle, &"misty_terrain", null)
	assert_float(_attack(battle, own, foe, gun, &"special_attack")).is_equal(1.0)
