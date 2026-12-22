extends GdUnitTestSuite

# The forms a held item gives out of battle (held items, batch 5; the
# bilan's batch 5): Giratina, Genesect, Arceus, Silvally, Zacian, Zamazenta,
# Ogerpon (`follow_item()` of `WgPokemon`), and after an evolution.

const World := preload("res://tests/support/walking_world.gd")
const PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")

var _world: World
var _maker: PokemonMaker


func before_test() -> void:
	_world = World.new(self)
	_maker = PokemonMaker.new(
		_world.logger,
		_world.config,
		_world.species,
		_world.natures,
		_world.moves,
		_world.bag,
		_world.trainer,
		_world.zones
	)
	_maker.reset()
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	# Giratina: Origin's stats and ability its own, its HP the same.
	var giratina := _species(&"giratina", 2)
	giratina.forms[1].abilities.assign([&"levitate", &"levitate", &"levitate"])
	giratina.forms[1].base_stats[&"attack"] = 120
	_species(&"dialga", 2)
	_species(&"palkia", 2)
	_species(&"arceus", 18)
	_species(&"silvally", 19)
	_species(&"genesect", 3)
	_species(&"plainmon", 2)
	_species(&"zacian", 2)
	_species(&"zamazenta", 2)
	_species(&"ogerpon", 4)
	_species(&"type_null", 1)
	_species(&"keldeo", 2)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _species(id: StringName, forms: int) -> WgSpecies:
	var species := WgSpecies.new()
	species.id = id
	species.name = String(id).capitalize()
	for number in forms:
		var form := WgSpeciesForm.new()
		form.form = number
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 100
		form.growth_rate = WgExperience.Growth.NORMAL
		form.female_rate = -1.0
		form.abilities.assign([&"pressure", &"pressure", &"pressure"])
		species.forms.append(form)
	_world.species.register(species)
	return species


func _make(species: StringName, item := &"") -> WgPokemon:
	return _maker.make(species, 50, {"held_item": item})


func test_giratina_is_origin_holding_griseous_orb_given_or_taken() -> void:
	var giratina := _make(&"giratina")
	assert_array([giratina.form, giratina.ability]).is_equal([0, &"pressure"])
	var attack := giratina.stat(&"attack")
	var hp := giratina.hp
	var max_hp := giratina.max_hp()
	giratina.held_item = &"griseous_orb"
	assert_array([giratina.form, giratina.ability]).is_equal([1, &"levitate"])
	assert_int(giratina.stat(&"attack")).is_greater(attack)
	assert_array([giratina.hp, giratina.max_hp()]).is_equal([hp, max_hp])
	giratina.held_item = &"oran_berry"
	assert_array([giratina.form, giratina.ability]).is_equal([0, &"pressure"])
	giratina.held_item = &"griseous_orb"
	giratina.held_item = &""
	assert_int(giratina.form).is_equal(0)


func test_dialga_palkia_and_giratina_are_origin_holding_their_hisui_orb() -> void:
	var orbs := {
		&"dialga": &"adamant_crystal", &"palkia": &"lustrous_globe", &"giratina": &"griseous_core"
	}
	var kept := WgBattleConfig.new().held_by_species
	for species: StringName in orbs:
		var pokemon := _make(species)
		assert_int(pokemon.form).is_equal(0)
		for item: StringName in orbs.values():
			pokemon.held_item = item
			assert_int(pokemon.form).is_equal(1 if item == orbs[species] else 0)
		pokemon.held_item = &""
		assert_int(pokemon.form).is_equal(0)
		assert_array(kept[String(species)]).contains([String(orbs[species])])
	# The orbs of the older games change no form of theirs.
	assert_int(_make(&"dialga", &"adamant_orb").form).is_equal(0)


func test_giratina_made_holding_its_orb_is_origin() -> void:
	var giratina := _make(&"giratina", &"griseous_orb")
	assert_array([giratina.form, giratina.ability]).is_equal([1, &"levitate"])


func test_arceus_silvally_genesect_zacian_zamazenta_and_ogerpon_take_their_item_s_form() -> void:
	var cases := [
		[&"arceus", &"flame_plate", 1],
		[&"arceus", &"pixie_plate", 17],
		[&"arceus", &"griseous_orb", 0],
		[&"silvally", &"fighting_memory", 1],
		[&"silvally", &"steel_memory", 8],
		[&"silvally", &"fire_memory", 10],
		[&"silvally", &"fairy_memory", 18],
		[&"genesect", &"burn_drive", 1],
		[&"genesect", &"chill_drive", 2],
		[&"genesect", &"", 0],
		[&"zacian", &"rusted_sword", 1],
		[&"zacian", &"rusted_shield", 0],
		[&"zamazenta", &"rusted_shield", 1],
		[&"zamazenta", &"rusted_sword", 0],
		[&"ogerpon", &"wellspring_mask", 1],
		[&"ogerpon", &"hearthflame_mask", 2],
		[&"ogerpon", &"cornerstone_mask", 3],
		[&"ogerpon", &"", 0],
	]
	for case: Array in cases:
		var made := _make(case[0])
		made.held_item = case[1]
		assert_int(made.form).override_failure_message("%s %s" % [case[0], case[1]]).is_equal(
			case[2]
		)


func test_a_form_its_species_has_not_is_form_0() -> void:
	var arceus := _make(&"arceus", &"oran_berry")
	assert_int(PokemonMaker.item_form(&"arceus", arceus)).is_equal(0)
	assert_int(PokemonMaker.item_form(&"mew", arceus)).is_equal(0)
	var genesect := _make(&"genesect")
	genesect.held_item = &"douse_drive"
	assert_int(genesect.form).is_equal(0)


func test_another_species_or_an_unbound_pokemon_keeps_its_form() -> void:
	var plain := _make(&"plainmon")
	plain.set_form(1)
	plain.held_item = &"griseous_orb"
	assert_int(plain.form).is_equal(1)
	var read := WgPokemon.new()
	read.species = &"giratina"
	read.form = 1
	read.held_item = &""
	assert_int(read.form).is_equal(1)


func test_evolved_it_takes_the_form_its_item_and_its_moves_give() -> void:
	var type_null := _make(&"type_null", &"fire_memory")
	assert_bool(type_null.evolve_into(&"silvally")).is_true()
	assert_array([type_null.species, type_null.form]).is_equal([&"silvally", 10])
	var other := _make(&"type_null")
	other.evolve_into(&"silvally", 1)
	assert_int(other.form).is_equal(0)
	# Its moves too: a Keldeo knowing Secret Sword is Resolute.
	var plain := _make(&"plainmon")
	var sword := WgMove.new()
	sword.id = &"secret_sword"
	sword.pp = 10
	_world.moves.register(sword)
	plain.moves.append(WgMoveSlot.of(&"secret_sword", 10))
	plain.evolve_into(&"keldeo")
	assert_int(plain.form).is_equal(1)
