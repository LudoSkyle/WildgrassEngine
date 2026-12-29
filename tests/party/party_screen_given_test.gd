extends GdUnitTestSuite

# The party screen showing other Pokémon than the party's (feature 25):
# `Wildgrass.party.choose()`'s `pokemon`. Keys simulated, the message box
# written at once.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _names := Translation.new()


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_world.sandbox.write_json(
		"config/bag.json", {"pockets": [{"id": "medicine", "name": "Medicine"}]}
	)
	_names.locale = "en"
	for id: String in ["pichu", "eevee", "ralts"]:
		_names.add_message("test.species.%s" % id, id.capitalize())
		var species := WgSpecies.new()
		species.id = StringName(id)
		species.name = "test.species.%s" % id
		var form := WgSpeciesForm.new()
		for stat: StringName in [
			&"hp", &"attack", &"defense", &"speed", &"special_attack", &"special_defense"
		]:
			form.base_stats[stat] = 40
		form.abilities.assign([&"static"])
		form.female_rate = -1.0
		species.forms.append(form)
		_world.species.register(species)
	TranslationServer.add_translation(_names)
	var move := WgMove.new()
	move.id = &"tackle"
	move.name = "Tackle"
	_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var potion := _item(&"potion", "Potion", &"medicine", true)
	potion.kind = &"heal"
	potion.usable = true
	potion.data = {"hp": 20}


func after_test() -> void:
	TranslationServer.remove_translation(_names)
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, item_name: String, pocket: StringName, holdable: bool) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.name = item_name
	item.pocket = pocket
	item.holdable = holdable
	_world.items.register(item)
	return item


## Pokémon of the party, in order: `[species, options]` each.
func _party(made: Array) -> void:
	for entry: Array in made:
		var options: Dictionary = entry[1] if entry.size() > 1 else {}
		var pokemon := _world.pokemon.make(
			entry[0], int(options.get("level", 10)), {"moves": options.get("moves", [&"tackle"])}
		)
		pokemon.gender = options.get("gender", WgPokemon.Gender.NONE)
		pokemon.held_item = options.get("held", &"")
		if options.has("hp"):
			pokemon.hp = options["hp"]
		pokemon.status = options.get("status", &"")
		pokemon.steps_left = options.get("egg", 0)
		_world.party.add(pokemon)


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Writes the message under way at once.
func _write() -> void:
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)


func _box_text() -> String:
	return _world.dialogue.box.shown_text()


## The choices shown, a disabled one in brackets.
func _choices() -> Array[String]:
	var shown: Array[String] = []
	for child: Node in _world.dialogue.box.get_node("Choices").get_children():
		var button := child as Button
		if button.visible:
			shown.append("[%s]" % button.text if button.disabled else button.text)
	return shown


## Asks what to do with the Pokémon under the cursor, then takes the choice
## `what`: its place (0 the first) or its words; lets what follows begin.
func _choose(what: Variant) -> void:
	_press("ui_accept")
	_write()
	var at: int = _choices().find(what) if what is String else int(what)
	(
		assert_int(at)
		. override_failure_message("no choice %s in %s" % [what, _choices()])
		. is_greater_equal(0)
	)
	for _down in at:
		_press("ui_down")
	_press("ui_accept")
	await _settle()


## A few frames: a box closes, the next one opens.
func _settle() -> void:
	for _frame in 3:
		await get_tree().process_frame


func _place(screen: WgPartyScreen, at: int) -> WgPartyPlace:
	return screen.get_node("Places").get_child(at) as WgPartyPlace


func _text(place: WgPartyPlace, node: String) -> String:
	return (place.get_node(node) as Label).text


## `choose(options)` run aside: its answer lands in the array given.
func _choosing(options: Dictionary, answer: Array) -> void:
	answer.append(await _world.party.choose(options))


func _note(screen: WgPartyScreen, at: int) -> String:
	var label := _place(screen, at).get_node("Item") as Label
	return label.text if label.visible else ""


## Pokémon of no party, as a box's or a trainer's.
func _others(ids: Array[StringName]) -> Array[WgPokemon]:
	var made: Array[WgPokemon] = []
	for id in ids:
		made.append(_world.pokemon.make(id, 5))
	return made


func _logged(text: String) -> int:
	return _world.logged.filter(func(line: String) -> bool: return line.contains(text)).size()


func test_choose_shows_the_pokemon_given_and_answers_the_index_among_them() -> void:
	# The player's party empty: it neither keeps it shut nor shuts it.
	var others := _others([&"eevee", &"ralts"])
	var answer := []
	_choosing({"pokemon": others}, answer)
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	_world.party.changed.emit()
	assert_bool(screen.is_closed()).is_false()
	assert_array(screen.shown()).is_equal(others)
	assert_array([screen.pokemon_at(1), screen.pokemon_at(2), screen.pokemon_at(-1)]).is_equal(
		[others[1], null, null]
	)
	assert_str(_text(_place(screen, 0), "Name")).is_equal("Eevee")
	_press("ui_right")
	await _choose(0)
	assert_array([answer, _world.story.value(&"party_chosen")]).is_equal([[1], 1])
	# Given nothing, the party's again.
	_party([[&"pichu"]])
	_choosing({}, answer)
	await _settle()
	assert_array((_world.screens.top() as WgPartyScreen).shown()).is_equal(_world.party.all())


func test_a_team_is_made_of_the_pokemon_given_the_party_untouched() -> void:
	_party([[&"eevee"], [&"pichu"]])
	var own := _world.party.all()
	var others := _others([&"pichu", &"eevee", &"ralts"])
	var answer := []
	var asked := {"mode": &"team", "count": 1, "excluded": [&"eevee"], "pokemon": others}
	_choosing(asked, answer)
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_array([_note(screen, 0), _note(screen, 1), _note(screen, 2)]).is_equal(
		["Not entered", "Banned", "Not entered"]
	)
	await _choose(0)
	assert_str(_note(screen, 0)).is_equal("First")
	await _choose(0)
	assert_str(_note(screen, 0)).is_equal("Not entered")
	_press("ui_right")
	_press("ui_right")
	await _choose(0)
	await _choose(1)
	assert_array(_world.party.chosen_team()).is_equal([others[2]])
	assert_array(_world.party.all()).is_equal(own)


func test_an_item_is_given_to_one_of_the_pokemon_given() -> void:
	_party([[&"pichu"]])
	_world.bag.add(&"potion", 1)
	var others := _others([&"eevee", &"ralts"])
	var answer := []
	_choosing({"mode": &"give", "item": &"potion", "pokemon": others}, answer)
	await _settle()
	_press("ui_right")
	await _choose(0)
	_write()
	assert_str(_box_text()).is_equal("Ralts is now holding the Potion.")
	_press("ui_accept")
	await _settle()
	assert_array([answer, others[1].held_item, _world.bag.count(&"potion")]).is_equal(
		[[1], &"potion", 0]
	)
	assert_str(_world.party.at(0).held_item).is_empty()


func test_no_pokemon_more_than_six_something_else_or_a_mode_of_the_party_s_is_refused() -> void:
	_party([[&"pichu"]])
	var answer := []
	await _choosing({"pokemon": []}, answer)
	await _choosing(
		{
			"pokemon":
			_others([&"eevee", &"eevee", &"eevee", &"eevee", &"eevee", &"eevee", &"eevee"])
		},
		answer
	)
	assert_int(_logged("Pokémon: from 1 to 6")).is_equal(2)
	await _choosing({"pokemon": [null]}, answer)
	assert_int(_logged("something else than a Pokémon")).is_equal(1)
	for mode: StringName in [&"menu", &"fuse", &"separate"]:
		await _choosing({"mode": mode, "pokemon": _others([&"eevee"])}, answer)
		assert_int(_logged("mode '%s' takes no other Pokémon" % mode)).is_equal(1)
	assert_array(answer).is_equal([-1, -1, -1, -1, -1, -1])


func test_an_item_is_used_on_one_of_the_pokemon_given() -> void:
	var own := _world.pokemon.make(&"pichu", 5)
	_world.party.add(own)
	own.hp = 1
	var others := _others([&"pichu", &"eevee"])
	others[1].hp = 1
	_world.bag.add(&"potion", 1)
	var got := []
	_choosing({"mode": &"use", "item": &"potion", "pokemon": others}, got)
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_array([_note(screen, 0), _note(screen, 1)]).is_equal(["UNABLE!", "ABLE!"])
	_press("ui_right")
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	_write()
	_press("ui_accept")
	await _settle()
	# The bag is the one that takes what it used.
	assert_array([got, others[1].hp > 1, own.hp, _world.bag.count(&"potion")]).is_equal(
		[[1], true, 1, 1]
	)
