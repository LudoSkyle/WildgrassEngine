extends GdUnitTestSuite

# Studio's words for a move lesson (feature 29), as maps 3 and 7's teachers
# say them: `can_learn` asked in a condition, then `skill_learn` on the
# Pokémon chosen, by `WgPartyService.teach()`.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

var _world: World
## What the message box said, each page's text.
var _said: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_said.clear()
	var species := WgSpecies.new()
	species.id = &"togepi"
	species.number = 175
	species.name = "Togepi"
	var form := WgSpeciesForm.new()
	form.abilities.assign([&"hustle"])
	(
		form
		. moves
		. assign(
			[
				{"move": &"tackle", "how": &"level", "level": 1},
				{"move": &"surf", "how": &"tutor", "level": 0},
				{"move": &"dive", "how": &"tm", "level": 0},
				{"move": &"kiss", "how": &"egg", "level": 0},
			]
		)
	)
	species.forms.append(form)
	_world.species.register(species)
	for id: StringName in [&"tackle", &"growl", &"surf", &"dive", &"kiss", &"cut", &"fly"]:
		var move := WgMove.new()
		move.id = id
		move.name = String(id).capitalize()
		move.pp = 20
		_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.pokemon.reset()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _togepi(moves: Array[StringName]) -> WgPokemon:
	var made := _world.pokemon.make(&"togepi", 20)
	made.moves.clear()
	for move in moves:
		made.learn(move)
	_world.party.add(made)
	return made


func _names(pokemon: WgPokemon) -> Array:
	return pokemon.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move)


## Runs `source`, each question answered from `answers` (yes or no), every
## page read; the switch 3 it sets.
func _play(source: String, answers: Array = []) -> bool:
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
			var text := box.shown_text()
			_said.append(text)
			# A question's last page: its answer.
			if text.ends_with("?") and not answers.is_empty():
				if not answers.pop_front():
					_world.press("ui_down")
			_world.press("ui_accept")
		await get_tree().process_frame
	assert_bool(done[0]).is_true()
	return _world.story.has(&"switch_3")


func test_skill_learn_teaches_the_party_s_pokemon_at_an_index_and_says_so() -> void:
	_togepi([&"tackle"])
	var second := _togepi([&"tackle"])
	assert_bool(await _play('set_gs(3, await skill_learn(1, &"surf"))')).is_true()
	assert_array(_names(second)).is_equal([&"tackle", &"surf"])
	assert_array(_names(_world.party.at(0))).is_equal([&"tackle"])
	assert_array(_said).has_size(1)
	assert_str(_said[0]).contains("learned")


func test_skill_learn_counts_from_the_end_below_0_and_takes_a_pokemon_given() -> void:
	var first := _togepi([&"tackle"])
	var last := _togepi([&"tackle"])
	assert_bool(await _play('set_gs(3, await skill_learn(-1, &"surf"))')).is_true()
	assert_array(_names(last)).is_equal([&"tackle", &"surf"])
	_world.story.clear_flag(&"switch_3")
	assert_bool(await _play('set_gs(3, await enseigner_capacite(actors.at(0), &"dive"))')).is_true()
	assert_array(_names(first)).is_equal([&"tackle", &"dive"])
	# The engine's Pokémon itself.
	var made := _world.pokemon.make(&"togepi", 5)
	made.moves.clear()
	_world.party.add(made)
	assert_array(_names(made)).is_empty()
	_world.story.clear_flag(&"switch_3")
	var script := 'set_gs(3, await skill_learn(actors.at(2).pokemon, &"surf"))'
	assert_bool(await _play(script)).is_true()
	assert_array(_names(made)).is_equal([&"surf"])


func test_with_four_moves_skill_learn_asks_and_may_be_given_up() -> void:
	var full := _togepi([&"tackle", &"growl", &"cut", &"fly"])
	# Not to forget one, then to give up: nothing learnt, false.
	assert_bool(await _play('set_gs(3, await skill_learn(0, &"surf"))', [false, true])).is_false()
	assert_array(_names(full)).is_equal([&"tackle", &"growl", &"cut", &"fly"])
	assert_array(_said).contains(["Togepi did not learn Surf."])


func test_a_move_known_already_is_not_learnt_again_nothing_said() -> void:
	var known := _togepi([&"tackle", &"surf"])
	_world.story.set_flag(&"switch_3")
	assert_bool(await _play('set_gs(3, await skill_learn(0, &"surf"))')).is_false()
	assert_array(_names(known)).is_equal([&"tackle", &"surf"])
	assert_array(_said).is_empty()


func test_skill_learn_for_no_pokemon_is_logged_and_false() -> void:
	_togepi([&"tackle"])
	_world.story.set_flag(&"switch_3")
	assert_bool(await _play('set_gs(3, await skill_learn(4, &"surf"))')).is_false()
	assert_array(_world.logged_lines("skill_learn: no Pokémon 4")).has_size(1)
	assert_array(_names(_world.party.at(0))).is_equal([&"tackle"])


func test_can_learn_is_true_false_or_null_as_the_reference_answers() -> void:
	_togepi([&"tackle"])
	var egg := _world.pokemon.make(&"togepi", 1)
	egg.moves.clear()
	egg.steps_left = 10
	_world.party.add(egg)
	var first := _world.party.at(0)
	var studio := StudioPokemon.new(first, _world.texts)
	# A tutor's move, a TM's; one known; from an egg only; none.
	(
		assert_array(
			[
				studio.can_learn(&"surf"),
				studio.can_learn(&"dive"),
				studio.can_learn(&"tackle"),
				studio.can_learn(&"kiss"),
				studio.can_learn(&"fly"),
			]
		)
		. is_equal([true, true, null, false, false])
	)
	var unhatched := StudioPokemon.new(egg, _world.texts)
	assert_that(unhatched.can_learn(&"surf")).is_equal(false)


func test_the_teacher_s_check_of_a_move_known_reads_each_skill_s_db_symbol() -> void:
	_togepi([&"tackle", &"growl"])
	var event := _world.event_at(Vector2i(2, 2))
	_world.story.set_value(&"variable_43", 0)
	var asked := (
		"actors.at(gv(43)).skills_set.any(func(skill: Variant) -> bool: "
		+ 'return skill.db_symbol == &"%s")'
	)
	assert_bool(_world.holds(asked % "tackle", event)).is_true()
	assert_bool(_world.holds(asked % "growl", event)).is_true()
	assert_bool(_world.holds(asked % "surf", event)).is_false()


func test_a_condition_reads_can_learn_s_null_as_false() -> void:
	_togepi([&"tackle"])
	var event := _world.event_at(Vector2i(2, 2))
	_world.story.set_value(&"variable_43", 0)
	var asked := 'gv(43) >= 0 and actors.at(gv(43)).can_learn(&"%s")'
	assert_bool(_world.holds(asked % "surf", event)).is_true()
	assert_bool(_world.holds(asked % "tackle", event)).is_false()
	assert_bool(_world.holds(asked % "kiss", event)).is_false()
	# No one chosen (-1): not asked.
	_world.story.set_value(&"variable_43", -1)
	assert_bool(_world.holds(asked % "surf", event)).is_false()
