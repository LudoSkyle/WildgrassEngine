extends "res://tests/support/ability_suite.gd"

# The later games' abilities changing their holder's form or types: Mimicry,
# Hunger Switch, Ice Face, Gulp Missile, Zero to Hero.

const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")


## A species of `forms` forms, the last one's Attack higher.
func _species(id: StringName, forms: int) -> void:
	var made := WgSpecies.new()
	made.id = id
	made.name = String(id).capitalize()
	for index in forms:
		var form := WgSpeciesForm.new()
		form.form = index
		form.types.assign([&"water"])
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 100
		form.base_stats[&"attack"] = 100 + 50 * index
		form.female_rate = -1.0
		made.forms.append(form)
	_world.species.register(made)


## A battle, the player's first of `species` with `ability`, a second behind.
func _formed(
	species: StringName, ability: StringName, moves: Array = [&"splash"], foe: WgPokemon = null
) -> WgBattle:
	_species(species, 3)
	return _battle([_mon(ability, moves, species), _mon()], [foe if foe != null else _mon()])


func _types(battler: WgBattler) -> Array[String]:
	var found: Array[String] = []
	for type in battler.types:
		found.append(String(type))
	return found


## Swaps the player's one out for its second, then back.
static func _out(battle: WgBattle, to: int) -> Array[String]:
	battle.choose(WgBattleChoice.switch_to(to))
	return _told(battle.play_turn())


func test_mimicry_takes_the_terrain_s_type_and_gives_it_back() -> void:
	var battle := _battle([_mon(&"mimicry")], [_mon()])
	var own := battle.active(0)
	for terrain: StringName in [
		&"electric_terrain", &"grassy_terrain", &"misty_terrain", &"psychic_terrain"
	]:
		battle.events.clear()
		Terrain.start(battle, terrain, own)
		var type: String = {
			&"electric_terrain": "electric",
			&"grassy_terrain": "grass",
			&"misty_terrain": "fairy",
			&"psychic_terrain": "psychic"
		}[terrain]
		assert_array(_types(own)).is_equal([type])
		assert_array(_told(battle.events)).contains(["ability 0 mimicry", "wg.battle.mimicry"])
	battle.events.clear()
	(battle.terrain as Terrain).end(battle)
	assert_array(_types(own)).is_equal(["normal"])
	assert_array(_told(battle.events)).contains(["ability 0 mimicry", "wg.battle.mimicry.ended"])


func test_mimicry_as_it_comes_in_and_nothing_without_a_terrain() -> void:
	var battle := _battle([_mon(), _mon(&"mimicry")], [_mon()])
	Terrain.start(battle, &"grassy_terrain", battle.active(1))
	assert_array(_out(battle, 1)).contains(["wg.battle.mimicry"])
	assert_array(_types(battle.active(0))).is_equal(["grass"])
	battle.active(0).set_types([&"water"] as Array[StringName])
	assert_array(_out(battle, 0)).not_contains(["ability 0 mimicry"])
	(battle.terrain as Terrain).end(battle)
	assert_array(_out(battle, 1)).not_contains(["wg.battle.mimicry", "wg.battle.mimicry.ended"])
	assert_array(_types(battle.active(0))).is_equal(["normal"])


func test_mimicry_follows_the_terrain_as_it_rotates_in() -> void:
	var setup := WgBattleSetup.wild([_mon(&"mimicry"), _mon(), _mon()], [_mon(), _mon(), _mon()])
	setup.kind = &"trainer"
	setup.rotation = true
	var battle := _world.battles.create(setup)
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	var away := WgBattleChoice.use(0)
	away.rotate = &"left"
	battle.choose(away)
	battle.play_turn()
	assert_bool(own.on_field()).is_false()
	Terrain.start(battle, &"misty_terrain", battle.active(0))
	assert_array(_types(own)).is_equal(["normal"])
	var back := WgBattleChoice.use(0)
	back.rotate = &"right"
	battle.choose(back)
	battle.play_turn()
	assert_object(battle.active(0)).is_same(own)
	assert_array(_types(own)).is_equal(["fairy"])


func test_mimicry_keeps_a_type_added_but_the_terrain_s_own() -> void:
	var battle := _battle([_mon(&"mimicry")], [_mon()])
	var own := battle.active(0)
	own.add_type(&"grass")
	Terrain.start(battle, &"electric_terrain", own)
	assert_array(_types(own)).is_equal(["electric", "grass"])
	Terrain.start(battle, &"grassy_terrain", own)
	assert_array(_types(own)).is_equal(["grass"])
	assert_str(own.added_type).is_empty()


func test_mimicry_says_nothing_when_it_has_that_type_already() -> void:
	var battle := _battle([_mon(&"mimicry", [&"splash"], &"leafmon")], [_mon()])
	var own := battle.active(0)
	own.set_types([&"grass"] as Array[StringName])
	battle.events.clear()
	Terrain.start(battle, &"grassy_terrain", own)
	assert_array(_told(battle.events)).not_contains(["ability 0 mimicry"])
	Terrain.start(battle, &"misty_terrain", own)
	own.set_types([&"grass"] as Array[StringName])
	own.add_type(&"ghost")
	battle.events.clear()
	Terrain.start(battle, &"grassy_terrain", own)
	assert_array(_told(battle.events)).not_contains(["ability 0 mimicry"])


func test_hunger_switch_changes_form_each_turn_and_leaves_as_it_came() -> void:
	var battle := _formed(&"morpeko", &"hunger_switch")
	var own := battle.active(0)
	assert_array(_turn(battle)).not_contains(["ability 0 hunger_switch"])
	assert_int(own.form).is_equal(1)
	_turn(battle)
	assert_int(own.form).is_equal(0)
	_turn(battle)
	_out(battle, 1)
	assert_int(own.form).is_equal(0)


func test_hunger_switch_does_nothing_to_one_transformed_or_of_one_form() -> void:
	var alone := _battle([_mon(&"hunger_switch")], [_mon()])
	_turn(alone)
	assert_int(alone.active(0).form).is_equal(0)
	_species(&"morpeko", 2)
	var battle := _battle(
		[_mon(&"", [&"splash"], &"schoolmon")], [_mon(&"hunger_switch", [&"splash"], &"morpeko")]
	)
	var own := battle.active(0)
	own.transform_into(battle.active(1))
	_turn(battle)
	assert_int(own.look_form()).is_equal(0)
	assert_int(battle.active(1).form).is_equal(1)


func test_ice_face_keeps_a_physical_blow_off_once() -> void:
	var foe := _mon(&"", [&"tackle"])
	var battle := _formed(&"eiscue", &"ice_face", [&"splash"], foe)
	var own := battle.active(0)
	assert_array(_turn(battle)).contains(["ability 0 ice_face"])
	assert_int(own.hp).is_equal(own.max_hp)
	assert_int(own.form).is_equal(1)
	assert_array(_turn(battle)).not_contains(["ability 0 ice_face"])
	assert_int(own.hp).is_less(own.max_hp)
	assert_int(own.form).is_equal(1)


func test_ice_face_lets_a_special_or_a_mold_breaker_s_blow_through() -> void:
	for foe: WgPokemon in [_mon(&"", [&"water_gun"]), _mon(&"mold_breaker", [&"tackle"])]:
		var battle := _formed(&"eiscue", &"ice_face", [&"splash"], foe)
		_turn(battle)
		assert_int(battle.active(0).hp).is_less(battle.active(0).max_hp)
		assert_int(battle.active(0).form).is_equal(0)


func test_ice_face_comes_back_with_hail_or_snow() -> void:
	var battle := _formed(&"eiscue", &"ice_face")
	var own := battle.active(0)
	for weather: StringName in [&"hail", &"snow", &"rain"]:
		own.change_form(1)
		battle.events.clear()
		Weather.start(battle, weather, own)
		assert_int(own.form).is_equal(1 if weather == &"rain" else 0)
		assert_int(_told(battle.events).count("ability 0 ice_face")).is_equal(own.form ^ 1)
	own.change_form(0)
	battle.events.clear()
	Weather.start(battle, &"snow", own)
	assert_array(_told(battle.events)).not_contains(["ability 0 ice_face"])


func test_ice_face_stays_broken_out_of_the_field_till_it_comes_in_the_snow() -> void:
	var battle := _formed(&"eiscue", &"ice_face")
	var own := battle.active(0)
	own.change_form(1)
	_out(battle, 1)
	assert_int(own.form).is_equal(1)
	_out(battle, 0)
	assert_int(own.form).is_equal(1)
	_out(battle, 1)
	Weather.start(battle, &"snow", battle.active(1))
	assert_int(own.form).is_equal(1)
	assert_array(_out(battle, 0)).contains(["ability 0 ice_face"])
	assert_int(own.form).is_equal(0)


func test_ice_face_is_whole_again_once_fainted() -> void:
	var battle := _formed(&"eiscue", &"ice_face", [&"splash"], _mon(&"", [&"tackle"]))
	var own := battle.active(0)
	own.change_form(1)
	own.hp = 1
	_turn(battle)
	assert_bool(own.is_alive()).is_false()
	assert_int(own.form).is_equal(0)


## A Cramorant having just dealt `move`, at `hp` percent.
func _caught(move: StringName, hp := 100, foe: WgPokemon = null) -> WgBattle:
	_world._move(&"surf", &"water", WgMove.Category.SPECIAL, 90)
	_world._move(&"dive", &"water", WgMove.Category.PHYSICAL, 80)
	var battle := _formed(&"cramorant", &"gulp_missile", [&"surf"], foe)
	var own := battle.active(0)
	@warning_ignore("integer_division")
	own.hp = own.max_hp * hp / 100
	BattleFormulas.after_blow(battle, own, _world.moves.find(move), battle.active(1), 10)
	return battle


func test_gulp_missile_catches_a_prey_by_its_hp_with_surf_or_dive_alone() -> void:
	assert_int(_caught(&"surf").active(0).form).is_equal(1)
	assert_int(_caught(&"dive").active(0).form).is_equal(1)
	assert_int(_caught(&"surf", 51).active(0).form).is_equal(1)
	assert_int(_caught(&"surf", 49).active(0).form).is_equal(2)
	var half := _caught(&"water_gun")
	half.active(0).max_hp = 100
	half.active(0).hp = 50
	var surf := _world.moves.find(&"surf")
	BattleFormulas.after_blow(half, half.active(0), surf, half.active(1), 10)
	assert_int(half.active(0).form).is_equal(2)
	assert_int(_caught(&"water_gun").active(0).form).is_equal(0)
	var battle := _caught(&"surf")
	assert_array(_told(battle.events)).not_contains(["ability 0 gulp_missile"])


func test_gulp_missile_spits_its_prey_at_who_hits_it() -> void:
	for hp: int in [100, 40]:
		var battle := _caught(&"surf", hp)
		var foe := battle.active(1)
		foe.hp = foe.max_hp
		var tackle := _world.moves.find(&"tackle")
		BattleFormulas.after_blow(battle, foe, tackle, battle.active(0), 10)
		assert_array(_told(battle.events)).contains(["ability 0 gulp_missile"])
		@warning_ignore("integer_division")
		assert_int(foe.hp).is_equal(foe.max_hp - foe.max_hp / 4)
		assert_int(foe.stages[&"defense"]).is_equal(-1 if hp == 100 else 0)
		assert_str(foe.status).is_equal("" if hp == 100 else "paralysis")
		assert_int(battle.active(0).form).is_equal(0)


func test_gulp_missile_spits_even_knocked_out_and_magic_guard_loses_no_hp() -> void:
	var battle := _caught(&"surf", 100, _mon(&"magic_guard"))
	var foe := battle.active(1)
	var own := battle.active(0)
	own.hp = 0
	foe.hp = foe.max_hp
	BattleFormulas.after_blow(battle, foe, _world.moves.find(&"tackle"), own, 10)
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_int(foe.stages[&"defense"]).is_equal(-1)
	assert_int(own.form).is_equal(0)


func test_gulp_missile_catches_nothing_transformed_or_fainted() -> void:
	var battle := _caught(&"water_gun")
	var own := battle.active(0)
	own.hp = 0
	BattleFormulas.after_blow(battle, own, _world.moves.find(&"surf"), battle.active(1), 10)
	assert_int(own.form).is_equal(0)
	own.hp = own.max_hp
	own.transform_into(battle.active(1))
	own.ability = &"gulp_missile"
	BattleFormulas.after_blow(battle, own, _world.moves.find(&"surf"), battle.active(1), 10)
	assert_int(own.look_form()).is_equal(0)


func test_gulp_missile_loses_its_prey_as_it_leaves() -> void:
	var battle := _caught(&"surf")
	var own := battle.active(0)
	_out(battle, 1)
	assert_int(own.form).is_equal(0)


func test_zero_to_hero_changes_as_it_leaves_and_says_so_once_back() -> void:
	var battle := _formed(&"palafin", &"zero_to_hero")
	var own := battle.active(0)
	var attack := own.basis(&"attack")
	assert_array(_out(battle, 1)).not_contains(["ability 0 zero_to_hero"])
	assert_int(own.form).is_equal(1)
	assert_int(own.basis(&"attack")).is_greater(attack)
	assert_array(_out(battle, 0)).contains(["ability 0 zero_to_hero", "wg.battle.zero_to_hero"])
	_out(battle, 1)
	assert_int(own.form).is_equal(1)
	assert_array(_out(battle, 0)).not_contains(["ability 0 zero_to_hero"])


func test_zero_to_hero_does_nothing_to_one_fainted_or_of_one_form() -> void:
	var battle := _formed(&"palafin", &"zero_to_hero")
	var own := battle.active(0)
	battle.hurt(own, own.hp)
	_turn(battle)
	battle.replace(1)
	assert_int(own.form).is_equal(0)
	var alone := _battle([_mon(&"zero_to_hero"), _mon()], [_mon()])
	_out(alone, 1)
	assert_int(alone.sides[0][0].form).is_equal(0)
	assert_array(_out(alone, 0)).not_contains(["ability 0 zero_to_hero"])


func test_an_ability_shield_keeps_the_later_abilities_from_a_mold_breaker() -> void:
	var item := WgItem.new()
	item.id = &"ability_shield"
	_world.items.register(item)
	_species(&"eiscue", 2)
	var lowering := [{"stat": &"attack", "stages": -1}]
	_world._move(
		&"dull",
		&"normal",
		WgMove.Category.STATUS,
		0,
		{"accuracy": 0, "effect": &"stat", "stat_changes": lowering}
	)
	_world._move(&"gust", &"normal", WgMove.Category.SPECIAL, 40, {"flags": [&"wind"]})
	_world._move(&"shade", &"ghost", WgMove.Category.SPECIAL, 40)
	for pair: Array in [
		[&"good_as_gold", &"dull"],
		[&"mirror_armor", &"dull"],
		[&"wind_rider", &"gust"],
		[&"purifying_salt", &"shade"],
		[&"ice_face", &"tackle"]
	]:
		var broken := _outcome(pair[0], pair[1], &"mold_breaker", &"")
		var kept := _outcome(pair[0], pair[1], &"mold_breaker", &"ability_shield")
		assert_array(kept).is_equal(_outcome(pair[0], pair[1], &"", &""))
		assert_array(kept).is_not_equal(broken)


## The foe of `ability` hit by `move`: its HP, its Attack's stage, its form,
## then the attacker's Attack's stage.
func _outcome(ability: StringName, move: StringName, own: StringName, item: StringName) -> Array:
	var foe := _mon(ability, [&"splash"], &"eiscue")
	foe.held_item = item
	var battle := _battle([_mon(own, [move])], [foe])
	_turn(battle)
	var hit := battle.active(1)
	return [hit.hp, hit.stages[&"attack"], hit.form, battle.active(0).stages[&"attack"]]
