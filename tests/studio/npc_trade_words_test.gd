extends GdUnitTestSuite

# Studio's trade with someone (feature 29), as map 18's Melon Husk does it:
# a Pokémon made from a hash, `captured_in` a zone's number, traded for the
# party's Pokémon chosen by `npc_trade_sequence`.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")

var _world: World
## What the message box said, each page's text.
var _said: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_said.clear()
	for id: StringName in [&"boldore", &"porygon"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
		form.abilities.assign([&"sturdy", &"trace", &"analytic"])
		species.forms.append(form)
		_world.species.register(species)
	var move := WgMove.new()
	move.id = &"tackle"
	move.pp = 20
	_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	for number: int in [3, 11]:
		var zone := WgZone.new()
		zone.id = StringName("zone_%d" % number)
		zone.set_meta(StudioZones.NUMBER, number)
		_world.zones.register(zone)
	_world.pokemon.reset()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _boldore(nickname: String) -> WgPokemon:
	var made := _world.pokemon.make(&"boldore", 30, {"nickname": nickname})
	_world.party.add(made)
	return made


## Runs `source`, every page read.
func _play(source: String) -> void:
	var done := [false]
	var run := func() -> void:
		await _world.run_script(source)
		done[0] = true
	run.call()
	for _frame in 600:
		if done[0]:
			break
		var box := _world.dialogue.box
		if _world.screens.top() == box and box.visible:
			box.set_process(false)
			box.advance(10.0)
			_said.append(box.shown_text())
			_world.press("ui_accept")
		await get_tree().process_frame
	assert_bool(done[0]).is_true()


func test_the_pokemon_made_from_the_hash_takes_the_chosen_one_s_place() -> void:
	var first := _boldore("First")
	_boldore("Rocky")
	_world.story.set_value(&"variable_43", 1)
	var caught_at := Time.get_unix_time_from_datetime_dict(
		{"year": 2023, "month": 7, "day": 3, "hour": 15, "minute": 3}
	)
	await _play(
		(
			'await npc_trade_sequence(gv(43), pokemon_from_hash({"id": &"porygon", "level": 30,'
			+ ' "trainer_id": 86548, "trainer_name": "Melon Husk", "given_name": "Amogus",'
			+ ' "captured_in": 11, "captured_at": %d, "captured_level": 30,' % caught_at
			+ ' "ability": &"analytic"}))'
		)
	)
	var received := _world.party.at(1)
	(
		assert_array(
			[
				received.species,
				received.nickname,
				received.trainer_id,
				received.trainer_name,
				received.caught_in,
				received.caught_at,
				received.caught_level,
				received.ability
			]
		)
		. is_equal(
			[&"porygon", "Amogus", 86548, "Melon Husk", &"zone_11", caught_at, 30, &"analytic"]
		)
	)
	assert_object(_world.party.at(0)).is_same(first)
	assert_array(_said).is_equal(["Rocky is being traded with Amogus!"])
	assert_bool(_world.pokedex.is_caught(&"porygon", 0)).is_true()


func test_an_index_below_0_counts_from_the_end_and_none_there_is_logged() -> void:
	_boldore("First")
	_boldore("Last")
	await _play('await npc_trade_sequence(-1, pokemon_from_hash({"id": &"porygon", "level": 5}))')
	(
		assert_array(
			_world.party.all().map(func(pokemon: WgPokemon) -> StringName: return pokemon.species)
		)
		. is_equal([&"boldore", &"porygon"])
	)
	await _play('await npc_trade_sequence(5, pokemon_from_hash({"id": &"porygon", "level": 5}))')
	assert_int(_world.party.size()).is_equal(2)
	assert_array(_world.logged_lines("npc_trade_sequence: no Pokémon 5")).has_size(1)


func test_a_zone_number_no_zone_has_leaves_it_caught_nowhere() -> void:
	_boldore("Rocky")
	await _play(
		(
			'await npc_trade_sequence(0, pokemon_from_hash({"id": &"porygon", "level": 5,'
			+ ' "captured_in": 99}))'
		)
	)
	assert_str(_world.party.at(0).caught_in).is_empty()
	assert_that(StudioZones.zone_numbered(_world.zones, 3)).is_equal(&"zone_3")
	assert_that(StudioZones.zone_numbered(null, 3)).is_equal(&"")
