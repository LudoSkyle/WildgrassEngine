extends GdUnitTestSuite

# Evolving (feature 29): what a Pokémon evolves into, each condition and
# reason, the Everstone, form 0's evolutions, Studio's names and checks.

const World := preload("res://tests/support/walking_world.gd")
const StudioSpecies := preload("res://addons/wildgrass/studio/studio_species.gd")
const StudioData := preload("res://addons/wildgrass/studio/studio_data.gd")

const STUDIO_CHECKS := "res://addons/wildgrass/studio/studio_evolution_checks.gd"
const StudioChecks := preload(STUDIO_CHECKS)

var _world: World
var _made := 0


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	for id: StringName in [&"to", &"remoraid", &"dark_one"]:
		_species(id, [])
	_world.species.find(&"dark_one").forms[0].types.assign([&"dark"])
	for move_id: StringName in [&"tackle", &"charm"]:
		var move := WgMove.new()
		move.id = move_id
		move.type = &"fairy" if move_id == &"charm" else &"normal"
		move.pp = 20
		_world.moves.register(move)
	for at in 2:
		var nature := WgNature.new()
		nature.id = [&"hardy", &"modest"][at]
		nature.number = at
		_world.natures.register(nature)


func after_test() -> void:
	Input.action_release(&"ui_down")
	_world.root.free()
	_world.cleanup()


## A species `id` whose form 0 evolves as `evolutions` say (each a list of
## conditions, into `to`).
func _species(id: StringName, evolutions: Array) -> WgSpecies:
	var species := WgSpecies.new()
	species.id = id
	species.name = String(id).capitalize()
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 40,
			&"attack": 40,
			&"defense": 40,
			&"speed": 40,
			&"special_attack": 40,
			&"special_defense": 40
		}
	)
	form.abilities.assign([&"static"])
	form.female_rate = 50.0
	for conditions: Array in evolutions:
		form.evolutions.append({"species": &"to", "form": 0, "conditions": conditions})
	species.forms.append(form)
	_world.species.register(species)
	return species


## A Pokémon of a new species evolving into `to` under `conditions`, made
## as `options` say, in the party.
func _pokemon(conditions: Array, options := {}) -> WgPokemon:
	_made += 1
	var id := StringName("from_%d" % _made)
	_species(id, [conditions])
	var given := {"nature": &"hardy", "moves": [&"tackle"]}
	given.merge(options, true)
	var made := _world.pokemon.make(id, int(options.get("level", 10)), given)
	_world.party.add(made)
	return made


func _evolves(pokemon: WgPokemon, reason := &"level", given := &"") -> bool:
	return not _world.party.evolution_of(pokemon, reason, given).is_empty()


func test_each_condition_holds_only_as_it_says() -> void:
	var rows := [
		[
			"min_level",
			20,
			func(p: WgPokemon) -> void: p.set_level(20),
			func(p: WgPokemon) -> void: p.set_level(19)
		],
		[
			"max_level",
			20,
			func(p: WgPokemon) -> void: p.set_level(20),
			func(p: WgPokemon) -> void: p.set_level(21)
		],
		[
			"min_friendship",
			220,
			func(p: WgPokemon) -> void: p.friendship = 220,
			func(p: WgPokemon) -> void: p.friendship = 219
		],
		[
			"max_friendship",
			50,
			func(p: WgPokemon) -> void: p.friendship = 50,
			func(p: WgPokemon) -> void: p.friendship = 51
		],
		[
			"held_item",
			"metal_coat",
			func(p: WgPokemon) -> void: p.held_item = &"metal_coat",
			func(p: WgPokemon) -> void: p.held_item = &"potion"
		],
		[
			"knows",
			"charm",
			func(p: WgPokemon) -> void: p.learn(&"charm"),
			func(p: WgPokemon) -> void: p.forget(&"charm")
		],
		[
			"gender",
			"female",
			func(p: WgPokemon) -> void: p.gender = WgPokemon.Gender.FEMALE,
			func(p: WgPokemon) -> void: p.gender = WgPokemon.Gender.MALE
		],
		[
			"nature",
			1,
			func(p: WgPokemon) -> void: p.nature = 1,
			func(p: WgPokemon) -> void: p.nature = 0
		],
		[
			"weather",
			"rain",
			func(_p: WgPokemon) -> void: _world.weather.current = &"rain",
			func(_p: WgPokemon) -> void: _world.weather.current = &"none"
		],
		[
			"moment",
			"night",
			func(_p: WgPokemon) -> void: _world.daytime.forced_hour = 23.0,
			func(_p: WgPokemon) -> void: _world.daytime.forced_hour = 12.0
		],
		[
			"moment",
			["dawn", "day"],
			func(_p: WgPokemon) -> void: _world.daytime.forced_hour = 7.0,
			func(_p: WgPokemon) -> void: _world.daytime.forced_hour = 19.5
		],
		[
			"moment",
			["dawn", "day"],
			func(_p: WgPokemon) -> void: _world.daytime.forced_hour = 12.0,
			func(_p: WgPokemon) -> void: _world.daytime.forced_hour = 2.0
		],
		[
			"flag",
			"switch_7",
			func(_p: WgPokemon) -> void: _world.story.set_flag(&"switch_7"),
			func(_p: WgPokemon) -> void: _world.story.clear_flag(&"switch_7")
		],
		[
			"maps",
			[&"lake", 12],
			func(_p: WgPokemon) -> void: _world.maps.current_id = &"lake",
			func(_p: WgPokemon) -> void: _world.maps.current_id = &"town"
		],
		[
			"maps",
			[&"lake", 12],
			func(_p: WgPokemon) -> void: _world.maps.current_id = &"cave",
			func(_p: WgPokemon) -> void: _world.maps.current_id = &"town"
		],
	]
	(_world.config.get_config(&"map") as WgMapConfig).numbers[12] = &"cave"
	for row: Array in rows:
		var pokemon := _pokemon([{"type": StringName(row[0]), "value": row[1]}])
		(row[2] as Callable).call(pokemon)
		(
			assert_bool(_evolves(pokemon))
			. override_failure_message("%s %s held" % [row[0], row[1]])
			. is_true()
		)
		(row[3] as Callable).call(pokemon)
		(
			assert_bool(_evolves(pokemon))
			. override_failure_message("%s %s not held" % [row[0], row[1]])
			. is_false()
		)


func test_all_its_conditions_hold_and_the_first_that_does_wins() -> void:
	var pokemon := _pokemon(
		[{"type": &"min_level", "value": 20}, {"type": &"held_item", "value": "metal_coat"}],
		{"level": 25}
	)
	assert_bool(_evolves(pokemon)).is_false()
	pokemon.held_item = &"metal_coat"
	assert_bool(_evolves(pokemon)).is_true()
	var form := pokemon.form_data()
	form.evolutions.push_front(
		{"species": &"remoraid", "form": 0, "conditions": [{"type": &"min_level", "value": 30}]}
	)
	form.evolutions.append(
		{"species": &"dark_one", "form": 0, "conditions": [{"type": &"min_level", "value": 5}]}
	)
	assert_dict(_world.party.evolution_of(pokemon)).is_equal(form.evolutions[1])
	pokemon.set_level(30)
	assert_str(_world.party.evolution_of(pokemon)["species"]).is_equal("remoraid")


func test_a_stone_or_a_trade_evolves_only_for_its_reason() -> void:
	var stoned := _pokemon([{"type": &"stone", "value": "fire_stone"}])
	(
		assert_array(
			[
				_evolves(stoned),
				_evolves(stoned, &"stone", &"water_stone"),
				_evolves(stoned, &"stone", &"fire_stone"),
				_evolves(stoned, &"trade")
			]
		)
		. is_equal([false, false, true, false])
	)
	var traded := _pokemon(
		[{"type": &"trade", "value": true}, {"type": &"held_item", "value": "metal_coat"}],
		{"held_item": &"metal_coat"}
	)
	(
		assert_array(
			[
				_evolves(traded),
				_evolves(traded, &"trade"),
				_evolves(traded, &"stone", &"fire_stone")
			]
		)
		. is_equal([false, true, false])
	)
	var swapped := _pokemon([{"type": &"trade_with", "value": "shelmet"}])
	(
		assert_array(
			[
				_evolves(swapped, &"trade"),
				_evolves(swapped, &"trade_with", &"karrablast"),
				_evolves(swapped, &"trade_with", &"shelmet")
			]
		)
		. is_equal([false, false, true])
	)
	# One by level only is not for a stone, nor a trade.
	var grown := _pokemon([{"type": &"min_level", "value": 5}])
	(
		assert_array(
			[
				_evolves(grown),
				_evolves(grown, &"stone", &"fire_stone"),
				_evolves(grown, &"trade"),
				_evolves(grown, &"swim")
			]
		)
		. is_equal([true, false, false, false])
	)


func test_an_everstone_stops_every_evolution_and_an_egg_none() -> void:
	var stoned := _pokemon([{"type": &"stone", "value": "fire_stone"}], {"held_item": &"everstone"})
	var grown := _pokemon([{"type": &"min_level", "value": 5}], {"held_item": &"everstone"})
	assert_array([_evolves(stoned, &"stone", &"fire_stone"), _evolves(grown)]).is_equal(
		[false, false]
	)
	_world.party.config().everstone = ""
	assert_array([_evolves(stoned, &"stone", &"fire_stone"), _evolves(grown)]).is_equal(
		[true, true]
	)
	grown.steps_left = 100
	assert_bool(_evolves(grown)).is_false()


func test_a_form_without_evolutions_follows_form_zero_s_as_the_config_says() -> void:
	var pokemon := _pokemon([{"type": &"min_level", "value": 5}])
	var second := WgSpeciesForm.new()
	second.form = 1
	second.base_stats.assign(pokemon.form_data().base_stats)
	second.abilities.assign([&"static"])
	pokemon.species_data().forms.append(second)
	assert_bool(pokemon.set_form(1)).is_true()
	var config := _world.party.config()
	assert_bool(_evolves(pokemon)).is_true()
	config.evolutions_of = "own"
	assert_bool(_evolves(pokemon)).is_false()
	# Its own, unless always form 0's.
	second.evolutions.append(
		{"species": &"remoraid", "form": 0, "conditions": [{"type": &"min_level", "value": 50}]}
	)
	config.evolutions_of = "own_or_zero"
	assert_bool(_evolves(pokemon)).is_false()
	config.evolutions_of = "zero"
	assert_bool(_evolves(pokemon)).is_true()


func test_a_check_asks_the_config_s_script_then_the_hook_and_an_unknown_condition_is_false(
) -> void:
	var lee := _pokemon([{"type": &"check", "value": "elv_kicklee"}])
	var own := _pokemon([{"type": &"check", "value": "mine"}])
	var odd := _pokemon([{"type": &"swims", "value": 3}])
	assert_array([_evolves(lee), _evolves(own), _evolves(odd)]).is_equal([false, false, false])
	# Unanswered: logged once each.
	_evolves(odd)
	assert_array(_world.logged).is_equal(
		[
			(
				"WARN an evolution's condition "
				+ '{"type":"check","value":"elv_kicklee"} is not known: false'
			),
			(
				"WARN an evolution's condition "
				+ '{"type":"check","value":"mine"} is not known: false'
			),
			'WARN an evolution\'s condition {"type":"swims","value":3} is not known: false'
		]
	)
	_world.party.config().evolution_checks = STUDIO_CHECKS
	lee.ivs[&"attack"] = 31
	lee.ivs[&"defense"] = 0
	assert_bool(_evolves(lee)).is_true()
	var asked := []
	_world.hooks.add(
		&"evolution_check",
		&"test",
		func(read: Variant, pokemon: WgPokemon, condition: Dictionary) -> Variant:
			asked.append([pokemon, condition["type"]])
			return condition["value"] == "mine" if condition["type"] == &"check" else read
	)
	assert_array([_evolves(own), _evolves(odd)]).is_equal([true, false])
	assert_array(asked).is_equal([[own, &"check"], [odd, &"swims"]])
	_world.hooks.remove(&"evolution_check", &"test")
	_world.logged.clear()
	# Never outside battle, and known: nothing logged.
	assert_array([_evolves(_pokemon([{"type": &"mega", "value": "charizardite_x"}]))]).is_equal(
		[false]
	)
	assert_array(_world.logged).is_empty()


func test_studio_s_conditions_are_named_as_the_engine_s() -> void:
	var rows := {
		["minLevel", 16.0]: {"type": &"min_level", "value": 16},
		["minLoyalty", 220.0]: {"type": &"min_friendship", "value": 220},
		["skill3", "rollout"]: {"type": &"knows", "value": "rollout"},
		["itemHold", "metal_coat"]: {"type": &"held_item", "value": "metal_coat"},
		["gender", 2.0]: {"type": &"gender", "value": "female"},
		["dayNight", 0.0]: {"type": &"moment", "value": "night"},
		["dayNight", 1.0]: {"type": &"moment", "value": "dusk"},
		["dayNight", 2.0]: {"type": &"moment", "value": "dawn"},
		["dayNight", 3.0]: {"type": &"moment", "value": ["dawn", "day"]},
		["switch", 7.0]: {"type": &"flag", "value": "switch_7"},
		["maps", [-1.0]]: {"type": &"maps", "value": [-1]},
		["func", "elv_nymphali"]: {"type": &"check", "value": "elv_nymphali"},
		["gemme", "venusaurite"]: {"type": &"mega", "value": "venusaurite"},
		["tradeWith", "shelmet"]: {"type": &"trade_with", "value": "shelmet"},
		["env", 3.0]: {"type": &"env", "value": 3.0},
	}
	for row: Array in rows:
		(
			assert_dict(StudioSpecies.evolution_condition(row[0], row[1]))
			. override_failure_message(str(row))
			. is_equal(rows[row])
		)
	assert_str(StudioData.party_config({})["evolution_checks"]).is_equal(STUDIO_CHECKS)
	(
		assert_array(
			[
				StudioData.party_config({}).has("evolutions_of"),
				StudioData.party_config({"isUseForm0WhenNoEvolutionData": false})["evolutions_of"],
				StudioData.party_config({"isAlwaysUseForm0ForEvolution": true})["evolutions_of"]
			]
		)
		. is_equal([false, "own", "zero"])
	)


func test_studio_s_checks_as_the_reference_s() -> void:
	var checks := StudioChecks.new()
	var pokemon := _pokemon([])
	pokemon.ivs[&"attack"] = 31
	pokemon.ivs[&"defense"] = 31
	(
		assert_array(
			[
				checks.elv_kicklee(pokemon, null),
				checks.elv_tygnon(pokemon, null),
				checks.elv_kapoera(pokemon, null)
			]
		)
		. is_equal([false, false, true])
	)
	pokemon.ivs[&"defense"] = 0
	(
		assert_array(
			[
				checks.elv_kicklee(pokemon, null),
				checks.elv_tygnon(pokemon, null),
				checks.elv_kapoera(pokemon, null)
			]
		)
		. is_equal([true, false, false])
	)
	pokemon.code = 0x12340004
	assert_array([checks.elv_armulys(pokemon, null), checks.elv_blindalys(pokemon, null)]).is_equal(
		[true, false]
	)
	pokemon.code = 0x00010005
	assert_array([checks.elv_armulys(pokemon, null), checks.elv_blindalys(pokemon, null)]).is_equal(
		[false, true]
	)
	pokemon.code = 98
	(
		assert_array([checks.elv_99percent(pokemon, null), checks.elv_1percent(pokemon, null)])
		. is_equal([true, false])
	)
	pokemon.code = 0x10063
	(
		assert_array([checks.elv_99percent(pokemon, null), checks.elv_1percent(pokemon, null)])
		. is_equal([false, true])
	)
	var party := _world.party
	(
		assert_array(
			[
				checks.elv_demanta(pokemon, party),
				checks.elv_pandarbare(pokemon, party),
				checks.elv_nymphali(pokemon, party)
			]
		)
		. is_equal([false, false, false])
	)
	party.add(_world.pokemon.make(&"remoraid", 5))
	# An egg is no Dark Pokémon yet.
	var egg := _world.pokemon.make(&"dark_one", 5)
	egg.steps_left = 10
	party.add(egg)
	assert_bool(checks.elv_pandarbare(pokemon, party)).is_false()
	party.add(_world.pokemon.make(&"dark_one", 5))
	pokemon.learn(&"charm")
	(
		assert_array(
			[
				checks.elv_demanta(pokemon, party),
				checks.elv_pandarbare(pokemon, party),
				checks.elv_nymphali(pokemon, party)
			]
		)
		. is_equal([true, true, true])
	)
	assert_bool(checks.elv_sepiatroce(pokemon, party)).is_false()
	Input.action_press(&"ui_down")
	assert_bool(checks.elv_sepiatroce(pokemon, party)).is_true()
	(
		assert_array(
			[
				checks.elv_toxtricity_amped(pokemon, party),
				checks.elv_toxtricity_low_key(pokemon, party)
			]
		)
		. is_equal([true, false])
	)
	pokemon.nature = 1
	(
		assert_array(
			[
				checks.elv_toxtricity_amped(pokemon, party),
				checks.elv_toxtricity_low_key(pokemon, party)
			]
		)
		. is_equal([false, true])
	)


## Nincada, Ninjask, Shedinja: their abilities, Ninjask's moves at 20 and
## by evolving.
func _bugs() -> void:
	for row: Array in [
		[&"nincada", [&"compound_eyes", &"run_away"]],
		[&"ninjask", [&"speed_boost", &"infiltrator"]],
		[&"shedinja", [&"wonder_guard", &"wonder_guard"]]
	]:
		var species := _species(row[0], [])
		species.forms[0].abilities.assign(row[1])
		var hp := {&"nincada": 31, &"ninjask": 61, &"shedinja": 1}
		species.forms[0].base_stats[&"hp"] = hp[row[0]]
	var ninjask := _world.species.find(&"ninjask").forms[0]
	ninjask.moves.assign(
		[
			{"move": &"screech", "how": &"level", "level": 20},
			{"move": &"tackle", "how": &"level", "level": 20},
			{"move": &"slash", "how": &"level", "level": 21},
			{"move": &"fury_cutter", "how": &"evolution", "level": 0}
		]
	)
	var ball := WgItem.new()
	ball.id = &"poke_ball"
	ball.name = "Poké Ball"
	_world.items.register(ball)
	for move_id: StringName in [&"screech", &"slash", &"fury_cutter"]:
		var move := WgMove.new()
		move.id = move_id
		move.name = String(move_id).capitalize()
		move.pp = 15
		_world.moves.register(move)


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Runs `evolve`, reading every message as it comes; `[evolved, said]`.
func _evolve(pokemon: WgPokemon, evolution: Dictionary, forced := false) -> Array:
	var run := [null]
	var said: Array[String] = []
	var evolving := func() -> void: run[0] = await _world.party.evolve(pokemon, evolution, forced)
	evolving.call()
	for _frame in 600:
		if run[0] != null:
			break
		await await_idle_frame()
		var box := _world.dialogue.box
		if box != null and _world.dialogue.is_open() and box.state != WgMessageBox.State.IDLE:
			box.set_process(false)
			box.advance(10.0)
			if box.state in [WgMessageBox.State.WRITTEN, WgMessageBox.State.PAGE_WRITTEN]:
				said.append(box.shown_text())
				_press("ui_accept")
	return [run[0], said]


func test_evolving_changes_its_species_and_ability_by_index_keeps_the_hp_lost_and_teaches() -> void:
	_bugs()
	var nincada := _world.pokemon.make(&"nincada", 20, {"nature": &"hardy", "moves": [&"tackle"]})
	nincada.ability_index = 1
	_world.party.add(nincada)
	nincada.set_hp(nincada.max_hp() - 5)
	(
		assert_array(
			await _evolve(
				nincada,
				{
					"species": &"ninjask",
					"form": 3,
					"conditions": [{"type": &"min_level", "value": 20}]
				}
			)
		)
		. is_equal([true, ["Ninjask learned Screech!", "Ninjask learned Fury Cutter!"]])
	)
	assert_array([nincada.species, nincada.form, nincada.ability, nincada.hp]).is_equal(
		[&"ninjask", 0, &"infiltrator", nincada.max_hp() - 5]
	)
	(
		assert_array(nincada.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tackle", &"screech", &"fury_cutter"])
	)
	assert_bool(_world.pokedex.is_caught(&"ninjask", 0)).is_true()
	# Nothing left behind: no Poké Ball.
	assert_int(_world.party.size()).is_equal(1)
	# A fainted one stays so; an unknown species leaves it as it is.
	var other := _world.pokemon.make(
		&"nincada", 20, {"nature": &"hardy", "moves": [&"tackle", &"screech", &"fury_cutter"]}
	)
	other.set_hp(0)
	_world.party.add(other)
	(
		assert_array(await _evolve(other, {"species": &"ninjask", "form": 0, "conditions": []}))
		. is_equal([true, []])
	)
	assert_array([other.species, other.hp]).is_equal([&"ninjask", 0])
	(
		assert_array(await _evolve(other, {"species": &"missingno", "form": 0, "conditions": []}))
		. is_equal([false, []])
	)
	assert_str(other.species).is_equal("ninjask")


func test_only_the_held_item_that_made_it_evolve_is_given_up() -> void:
	var traded := _pokemon(
		[{"type": &"trade", "value": true}, {"type": &"held_item", "value": "metal_coat"}],
		{"held_item": &"metal_coat"}
	)
	var grown := _pokemon([{"type": &"min_level", "value": 5}], {"held_item": &"metal_coat"})
	grown.form_data().evolutions.push_front(
		{
			"species": &"remoraid",
			"form": 0,
			"conditions":
			[{"type": &"trade", "value": true}, {"type": &"held_item", "value": "metal_coat"}]
		}
	)
	var by_level := _world.party.evolution_of(grown)
	assert_str(by_level["species"]).is_equal("to")
	await _evolve(grown, by_level)
	await _evolve(traded, _world.party.evolution_of(traded, &"trade"))
	assert_array([grown.held_item, traded.held_item, traded.species]).is_equal(
		[&"metal_coat", &"", &"to"]
	)
	# Another item held than the one named: kept.
	var odd := _pokemon([], {"held_item": &"potion"})
	await _evolve(
		odd,
		{"species": &"to", "form": 0, "conditions": [{"type": &"held_item", "value": "metal_coat"}]}
	)
	assert_array([odd.species, odd.held_item]).is_equal([&"to", &"potion"])


func test_ninjask_leaves_a_shedinja_behind_with_a_place_and_a_poke_ball() -> void:
	_bugs()
	var nincada := _world.pokemon.make(
		&"nincada",
		20,
		{
			"nature": &"modest",
			"moves": [&"tackle", &"screech", &"fury_cutter"],
			"held_item": &"potion"
		}
	)
	nincada.nickname = "Buzz"
	nincada.ability_index = 0
	nincada.ball = &"great_ball"
	nincada.ribbons.append(&"effort")
	nincada.title_ribbon = &"effort"
	_world.party.add(nincada)
	nincada.set_hp(nincada.max_hp() - 10)
	_world.bag.add(&"poke_ball", 2)
	await _evolve(nincada, {"species": &"ninjask", "form": 0, "conditions": []})
	var shed := _world.party.at(1)
	assert_object(shed).is_not_null()
	(
		assert_array(
			[
				shed.species,
				shed.nickname,
				shed.held_item,
				shed.ball,
				shed.level,
				shed.nature,
				shed.code,
				shed.ivs,
				shed.ability,
				shed.hp,
				shed.ribbons.size(),
				shed.title_ribbon
			]
		)
		. is_equal(
			[
				&"shedinja",
				"",
				&"",
				&"poke_ball",
				20,
				nincada.nature,
				nincada.code,
				nincada.ivs,
				&"wonder_guard",
				shed.max_hp(),
				0,
				&""
			]
		)
	)
	(
		assert_array(shed.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tackle", &"screech", &"fury_cutter"])
	)
	(
		assert_array(
			[
				_world.bag.count(&"poke_ball"),
				_world.pokedex.is_caught(&"shedinja", 0),
				shed.maker != null
			]
		)
		. is_equal([1, true, true])
	)
	# None without a Poké Ball, none with no place.
	_world.bag.remove(&"poke_ball", 1)
	var second := _world.pokemon.make(
		&"nincada", 20, {"nature": &"hardy", "moves": [&"tackle", &"screech", &"fury_cutter"]}
	)
	_world.party.add(second)
	await _evolve(second, {"species": &"ninjask", "form": 0, "conditions": []})
	assert_int(_world.party.size()).is_equal(3)
	_world.bag.add(&"poke_ball", 1)
	for _at in 3:
		_world.party.add(_world.pokemon.make(&"nincada", 5))
	await _evolve(second, {"species": &"ninjask", "form": 0, "conditions": []})
	assert_array([_world.party.size(), _world.bag.count(&"poke_ball")]).is_equal([6, 1])
