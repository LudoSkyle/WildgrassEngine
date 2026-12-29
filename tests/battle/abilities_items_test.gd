extends GdUnitTestSuite

# Abilities and held items in battle (feature 33, step 6a): their effects,
# the reference's order of the effects, entering the field, the banners;
# Intimidate, Leftovers, rain and harsh sunlight on damage.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const Intimidate := preload("res://addons/wildgrass/battle/abilities/intimidate.gd")
const Leftovers := preload("res://addons/wildgrass/battle/items/leftovers.gd")
const Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


## An ability that writes down each switch-in it is asked about.
class _Watching:
	extends WgAbilityEffect
	var seen: Array[String] = []

	func on_switch_event(_battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
		seen.append(
			"%s %s>%s" % [holder.pokemon.species, who.pokemon.species, with.pokemon.species]
		)


## An item that does nothing.
class _Plain:
	extends WgItemEffect


func before_test() -> void:
	_world = World.new(self)
	var leftovers := WgItem.new()
	leftovers.id = &"leftovers"
	leftovers.name = "Leftovers"
	_world.items.register(leftovers)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A plainmon knowing `moves`, with `more` (its ability, its item).
func _mon(more := {}, moves: Array = [&"tackle"], level := 50, species := &"plainmon") -> WgPokemon:
	return _world.make(species, moves, level, more)


## A wild battle, no critical hit, the damage's random factor at 100.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	return battle


## The events as text, a banner with its ability or item.
static func _said(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"ability", &"item"]:
			found.append("%s %s %s" % [event.kind, event.battler.pokemon.species, event.what])
		elif event.kind == &"stat":
			found.append("stat %s %d" % [event.what, event.to])
	return found


## A turn: the player's move `slot` chosen.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


# --- The effects ---------------------------------------------------------------


func test_an_ability_and_an_item_are_their_battler_s_effects_after_the_field_s() -> void:
	var battle := _battle([_mon({"ability": &"intimidate", "held_item": &"leftovers"})], [_mon()])
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	var rain := Weather.new(&"rain", 5)
	battle.weather = rain
	var found := battle.each_effects([own])
	assert_int(found.size()).is_equal(3)
	assert_object(found[0]).is_same(rain)
	assert_object(found[1]).is_instanceof(Intimidate)
	assert_str(String(found[1].name)).is_equal("intimidate")
	assert_object(found[1].holder).is_same(own)
	assert_object(found[2]).is_instanceof(Leftovers)
	assert_object(found[2].holder).is_same(own)


func test_one_made_once_then_again_when_its_symbol_changes() -> void:
	var battle := _battle([_mon({"ability": &"intimidate", "held_item": &"leftovers"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var ability := BattleField.ability_of(battle, own)
	var item := BattleField.item_of(battle, own)
	assert_object(BattleField.ability_of(battle, own)).is_same(ability)
	assert_object(BattleField.item_of(battle, own)).is_same(item)
	battle.procedures.register_effect(&"ability", &"pressure", Intimidate)
	own.ability = &"pressure"
	var other := BattleField.ability_of(battle, own)
	assert_object(other).is_not_same(ability)
	assert_str(String(other.name)).is_equal("pressure")
	own.held_item = &""
	assert_object(BattleField.item_of(battle, own)).is_null()
	assert_array(battle.each_effects([own])).is_equal([other])


func test_one_the_engine_has_no_effect_for_does_nothing() -> void:
	var battle := _battle([_mon({"ability": &"illuminate", "held_item": &"potion"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	assert_object(BattleField.ability_of(battle, own)).is_null()
	assert_object(BattleField.item_of(battle, own)).is_null()
	assert_array(battle.each_effects([own])).is_empty()


func test_a_game_s_effect_wins_over_the_engine_s_an_unknown_kind_logged() -> void:
	var battle := _battle([_mon({"held_item": &"leftovers"})], [_mon()])
	var warned: Array[String] = []
	battle.log.logged.connect(
		func(_level: int, _channel: StringName, message: String) -> void: warned.append(message)
	)
	battle.procedures.register_effect(&"item", &"leftovers", _Plain)
	assert_array(warned).is_empty()
	battle.procedures.register_effect(&"badge", &"leftovers", Leftovers)
	assert_int(warned.size()).is_equal(1)
	assert_str(warned[0]).contains("'badge'").contains("'leftovers'")
	assert_object(BattleField.item_of(battle, battle.sides[0][0])).is_instanceof(_Plain)
	assert_object(battle.procedures.effect_script(&"badge", &"leftovers")).is_null()
	assert_object(battle.procedures.effect_script(&"ability", &"intimidate")).is_same(Intimidate)


func test_the_effects_go_by_raw_speed_the_fastest_first_a_tie_drawn() -> void:
	var battle := _battle(
		[_mon({"ability": &"intimidate"}, [&"tackle"], 50)],
		[_mon({"ability": &"intimidate"}, [&"tackle"], 60)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var slow := Weather.new(&"rain", 5)
	var fast := Weather.new(&"rain", 5)
	own.effects.append(slow)
	foe.effects.append(fast)
	var found := battle.each_effects([own, foe])
	assert_array(found.slice(0, 2)).is_equal([fast, slow])
	assert_object(found[2].holder).is_same(foe)
	assert_object(found[3].holder).is_same(own)
	# Stages count for nothing: the raw stat.
	own.stages[&"speed"] = 6
	assert_object(battle.each_effects([own, foe])[0]).is_same(fast)
	# No tie: nothing drawn.
	var state := battle.random.state
	BattleField.by_speed(battle, [own, foe])
	assert_int(battle.random.state).is_equal(state)
	# A tie is drawn, on the generic draw: either comes first.
	var tied := _battle([_mon()], [_mon()])
	var both: Array[WgBattler] = [tied.sides[0][0], tied.sides[1][0]]
	var firsts := {}
	for seed in 20:
		tied.random.seed = seed
		state = tied.random.state
		firsts[BattleField.by_speed(tied, both)[0]] = true
		assert_int(tied.random.state).is_not_equal(state)
	assert_int(firsts.size()).is_equal(2)
	# One asked twice counts once, with no draw.
	state = tied.random.state
	var mine := Weather.new(&"rain", 5)
	both[0].effects.append(mine)
	assert_array(tied.each_effects([both[0], both[0]])).is_equal([mine])
	assert_int(tied.random.state).is_equal(state)


func test_the_field_s_effects_come_after_the_weather_before_the_abilities() -> void:
	var battle := _battle([_mon({"ability": &"intimidate"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var rain := Weather.new(&"rain", 5)
	var field := Weather.new(&"sunny", 5)
	battle.weather = rain
	battle.field_effects.append(field)
	var found := battle.each_effects([own])
	assert_array(found.slice(0, 2)).is_equal([rain, field])
	assert_object(found[2]).is_instanceof(Intimidate)
	field.kill()
	assert_array(battle.each_effects([own])).not_contains([field])


# --- Entering the field ----------------------------------------------------------


func test_at_the_start_each_enters_fastest_first_by_its_speed_in_battle() -> void:
	var battle := _battle([_mon({}, [&"tackle"], 50)], [_mon({}, [&"tackle"], 60)])
	battle.procedures.register_effect(&"ability", &"watching", _Watching)
	for side in 2:
		battle.sides[side][0].ability = &"watching"
	battle.start()
	var own: _Watching = battle.sides[0][0].ability_effect
	var foe: _Watching = battle.sides[1][0].ability_effect
	assert_array(foe.seen).is_equal(["plainmon plainmon>plainmon"])
	assert_array(own.seen).is_equal(["plainmon plainmon>plainmon"])


func test_at_the_start_the_faster_intimidates_first_a_tie_drawn() -> void:
	var slower := _battle(
		[_mon({"ability": &"intimidate"}, [&"tackle"], 50)],
		[_mon({"ability": &"intimidate"}, [&"tackle"], 60)]
	)
	(
		assert_array(_said(slower.start()).slice(2))
		. is_equal(
			[
				"ability plainmon intimidate",
				"stat attack -1",
				"wg.battle.stat.attack.fell",
				"ability plainmon intimidate",
				"stat attack -1",
				"wg.battle.stat.attack.fell.wild",
			]
		)
	)
	var firsts := {}
	for seed in 20:
		var tied := _battle([_mon({"ability": &"intimidate"})], [_mon({"ability": &"intimidate"})])
		tied.random.seed = seed
		firsts[_said(tied.start())[4]] = true
	assert_array(firsts.keys()).contains_exactly_in_any_order(
		["wg.battle.stat.attack.fell", "wg.battle.stat.attack.fell.wild"]
	)
	# Its speed in battle: a paralysed foe is slower.
	var paralysed := _mon({"ability": &"intimidate"}, [&"tackle"], 60)
	paralysed.status = &"paralysis"
	var slowed := _battle([_mon({"ability": &"intimidate"})], [paralysed])
	assert_array(_said(slowed.start()).slice(2, 5)).is_equal(
		["ability plainmon intimidate", "stat attack -1", "wg.battle.stat.attack.fell.wild"]
	)


func test_intimidate_after_the_words_sending_it_out() -> void:
	var battle := _battle([_mon({"ability": &"intimidate"})], [_mon()])
	assert_array(_said(battle.start())).is_equal(
		[
			"wg.wild.appeared",
			"wg.battle.go",
			"ability plainmon intimidate",
			"stat attack -1",
			"wg.battle.stat.attack.fell.wild"
		]
	)
	assert_int(battle.sides[1][0].stages[&"attack"]).is_equal(-1)
	assert_int(battle.sides[0][0].stages[&"attack"]).is_equal(0)


func test_intimidate_on_a_switch_the_one_leaving_asked_too() -> void:
	var battle := _battle(
		[_mon(), _mon({"ability": &"intimidate"}, [&"tackle"], 50, &"aquamon")], [_mon()]
	)
	battle.procedures.register_effect(&"ability", &"watching", _Watching)
	battle.sides[0][0].ability = &"watching"
	battle.start()
	var leaving: _Watching = battle.sides[0][0].ability_effect
	battle.choose(WgBattleChoice.switch_to(1))
	var said := _said(battle.play_turn())
	var banner := said.find("ability aquamon intimidate")
	assert_int(banner).is_greater(said.find("wg.battle.go"))
	assert_str(said[banner + 2]).is_equal("wg.battle.stat.attack.fell.wild")
	assert_array(leaving.seen).is_equal(["plainmon plainmon>plainmon", "plainmon plainmon>aquamon"])


func test_intimidate_on_a_foe_replacing_a_fainted_one() -> void:
	var battle := _battle(
		[_mon({}, [&"tackle"], 100)], [_mon({}, [&"tackle"], 5), _mon({"ability": &"intimidate"})]
	)
	battle.start()
	var said := _said(_turn(battle))
	assert_array(said.slice(said.find("ability plainmon intimidate"))).is_equal(
		["ability plainmon intimidate", "stat attack -1", "wg.battle.stat.attack.fell"]
	)
	assert_int(battle.sides[0][0].stages[&"attack"]).is_equal(-1)


func test_intimidate_on_the_player_s_pokemon_replacing_a_fainted_one() -> void:
	var battle := _battle(
		[_mon({}, [&"tackle"], 5), _mon({"ability": &"intimidate"})], [_mon({}, [&"tackle"], 100)]
	)
	battle.start()
	_turn(battle)
	var said := _said(battle.replace(1))
	assert_array(said).is_equal(
		[
			"wg.battle.go",
			"ability plainmon intimidate",
			"stat attack -1",
			"wg.battle.stat.attack.fell.wild"
		]
	)


func test_intimidate_against_an_immune_foe_shows_its_banner_and_keeps_its_attack() -> void:
	for immune: StringName in [&"own_tempo", &"oblivious", &"inner_focus", &"scrappy"]:
		var battle := _battle([_mon({"ability": &"intimidate"})], [_mon({"ability": immune})])
		assert_array(_said(battle.start()).slice(2)).is_equal(
			["ability plainmon intimidate", "ability plainmon %s" % immune]
		)
		assert_int(battle.sides[1][0].stages[&"attack"]).is_equal(0)


func test_intimidate_under_the_foe_s_mist_lowers_nothing() -> void:
	var battle := _battle([_mon()], [_mon()])
	battle.start()
	battle.side_effects[1].append(Mist.new(battle, 1))
	var own: WgBattler = battle.sides[0][0]
	own.ability = &"intimidate"
	assert_array(_said(_enter(battle, own))).is_equal(
		["ability plainmon intimidate", "wg.battle.mist.protected.wild"]
	)
	assert_int(battle.sides[1][0].stages[&"attack"]).is_equal(0)


func test_intimidate_on_one_dragged_in_by_roar() -> void:
	var battle := _battle(
		[_mon({}, [&"splash"]), _mon({"ability": &"intimidate"}, [&"splash"], 50, &"aquamon")],
		[_mon({}, [&"roar"]), _mon()]
	)
	battle.start()
	var said := _said(_turn(battle))
	var dragged := said.find("wg.battle.dragged_out")
	assert_int(dragged).is_greater(-1)
	assert_array(said.slice(dragged + 1, dragged + 4)).is_equal(
		["ability aquamon intimidate", "stat attack -1", "wg.battle.stat.attack.fell.wild"]
	)


func test_intimidate_at_the_lowest_says_so() -> void:
	var battle := _battle([_mon()], [_mon()])
	battle.start()
	var foe: WgBattler = battle.sides[1][0]
	foe.stages[&"attack"] = -6
	var own: WgBattler = battle.sides[0][0]
	own.ability = &"intimidate"
	assert_array(_said(_enter(battle, own))).is_equal(
		["ability plainmon intimidate", "wg.battle.stat.attack.min.wild"]
	)


func test_intimidate_with_no_foe_on_the_field_does_nothing() -> void:
	var battle := _battle([_mon()], [_mon()])
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	own.ability = &"intimidate"
	battle.sides[1][0].hp = 0
	assert_array(_said(_enter(battle, own))).is_empty()


func test_intimidate_of_another_entering_says_nothing() -> void:
	var battle := _battle([_mon({"ability": &"intimidate"}), _mon()], [_mon()])
	battle.start()
	assert_array(_said(_enter(battle, battle.sides[0][1], battle.sides[0][0]))).is_empty()


func test_a_fainted_one_entering_has_no_ability_nor_item_asked() -> void:
	var battle := _battle([_mon()], [_mon()])
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	own.ability = &"intimidate"
	own.hp = 0
	assert_array(_said(_enter(battle, own))).is_empty()
	assert_int(battle.sides[1][0].stages[&"attack"]).is_equal(0)


## `with` enters in place of `who` (itself if none); the events.
func _enter(battle: WgBattle, with: WgBattler, who: WgBattler = null) -> Array[WgBattleEvent]:
	battle.events.clear()
	BattleField.enter(battle, who if who != null else with, with)
	var events := battle.events.duplicate()
	battle.events.clear()
	return events


# --- Leftovers -----------------------------------------------------------------


func test_leftovers_give_back_a_16th_at_the_end_of_turn_said() -> void:
	var battle := _battle([_mon({"held_item": &"leftovers"}, [&"splash"])], [_mon({}, [&"splash"])])
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	own.hp = 100
	var events := _turn(battle)
	var said := World.said(events)
	assert_array(said.slice(-2)).is_equal(["hp plainmon", "wg.battle.restored_with_item"])
	assert_int(own.hp).is_equal(100 + own.max_hp / 16)
	assert_str(str(events[-1].values["item"])).is_equal("Leftovers")
	assert_str(own.held_item).is_equal("leftovers")


func test_leftovers_at_full_hp_do_nothing_and_give_at_least_1() -> void:
	var battle := _battle([_mon({"held_item": &"leftovers"}, [&"splash"])], [_mon({}, [&"splash"])])
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.restored_with_item"])
	own.max_hp = 15
	own.hp = 10
	_turn(battle)
	assert_int(own.hp).is_equal(11)


func test_a_foe_s_leftovers_are_said_as_the_wild_one_s() -> void:
	var battle := _battle([_mon({}, [&"splash"])], [_mon({"held_item": &"leftovers"}, [&"splash"])])
	battle.start()
	battle.sides[1][0].hp = 50
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.restored_with_item.wild"])


func test_an_item_s_banner_is_an_item_event_with_its_name() -> void:
	var battle := _battle([_mon({"held_item": &"leftovers"})], [_mon()])
	battle.events.clear()
	BattleField.item_of(battle, battle.sides[0][0]).show_banner(battle)
	assert_array(_said(battle.events)).is_equal(["item plainmon leftovers"])


func test_leftovers_of_a_fainted_holder_do_nothing() -> void:
	var battle := _battle([_mon({"held_item": &"leftovers"})], [_mon()])
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	var leftovers := BattleField.item_of(battle, own)
	own.hp = 0
	leftovers.on_end_turn_event(battle)
	assert_int(own.hp).is_equal(0)
	own.hp = 10
	own.position = -1
	leftovers.on_end_turn_event(battle)
	assert_int(own.hp).is_equal(10)


# --- Rain and harsh sunlight ----------------------------------------------------


func test_rain_strengthens_water_and_weakens_fire_the_sun_the_other_way_round() -> void:
	var dealt := {}
	for weather: StringName in [&"", &"rain", &"sunny"]:
		for move: StringName in [&"water_gun", &"ember", &"tackle"]:
			var battle := _battle([_mon({}, [move])], [_mon({}, [&"splash"], 50, &"ironmon")])
			battle.start()
			if not weather.is_empty():
				battle.weather = Weather.new(weather, 5)
			var target: WgBattler = battle.sides[1][0]
			var move_data: WgMove = _world.moves.find(move)
			dealt["%s %s" % [weather, move]] = BattleFormulas.damage(
				battle, battle.sides[0][0], target, move_data, false
			)
	assert_int(dealt["rain water_gun"]).is_greater(dealt[" water_gun"])
	assert_int(dealt["rain ember"]).is_less(dealt[" ember"])
	assert_int(dealt["sunny ember"]).is_greater(dealt[" ember"])
	assert_int(dealt["sunny water_gun"]).is_less(dealt[" water_gun"])
	assert_int(dealt["rain tackle"]).is_equal(dealt[" tackle"])
	assert_int(dealt["sunny tackle"]).is_equal(dealt[" tackle"])
	# The reference's ×1.5 and ×0.5 in Mod1.
	var rain := Weather.new(&"rain", 5)
	var sun := Weather.new(&"sunny", 5)
	var water: WgMove = _world.moves.find(&"water_gun")
	var fire: WgMove = _world.moves.find(&"ember")
	assert_float(rain.mod1_multiplier(null, null, water, false)).is_equal(1.5)
	assert_float(rain.mod1_multiplier(null, null, fire, false)).is_equal(0.5)
	assert_float(sun.mod1_multiplier(null, null, fire, false)).is_equal(1.5)
	assert_float(sun.mod1_multiplier(null, null, water, false)).is_equal(0.5)
	assert_float(Weather.new(&"hail", 5).mod1_multiplier(null, null, water, false)).is_equal(1.0)
