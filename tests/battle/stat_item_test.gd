extends GdUnitTestSuite

# The held items of the stats, the chance to hit, critical hits and the
# turn's order (held items, batch 5): the species' items, Eviolite, the
# Speed-halving items, Lax Incense, Bright Powder, Zoom Lens, Razor Claw,
# Scope Lens, Leek, Lucky Punch, Lagging Tail, Full Incense.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")

## Item → `[stats doubled, species]`, written out apart from the code's.
const DOUBLED := {
	&"light_ball": [[&"attack", &"special_attack"], &"pikachu"],
	&"thick_club": [[&"attack"], &"cubone"],
	&"deep_sea_tooth": [[&"special_attack"], &"clamperl"],
	&"deep_sea_scale": [[&"special_defense"], &"clamperl"],
	&"metal_powder": [[&"defense"], &"ditto"],
	&"quick_powder": [[&"speed"], &"ditto"],
}
const HALF_SPEED: Array[StringName] = [
	&"power_band",
	&"power_belt",
	&"power_bracer",
	&"power_lens",
	&"power_weight",
	&"macho_brace",
	&"iron_ball",
]
const STATS: Array[StringName] = [
	&"attack", &"defense", &"special_attack", &"special_defense", &"speed"
]
const OTHERS: Array[StringName] = [
	&"eviolite",
	&"lax_incense",
	&"bright_powder",
	&"zoom_lens",
	&"razor_claw",
	&"scope_lens",
	&"leek",
	&"lucky_punch",
	&"lagging_tail",
	&"full_incense",
	&"power_anklet",
]

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var ids: Array[StringName] = []
	ids.assign(DOUBLED.keys())
	ids.append_array(HALF_SPEED)
	ids.append_array(OTHERS)
	for id in ids:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.cleanup()


func _mon(item := &"", moves: Array = [&"splash"], level := 50, ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, level, {"held_item": item, "ability": ability})


## A started battle, nothing said yet.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.start()
	battle.events.clear()
	return battle


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


static func _users(events: Array[WgBattleEvent]) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for event in events:
		if event.kind == &"message" and event.key.begins_with("wg.battle.used"):
			found.append(event.battler)
	return found


## Each stat of `battler` as it counts, over its basis.
static func _factors(battle: WgBattle, battler: WgBattler) -> Dictionary:
	var found := {}
	for stat in STATS:
		found[stat] = float(BattleFormulas.stat_of(battle, battler, stat)) / battler.basis(stat)
	return found


func test_each_species_item_doubles_its_stats_for_its_species_only() -> void:
	for id: StringName in DOUBLED:
		var battle := _battle([_mon(id)], [_mon()])
		var own: WgBattler = battle.sides[0][0]
		var expected: Array = DOUBLED[id]
		own.pokemon.species = expected[1]
		var factors := _factors(battle, own)
		for stat in STATS:
			var factor := 2.0 if stat in expected[0] else 1.0
			(
				assert_float(factors[stat])
				. override_failure_message("%s %s" % [id, stat])
				. is_equal_approx(factor, 0.01)
			)
		own.pokemon.species = &"plainmon"
		for stat in STATS:
			assert_float(_factors(battle, own)[stat]).is_equal_approx(1.0, 0.01)


func test_thick_club_doubles_marowak_s_attack_too() -> void:
	var battle := _battle([_mon(&"thick_club")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.pokemon.species = &"marowak"
	assert_float(_factors(battle, own)[&"attack"]).is_equal_approx(2.0, 0.01)


func test_metal_powder_stops_on_a_transformed_ditto_and_quick_powder_does_not() -> void:
	var battle := _battle([_mon(&"metal_powder")], [_mon(&"quick_powder")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.pokemon.species = &"ditto"
	foe.pokemon.species = &"ditto"
	own.transform = foe
	foe.transform = own
	assert_float(_factors(battle, own)[&"defense"]).is_equal_approx(1.0, 0.01)
	assert_float(_factors(battle, foe)[&"speed"]).is_equal_approx(2.0, 0.01)


func test_eviolite_strengthens_both_defenses_while_the_form_can_evolve_but_by_mega() -> void:
	var battle := _battle([_mon(&"eviolite")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var form := own.form_data()
	var mega := {
		"species": &"plainmon", "form": 1, "conditions": [{"type": "mega", "value": "stone"}]
	}
	var level := {"species": &"firemon", "form": 0, "conditions": [{"type": "level", "value": 30}]}
	for evolutions: Array in [[], [mega], [mega, level], [level]]:
		form.evolutions.assign(evolutions)
		var factor := 1.5 if evolutions.has(level) else 1.0
		var factors := _factors(battle, own)
		assert_float(factors[&"defense"]).is_equal_approx(factor, 0.01)
		assert_float(factors[&"special_defense"]).is_equal_approx(factor, 0.01)
		assert_float(factors[&"attack"]).is_equal_approx(1.0, 0.01)
		assert_float(factors[&"speed"]).is_equal_approx(1.0, 0.01)
	form.evolutions.clear()


func test_the_power_items_macho_brace_and_iron_ball_halve_speed_but_power_anklet() -> void:
	for id in HALF_SPEED:
		var battle := _battle([_mon(id)], [_mon()])
		var factors := _factors(battle, battle.sides[0][0])
		assert_float(factors[&"speed"]).override_failure_message(id).is_equal_approx(0.5, 0.01)
		for stat: StringName in STATS.slice(0, 4):
			assert_float(factors[stat]).is_equal_approx(1.0, 0.01)
	var anklet := _battle([_mon(&"power_anklet")], [_mon()])
	assert_float(_factors(anklet, anklet.sides[0][0])[&"speed"]).is_equal_approx(1.0, 0.01)


func test_lax_incense_and_bright_powder_make_the_moves_aimed_at_their_holder_miss_more() -> void:
	for id: StringName in [&"lax_incense", &"bright_powder"]:
		var battle := _battle([_mon(id)], [_mon()])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var tackle := battle.moves.find(&"tackle")
		assert_float(BattleFormulas.chance_of_hit(battle, foe, own, tackle)).is_equal_approx(
			90.0, 0.01
		)
		assert_float(BattleFormulas.chance_of_hit(battle, own, foe, tackle)).is_equal_approx(
			100.0, 0.01
		)


func test_zoom_lens_makes_its_holder_surer_on_a_target_that_moved_before_it() -> void:
	var battle := _battle([_mon(&"zoom_lens")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var lens := BattleField.item_of(battle, own)
	var tackle := battle.moves.find(&"tackle")
	own.attack_order = 1
	foe.attack_order = 0
	assert_float(lens.chance_of_hit_multiplier(own, foe, tackle)).is_equal(1.2)
	assert_float(lens.chance_of_hit_multiplier(foe, own, tackle)).is_equal(1.0)
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, tackle)).is_equal_approx(
		120.0, 0.01
	)
	foe.attack_order = 1
	assert_float(lens.chance_of_hit_multiplier(own, foe, tackle)).is_equal(1.0)
	foe.attack_order = 2
	assert_float(lens.chance_of_hit_multiplier(own, foe, tackle)).is_equal(1.0)
	# A foe moving after the holder: its moves as they are.
	assert_float(lens.chance_of_hit_multiplier(foe, own, tackle)).is_equal(1.0)
	foe.attack_order = -1
	assert_float(lens.chance_of_hit_multiplier(own, foe, tackle)).is_equal(1.0)


func test_the_critical_items_raise_their_holder_s_stage() -> void:
	var expected := {
		&"razor_claw": [&"plainmon", 1],
		&"scope_lens": [&"plainmon", 1],
		&"leek": [&"farfetch_d", 2],
		&"lucky_punch": [&"chansey", 2],
	}
	for id: StringName in expected:
		var battle := _battle([_mon(id)], [_mon()])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var item := BattleField.item_of(battle, own)
		var tackle := battle.moves.find(&"tackle")
		own.pokemon.species = expected[id][0]
		(
			assert_int(item.critical_count_modifier(own, foe, tackle))
			. override_failure_message(id)
			. is_equal(expected[id][1])
		)
		assert_int(item.critical_count_modifier(foe, own, tackle)).is_equal(0)


func test_leek_works_for_sirfetch_d_and_not_another_species() -> void:
	for id: StringName in [&"leek", &"lucky_punch"]:
		var battle := _battle([_mon(id)], [_mon()])
		var own: WgBattler = battle.sides[0][0]
		var item := BattleField.item_of(battle, own)
		var tackle := battle.moves.find(&"tackle")
		assert_int(item.critical_count_modifier(own, battle.sides[1][0], tackle)).is_equal(0)
		own.pokemon.species = &"sirfetch_d"
		var sirfetch := 2 if id == &"leek" else 0
		assert_int(item.critical_count_modifier(own, battle.sides[1][0], tackle)).is_equal(sirfetch)


func test_a_lagging_tail_or_full_incense_holder_moves_after_a_slower_foe() -> void:
	for id: StringName in [&"lagging_tail", &"full_incense"]:
		var battle := _battle([_mon(id, [&"tackle"], 100)], [_mon(&"", [&"tackle"], 5)])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		assert_array(_users(_turn(battle))).is_equal([foe, own])


func test_lagging_keeps_the_priority_and_two_holders_go_by_speed() -> void:
	var first := _battle(
		[_mon(&"lagging_tail", [&"quick_attack"], 5)], [_mon(&"", [&"tackle"], 100)]
	)
	assert_array(_users(_turn(first))).is_equal([first.sides[0][0], first.sides[1][0]])
	var both := _battle(
		[_mon(&"lagging_tail", [&"splash"], 100)], [_mon(&"full_incense", [&"splash"], 5)]
	)
	assert_array(_users(_turn(both))).is_equal([both.sides[0][0], both.sides[1][0]])


func test_a_lagging_holder_moves_after_a_stall_holder_and_a_working_one_only() -> void:
	var battle := _battle(
		[_mon(&"", [&"tackle"], 5, &"stall")], [_mon(&"lagging_tail", [&"tackle"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var stalling := BattleOrder.action(battle, own, WgBattleChoice.use(0))
	var lagging := BattleOrder.action(battle, foe, WgBattleChoice.use(0))
	assert_int(BattleOrder.lags_behind(lagging, stalling)).is_equal(1)
	assert_int(BattleOrder.lags_behind(stalling, lagging)).is_equal(-1)
	assert_bool(BattleOrder.before(stalling, lagging)).is_true()
	# Stall with the item too: both lag, by speed.
	stalling["lagging"] = true
	stalling["lagging_held"] = true
	assert_int(BattleOrder.lags_behind(stalling, lagging)).is_equal(0)
	# The item not working (Klutz): it still keeps Stall's holder from
	# moving after it, and lags no more.
	foe.ability = &"klutz"
	stalling = BattleOrder.action(battle, own, WgBattleChoice.use(0))
	lagging = BattleOrder.action(battle, foe, WgBattleChoice.use(0))
	assert_bool(lagging["lagging"]).is_false()
	assert_bool(lagging["lagging_held"]).is_true()
	assert_int(BattleOrder.lags_behind(stalling, lagging)).is_equal(0)
	assert_bool(BattleOrder.before(lagging, stalling)).is_true()
	assert_bool(BattleOrder.action(battle, foe, WgBattleChoice.run())["lagging_held"]).is_false()


func test_a_stall_holder_moves_after_a_holder_of_no_lagging_item() -> void:
	var battle := _battle([_mon(&"", [&"tackle"], 100, &"stall")], [_mon(&"leek", [&"tackle"], 5)])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var stalling := BattleOrder.action(battle, own, WgBattleChoice.use(0))
	var other := BattleOrder.action(battle, foe, WgBattleChoice.use(0))
	assert_int(BattleOrder.lags_behind(stalling, other)).is_equal(1)
	assert_int(BattleOrder.lags_behind(other, stalling)).is_equal(-1)
	# Two Stall holders: neither lags.
	other["last"] = true
	assert_int(BattleOrder.lags_behind(stalling, other)).is_equal(0)
	assert_int(BattleOrder.lags_behind(other, stalling)).is_equal(0)
