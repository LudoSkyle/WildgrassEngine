extends GdUnitTestSuite

# A trade with someone (feature 29, the reference's trade with a character):
# the Pokémon received in place of the one given, the Pokédex told, the line
# said, then the evolution a trade makes, not to be cancelled.

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	var front := ImageTexture.create_from_image(Image.create(40, 40, false, Image.FORMAT_RGBA8))
	for id: StringName in [&"boldore", &"porygon", &"porygon2", &"shelmet", &"accelgor"]:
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
		form.abilities.assign([&"analytic"])
		form.female_rate = -1.0
		form.pictures[&"front"] = front
		species.forms.append(form)
		_world.species.register(species)
	_world.species.find(&"porygon").forms[0].evolutions.append(
		{
			"species": &"porygon2",
			"form": 0,
			"conditions":
			[{"type": &"trade", "value": true}, {"type": &"held_item", "value": "upgrade"}]
		}
	)
	_world.species.find(&"shelmet").forms[0].evolutions.append(
		{
			"species": &"accelgor",
			"form": 0,
			"conditions": [{"type": &"trade_with", "value": "karrablast"}]
		}
	)
	var move := WgMove.new()
	move.id = &"tackle"
	move.pp = 20
	_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.screens.register(&"evolution", "res://addons/wildgrass/party/evolution_screen.tscn")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _made(species: StringName, options := {}) -> WgPokemon:
	var given := {"nature": &"hardy", "moves": [&"tackle"]}
	given.merge(options, true)
	return _world.pokemon.make(species, 30, given)


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Runs the trade, reading every line as it comes and pressing cancel on
## the evolution screen once it opens; `[given back, lines, screen seen]`.
func _trade(index: int, received: WgPokemon) -> Array:
	var run := [false, null]
	var trading := func() -> void:
		run[1] = await _world.party.trade(index, received)
		run[0] = true
	trading.call()
	var said: Array[String] = []
	var screen_seen := false
	var deadline := Time.get_ticks_msec() + 30_000
	while not run[0] and Time.get_ticks_msec() < deadline:
		await await_idle_frame()
		for screen: WgScreen in _world.screens.stack():
			if screen is WgEvolutionScreen:
				screen_seen = true
				_press("ui_cancel")
				screen._process(1.0)
		var box := _world.dialogue.box
		if box != null and _world.dialogue.is_open() and box.state != WgMessageBox.State.IDLE:
			box.set_process(false)
			box.advance(10.0)
			if box.state in [WgMessageBox.State.WRITTEN, WgMessageBox.State.PAGE_WRITTEN]:
				if said.is_empty() or said.back() != box.shown_text():
					said.append(box.shown_text())
				_press("ui_accept")
	return [run[1], said, screen_seen]


func test_the_received_takes_the_given_s_place_seen_and_caught_no_catch_counted() -> void:
	var first := _made(&"porygon")
	var boldore := _made(&"boldore", {"nickname": "Rocky"})
	_world.party.add(first)
	_world.party.add(boldore)
	var caught := _world.pokedex.times_caught(&"shelmet")
	var received := _made(&"shelmet", {"nickname": "Amogus"})
	var result := await _trade(1, received)
	assert_array(result).is_equal([boldore, ["Rocky is being traded with Amogus!"], false])
	assert_array(_world.party.all()).is_equal([first, received])
	assert_bool(_world.pokedex.is_seen(&"shelmet", 0)).is_true()
	assert_bool(_world.pokedex.is_caught(&"shelmet", 0)).is_true()
	assert_int(_world.pokedex.times_caught(&"shelmet")).is_equal(caught)
	assert_str(received.species).is_equal("shelmet")


func test_the_received_evolves_by_the_trade_on_the_evolution_screen_not_cancelled() -> void:
	_world.party.add(_made(&"boldore"))
	var received := _made(&"porygon", {"held_item": &"upgrade"})
	var result := await _trade(0, received)
	assert_bool(result[2]).is_true()
	assert_str(result[1][0]).is_equal("Boldore is being traded with Porygon!")
	assert_array([received.species, received.held_item]).is_equal([&"porygon2", &""])
	assert_array(_world.party.all()).is_equal([received])
	# The evolution counts one Porygon2 caught, as the reference's; the trade none.
	(
		assert_array(
			[_world.pokedex.times_caught(&"porygon"), _world.pokedex.times_caught(&"porygon2")]
		)
		. is_equal([0, 1])
	)
	assert_bool(_world.pokedex.is_caught(&"porygon", 0)).is_true()


func test_the_received_evolves_traded_with_the_species_its_evolution_names() -> void:
	_world.party.add(_made(&"boldore"))
	var shelmet := _made(&"shelmet")
	await _trade(0, shelmet)
	assert_str(shelmet.species).is_equal("shelmet")
	var karrablast := WgSpecies.new()
	karrablast.id = &"karrablast"
	karrablast.forms.append(_world.species.find(&"boldore").forms[0])
	_world.species.register(karrablast)
	_world.party.add(_made(&"karrablast"))
	var other := _made(&"shelmet")
	await _trade(1, other)
	assert_str(other.species).is_equal("accelgor")


func test_with_no_pokemon_at_the_index_or_the_received_in_the_party_nothing_changes() -> void:
	var boldore := _made(&"boldore")
	_world.party.add(boldore)
	var received := _made(&"porygon")
	for index: int in [-1, 1]:
		assert_array(await _trade(index, received)).is_equal([null, [], false])
	assert_array(await _trade(0, boldore)).is_equal([null, [], false])
	assert_array(_world.party.all()).is_equal([boldore])
	assert_bool(_world.pokedex.is_seen(&"porygon", 0)).is_false()
