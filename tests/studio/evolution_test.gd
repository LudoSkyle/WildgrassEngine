extends GdUnitTestSuite

# Studio's evolutions (feature 29): its conditions named as the engine's,
# its party config, its named checks as the reference's.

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
		["env", 389.0]: {"type": &"tile", "data": &"system_tag", "value": "grass"},
		["env", 3.0]: {"type": &"tile", "data": &"system_tag", "value": "3"},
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


func test_studio_s_checks_the_engine_s_conditions_state_are_read_as_them() -> void:
	var night_full_moon := [
		{"type": &"moment", "value": "night"}, {"type": &"moon", "value": "full_moon"}
	]
	var rows := {
		"elv_sirfetchd": [{"type": &"critical_hits", "value": 3}],
		"elv_annihilape": [{"type": &"move_hits", "value": 20, "move": &"rage_fist"}],
		"elv_kingambit":
		[{"type": &"knocked_out", "value": 3, "species": &"bisharp", "item": &"leader_s_crest"}],
		"elv_basculin": [{"type": &"recoil", "value": 294}],
		"elv_1000steps": [{"type": &"steps", "value": 1000}],
		"elv_gimmighoul": [{"type": &"items", "value": 999, "item": &"gimmighoul_coin"}],
		"elv_ursaring": night_full_moon,
		"elv_ursaluna": night_full_moon,
		"elv_kicklee": [{"type": &"check", "value": "elv_kicklee"}],
	}
	for check: String in rows:
		(
			assert_array(StudioSpecies.evolution_conditions("func", check))
			. override_failure_message(check)
			. is_equal(rows[check])
		)
	assert_array(StudioSpecies.evolution_conditions("minLevel", 20.0)).is_equal(
		[{"type": &"min_level", "value": 20}]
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
