extends GdUnitTestSuite

# Red Orb and Blue Orb: Groudon's and Kyogre's Primal Reversion (held
# items, batch 5, second part).

const World := preload("res://tests/support/battle_world.gd")
const BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")

## Species → `[type, ability, primal ability]`.
const LEGENDS := {
	&"groudon": [&"ground", &"drought", &"desolate_land"],
	&"kyogre": [&"water", &"drizzle", &"primordial_sea"],
}

var _world: World
var _started: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"red_orb", &"blue_orb"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)
	for id: StringName in LEGENDS:
		var made := WgSpecies.new()
		made.id = id
		made.name = String(id).capitalize()
		for form_id in 2:
			var form := WgSpeciesForm.new()
			form.form = form_id
			form.types.assign([LEGENDS[id][0]])
			for stat in WgPokemon.STATS:
				form.base_stats[stat] = 100 if form_id == 0 else 150
			form.abilities.assign([LEGENDS[id][1 + form_id]])
			form.female_rate = -1.0
			made.forms.append(form)
		_world.species.register(made)


func after_test() -> void:
	_world.cleanup()


func _mon(species: StringName, item := &"", ability := &"") -> WgPokemon:
	if ability.is_empty() and LEGENDS.has(species):
		ability = LEGENDS[species][1]
	return _world.make(species, [&"splash"], 50, {"held_item": item, "ability": ability})


## A started wild battle, the start's events kept in `_started`.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	_started = battle.start()
	return battle


## The messages' keys, the ability banners ("ability drought") and the
## form changes ("form 0").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
		elif event.kind == &"form":
			found.append("form %d" % event.battler.side)
	return found


func test_groudon_with_the_red_orb_reverts_before_any_ability() -> void:
	var battle := _battle([_mon(&"groudon", &"red_orb")], [_mon(&"plainmon")])
	var own: WgBattler = battle.sides[0][0]
	var told := _told(_started)
	var reverted := told.find("form 0")
	assert_int(reverted).is_greater_equal(0)
	assert_str(told[reverted + 1]).is_equal("wg.battle.primal_reversion")
	assert_int(told.find("ability desolate_land")).is_greater(reverted)
	assert_bool(told.has("ability drought")).is_false()
	assert_int(own.form).is_equal(1)
	assert_str(String(own.ability)).is_equal("desolate_land")
	assert_str(String(own.own_ability)).is_equal("desolate_land")
	assert_str(String(battle.weather.name)).is_equal("hardsun")
	assert_int(own.pokemon.form).is_equal(0)


func test_kyogre_with_the_blue_orb_reverts_too_as_a_foe() -> void:
	var battle := _battle([_mon(&"plainmon")], [_mon(&"kyogre", &"blue_orb")])
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(_told(_started).has("wg.battle.primal_reversion.wild")).is_true()
	assert_int(foe.form).is_equal(1)
	assert_str(String(battle.weather.name)).is_equal("hardrain")


func test_the_wrong_orb_another_species_or_a_klutz_holder_does_not_revert() -> void:
	var cases := [
		[_mon(&"groudon", &"blue_orb"), &"groudon"],
		[_mon(&"kyogre", &"red_orb"), &"kyogre"],
		[_mon(&"plainmon", &"red_orb"), &"plainmon"],
		[_mon(&"groudon", &"red_orb", &"klutz"), &"groudon"],
	]
	for case: Array in cases:
		var battle := _battle([case[0]], [_mon(&"plainmon")])
		var own: WgBattler = battle.sides[0][0]
		var told := _told(_started)
		(
			assert_bool(told.has("wg.battle.primal_reversion"))
			. override_failure_message(case[1])
			. is_false()
		)
		assert_int(own.form).is_equal(0)


func test_a_primal_switched_out_stays_primal_and_comes_back_unsaid() -> void:
	var battle := _battle([_mon(&"groudon", &"red_orb"), _mon(&"plainmon")], [_mon(&"plainmon")])
	var groudon: WgBattler = battle.sides[0][0]
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_int(groudon.form).is_equal(1)
	assert_str(String(groudon.ability)).is_equal("desolate_land")
	var events := battle.choose(WgBattleChoice.switch_to(0))
	events.append_array(battle.play_turn())
	assert_object(battle.active(0)).is_same(groudon)
	assert_bool(_told(events).has("wg.battle.primal_reversion")).is_false()
	assert_int(groudon.form).is_equal(1)


func test_a_fainted_primal_takes_its_own_form_and_ability_back_as_it_leaves() -> void:
	var battle := _battle([_mon(&"groudon", &"red_orb")], [_mon(&"plainmon")])
	var own: WgBattler = battle.sides[0][0]
	BattleForms.left_field(own)
	assert_int(own.form).is_equal(1)
	own.hp = 0
	BattleForms.left_field(own)
	assert_int(own.form).is_equal(0)
	assert_str(String(own.ability)).is_equal("drought")
	assert_str(String(own.own_ability)).is_equal("drought")
	assert_bool(BattleForms.is_primal(own)).is_false()
