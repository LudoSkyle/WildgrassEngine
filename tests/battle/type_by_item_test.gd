extends GdUnitTestSuite

# The type from the held item or the user (design 41, batch 8): Judgment,
# Multi-Attack, Revelation Dance, Natural Gift, Techno Blast, Multitype,
# RKS System.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# Arceus' and Silvally's kind: a Normal form 0, then one by type.
	for id: StringName in [&"platemon", &"genesect"]:
		var made := WgSpecies.new()
		made.id = id
		made.name = String(id).capitalize()
		var types: Array = (
			[[&"normal"], [&"grass", &"fire"], [&"fire"], [&"water"], [&"fire", &"flying"]]
			if id == &"platemon"
			else [[&"bug", &"steel"]]
		)
		for at in types.size():
			var form := WgSpeciesForm.new()
			form.form = at
			form.types.assign(types[at])
			for stat in WgPokemon.STATS:
				form.base_stats[stat] = 100 + at
			form.female_rate = -1.0
			made.forms.append(form)
		_world.species.register(made)
	for made: Array in [
		[&"razz_berry", {"berry": {"natural_gift_type": "water", "natural_gift_power": 80}}],
		[&"bare_berry", {"berry": {}}],
		[&"pecha_berry", {"berry": {"natural_gift_type": "grass"}}],
		[&"flame_plate", {}],
		[&"fire_memory", {}],
		[&"douse_drive", {}],
	]:
		var item := WgItem.new()
		item.id = made[0]
		item.name = String(made[0]).capitalize()
		item.data = made[1]
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit: the player's `species` holding
## `item`, of `ability`, knowing `known`, against a `foe` knowing Splash.
func _battle(
	known: Array, item := &"", species := &"plainmon", foe := &"leafmon", ability := &""
) -> WgBattle:
	var battle := _world.battle(
		[_world.make(species, known, 50, {"held_item": item, "ability": ability})],
		[_world.make(foe, [&"splash"], 50)]
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## The move the player's Pokémon plays as it uses `id`.
func _played(battle: WgBattle, id: StringName) -> WgMove:
	var targets: Array[WgBattler] = [battle.sides[1][0]]
	return BattleField.played(
		battle, battle.procedures.procedure_for(_move(id)), battle.sides[0][0], _move(id), targets
	)


## A turn, the player's move in slot `slot` chosen: its events' keys.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return World.keys(events)


# --- Judgment, Multi-Attack -----------------------------------------------------


func test_judgment_takes_its_plate_s_type_and_multi_attack_its_memory_s() -> void:
	var found := []
	for made: Array in [
		[&"judgment", &"flame_plate"],
		[&"judgment", &"fire_memory"],
		[&"judgment", &""],
		[&"multi_attack", &"fire_memory"],
		[&"multi_attack", &"flame_plate"],
	]:
		found.append(_played(_battle([made[0]], made[1]), made[0]).type)
	assert_array(found).is_equal([&"fire", &"normal", &"normal", &"fire", &"normal"])
	assert_str(String(_move(&"judgment").type)).is_equal("normal")


func test_judgment_hits_as_its_plate_s_type() -> void:
	var battle := _battle([&"judgment"], &"flame_plate")
	assert_array(_turn(battle)).contains(["wg.battle.super_effective.wild"])


func test_judgment_reads_the_plate_held_under_klutz_and_no_effect_changes_its_type() -> void:
	var battle := _battle([&"judgment"], &"flame_plate", &"plainmon", &"leafmon", &"klutz")
	assert_str(String(_played(battle, &"judgment").type)).is_equal("fire")
	_move(&"judgment").flags.append(&"sound")
	battle = _battle([&"judgment"], &"flame_plate", &"plainmon", &"leafmon", &"liquid_voice")
	assert_str(String(_played(battle, &"judgment").type)).is_equal("fire")


# --- Revelation Dance -----------------------------------------------------------


func test_revelation_dance_takes_its_user_s_first_type_or_its_own_with_none() -> void:
	var found := []
	for species: StringName in [&"flamon", &"crowmon", &"bushmon"]:
		found.append(
			_played(_battle([&"revelation_dance"], &"", species), &"revelation_dance").type
		)
	var battle := _battle([&"revelation_dance"])
	var own: WgBattler = battle.sides[0][0]
	own.types.clear()
	found.append(_played(battle, &"revelation_dance").type)
	own.types.assign([&""])
	found.append(_played(battle, &"revelation_dance").type)
	assert_array(found).is_equal([&"fire", &"normal", &"grass", &"normal", &"normal"])


func test_revelation_dance_s_type_no_effect_changes() -> void:
	_move(&"revelation_dance").flags.append(&"sound")
	var battle := _battle([&"revelation_dance"], &"", &"flamon", &"leafmon", &"liquid_voice")
	assert_str(String(_played(battle, &"revelation_dance").type)).is_equal("fire")


# --- Natural Gift ---------------------------------------------------------------


func test_natural_gift_fails_holding_no_berry() -> void:
	for item: StringName in [&"", &"flame_plate"]:
		var battle := _battle([&"natural_gift"], item, &"plainmon", &"flamon")
		var keys := _turn(battle)
		assert_array(keys).contains(["wg.battle.used", "wg.battle.failed"])
		assert_int(battle.sides[1][0].hp).is_equal(battle.sides[1][0].max_hp)


func test_natural_gift_hits_with_its_berry_s_type_and_power_then_uses_it_up() -> void:
	var battle := _battle([&"natural_gift"], &"razz_berry", &"plainmon", &"flamon")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var procedure := battle.procedures.procedure_for(_move(&"natural_gift"))
	assert_int(procedure.power_of(battle, own, foe, _move(&"natural_gift"))).is_equal(80)
	assert_str(String(_played(battle, &"natural_gift").type)).is_equal("water")
	assert_array(_turn(battle)).contains(["wg.battle.super_effective.wild"])
	assert_str(String(own.held_item)).is_empty()
	assert_str(String(own.kept_item)).is_empty()


func test_natural_gift_s_type_no_effect_changes_and_its_added_effect_follows() -> void:
	var gift := _move(&"natural_gift")
	gift.flags.append(&"sound")
	gift.stat_changes.assign([{"stat": &"defense", "stages": -1}])
	var battle := _battle(
		[&"natural_gift"], &"pecha_berry", &"plainmon", &"flamon", &"liquid_voice"
	)
	assert_str(String(_played(battle, &"natural_gift").type)).is_equal("grass")
	_move(&"natural_gift").flags.clear()
	_turn(battle)
	assert_int(battle.sides[1][0].stages[&"defense"]).is_equal(-1)


func test_natural_gift_with_a_berry_of_no_gift_keeps_the_move_s_type_and_power() -> void:
	var battle := _battle([&"natural_gift"], &"bare_berry")
	var own: WgBattler = battle.sides[0][0]
	var procedure := battle.procedures.procedure_for(_move(&"natural_gift"))
	(
		assert_int(procedure.power_of(battle, own, battle.sides[1][0], _move(&"natural_gift")))
		. is_equal(0)
	)
	assert_str(String(_played(battle, &"natural_gift").type)).is_equal("normal")


func test_natural_gift_missing_keeps_its_berry_and_klutz_does_not_stop_it() -> void:
	var battle := _battle([&"natural_gift"], &"razz_berry", &"plainmon", &"flamon")
	_move(&"natural_gift").accuracy = 1
	battle.sides[1][0].stages[&"evasion"] = 6
	_turn(battle)
	assert_str(String(battle.sides[0][0].held_item)).is_equal("razz_berry")
	_move(&"natural_gift").accuracy = 100
	battle = _battle([&"natural_gift"], &"razz_berry", &"plainmon", &"flamon", &"klutz")
	assert_array(_turn(battle)).contains(["wg.battle.super_effective.wild"])


# --- Techno Blast ---------------------------------------------------------------


func test_techno_blast_fails_but_from_genesect() -> void:
	var battle := _battle([&"techno_blast"], &"douse_drive")
	assert_array(_turn(battle)).contains(["wg.battle.used", "wg.battle.failed"])
	assert_int(battle.sides[1][0].hp).is_equal(battle.sides[1][0].max_hp)


func test_techno_blast_takes_its_drive_s_type_while_the_drive_works() -> void:
	var found := []
	for made: Array in [[&"douse_drive", &""], [&"", &""], [&"douse_drive", &"klutz"]]:
		var battle := _battle([&"techno_blast"], made[0], &"genesect", &"flamon", made[1])
		found.append(_played(battle, &"techno_blast").type)
	assert_array(found).is_equal([&"water", &"normal", &"normal"])
	var battle := _battle([&"techno_blast"], &"douse_drive", &"genesect", &"flamon")
	assert_array(_turn(battle)).contains(["wg.battle.super_effective.wild"])


# --- Multitype, RKS System ------------------------------------------------------


func test_multitype_and_rks_system_take_the_form_of_their_item_s_type_as_the_battle_starts(
) -> void:
	var found := []
	for made: Array in [
		[&"flame_plate", &"multitype"],
		[&"fire_memory", &"multitype"],
		[&"fire_memory", &"rks_system"],
		[&"flame_plate", &""],
		[&"", &"multitype"],
	]:
		var battle := _battle([&"splash"], made[0], &"platemon", &"leafmon", made[1])
		var own: WgBattler = battle.sides[0][0]
		found.append([own.form, own.types, own.pokemon.form])
	(
		assert_array(found)
		. is_equal(
			[
				[2, [&"fire"], 0],
				[0, [&"normal"], 0],
				[2, [&"fire"], 0],
				[0, [&"normal"], 0],
				[0, [&"normal"], 0],
			]
		)
	)


func test_multitype_takes_back_form_0_with_no_plate() -> void:
	var made := _world.make(&"platemon", [&"splash"], 50, {"ability": &"multitype"})
	made.form = 2
	var battle := _world.battle([made], [_world.make(&"leafmon", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	assert_int(own.form).is_equal(0)
	assert_array(own.types).is_equal([&"normal"])
	assert_int(made.form).is_equal(2)


func test_a_holder_of_multitype_or_rks_system_keeps_its_types() -> void:
	for ability: StringName in [&"multitype", &"rks_system"]:
		var battle := _world.battle(
			[_world.make(&"plainmon", [&"trick_or_treat"])],
			[_world.make(&"platemon", [&"splash"], 50, {"ability": ability})]
		)
		battle.start()
		var foe: WgBattler = battle.sides[1][0]
		assert_array(_turn(battle)).contains(["wg.battle.no_effect.wild"])
		assert_array(foe.types).is_equal([&"normal"])


func test_silvally_keeps_its_electric_memory() -> void:
	var held: Array = WgBattleConfig.new().held_by_species["silvally"]
	assert_array(held).contains(["electric_memory"])
	assert_array(held).not_contains(["electry_memory"])
