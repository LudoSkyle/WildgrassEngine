extends GdUnitTestSuite

# Fusions, as the reference's absofusion (feature 25): Kyurem with Zekrom or
# Reshiram, the party's `fuse()` and `separate()`, the fused Pokémon kept by
# the save, and the party screen's `fuse` and `separate` modes.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
## The icons asked for, by path.
var _asked: Array[String] = []
## The screen opened, once closed: what it chose.
var _closed: Array = []


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	# Kyurem's forms, each its own ability; Calyrex has only its first.
	_species(&"kyurem", [&"pressure", &"teravolt", &"turboblaze"])
	_species(&"calyrex", [&"unnerve"])
	for id: StringName in [&"zekrom", &"reshiram", &"glastrier", &"pichu"]:
		_species(id, [&"static"])
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	for id: StringName in [
		&"tackle",
		&"scary_face",
		&"glaciate",
		&"fusion_bolt",
		&"fusion_flare",
		&"freeze_shock",
		&"ice_burn"
	]:
		var move := WgMove.new()
		move.id = id
		move.pp = 10 if id == &"scary_face" else 5
		_world.moves.register(move)
	_asked.clear()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Species `id`, Studio's name, a form per ability given.
func _species(id: StringName, abilities: Array[StringName]) -> void:
	var species := WgSpecies.new()
	species.id = id
	species.name = String(id).capitalize()
	for number in abilities.size():
		var form := WgSpeciesForm.new()
		form.form = number
		form.base_stats.assign(
			{
				&"hp": 100,
				&"attack": 100,
				&"defense": 100,
				&"speed": 100,
				&"special_attack": 100,
				&"special_defense": 100
			}
		)
		form.abilities.assign([abilities[number], abilities[number], abilities[number]])
		form.female_rate = -1.0
		form.pictures[&"icon"] = "%s.png" % id
		species.forms.append(form)
	_world.species.register(species)


## A Pokémon of species `id`: `hp` if given, an egg with `egg`.
func _make(id: StringName, options := {}) -> WgPokemon:
	var pokemon := _world.pokemon.make(id, 50)
	if options.has("hp"):
		pokemon.hp = options["hp"]
	pokemon.steps_left = options.get("egg", 0)
	return pokemon


## The party, of the species given in order; `[id, options]` for options.
func _party(made: Array) -> Array[WgPokemon]:
	var added: Array[WgPokemon] = []
	for entry: Variant in made:
		var pokemon := _make(entry[0], entry[1]) if entry is Array else _make(entry)
		_world.party.add(pokemon)
		added.append(pokemon)
	return added


## `pokemon`'s moves set to `moves`, each with `pp` left of its 5.
static func _teach(pokemon: WgPokemon, moves: Array[StringName], pp := 3) -> void:
	pokemon.moves.clear()
	for move in moves:
		var slot := WgMoveSlot.of(move, 5)
		slot.pp = pp
		pokemon.moves.append(slot)


static func _moves(pokemon: WgPokemon) -> Array:
	return pokemon.moves.map(func(slot: WgMoveSlot) -> Array: return [slot.move, slot.pp])


## A Kyurem fused with a Zekrom, out of the party.
func _fused(options := {}) -> WgPokemon:
	var kyurem := _make(&"kyurem", options)
	kyurem.fusion = _make(&"zekrom")
	kyurem.set_form(1)
	return kyurem


func test_kyurem_takes_zekrom_s_or_reshiram_s_form_and_keeps_it_out_of_the_party() -> void:
	var made := _party([&"kyurem", &"pichu", &"zekrom", &"kyurem", &"reshiram"])
	var changes := [0]
	_world.party.changed.connect(func() -> void: changes[0] += 1)
	assert_bool(_world.party.fuse(made[0], made[2])).is_true()
	assert_array([made[0].form, made[0].ability, made[0].fusion, made[0].is_fused()]).is_equal(
		[1, &"teravolt", made[2], true]
	)
	assert_array(_world.party.all()).is_equal([made[0], made[1], made[3], made[4]])
	assert_int(changes[0]).is_equal(1)
	assert_bool(_world.party.fuse(made[3], made[4])).is_true()
	assert_array([made[3].form, made[3].ability]).is_equal([2, &"turboblaze"])
	# One out of the party fuses too, as the reference's.
	var outside := _make(&"kyurem")
	assert_bool(_world.party.fuse(outside, _make(&"zekrom"))).is_true()
	assert_int(outside.form).is_equal(1)
	assert_int(_world.party.size()).is_equal(3)


func test_a_fusion_is_refused_once_fused_with_itself_or_with_no_new_form() -> void:
	var made := _party([&"kyurem", &"zekrom", &"pichu", &"calyrex", &"glastrier"])
	var party := _world.party
	var already := _fused()
	var formed := _make(&"kyurem")
	formed.set_form(1)
	(
		assert_array(
			[
				party.fuse(null, made[1]),
				party.fuse(made[0], null),
				party.fuse(made[0], made[0]),
				party.fuse(already, _make(&"reshiram")),
				# No fusion for Pichu, nor of Pichu into Kyurem.
				party.fuse(made[2], made[1]),
				party.fuse(made[0], made[2]),
				# Zekrom's form taken already; Calyrex has not Glastrier's.
				party.fuse(formed, made[1]),
				party.fuse(made[3], made[4]),
			]
		)
		. is_equal([false, false, false, false, false, false, false, false])
	)
	assert_int(party.size()).is_equal(5)
	assert_array([made[0].form, made[0].is_fused(), made[3].form, formed.is_fused()]).is_equal(
		[0, false, 0, false]
	)


func test_separated_kyurem_is_back_to_form_0_and_zekrom_at_the_end_not_caught_again() -> void:
	var made := _party([&"pichu"])
	var kyurem := _fused()
	var zekrom := kyurem.fusion
	zekrom.maker = null
	_world.party.add(kyurem)
	var caught := _world.pokedex.times_caught(&"zekrom")
	var asked := _asked
	_world.party.fetch = func(path: String, _done: Callable) -> bool:
		asked.append(path)
		return true
	var changes := [0]
	_world.party.changed.connect(func() -> void: changes[0] += 1)
	assert_bool(_world.party.separate(kyurem)).is_true()
	assert_array([kyurem.form, kyurem.ability, kyurem.fusion]).is_equal([0, &"pressure", null])
	assert_array(_world.party.all()).is_equal([made[0], kyurem, zekrom])
	# Bound, its icon asked for, not counted again.
	assert_object(zekrom.maker).is_same(_world.pokemon)
	assert_array(_asked).is_equal(["zekrom.png"])
	assert_int(_world.pokedex.times_caught(&"zekrom")).is_equal(caught)
	assert_int(changes[0]).is_equal(1)
	assert_bool(_world.party.separate(kyurem)).is_false()
	assert_bool(_world.party.separate(null)).is_false()


func test_no_separation_with_the_party_full() -> void:
	_party([&"pichu", &"pichu", &"pichu", &"pichu", &"pichu"])
	var kyurem := _fused()
	_world.party.add(kyurem)
	assert_bool(_world.party.separate(kyurem)).is_false()
	assert_array([kyurem.form, kyurem.is_fused(), _world.party.size()]).is_equal([1, true, 6])


func test_the_fused_pokemon_is_kept_through_json_and_bound_once_separated_after_a_load() -> void:
	var kyurem := _fused()
	kyurem.fusion.nickname = "Volt"
	var data: Dictionary = JSON.parse_string(JSON.stringify(kyurem.to_data()))
	var loaded := WgPokemon.from_data(data)
	assert_str(loaded.fusion.species).is_equal("zekrom")
	assert_array([loaded.form, loaded.fusion.nickname, loaded.fusion.level]).is_equal(
		[1, "Volt", 50]
	)
	assert_object(_make(&"pichu").to_data()["fusion"]).is_null()
	# A save from before fusions: none.
	data.erase("fusion")
	assert_object(WgPokemon.from_data(data).fusion).is_null()
	_world.party.add(kyurem)
	_world.party.restore(JSON.parse_string(JSON.stringify(_world.party.state())))
	var restored := _world.party.at(0)
	assert_bool(_world.party.separate(restored)).is_true()
	assert_str(_world.party.at(1).nickname).is_equal("Volt")
	assert_object(_world.party.at(1).maker).is_same(_world.pokemon)


## The screen in `mode`; once closed, `_closed` holds what it chose.
func _open(mode: StringName, base: StringName = &"kyurem") -> WgPartyScreen:
	var args := {"mode": mode, "base": base, "partners": [&"zekrom", &"reshiram"]}
	var screen := _world.screens.open(&"party", args) as WgPartyScreen
	_closed.clear()
	var closed := _closed
	screen.closed.connect(func() -> void: closed.append(screen.chosen))
	return screen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _settle() -> void:
	for _frame in 3:
		await get_tree().process_frame


## Confirm on the place at `at`: what it says, the message closed.
func _confirm_at(screen: WgPartyScreen, at: int) -> String:
	screen.index = at
	_press("ui_accept")
	await _settle()
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	var said := _world.dialogue.box.shown_text()
	_press("ui_accept")
	await _settle()
	return said


func _prompt(screen: WgPartyScreen) -> String:
	var label := screen.get_node("Prompt") as Label
	return label.text if label.visible else ""


func test_the_fuse_mode_s_first_pick_is_a_kyurem_not_fused_fainted_nor_an_egg() -> void:
	_party([&"pichu", [&"kyurem", {"hp": 0}], [&"kyurem", {"egg": 100}]])
	_world.party.add(_fused())
	var screen := _open(&"fuse")
	assert_str(_prompt(screen)).is_equal("Choose a Pokémon.")
	var said: Array[String] = []
	for at in 4:
		said.append(await _confirm_at(screen, at))
	assert_array(said).is_equal(
		[
			"But it had no effect!",
			"But it had no effect!",
			"But it had no effect!",
			"But it had no effect!"
		]
	)
	assert_object(screen.fusing).is_null()
	assert_str(_prompt(screen)).is_equal("Choose a Pokémon.")
	assert_array(_closed).is_empty()


func test_the_fuse_mode_then_refuses_kyurem_itself_others_fainted_ones_and_eggs() -> void:
	var made := _party(
		[
			&"kyurem",
			&"pichu",
			[&"zekrom", {"hp": 0}],
			[&"reshiram", {"egg": 100}],
			[&"zekrom", {"egg": 100, "hp": 0}],
			&"zekrom"
		]
	)
	var screen := _open(&"fuse")
	assert_str(await _confirm_at(screen, 0)).is_equal("Fuse with which Pokémon?")
	assert_object(screen.fusing).is_same(made[0])
	assert_str(_prompt(screen)).is_equal("Fuse with which Pokémon?")
	var said: Array[String] = []
	for at in 5:
		said.append(await _confirm_at(screen, at))
	# A fainted egg is said fainted, as the reference checks it first.
	assert_array(said).is_equal(
		[
			"It cannot be fused with that Pokémon.",
			"It cannot be fused with that Pokémon.",
			"It cannot be fused with that fainted Pokémon.",
			"It cannot be fused with an Egg.",
			"It cannot be fused with that fainted Pokémon."
		]
	)
	assert_array(_closed).is_empty()
	assert_str(await _confirm_at(screen, 5)).is_equal("Kyurem changed Forme!")
	assert_array(_closed).is_equal([-1])
	assert_array([made[0].form, made[0].fusion]).is_equal([1, made[5]])
	assert_int(_world.party.size()).is_equal(5)


func test_the_first_pick_again_is_refused_even_among_the_partners_and_done_is_said_anyway() -> void:
	var made := _party([&"pichu", &"pichu"])
	var args := {"mode": &"fuse", "base": &"pichu", "partners": [&"pichu"]}
	var screen := _world.screens.open(&"party", args) as WgPartyScreen
	await _confirm_at(screen, 0)
	assert_str(await _confirm_at(screen, 0)).is_equal("It cannot be fused with that Pokémon.")
	# No fusion for Pichu: none made, yet said as the reference.
	assert_str(await _confirm_at(screen, 1)).is_equal("Pichu changed Forme!")
	assert_array([made[0].is_fused(), _world.party.size()]).is_equal([false, 2])


func test_the_separate_mode_refuses_one_fused_of_another_species() -> void:
	_world.party.add(_fused())
	var screen := _open(&"separate", &"calyrex")
	assert_str(await _confirm_at(screen, 0)).is_equal("But it had no effect!")
	assert_bool(_world.party.at(0).is_fused()).is_true()


func test_cancel_after_kyurem_is_picked_closes_nothing_fused() -> void:
	var made := _party([&"kyurem", &"zekrom"])
	var screen := _open(&"fuse")
	await _confirm_at(screen, 0)
	_press("ui_cancel")
	await _settle()
	assert_array(_closed).is_equal([-1])
	assert_array([made[0].form, made[0].is_fused(), _world.party.size()]).is_equal([0, false, 2])


func test_the_separate_mode_separates_a_fused_kyurem_while_the_party_has_room() -> void:
	var made := _party([&"pichu", &"kyurem", &"pichu"])
	for fused: WgPokemon in [_fused({"hp": 0}), _fused({"egg": 100}), _fused()]:
		_world.party.add(fused)
	var screen := _open(&"separate")
	assert_str(_prompt(screen)).is_equal("Choose a Pokémon.")
	var said: Array[String] = []
	for at in 6:
		said.append(await _confirm_at(screen, at))
	assert_array(said).is_equal(
		[
			"But it had no effect!",
			"But it had no effect!",
			"But it had no effect!",
			"But it had no effect!",
			"But it had no effect!",
			"You have no room to separate the Pokémon."
		]
	)
	assert_array(_closed).is_empty()
	_world.party.remove(0)
	var kyurem := _world.party.at(4)
	var zekrom := kyurem.fusion
	assert_str(await _confirm_at(screen, 4)).is_equal("Kyurem changed Forme!")
	assert_array(_closed).is_equal([-1])
	assert_array([kyurem.form, kyurem.is_fused(), _world.party.at(5)]).is_equal([0, false, zekrom])
	assert_int(made[1].form).is_equal(0)


func test_the_party_chooses_through_the_fuse_mode_and_answers_none() -> void:
	var made := _party([&"kyurem", &"reshiram"])
	var answer := []
	var choosing := func() -> void:
		answer.append(
			await _world.party.choose(
				{"mode": &"fuse", "base": &"kyurem", "partners": [&"zekrom", &"reshiram"]}
			)
		)
	choosing.call()
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_array([screen.mode, screen.base, screen.partners]).is_equal(
		[&"fuse", &"kyurem", [&"zekrom", &"reshiram"]]
	)
	await _confirm_at(screen, 0)
	await _confirm_at(screen, 1)
	await _settle()
	assert_array(answer).is_equal([-1])
	assert_int(made[0].form).is_equal(2)


func test_the_fusions_are_the_reference_s() -> void:
	(
		assert_dict(_world.pokemon.fusion_forms)
		. is_equal(
			{
				&"kyurem": {&"zekrom": 1, &"reshiram": 2},
				&"necrozma": {&"solgaleo": 1, &"lunala": 2},
				&"calyrex": {&"glastrier": 1, &"spectrier": 2},
			}
		)
	)


func test_fused_kyurem_s_scary_face_and_glaciate_become_its_partner_s_moves() -> void:
	var kyurem := _make(&"kyurem")
	_teach(kyurem, [&"tackle", &"scary_face", &"glaciate"])
	kyurem.learnt_moves.clear()
	assert_bool(_world.party.fuse(kyurem, _make(&"zekrom"))).is_true()
	# Their PP full, as moves of their own; the move it had kept as it was.
	assert_array(_moves(kyurem)).is_equal(
		[[&"tackle", 3], [&"fusion_bolt", 5], [&"freeze_shock", 5]]
	)
	assert_array(kyurem.learnt_moves).is_empty()
	var white := _make(&"kyurem")
	_teach(white, [&"glaciate", &"scary_face"])
	assert_bool(_world.party.fuse(white, _make(&"reshiram"))).is_true()
	assert_array(_moves(white)).is_equal([[&"ice_burn", 5], [&"fusion_flare", 5]])
	# A move the game does not have is not taken: the move known stays.
	_world.pokemon.fusion_moves[&"kyurem"][&"zekrom"][&"tackle"] = &"nowhere"
	var third := _make(&"kyurem")
	_teach(third, [&"tackle"])
	_world.party.fuse(third, _make(&"zekrom"))
	assert_array(_moves(third)).is_equal([[&"tackle", 3]])


func test_separated_kyurem_gets_its_moves_back_one_scary_face_at_its_first_place() -> void:
	var kyurem := _make(&"kyurem")
	_teach(kyurem, [&"scary_face", &"tackle", &"glaciate"])
	_world.party.fuse(kyurem, _make(&"zekrom"))
	# Learnt again while fused, as the main games allow since Generation VIII.
	kyurem.moves[1] = WgMoveSlot.of(&"scary_face", 10)
	kyurem.moves[1].pp = 2
	assert_bool(_world.party.separate(kyurem)).is_true()
	assert_array(_moves(kyurem)).is_equal([[&"scary_face", 10], [&"glaciate", 5]])
	var other := _make(&"kyurem")
	_teach(other, [&"tackle", &"tackle", &"glaciate"])
	_world.party.fuse(other, _make(&"reshiram"))
	other.moves.insert(0, WgMoveSlot.of(&"scary_face", 10))
	_world.party.separate(other)
	assert_array(_moves(other)).is_equal(
		[[&"scary_face", 10], [&"tackle", 3], [&"tackle", 3], [&"glaciate", 5]]
	)


func test_calyrex_s_moves_do_not_change_fused_nor_separated() -> void:
	var calyrex := _make(&"calyrex")
	_teach(calyrex, [&"scary_face", &"glaciate"])
	calyrex.form = 0
	_species(&"calyrex", [&"unnerve", &"as_one"])
	assert_bool(_world.party.fuse(calyrex, _make(&"glastrier"))).is_true()
	assert_array(_moves(calyrex)).is_equal([[&"scary_face", 3], [&"glaciate", 3]])
	assert_bool(_world.party.separate(calyrex)).is_true()
	assert_array(_moves(calyrex)).is_equal([[&"scary_face", 3], [&"glaciate", 3]])


func test_the_moves_a_fusion_changes_are_the_main_games_kyurem_s() -> void:
	(
		assert_dict(_world.pokemon.fusion_moves)
		. is_equal(
			{
				&"kyurem":
				{
					&"zekrom": {&"scary_face": &"fusion_bolt", &"glaciate": &"freeze_shock"},
					&"reshiram": {&"scary_face": &"fusion_flare", &"glaciate": &"ice_burn"},
				},
			}
		)
	)
