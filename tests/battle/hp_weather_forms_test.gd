extends GdUnitTestSuite

# Design 41, batch 40: forms by HP (Zen Mode, Shields Down, Power
# Construct) and by the weather (Forecast, Flower Gift).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_species(&"zenmon", {0: [&"fire"], 1: [&"fire", &"psychic"], 2: [&"ice"], 3: [&"ice", &"fire"]})
	_species(&"meteormon", {0: [&"rock"], 1: [&"rock", &"flying"]})
	_species(&"zygmon", {0: [&"dragon"], 3: [&"dragon"]}, {3: 200})
	_species(&"castmon", {0: [&"normal"], 2: [&"fire"], 3: [&"water"], 6: [&"ice"]})
	_species(&"cherrymon", {0: [&"grass"], 1: [&"grass"]})


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A species of `forms` (form: types), each stat 50 but the HP of `hp`.
func _species(id: StringName, forms: Dictionary, hp := {}) -> void:
	var made := WgSpecies.new()
	made.id = id
	made.name = String(id).capitalize()
	for form_id: int in forms:
		var shape := WgSpeciesForm.new()
		shape.form = form_id
		shape.types.assign(forms[form_id])
		for stat in WgPokemon.STATS:
			shape.base_stats[stat] = 50
		shape.base_stats[&"hp"] = hp.get(form_id, 50)
		shape.female_rate = -1.0
		made.forms.append(shape)
	_world.species.register(made)


func _mon(species: StringName, ability: StringName, known := [&"splash"]) -> WgPokemon:
	return _world.make(species, known, 50, {"ability": ability})


func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.start()
	return battle


## The messages' keys, the banners ("ability zenmon") and the forms
## ("form zenmon 1").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.battler.pokemon.species)
		elif event.kind == &"form":
			found.append("form %s %d" % [event.battler.pokemon.species, event.battler.form])
	return found


func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


func test_zen_mode_takes_its_zen_form_at_half_its_hp_and_back() -> void:
	var battle := _battle([_mon(&"plainmon", &"")], [_mon(&"zenmon", &"zen_mode")])
	var foe: WgBattler = battle.sides[1][0]
	var turn_end := _ability(battle, foe).on_end_turn_event.bind(battle)
	assert_array(_told_by(battle, turn_end)).is_empty()
	foe.max_hp = 100
	foe.hp = 50
	assert_array(_told_by(battle, turn_end)).is_equal(
		["ability zenmon", "form zenmon 1", "wg.battle.zen_mode"]
	)
	assert_array(foe.types).is_equal([&"fire", &"psychic"])
	assert_array(_told_by(battle, turn_end)).is_empty()
	foe.hp = 51
	assert_array(_told_by(battle, turn_end)).is_equal(
		["ability zenmon", "form zenmon 0", "wg.battle.zen_mode.ended"]
	)
	foe.hp = 0
	assert_array(_told_by(battle, turn_end)).is_empty()


func test_zen_mode_on_entering_and_its_resting_form_on_leaving() -> void:
	var zen := _mon(&"zenmon", &"zen_mode")
	zen.hp = 1
	var battle := _world.battle([zen, _mon(&"plainmon", &"")], [_mon(&"plainmon", &"")], 1, &"wild")
	var told := _told(battle.start())
	assert_array(told).contains(["ability zenmon", "form zenmon 1", "wg.battle.zen_mode"])
	var own: WgBattler = battle.sides[0][0]
	battle.choose(WgBattleChoice.switch_to(1))
	told = _told(battle.play_turn())
	assert_array(told).contains(["form zenmon 0"])
	assert_bool(told.has("wg.battle.zen_mode.ended")).is_false()
	assert_int(own.form).is_equal(0)


func test_zen_mode_keeps_its_pokemon_s_pair_of_forms() -> void:
	var zen := _world.make(&"zenmon", [&"splash"], 50, {"ability": &"zen_mode", "form": 2})
	zen.hp = 1
	var battle := _world.battle([zen, _mon(&"plainmon", &"")], [_mon(&"plainmon", &"")], 1, &"wild")
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	assert_int(own.form).is_equal(3)
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_int(own.form).is_equal(2)


func test_zen_mode_does_nothing_on_a_species_without_its_form() -> void:
	var battle := _battle([_mon(&"plainmon", &"")], [_mon(&"plainmon", &"zen_mode")])
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 1
	var turn_end := _ability(battle, foe).on_end_turn_event.bind(battle)
	assert_array(_told_by(battle, turn_end)).is_empty()
	assert_int(foe.form).is_equal(0)


func test_shields_down_keeps_statuses_off_in_its_meteor_form() -> void:
	var battle := _battle([_mon(&"plainmon", &"")], [_mon(&"meteormon", &"shields_down")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var poison := Statuses.give_status.bind(battle, foe, &"poison", own)
	assert_array(_told_by(battle, poison)).is_equal(["ability meteormon"])
	assert_str(String(foe.status)).is_empty()
	# Given by none (Toxic Spikes), or by a mold breaker: given.
	Statuses.give_status(battle, foe, &"burn")
	assert_str(String(foe.status)).is_equal("burn")
	foe.status = &""
	foe.status_effect = null
	own.ability = &"mold_breaker"
	Statuses.give_status(battle, foe, &"poison", own)
	assert_str(String(foe.status)).is_equal("poison")
	# Another's status, or Zen Mode's form 0: nothing kept.
	var guard := _ability(battle, foe)
	own.ability = &""
	assert_str(String(guard.on_status_prevention(battle, own, &"poison", foe, null))).is_empty()
	var other := _battle([_mon(&"plainmon", &"")], [_mon(&"zenmon", &"zen_mode")])
	Statuses.give_status(other, other.sides[1][0], &"poison", other.sides[0][0])
	assert_str(String(other.sides[1][0].status)).is_equal("poison")


func test_shields_down_takes_its_core_form_at_half_its_hp_unsaid() -> void:
	var battle := _battle([_mon(&"plainmon", &"")], [_mon(&"meteormon", &"shields_down")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var turn_end := _ability(battle, foe).on_end_turn_event.bind(battle)
	foe.hp = foe.max_hp / 2
	assert_array(_told_by(battle, turn_end)).is_equal(["ability meteormon", "form meteormon 1"])
	Statuses.give_status(battle, foe, &"poison", own)
	assert_str(String(foe.status)).is_equal("poison")
	foe.hp = foe.max_hp
	assert_array(_told_by(battle, turn_end)).is_equal(["ability meteormon", "form meteormon 0"])


func test_power_construct_takes_its_complete_form_below_half_its_hp() -> void:
	var battle := _battle(
		[_mon(&"plainmon", &"")], [_mon(&"zygmon", &"power_construct"), _mon(&"plainmon", &"")]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var construct := _ability(battle, foe)
	var turn_end := construct.on_end_turn_event.bind(battle)
	foe.max_hp = 100
	var before := foe.max_hp
	var half := 50
	foe.hp = half
	assert_array(_told_by(battle, turn_end)).is_empty()
	foe.hp = half - 1
	assert_array(_told_by(battle, turn_end)).is_equal(
		["ability zygmon", "form zygmon 3", "wg.battle.power_construct.wild"]
	)
	assert_int(foe.max_hp).is_greater(before)
	assert_int(foe.hp).is_equal(half - 1 + foe.max_hp - before)
	assert_int(foe.pokemon.form).is_equal(0)
	# Complete already: nothing.
	foe.hp = 1
	assert_array(_told_by(battle, turn_end)).is_empty()
	# Its faint gives its form back; another's, nothing.
	construct.on_post_damage_death(battle, own, 1, foe, null)
	assert_int(foe.form).is_equal(3)
	foe.hp = 0
	construct.on_post_damage_death(battle, foe, 1, own, null)
	assert_int(foe.form).is_equal(0)
	assert_int(foe.max_hp).is_equal(foe.pokemon.max_hp())


func test_power_construct_gives_nothing_back_never_having_taken_its_form() -> void:
	var battle := _battle([_mon(&"plainmon", &"")], [_mon(&"zygmon", &"power_construct")])
	var foe: WgBattler = battle.sides[1][0]
	foe.change_form(3)
	foe.hp = 0
	_ability(battle, foe).on_post_damage_death(battle, foe, 1, battle.sides[0][0], null)
	assert_int(foe.form).is_equal(3)


func test_power_construct_does_nothing_fainted_or_on_another_species() -> void:
	var battle := _battle(
		[_mon(&"plainmon", &"power_construct")], [_mon(&"zygmon", &"power_construct")]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 1
	assert_array(_told_by(battle, _ability(battle, own).on_end_turn_event.bind(battle))).is_empty()
	foe.hp = 0
	assert_array(_told_by(battle, _ability(battle, foe).on_end_turn_event.bind(battle))).is_empty()


func test_forecast_takes_the_weather_s_form() -> void:
	var battle := _battle([_mon(&"castmon", &"forecast")], [_mon(&"plainmon", &"")])
	var own: WgBattler = battle.sides[0][0]
	for pair: Array in [[&"sunny", 2], [&"snow", 6], [&"rain", 3], [&"hail", 6], [&"sandstorm", 0]]:
		var told := _told_by(battle, Weather.start.bind(battle, pair[0], null))
		assert_int(own.form).is_equal(pair[1])
		assert_array(told).contains(["ability castmon", "form castmon %d" % pair[1]])
	# Form 0 already: unsaid.
	assert_array(_told_by(battle, Weather.end.bind(battle))).not_contains(["ability castmon"])
	Weather.start(battle, &"sunny", null)
	# No Flower Gift's factor.
	assert_float(_ability(battle, own).stat_modifier(&"attack")).is_equal(1.0)
	_ability(battle, own).on_pre_ability_change(battle, &"", battle.sides[1][0])
	assert_int(own.form).is_equal(2)
	Weather.end(battle)
	assert_int(own.form).is_equal(0)


func test_forecast_takes_its_form_switched_in_and_nothing_on_another_species() -> void:
	var battle := _world.battle(
		[_mon(&"plainmon", &"forecast"), _mon(&"castmon", &"forecast")],
		[_mon(&"plainmon", &"")],
		1,
		&"wild"
	)
	battle.setup.weather = &"rain"
	var told := _told(battle.start())
	assert_bool(told.has("ability plainmon")).is_false()
	battle.choose(WgBattleChoice.switch_to(1))
	told = _told(battle.play_turn())
	assert_array(told).contains(["ability castmon", "form castmon 3"])


func test_forecast_on_entering_and_back_to_form_0_losing_its_ability() -> void:
	var battle := _world.battle(
		[_mon(&"castmon", &"forecast")], [_mon(&"plainmon", &"")], 1, &"wild"
	)
	battle.setup.weather = &"rain"
	var told := _told(battle.start())
	assert_array(told).contains(["ability castmon", "form castmon 3"])
	var own: WgBattler = battle.sides[0][0]
	var lose := BattleAbilities.change_ability.bind(battle, own, &"honey_gather")
	assert_array(_told_by(battle, lose)).is_equal(["form castmon 0"])
	assert_int(own.form).is_equal(0)


func test_flower_gift_takes_its_sunshine_form_raising_its_side_s_attack_and_sp_def() -> void:
	var battle := _world.battle(
		[_mon(&"cherrymon", &"flower_gift"), _mon(&"plainmon", &"")],
		[_mon(&"plainmon", &""), _mon(&"plainmon", &"")],
		1,
		&"wild"
	)
	battle.setup.double = true
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var attack := BattleFormulas.stat_of(battle, ally, &"attack")
	var sp_def := BattleFormulas.stat_of(battle, own, &"special_defense")
	var speed := BattleFormulas.stat_of(battle, own, &"speed")
	var told := _told_by(battle, Weather.start.bind(battle, &"sunny", null))
	assert_array(told).contains(["ability cherrymon", "form cherrymon 1"])
	assert_int(BattleFormulas.stat_of(battle, ally, &"attack")).is_equal(floori(attack * 1.5))
	assert_int(BattleFormulas.stat_of(battle, own, &"special_defense")).is_equal(
		floori(sp_def * 1.5)
	)
	assert_int(BattleFormulas.stat_of(battle, foe, &"attack")).is_equal(attack)
	assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(speed)
	# A mold breaker acting: its Sp. Def as it is, its Attack raised.
	foe.ability = &"mold_breaker"
	battle._acting = foe
	assert_int(BattleFormulas.stat_of(battle, own, &"special_defense")).is_equal(sp_def)
	assert_int(BattleFormulas.stat_of(battle, ally, &"attack")).is_equal(floori(attack * 1.5))
	battle._acting = null
	Weather.end(battle)
	assert_int(own.form).is_equal(0)
	assert_int(BattleFormulas.stat_of(battle, ally, &"attack")).is_equal(attack)
