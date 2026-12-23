extends "res://tests/support/ability_suite.gd"

# The later games' abilities answering a blow: Anger Shell, Cotton Down,
# Electromorphosis, Wind Power, Steam Engine, Seed Sower, Sand Spit, Thermal
# Exchange, Toxic Chain and Toxic Debris.

const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Charge := preload("res://addons/wildgrass/battle/effects/charge.gd")
const Tailwind := preload("res://addons/wildgrass/battle/effects/tailwind.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const ToxicSpikes := preload("res://addons/wildgrass/battle/effects/toxic_spikes.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")


## What is told once a blow of `id` of the first foe (or `by`) took 1 HP from
## the player's first Pokémon.
func _blow(battle: WgBattle, id: StringName, by: WgBattler = null) -> Array[String]:
	battle.events.clear()
	var user := by if by != null else battle.active(1)
	BattleFormulas.after_blow(battle, user, _world.moves.find(id), battle.active(0), 1)
	return _told(battle.events)


# --- Stages --------------------------------------------------------------------------


func test_anger_shell_trades_its_defenses_once_half_its_hp_is_gone() -> void:
	var battle := _battle([_mon(&"anger_shell")], [_mon()])
	var holder := battle.active(0)
	holder.reset_stages()
	holder.hp = holder.max_hp - 1
	assert_array(_blow(battle, &"tackle")).is_empty()
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2
	var user := battle.active(1)
	battle.blows.append({"target": holder})
	BattleFormulas.after_blow(battle, user, _world.moves.find(&"tackle"), holder, 10)
	assert_dict(holder.stages).contains_key_value(&"attack", 1).contains_key_value(
		&"special_attack", 1
	)
	assert_dict(holder.stages).contains_key_value(&"speed", 1).contains_key_value(&"defense", -1)
	assert_dict(holder.stages).contains_key_value(&"special_defense", -1)
	assert_int(_told(battle.events).count("ability 0 anger_shell")).is_equal(1)
	BattleFormulas.after_blow(battle, user, _world.moves.find(&"tackle"), holder, 0)
	assert_int(holder.stages[&"attack"]).is_equal(1)


func test_cotton_down_slows_every_other_that_can_be() -> void:
	var battle := _battle([_mon(&"cotton_down"), _mon()], [_mon(), _mon(&"clear_body")], true)
	battle.active(0).stages[&"speed"] = 0
	battle.active(0, 1).stages[&"speed"] = 0
	assert_array(_blow(battle, &"tackle")).is_equal(
		["ability 0 cotton_down", "wg.battle.stat.speed.fell", "wg.battle.stat.speed.fell.wild"]
	)
	assert_int(battle.active(0).stages[&"speed"]).is_equal(0)
	assert_int(battle.active(0, 1).stages[&"speed"]).is_equal(-1)
	assert_int(battle.active(1, 0).stages[&"speed"]).is_equal(-1)
	assert_int(battle.active(1, 1).stages[&"speed"]).is_equal(0)
	battle.active(0, 1).stages[&"speed"] = -6
	battle.active(1, 0).stages[&"speed"] = -6
	assert_array(_blow(battle, &"tackle")).is_empty()


func test_steam_engine_gains_six_stages_of_speed_from_fire_and_water() -> void:
	for id: StringName in [&"ember", &"water_gun", &"tackle"]:
		var battle := _battle([_mon(&"steam_engine")], [_mon()])
		battle.active(0).stages[&"speed"] = 0
		var told := _blow(battle, id)
		assert_int(battle.active(0).stages[&"speed"]).is_equal(0 if id == &"tackle" else 6)
		assert_bool(told.has("ability 0 steam_engine")).is_equal(id != &"tackle")
		assert_array(_blow(battle, id)).is_empty()


# --- Charged ---------------------------------------------------------------------------


func test_electromorphosis_charges_till_an_electric_move_is_used() -> void:
	var battle := _battle(
		[_mon(&"electromorphosis", [&"splash", &"thunder_shock"])], [_mon(&"", [&"tackle"])]
	)
	assert_array(_turn(battle)).contains(["ability 0 electromorphosis", "wg.battle.charged_up"])
	battle.active(1).moves[0].move = &"splash"
	for _turn_more in 3:
		_turn(battle)
	var holder := battle.active(0)
	assert_object(holder.effect(&"charge")).is_not_null()
	var shock := _world.moves.find(&"thunder_shock")
	assert_float(_power(battle, holder, battle.active(1), shock)).is_equal(2.0)
	_turn(battle, 1)
	assert_object(holder.effect(&"charge")).is_null()


func test_electromorphosis_replaces_a_charge_and_does_not_stack() -> void:
	var battle := _battle([_mon(&"electromorphosis")], [_mon()])
	var holder := battle.active(0)
	holder.add_effect(Charge.new())
	assert_array(_blow(battle, &"tackle")).contains(["wg.battle.charged_up"])
	assert_int(holder.effect(&"charge").counter).is_equal(-1)
	var shock := _world.moves.find(&"thunder_shock")
	assert_float(_power(battle, holder, battle.active(1), shock)).is_equal(2.0)


func test_electromorphosis_says_its_line_as_it_faints() -> void:
	var battle := _battle([_mon(&"electromorphosis"), _mon()], [_mon()])
	battle.active(0).hp = 0
	assert_array(_blow(battle, &"tackle")).is_equal(
		["ability 0 electromorphosis", "wg.battle.charged_up"]
	)
	assert_object(battle.active(0).effect(&"charge")).is_null()


func test_wind_power_answers_the_wind_alone() -> void:
	_change(&"gust", {"flags": [&"wind"]})
	var battle := _battle([_mon(&"wind_power")], [_mon()])
	assert_array(_blow(battle, &"tackle")).is_empty()
	assert_array(_blow(battle, &"gust")).is_equal(["ability 0 wind_power", "wg.battle.charged_up"])


func test_wind_power_answers_a_tailwind_rising_on_its_side_once() -> void:
	_world._move(&"tailwind", &"flying", WgMove.Category.STATUS, 0)
	for side in 2:
		var battle := _battle([_mon(&"wind_power", [&"splash"]), _mon()], [_mon()])
		BattleStatuses.add_side_effect(battle, side, Tailwind.new(side))
		assert_int(_turn(battle).count("ability 0 wind_power")).is_equal(1 - side)
		assert_int(_turn(battle).count("ability 0 wind_power")).is_equal(0)


func test_wind_power_is_not_charged_as_it_comes_in_on_a_tailwind() -> void:
	_world._move(&"tailwind", &"flying", WgMove.Category.STATUS, 0)
	for turns: int in [Tailwind.TURNS, 2]:
		var battle := _battle([_mon(), _mon(&"wind_power")], [_mon()])
		var tailwind := Tailwind.new(0)
		tailwind.counter = turns
		BattleStatuses.add_side_effect(battle, 0, tailwind)
		battle._switch(battle.active(0), battle.sides[0][1])
		assert_array(_told(battle.events)).not_contains(["ability 0 wind_power"])
		_turn(battle)
		assert_object(battle.active(0).effect(&"charge")).is_null()


func test_wind_power_got_back_leaves_a_tailwind_risen_before() -> void:
	_world._move(&"tailwind", &"flying", WgMove.Category.STATUS, 0)
	var battle := _battle([_mon()], [_mon()])
	var tailwind := Tailwind.new(0)
	tailwind.counter = 3
	BattleStatuses.add_side_effect(battle, 0, tailwind)
	battle.active(0).ability = &"wind_power"
	assert_array(_turn(battle)).not_contains(["ability 0 wind_power"])


func test_electromorphosis_leaves_a_tailwind_alone() -> void:
	_world._move(&"tailwind", &"flying", WgMove.Category.STATUS, 0)
	var battle := _battle([_mon(&"electromorphosis")], [_mon()])
	BattleStatuses.add_side_effect(battle, 0, Tailwind.new(0))
	assert_array(_turn(battle)).not_contains(["ability 0 electromorphosis"])


# --- The field -------------------------------------------------------------------------


func test_seed_sower_and_sand_spit_change_the_field_as_they_are_hit() -> void:
	var words := {&"seed_sower": "wg.battle.grassy_terrain", &"sand_spit": "wg.battle.sandstorm"}
	for ability: StringName in words:
		var battle := _battle([_mon(ability)], [_mon()])
		assert_array(_blow(battle, &"tackle")).is_equal(["ability 0 %s" % ability, words[ability]])
		assert_array(_blow(battle, &"tackle")).is_empty()
		var brought: WgBattleEffect = battle.terrain if ability == &"seed_sower" else battle.weather
		assert_str(brought.name).is_equal(
			"grassy_terrain" if ability == &"seed_sower" else "sandstorm"
		)


func test_sand_spit_plays_its_animation_on_its_holder_once() -> void:
	var battle := _battle([_mon(&"sand_spit")], [_mon()])
	var played := func(one: WgBattleEvent) -> bool:
		return one.kind == &"animation" and one.what == &"sand_spit"
	for times: int in [1, 0]:
		battle.events.clear()
		_blow(battle, &"tackle")
		var found := battle.events.filter(played)
		assert_int(found.size()).is_equal(times)
		for event: WgBattleEvent in found:
			assert_object(event.battler).is_same(battle.active(0))
			assert_dict(event.values).is_equal({"table": &"effects"})


func test_sand_spit_does_nothing_in_a_primal_weather() -> void:
	var battle := _battle([_mon(&"sand_spit")], [_mon()])
	battle.weather = Weather.new(&"hardrain", -1)
	assert_array(_blow(battle, &"tackle")).is_empty()


func test_toxic_debris_lays_two_layers_on_the_opposing_side_at_most() -> void:
	var battle := _battle([_mon(&"toxic_debris"), _mon()], [_mon(), _mon()], true)
	assert_array(_blow(battle, &"water_gun")).is_empty()
	assert_array(_blow(battle, &"tackle")).is_equal(
		["ability 0 toxic_debris", "wg.battle.toxic_spikes.foe"]
	)
	assert_array(_blow(battle, &"tackle", battle.active(0, 1))).contains(
		["wg.battle.toxic_spikes.foe"]
	)
	var spikes := BattleStatuses.side_effect(battle, 1, &"toxic_spikes") as ToxicSpikes
	assert_int(spikes.layers).is_equal(2)
	assert_array(_blow(battle, &"tackle")).is_empty()
	assert_int(battle.side_effects[1].size()).is_equal(1)
	assert_array(battle.side_effects[0]).is_empty()


# --- Statuses --------------------------------------------------------------------------


func test_thermal_exchange_gains_attack_from_fire_and_never_burns() -> void:
	var battle := _battle([_mon(&"thermal_exchange")], [_mon()])
	var holder := battle.active(0)
	assert_array(_blow(battle, &"tackle")).is_empty()
	assert_array(_blow(battle, &"ember")).is_equal(
		["ability 0 thermal_exchange", "wg.battle.stat.attack.rose"]
	)
	holder.stages[&"attack"] = 6
	assert_array(_blow(battle, &"ember")).is_empty()
	assert_bool(BattleStatuses.give_status(battle, holder, &"burn", battle.active(1))).is_false()
	assert_array(_told(battle.events)).contains(["wg.battle.cannot.burn"])
	assert_bool(BattleStatuses.give_status(battle, holder, &"poison")).is_true()


func test_toxic_chain_badly_poisons_three_times_in_ten() -> void:
	var battle := _battle([_mon()], [_mon(&"toxic_chain")])
	var target := battle.active(0)
	var count := 0
	for _index in 400:
		target.status = &""
		target.status_effect = null
		var told := _blow(battle, &"water_gun")
		if target.status == &"toxic":
			count += 1
			assert_array(told).contains(["ability 1 toxic_chain"])
			assert_array(told).not_contains(["wg.battle.poison_touch"])
		else:
			assert_array(told).is_empty()
	assert_int(count).is_between(80, 160)


func test_toxic_chain_is_stopped_by_shield_dust() -> void:
	var battle := _battle([_mon(&"shield_dust")], [_mon(&"toxic_chain")])
	for _index in 40:
		_blow(battle, &"tackle")
	assert_str(battle.active(0).status).is_empty()
