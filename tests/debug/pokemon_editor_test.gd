extends GdUnitTestSuite

# The debug tools' Pokémon editor: a Pokémon of the party or of a box
# changed field by field.

const World := preload("res://tests/support/walking_world.gd")
const _PokemonEditor := preload("res://addons/wildgrass/debug/pokemon_editor.gd")
const _Debug := preload("res://addons/wildgrass/debug/debug.gd")

var _world: World
var _editor: _PokemonEditor
var _changes := {"party": 0, "boxes": 0}


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_world.services.boxes.reset()
	_editor = _world.debug_tools.editor
	_species(&"pichu", "Pichu", [&"static", &"", &"lightning_rod"], {"number": 172, "forms": 2})
	_species(
		&"magnemite", "Magnemite", [&"sturdy"], {"number": 81, "rate": -1.0, "growth": 1, "hp": 90}
	)
	_species(&"chansey", "Chansey", [&"cure", &"", &"healer"], {"number": 113, "rate": 100.0})
	_species(&"tauros", "Tauros", [&"cure"], {"number": 128, "rate": 0.0})
	for ability: String in ["Static", "Lightning Rod", "Sturdy", "Cure", "Healer", "Adaptability"]:
		var made := WgAbility.new()
		made.id = StringName(ability.to_snake_case())
		made.name = ability
		_world.services.abilities.register(made)
	for number in 2:
		var nature := WgNature.new()
		nature.id = [&"hardy", &"bold"][number]
		nature.name = ["Hardy", "Bold"][number]
		nature.number = number
		_world.natures.register(nature)
	for move: String in ["Tackle", "Growl", "Thunder", "Agility", "Surf"]:
		var made := WgMove.new()
		made.id = StringName(move.to_lower())
		made.name = move
		made.pp = 10
		_world.services.moves.register(made)
	_item(&"oran_berry", "Oran Berry", true)
	_item(&"bike", "Bike", false)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _species(id: StringName, name: String, abilities: Array, options := {}) -> void:
	var species := WgSpecies.new()
	species.id = id
	species.name = name
	species.number = int(options.get("number", 0))
	for number: int in options.get("forms", 1):
		var form := WgSpeciesForm.new()
		# Forms' numbers may skip some.
		form.form = number * 3
		form.name = "Spiky" if number > 0 else ""
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 40 + 20 * number
		form.base_stats[&"hp"] = int(options.get("hp", 40))
		form.female_rate = float(options.get("rate", 50.0))
		form.growth_rate = int(options.get("growth", 0))
		form.abilities.assign(abilities)
		species.forms.append(form)
	_world.species.register(species)


func _item(id: StringName, name: String, holdable: bool) -> void:
	var item := WgItem.new()
	item.id = id
	item.name = name
	item.holdable = holdable
	_world.items.register(item)


func _pichu(options := {}) -> WgPokemon:
	var given := {
		"nature": 0,
		"moves": [&"tackle"],
		"shiny": false,
		"gender": WgPokemon.Gender.FEMALE,
		"ivs": {&"hp": 0, &"attack": 0},
		"held_item": ""
	}
	given.merge(options, true)
	var pichu := _world.pokemon.make(&"pichu", 10, given)
	pichu.ability_index = 0
	pichu.ability = &"static"
	if pichu.moves.is_empty():
		pichu.learn(&"tackle")
	return pichu


func _shown(lines: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for line in lines:
		found.append(_world.debug.label_of(line, _world.texts))
	return found


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The number asked over the tools, written out; `keys` pressed on it.
func _answer(keys: Array[String]) -> String:
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	var shown := "%s %s" % [box.shown_text(), (box.get_node("Number/Value") as Label).text]
	for key in keys:
		_press(key)
	return shown


func _watch() -> void:
	_changes = {"party": 0, "boxes": 0}
	_world.party.changed.connect(func() -> void: _changes["party"] += 1)
	_world.services.boxes.changed.connect(func() -> void: _changes["boxes"] += 1)


func test_the_page_lists_the_party_then_each_box_holding_some() -> void:
	var boxes := _world.services.boxes
	var ids := func() -> Array:
		return _world.debug.lines(&"engine").map(
			func(line: Dictionary) -> StringName: return line["id"]
		)
	assert_array(ids.call()).not_contains([&"edit_pokemon"])
	boxes.put(1, 4, _pichu({"nickname": "Bolt"}))
	assert_array(ids.call()).contains([&"edit_pokemon"])
	assert_array(_shown(_editor.pokemon_lines())).is_equal(["%s: 1" % boxes.name(1)])
	_world.party.add(_pichu())
	var lines := _editor.pokemon_lines()
	assert_array(_shown(lines)).is_equal(["Pichu Lv. 10", "%s: 1" % boxes.name(1)])
	assert_array(_shown((lines[1]["lines"] as Callable).call())).is_equal(["Bolt Lv. 10"])
	boxes.take(1, 4)
	_world.party.remove(0)
	assert_array(ids.call()).not_contains([&"edit_pokemon"])


func test_a_pokemon_lists_what_may_be_changed_with_what_it_is() -> void:
	var pichu := _pichu()
	_world.party.add(pichu)
	assert_array(_shown(_editor.field_lines(pichu))).is_equal(
		[
			"Species: Pichu",
			"Form: 0",
			"Level: 10",
			"IVs",
			"EVs",
			"Nature: Hardy",
			"Ability: Static",
			"Move 1: Tackle",
			"Move 2: none",
			"Held item: none",
			"Shiny: no"
		]
	)


func test_a_fused_one_keeps_its_species_and_form_an_egg_holds_nothing() -> void:
	var fused := _pichu()
	fused.fusion = _pichu()
	assert_array(_shown(_editor.field_lines(fused)).slice(0, 1)).is_equal(["Level: 10"])
	var egg := _pichu()
	_world.pokemon.make_egg(egg)
	var lines := _shown(_editor.field_lines(egg))
	assert_array(lines).contains(["Species: Pichu"])
	assert_array(lines).not_contains(["Held item: none"])


func test_a_species_chosen_goes_up_a_page_and_the_party_is_told() -> void:
	var pichu := _pichu()
	_world.party.add(pichu)
	_watch()
	var lines := _editor.species_lines(pichu)
	# By national number.
	assert_array(_shown(lines)).is_equal(["Magnemite", "Chansey", "Tauros", "Pichu"])
	var at := _shown(lines).find("Magnemite")
	assert_that((lines[at]["action"] as Callable).call()).is_equal(_Debug.BACK)
	assert_that(pichu.species).is_equal(&"magnemite")
	assert_that(_changes).is_equal({"party": 1, "boxes": 1})
	assert_bool(_world.pokedex.is_caught(&"magnemite")).is_true()


func test_a_new_species_keeps_the_level_the_hp_lost_and_fits_ability_and_gender() -> void:
	var pichu := _pichu()
	pichu.ability_index = 2
	pichu.ability = &"lightning_rod"
	pichu.hp = pichu.max_hp() - 7
	var known := pichu.moves[0].move
	_editor.set_species(pichu, &"chansey")
	assert_that(pichu.ability).is_equal(&"healer")
	assert_int(pichu.gender).is_equal(WgPokemon.Gender.FEMALE)
	_editor.set_species(pichu, &"magnemite")
	assert_that(pichu.ability).is_equal(&"sturdy")
	assert_int(pichu.ability_index).is_equal(0)
	assert_int(pichu.gender).is_equal(WgPokemon.Gender.NONE)
	assert_int(pichu.level).is_equal(10)
	assert_int(pichu.experience).is_equal(WgExperience.total(1, 10))
	assert_int(pichu.experience).is_not_equal(WgExperience.total(0, 10))
	assert_int(pichu.hp).is_equal(pichu.max_hp() - 7)
	assert_that(pichu.moves[0].move).is_equal(known)
	_editor.set_species(pichu, &"pichu")
	assert_int(pichu.gender).is_equal(WgPokemon.Gender.MALE)
	_editor.set_species(pichu, &"chansey")
	assert_int(pichu.gender).is_equal(WgPokemon.Gender.FEMALE)
	_editor.set_species(pichu, &"tauros")
	assert_int(pichu.gender).is_equal(WgPokemon.Gender.MALE)


func test_an_egg_s_new_species_is_not_caught() -> void:
	var egg := _pichu()
	_world.pokemon.make_egg(egg)
	_editor.set_species(egg, &"magnemite")
	assert_that(egg.species).is_equal(&"magnemite")
	assert_bool(_world.pokedex.is_caught(&"magnemite")).is_false()


func test_a_form_is_listed_by_number_and_name_and_taken() -> void:
	var pichu := _pichu()
	var lines := _editor.form_lines(pichu)
	assert_array(_shown(lines)).is_equal(["0", "3: Spiky"])
	(lines[1]["action"] as Callable).call()
	assert_int(pichu.form).is_equal(3)
	assert_array(_shown(_editor.field_lines(pichu))).contains(["Form: 3: Spiky"])
	var lone := _world.pokemon.make(&"tauros", 5)
	assert_array(_shown(_editor.field_lines(lone)).slice(1, 2)).is_equal(["Level: 5"])


func test_a_level_is_asked_over_the_tools_up_to_the_limit_the_hp_lost_kept() -> void:
	_world.pokemon.level_limit = 60
	var pichu := _pichu()
	pichu.hp = pichu.max_hp() - 3
	_world.party.add(pichu)
	var screen := _world.debug.open() as WgDebugScreen
	screen.pages.append(
		{"title": "Pichu", "lines": func() -> Array: return _editor.field_lines(pichu)}
	)
	screen.cursor = 2
	screen.refresh()
	_press("ui_accept")
	assert_str(_answer(["ui_down", "ui_accept"])).is_equal("Which level? 10")
	assert_int(pichu.level).is_equal(9)
	assert_int(pichu.experience).is_equal(WgExperience.total(0, 9))
	assert_int(pichu.hp).is_equal(pichu.max_hp() - 3)
	assert_bool(screen.is_closed()).is_false()
	assert_str(screen.labels()[2]).is_equal("Level: 9")
	assert_int(screen.cursor).is_equal(2)
	# From 1, down goes round to the limit.
	_editor.set_level(pichu, 1)
	assert_int(pichu.hp).is_greater(0)
	screen.refresh()
	# The box closes on the next frame.
	await get_tree().process_frame
	_press("ui_accept")
	_answer(["ui_down", "ui_accept"])
	assert_int(pichu.level).is_equal(60)
	await get_tree().process_frame
	_press("ui_accept")
	_answer(["ui_down", "ui_cancel"])
	assert_int(pichu.level).is_equal(60)


func test_the_hp_never_falls_to_0_and_a_fainted_one_stays_so() -> void:
	var pichu := _pichu()
	_editor.set_level(pichu, 50)
	pichu.hp = 1
	_editor.set_level(pichu, 2)
	assert_int(pichu.hp).is_equal(1)
	pichu.set_hp(0)
	_editor.set_level(pichu, 50)
	assert_int(pichu.hp).is_equal(0)


func test_an_iv_goes_to_31_an_ev_to_what_the_config_leaves() -> void:
	_world.pokemon.config().max_ev = 100
	_world.pokemon.config().max_ev_total = 130
	var pichu := _pichu()
	assert_array(_shown(_editor.iv_lines(pichu)).slice(0, 2)).is_equal(["HP: 0", "Attack: 0"])
	var full := pichu.max_hp() == pichu.hp
	(_editor.iv_lines(pichu)[0]["action"] as Callable).call()
	assert_str(_answer(["ui_down", "ui_accept"])).is_equal("HP 0")
	assert_int(pichu.ivs[&"hp"]).is_equal(31)
	assert_bool(full and pichu.max_hp() == pichu.hp).is_true()
	(_editor.ev_lines(pichu)[0]["action"] as Callable).call()
	_answer(["ui_down", "ui_accept"])
	assert_int(pichu.evs[&"hp"]).is_equal(100)
	(_editor.ev_lines(pichu)[1]["action"] as Callable).call()
	_answer(["ui_down", "ui_accept"])
	assert_int(pichu.evs[&"attack"]).is_equal(30)
	assert_array(_shown(_editor.ev_lines(pichu)).slice(0, 2)).is_equal(["HP: 100", "Attack: 30"])


func test_a_nature_is_taken_by_its_number() -> void:
	var pichu := _pichu()
	var lines := _editor.nature_lines(pichu)
	assert_array(_shown(lines)).is_equal(["Hardy", "Bold"])
	assert_that((lines[1]["action"] as Callable).call()).is_equal(_Debug.BACK)
	assert_int(pichu.nature).is_equal(1)


func test_its_form_s_abilities_come_first_at_their_place_then_every_other() -> void:
	var pichu := _pichu()
	var lines := _editor.ability_lines(pichu)
	assert_array(_shown(lines)).is_equal(
		["Static", "Lightning Rod", "Adaptability", "Cure", "Healer", "Sturdy"]
	)
	(lines[1]["action"] as Callable).call()
	assert_that(pichu.ability).is_equal(&"lightning_rod")
	assert_int(pichu.ability_index).is_equal(2)
	(lines[2]["action"] as Callable).call()
	assert_that(pichu.ability).is_equal(&"adaptability")
	assert_int(pichu.ability_index).is_equal(-1)


func test_a_move_is_replaced_added_or_forgotten_but_the_only_one() -> void:
	var pichu := _pichu()
	assert_array(_shown(_editor.move_lines(pichu, 0))).is_equal(
		["Agility", "Growl", "Surf", "Thunder"]
	)
	(_editor.move_lines(pichu, 1)[3]["action"] as Callable).call()
	(_editor.move_lines(pichu, 0)[2]["action"] as Callable).call()
	var known := func() -> Array:
		return pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move)
	assert_array(known.call()).is_equal([&"growl", &"thunder"])
	assert_array(_shown(_editor.move_lines(pichu, 0)).slice(0, 2)).is_equal(["none", "Agility"])
	assert_array(_shown(_editor.move_lines(pichu, 2)).slice(0, 1)).is_equal(["Agility"])
	(_editor.move_lines(pichu, 0)[0]["action"] as Callable).call()
	assert_array(known.call()).is_equal([&"thunder"])
	for move: StringName in [&"surf", &"growl", &"tackle"]:
		_editor.set_move(pichu, 3, move)
	var labels := _shown(_editor.field_lines(pichu))
	assert_array(labels).contains(["Move 4: Tackle"])
	assert_array(labels).not_contains(["Move 5: none"])


func test_an_item_a_pokemon_can_hold_is_given_the_bag_untouched() -> void:
	var pichu := _pichu()
	var lines := _editor.item_lines(pichu)
	assert_array(_shown(lines)).is_equal(["none", "Oran Berry"])
	(lines[1]["action"] as Callable).call()
	assert_that(pichu.held_item).is_equal(&"oran_berry")
	assert_int(_world.bag.count(&"oran_berry")).is_equal(0)
	assert_array(_shown(_editor.field_lines(pichu))).contains(["Held item: Oran Berry"])
	(lines[0]["action"] as Callable).call()
	assert_that(pichu.held_item).is_equal(&"")


func test_shiny_turns_over_in_place() -> void:
	var pichu := _pichu()
	var line: Dictionary = _editor.field_lines(pichu).back()
	assert_bool((line["action"] as Callable).call()).is_true()
	assert_bool(pichu.is_shiny()).is_true()
	assert_str(_shown(_editor.field_lines(pichu)).back()).is_equal("Shiny: yes")
	(line["action"] as Callable).call()
	assert_bool(pichu.is_shiny()).is_false()


func test_a_box_s_pokemon_changed_is_saved_so() -> void:
	var boxes := _world.services.boxes
	boxes.put(0, 0, _pichu())
	_editor.set_level(boxes.at(0, 0), 42)
	boxes.restore(boxes.state())
	assert_int(boxes.at(0, 0).level).is_equal(42)
