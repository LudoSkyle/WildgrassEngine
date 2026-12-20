extends GdUnitTestSuite

# The forms a held item gives out of battle (held items, batch 5):
# Giratina, Genesect, Arceus, Silvally (`follow_item()` of `WgPokemon`).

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
	_species(&"arceus", 18)
	_species(&"silvally", 19)
	_species(&"genesect", 3)
	_species(&"plainmon", 2)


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


func test_giratina_made_holding_its_orb_is_origin() -> void:
	var giratina := _make(&"giratina", &"griseous_orb")
	assert_array([giratina.form, giratina.ability]).is_equal([1, &"levitate"])


func test_arceus_silvally_and_genesect_take_their_item_s_form_at_its_place() -> void:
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
