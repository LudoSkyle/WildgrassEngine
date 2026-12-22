extends GdUnitTestSuite

# Studio's words that switch protagonists (feature 50): `switch_player`
# and its flags, `switch_player_safe` on variable 51, Pokémon stolen and
# given back, each part set aside and taken back alone; Studio's bindings
# write variables 1 to 3 again after a switch.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _StudioBindings := preload("res://addons/wildgrass/studio/studio_bindings.gd")

var _world: World
var _protagonists: WgProtagonistsService
var _bindings: _StudioBindings


func before_test() -> void:
	_world = World.new(self)
	_protagonists = _world.services.protagonists
	_world.trainer.reset()
	_world.pokemon.reset()
	for pair: Array in [[&"pichu", 172], [&"eevee", 133]]:
		var species := WgSpecies.new()
		species.id = pair[0]
		species.number = pair[1]
		var form := WgSpeciesForm.new()
		form.abilities.assign([&"static"])
		species.forms.append(form)
		_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var item := WgItem.new()
	item.id = &"potion"
	item.pocket = &"items"
	_world.items.register(item)


func after_test() -> void:
	if _bindings != null:
		_bindings.release()
	_bindings = null
	_world.root.free()
	_world.cleanup()


func _species() -> Array:
	return _world.party.all().map(func(one: WgPokemon) -> StringName: return one.species)


func _brendan() -> void:
	_world.bag.add(&"potion", 2)
	_world.bag.add_money(500)
	_world.party.add(_world.pokemon.make(&"pichu", 5))


func test_switch_player_sets_every_part_aside_and_takes_the_other_s_back() -> void:
	_brendan()
	await _world.run_script('switch_player("brendan", "may")')
	assert_int(_world.bag.money).is_equal(0)
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_bool(_world.party.is_empty()).is_true()
	await _world.run_script('switch_player("may", "brendan")')
	assert_int(_world.bag.money).is_equal(500)
	assert_array(_species()).is_equal([&"pichu"])
	assert_bool(_protagonists.has("brendan")).is_false()
	assert_bool(_protagonists.has("may")).is_true()


func test_switch_player_s_flags_keep_their_parts_with_the_one_playing() -> void:
	_brendan()
	await _world.run_script(
		'switch_player("brendan", "may", {"switch_bag": false, "switch_pokedex": false})'
	)
	assert_int(_world.bag.count(&"potion")).is_equal(2)
	assert_int(_world.bag.money).is_equal(0)
	assert_array(_protagonists.parts_of("brendan")).is_equal(
		[&"money", &"party", &"trainer", &"look"]
	)


func test_switch_player_with_every_flag_off_does_nothing() -> void:
	_brendan()
	await _world.run_script(
		(
			'switch_player("brendan", "may", {"switch_bag": false, "switch_party": false,'
			+ ' "switch_trainer": false, "switch_appearance": false, "switch_money": false,'
			+ ' "switch_pokedex": false})'
		)
	)
	assert_int(_world.bag.money).is_equal(500)
	assert_bool(_protagonists.has("brendan")).is_false()


func test_switch_player_safe_reads_and_writes_variable_51_as_one_at_first() -> void:
	_bindings = _StudioBindings.new(_world.services)
	_brendan()
	await _world.run_script('switch_player_safe("may")')
	assert_bool(_protagonists.has("1")).is_true()
	assert_str(_world.story.value(&"variable_51")).is_equal("may")
	assert_int(_world.bag.money).is_equal(0)
	await _world.run_script("switch_player_safe(1)")
	assert_int(_world.story.value(&"variable_51")).is_equal(1)
	assert_int(_world.bag.money).is_equal(500)
	await _world.run_script("switch_player_safe(1)")
	assert_int(_world.bag.money).is_equal(500)
	assert_bool(_protagonists.has("1")).is_false()


func test_pokemon_stolen_are_given_back_and_an_unsaved_theft_keeps_none() -> void:
	_brendan()
	_world.party.add(_world.pokemon.make(&"eevee", 5))
	await _world.run_script('steal_pokemon([1], "thief")')
	assert_array(_species()).is_equal([&"pichu"])
	await _world.run_script('retreive_stolen_pokemon("thief")')
	assert_array(_species()).is_equal([&"pichu", &"eevee"])
	await _world.run_script("steal_pokemon([0], null, true)")
	assert_array(_species()).is_equal([&"eevee"])
	assert_bool(_protagonists.has("")).is_false()
	await _world.run_script("steal_pokemon([0])")
	await _world.run_script("retrieve_stolen_pokemon()")
	assert_array(_species()).is_equal([&"eevee"])


func test_each_part_is_set_aside_and_taken_back_alone() -> void:
	_brendan()
	await _world.run_script("empty_and_save_bag()")
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_int(_world.bag.money).is_equal(500)
	await _world.run_script("retrieve_saved_bag()")
	assert_int(_world.bag.count(&"potion")).is_equal(2)
	for part: Array in [
		["money", &"money"],
		["party", &"party"],
		["trainer", &"trainer"],
		["pokedex", &"pokedex"],
		["appearance", &"look"]
	]:
		await _world.run_script('empty_and_save_%s("x")' % part[0])
		assert_array(_protagonists.parts_of("x")).is_equal([part[1]])
		await _world.run_script('retrieve_saved_%s("x")' % part[0])
		assert_bool(_protagonists.has("x")).is_false()
	assert_int(_world.bag.money).is_equal(500)
	await _world.run_script("empty_and_save_party(2)")
	assert_bool(_world.party.is_empty()).is_true()
	await _world.run_script("retreive_saved_party(2.0)")
	assert_array(_species()).is_equal([&"pichu"])


func test_studio_s_variables_1_to_3_follow_a_switch() -> void:
	_world.pokedex.catch(&"pichu")
	_bindings = _StudioBindings.new(_world.services)
	assert_int(_world.story.value(&"variable_2")).is_equal(1)
	await _world.run_script('switch_player_safe("may")')
	assert_int(_world.story.value(&"variable_1")).is_equal(_world.trainer.id)
	assert_int(_world.story.value(&"variable_2")).is_equal(0)
	assert_int(_world.story.value(&"variable_3")).is_equal(0)
	_bindings.release()
	_bindings = null
	assert_str(_protagonists.current_value).is_equal("protagonist")
	assert_int(_protagonists.parts_changed.get_connections().size()).is_equal(0)
