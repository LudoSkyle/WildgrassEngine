extends GdUnitTestSuite

# Using an item on a Pokémon (features 8 and 25): the engine's kinds, the
# party screen's `use` mode, the bag's use; Pokémon made by the tests'
# maker, keys simulated, the message box written at once.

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
	_names.add_message("test.species.pichu", "Pichu")
	_names.add_message("test.species.eevee", "Eevee")
	TranslationServer.add_translation(_names)
	for id: StringName in [&"pichu", &"eevee"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = "test.species.%s" % id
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
		form.female_rate = -1.0
		if id == &"pichu":
			form.moves.append({"move": &"work_up", "how": &"tm", "level": 0})
			form.moves.append({"move": &"swift", "how": &"level", "level": 99})
			form.evolutions.append(
				{
					"species": &"eevee",
					"form": 0,
					"conditions": [{"type": &"stone", "value": "thunder_stone"}]
				}
			)
		species.forms.append(form)
		_world.species.register(species)
	for move_id: StringName in [&"tackle", &"growl", &"work_up"]:
		var move := WgMove.new()
		move.id = move_id
		move.name = String(move_id).capitalize()
		move.pp = 35 if move_id == &"tackle" else 40
		_world.moves.register(move)
	for at in 2:
		var nature := WgNature.new()
		nature.id = [&"hardy", &"adamant"][at]
		nature.number = at
		if at == 1:
			nature.stats.assign({&"attack": 110, &"special_attack": 90})
		_world.natures.register(nature)
	_item(&"potion", "Potion", &"heal", {"hp": 20})
	_item(&"super_potion", "Super Potion", &"heal", {"hp_rate": 0.5, "friendship": -3})
	_item(&"antidote", "Antidote", &"heal", {"statuses": [&"poison", &"toxic"]})
	_item(
		&"full_restore",
		"Full Restore",
		&"heal",
		{
			"hp_rate": 1.0,
			"statuses": [&"poison", &"paralysis", &"burn", &"sleep", &"freeze", &"toxic"]
		}
	)
	_item(&"revive", "Revive", &"heal", {"hp_rate": 0.5, "statuses": [&"fainted"]})
	_item(&"drop", "Drop", &"heal", {"hp_rate": 0.001})
	_item(&"ether", "Ether", &"pp", {"pp": 10})
	_item(&"elixir", "Elixir", &"all_pp", {"pp": 10})
	_item(&"pp_up", "PP Up", &"pp_up", {})
	_item(&"pp_max", "PP Max", &"pp_up", {"max": true})
	_item(&"protein", "Protein", &"ev", {"stat": &"attack", "count": 10}).plural = "Proteins"
	_item(&"pomeg", "Pomeg Berry", &"ev", {"stat": &"hp", "count": -10, "friendship": 2})
	_item(&"adamant_mint", "Adamant Mint", &"nature", {"nature": &"adamant"})
	_item(&"tm01", "TM01 Work Up", &"tech", {"move": &"work_up"}).consumed = false
	_item(&"tr01", "TR01 Work Up", &"tech", {"move": &"work_up"})
	_item(&"tm02", "TM02 Swift", &"tech", {"move": &"swift"})
	_item(&"thunder_stone", "Thunder Stone", &"stone", {})
	var candy := _item(
		&"rare_candy", "Rare Candy", &"level_increase", {"levels": 1, "friendship": 5}
	)
	candy.plural = "Rare Candies"
	_item(&"exp_candy", "Exp. Candy", &"experience", {"experience": 400}).plural = "Exp. Candies"
	_item(&"fire_stone", "Fire Stone", &"stone", {})


func after_test() -> void:
	TranslationServer.remove_translation(_names)
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, item_name: String, kind: StringName, data: Dictionary) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.name = item_name
	item.kind = kind
	item.pocket = &"medicine"
	item.usable = true
	item.data = data
	_world.items.register(item)
	return item


func _make(species: StringName, options := {}) -> WgPokemon:
	var pokemon := _world.pokemon.make(species, 10, {"moves": [&"tackle", &"growl"]})
	for key: String in options:
		pokemon.set(key, options[key])
	_world.party.add(pokemon)
	return pokemon


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _write() -> void:
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)


func _box_text() -> String:
	return _world.dialogue.box.shown_text()


func _choices() -> Array[String]:
	var shown: Array[String] = []
	for child: Node in _world.dialogue.box.get_node("Choices").get_children():
		var button := child as Button
		if button.visible:
			shown.append("[%s]" % button.text if button.disabled else button.text)
	return shown


func _settle() -> void:
	for _frame in 3:
		await get_tree().process_frame


## The effect of `id` on `pokemon`, its messages written and read: what
## `can` says, then what `use` returns and the lines said.
func _apply(id: StringName, pokemon: WgPokemon) -> Array:
	var item := _world.items.item(id)
	var how := _world.items.pokemon_use_of(item)
	var said: Array[String] = []
	var could := bool((how["can"] as Callable).call(item, pokemon))
	var run := [null]
	var running := func() -> void: run[0] = await (how["use"] as Callable).call(item, pokemon)
	running.call()
	while run[0] == null:
		await get_tree().process_frame
		if _world.dialogue.is_open() and _world.dialogue.box != null:
			_write()
			if said.is_empty() or said.back() != _box_text():
				said.append(_box_text())
			_press("ui_accept")
	return [could, run[0], said]


func test_heal_restores_hp_and_cures_its_statuses_and_says_so() -> void:
	var pichu := _make(&"pichu")
	var most := pichu.max_hp()
	(
		assert_bool(
			(_world.items.pokemon_use_of(_world.items.item(&"potion"))["can"] as Callable).call(
				_world.items.item(&"potion"), pichu
			)
		)
		. is_false()
	)
	pichu.hp = most - 15
	assert_array(await _apply(&"potion", pichu)).is_equal([true, 1, ["Pichu recovered 15 HP."]])
	assert_int(pichu.hp).is_equal(most)
	pichu.status = &"toxic"
	pichu.status_count = 3
	assert_array(await _apply(&"antidote", pichu)).is_equal(
		[true, 1, ["Pichu was cured of poisoning."]]
	)
	assert_array([pichu.status, pichu.status_count]).is_equal([&"", 0])
	# A status it doesn't cure: nothing to do.
	pichu.status = &"paralysis"
	var antidote := _world.items.item(&"antidote")
	(
		assert_bool(
			(_world.items.pokemon_use_of(antidote)["can"] as Callable).call(antidote, pichu)
		)
		. is_false()
	)
	# A status of the game's own: its own words.
	pichu.status = &"fear"
	_item(&"tonic", "Tonic", &"heal", {"statuses": [&"fear"]})
	assert_array(await _apply(&"tonic", pichu)).is_equal([true, 1, ["wg.use.cured.fear"]])
	# A rate too small still gives 1.
	pichu.hp = most - 5
	assert_array(await _apply(&"drop", pichu)).is_equal([true, 1, ["Pichu recovered 1 HP."]])
	pichu.hp = 1
	pichu.status = &"sleep"
	assert_array(await _apply(&"full_restore", pichu)).is_equal(
		[true, 1, ["Pichu recovered %d HP." % (most - 1), "Pichu woke up!"]]
	)
	# A rate gives at least 1, friendship moves and stays within 0 to 255.
	pichu.hp = 1
	pichu.friendship = 2
	await _apply(&"super_potion", pichu)
	assert_int(pichu.friendship).is_equal(0)


func test_a_fainted_one_only_takes_a_revive_and_an_egg_nothing() -> void:
	var pichu := _make(&"pichu", {"hp": 0})
	var item := _world.items.item(&"potion")
	var how := _world.items.pokemon_use_of(item)
	assert_bool((how["can"] as Callable).call(item, pichu)).is_false()
	var revive := _world.items.item(&"revive")
	var revives := _world.items.pokemon_use_of(revive)
	assert_bool((revives["can"] as Callable).call(revive, _make(&"eevee"))).is_false()
	assert_array(await _apply(&"revive", pichu)).is_equal(
		[true, 1, ["Pichu recovered %d HP." % (pichu.max_hp() / 2)]]
	)
	var egg := _make(&"eevee", {"steps_left": 100})
	egg.hp = 1
	egg.status = &"poison"
	for id: StringName in [
		&"potion",
		&"antidote",
		&"revive",
		&"ether",
		&"elixir",
		&"pp_up",
		&"protein",
		&"adamant_mint"
	]:
		var found := _world.items.item(id)
		(
			assert_bool((_world.items.pokemon_use_of(found)["can"] as Callable).call(found, egg))
			. override_failure_message(String(id))
			. is_false()
		)


func test_pp_items_work_on_a_move_or_on_every_move() -> void:
	var pichu := _make(&"pichu")
	var ether := _world.items.item(&"ether")
	var how := _world.items.pokemon_use_of(ether)
	assert_bool((how["can"] as Callable).call(ether, pichu)).is_false()
	pichu.moves[0].pp = 1
	pichu.moves[1].pp = 38
	assert_bool((how["can"] as Callable).call(ether, pichu)).is_true()
	assert_bool((how["move_can"] as Callable).call(ether, pichu, pichu.moves[0])).is_true()
	assert_bool((how["move_can"] as Callable).call(ether, pichu, pichu.moves[1])).is_true()
	pichu.moves[1].pp = 40
	assert_bool((how["move_can"] as Callable).call(ether, pichu, pichu.moves[1])).is_false()
	assert_str(how["move_text"]).is_equal("wg.party.which_move_pp")
	(how["move_use"] as Callable).call(ether, pichu, pichu.moves[0])
	assert_int(pichu.moves[0].pp).is_equal(11)
	# Never past its most.
	pichu.moves[0].pp = 30
	(how["move_use"] as Callable).call(ether, pichu, pichu.moves[0])
	assert_int(pichu.moves[0].pp).is_equal(35)
	pichu.moves[0].pp = 11
	pichu.moves[1].pp = 35
	assert_array(await _apply(&"elixir", pichu)).is_equal([true, 1, ["PP was restored."]])
	assert_array([pichu.moves[0].pp, pichu.moves[1].pp]).is_equal([21, 40])


func test_pp_up_raises_a_move_s_pp_by_a_fifth_up_to_eight_fifths() -> void:
	var pichu := _make(&"pichu")
	var up := _world.items.item(&"pp_up")
	var how := _world.items.pokemon_use_of(up)
	var tackle := pichu.moves[0]
	tackle.pp = 3
	(how["move_use"] as Callable).call(up, pichu, tackle)
	assert_array([tackle.max_pp, tackle.pp]).is_equal([42, 42])
	for _time in 3:
		(how["move_use"] as Callable).call(up, pichu, tackle)
	assert_int(tackle.max_pp).is_equal(56)
	assert_bool((how["move_can"] as Callable).call(up, pichu, tackle)).is_false()
	var top := _world.items.item(&"pp_max")
	(_world.items.pokemon_use_of(top)["move_use"] as Callable).call(top, pichu, pichu.moves[1])
	assert_int(pichu.moves[1].max_pp).is_equal(64)
	assert_bool((_world.items.pokemon_use_of(top)["can"] as Callable).call(top, pichu)).is_false()


func test_ev_items_ask_how_many_and_stop_at_the_limits() -> void:
	# The config was read as the maker was reset: changed in place.
	var config := _world.config.get_config(&"pokemon") as WgPokemonConfig
	config.max_ev = 30
	config.max_ev_total = 50
	var pichu := _make(&"pichu")
	pichu.evs[&"hp"] = 25
	_world.bag.add(&"protein", 5)
	var protein := _world.items.item(&"protein")
	var how := _world.items.pokemon_use_of(protein)
	assert_bool((how["can"] as Callable).call(protein, pichu)).is_true()
	var run := [null]
	var running := func() -> void: run[0] = await (how["use"] as Callable).call(protein, pichu)
	running.call()
	_write()
	assert_str(_box_text()).is_equal("How many Proteins would you like to use?")
	# Up to those that still change something: 25 left to the total, 3.
	assert_str((_world.dialogue.box.get_node("Number/Value") as Label).text).is_equal("3")
	_press("ui_accept")
	_write()
	assert_str(_box_text()).is_equal("Pichu's base Attack rose!")
	_press("ui_accept")
	await _settle()
	assert_array([run[0], pichu.evs[&"attack"]]).is_equal([3, 25])
	assert_bool((how["can"] as Callable).call(protein, pichu)).is_false()
	# Lowering, one at a time when one is enough: no question.
	pichu.evs[&"hp"] = 5
	assert_array(await _apply(&"pomeg", pichu)).is_equal([true, 1, ["Pichu's base HP fell!"]])
	assert_int(pichu.evs[&"hp"]).is_equal(0)
	(
		assert_bool(
			(_world.items.pokemon_use_of(_world.items.item(&"pomeg"))["can"] as Callable).call(
				_world.items.item(&"pomeg"), pichu
			)
		)
		. is_false()
	)


func test_an_ev_item_stops_at_its_stat_s_max_ev() -> void:
	var config := _world.config.get_config(&"pokemon") as WgPokemonConfig
	config.max_ev = 30
	var pichu := _make(&"pichu")
	pichu.evs[&"attack"] = 25
	_world.bag.add(&"protein", 5)
	# One enough, not asked: Attack at 30, not 35, and no more.
	assert_array(await _apply(&"protein", pichu)).is_equal([true, 1, ["Pichu's base Attack rose!"]])
	var protein := _world.items.item(&"protein")
	(
		assert_array(
			[
				pichu.evs[&"attack"],
				(_world.items.pokemon_use_of(protein)["can"] as Callable).call(protein, pichu)
			]
		)
		. is_equal([30, false])
	)


func test_a_mint_changes_the_nature() -> void:
	var pichu := _make(&"pichu", {"nature": 0})
	assert_array(await _apply(&"adamant_mint", pichu)).is_equal(
		[true, 1, ["Pichu's stats may have changed due to the effects of the Adamant Mint!"]]
	)
	assert_int(pichu.nature).is_equal(1)
	var mint := _world.items.item(&"adamant_mint")
	assert_bool((_world.items.pokemon_use_of(mint)["can"] as Callable).call(mint, pichu)).is_false()


## The bag's use of `id` run aside, its result in `got`.
func _using(id: StringName, got: Array) -> void:
	got.append(await _world.bag.use(id))


func _party_screen() -> WgPartyScreen:
	return _world.screens.top() as WgPartyScreen


func _notes(screen: WgPartyScreen) -> Array:
	return screen.get_node("Places").get_children().map(
		func(place: WgPartyPlace) -> String: return (place.get_node(place.item_name) as Label).text
	)


func test_the_bag_s_use_opens_the_party_says_who_it_helps_an_egg_unable_and_uses_it_up() -> void:
	var pichu := _make(&"pichu")
	var eevee := _make(&"eevee")
	eevee.hp = 1
	var egg := _make(&"pichu", {"steps_left": 10})
	egg.hp = 1
	_world.bag.add(&"potion", 2)
	assert_bool(_world.bag.can_use(&"potion")).is_true()
	var got := []
	_using(&"potion", got)
	await _settle()
	var screen := _party_screen()
	assert_str(screen.mode).is_equal("use")
	assert_str((screen.get_node("Prompt") as Label).text).is_equal("Use on which Pokémon?")
	# An egg's place answers too: Unable.
	assert_array(_notes(screen)).is_equal(["UNABLE!", "ABLE!", "UNABLE!"])
	# One it can't help: said, and the screen stays.
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Use", "Cancel"])
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("It won't have any effect.")
	_press("ui_accept")
	await _settle()
	assert_object(_party_screen()).is_same(screen)
	_press("ui_right")
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("Eevee recovered 20 HP.")
	_press("ui_accept")
	await _settle()
	assert_bool(is_instance_valid(screen)).is_false()
	assert_array(got).is_equal([true])
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	assert_int(pichu.hp).is_equal(pichu.max_hp())


func test_cancelled_nothing_is_used_and_with_no_pokemon_it_says_so() -> void:
	_world.bag.add(&"potion")
	var got := []
	_using(&"potion", got)
	_write()
	assert_str(_box_text()).is_equal("There's no Pokémon.")
	_press("ui_accept")
	await _settle()
	assert_array(got).is_equal([false])
	assert_object(_world.screens.top()).is_null()
	_make(&"pichu").hp = 1
	got.clear()
	_using(&"potion", got)
	await _settle()
	_press("ui_cancel")
	await _settle()
	assert_array(got).is_equal([false])
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_a_move_is_chosen_on_the_summary_one_it_cannot_help_said_and_cancel_goes_back() -> void:
	_world.screens.register(&"summary", "res://addons/wildgrass/party/summary_screen.tscn")
	var pichu := _make(&"pichu")
	pichu.moves[0].pp = 5
	_world.bag.add(&"ether")
	var got := []
	_using(&"ether", got)
	await _settle()
	var screen := _party_screen()
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	# The summary of the Pokémon, on Moves, the cursor on Tackle; Growl's PP
	# are full.
	var summary := _world.screens.top() as WgSummaryScreen
	assert_bool(summary.choosing_move).is_true()
	assert_str(summary.move_question).is_equal("wg.party.which_move_pp")
	assert_object(summary.pokemon).is_same(pichu)
	assert_int(summary.move_cursor).is_equal(0)
	_press("ui_right")
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("It won't have any effect.")
	_press("ui_accept")
	await _settle()
	_press("ui_cancel")
	await _settle()
	assert_object(_party_screen()).is_same(screen)
	assert_int(_world.bag.count(&"ether")).is_equal(1)
	assert_int(pichu.moves[0].pp).is_equal(5)
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("PP was restored.")
	_press("ui_accept")
	await _settle()
	assert_array([got, pichu.moves[0].pp, _world.bag.count(&"ether")]).is_equal([[true], 15, 0])


func test_without_a_summary_screen_no_move_is_chosen_and_nothing_used() -> void:
	var pichu := _make(&"pichu")
	pichu.moves[0].pp = 5
	_world.bag.add(&"ether")
	var got := []
	_using(&"ether", got)
	await _settle()
	var screen := _party_screen()
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	assert_object(_world.screens.top()).is_same(screen)
	assert_array([pichu.moves[0].pp, _world.bag.count(&"ether")]).is_equal([5, 1])


func test_an_ev_item_takes_from_the_bag_as_many_as_used() -> void:
	_make(&"pichu")
	_world.bag.add(&"protein", 5)
	var got := []
	_using(&"protein", got)
	await _settle()
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	_write()
	_press("ui_down")
	_press("ui_accept")
	await _settle()
	_write()
	_press("ui_accept")
	await _settle()
	assert_array([got, _world.bag.count(&"protein")]).is_equal([[true], 1])
	# Cancelled at how many: none.
	_world.bag.add(&"protein", 4)
	got.clear()
	_using(&"protein", got)
	await _settle()
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	_write()
	_press("ui_cancel")
	await _settle()
	assert_object(_party_screen()).is_not_null()
	_press("ui_cancel")
	await _settle()
	assert_array([got, _world.bag.count(&"protein")]).is_equal([[false], 5])


func test_an_item_without_a_use_on_a_pokemon_is_refused_by_the_use_mode() -> void:
	_make(&"pichu")
	var screen := _world.screens.open(&"party", {"mode": &"use", "item": &"nope"}) as WgPartyScreen
	assert_bool(screen.is_closed()).is_true()
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("cannot use 'nope'")
			)
		)
		. has_size(1)
	)


func test_a_shortcut_s_key_uses_its_item_through_the_party_and_closes_once_used() -> void:
	var eevee := _make(&"eevee")
	eevee.hp = 1
	_world.bag.add(&"potion", 2)
	_world.bag.register(&"potion", &"up")
	var shortcuts := _world.screens.open(&"shortcuts")
	_press("ui_up")
	await _settle()
	assert_object(_party_screen()).is_not_null()
	# Cancelled: nothing used, the shortcuts still open.
	_press("ui_cancel")
	await _settle()
	assert_object(_world.screens.top()).is_same(shortcuts)
	assert_int(_world.bag.count(&"potion")).is_equal(2)
	_press("ui_up")
	await _settle()
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("Eevee recovered 20 HP.")
	_press("ui_accept")
	await _settle()
	assert_bool(is_instance_valid(shortcuts)).is_false()
	assert_object(_world.screens.top()).is_null()
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_a_tm_teaches_its_move_to_one_that_learns_it_by_tm_never_an_egg() -> void:
	var tm := _world.items.item(&"tm01")
	var can: Callable = _world.items.pokemon_use_of(tm)["can"]
	var pichu := _make(&"pichu")
	var egg := _make(&"pichu")
	egg.steps_left = 10
	assert_array([can.call(tm, pichu), can.call(tm, _make(&"eevee")), can.call(tm, egg)]).is_equal(
		[true, false, false]
	)
	# A move it learns by level, not from a TM: unable.
	var swift := _world.items.item(&"tm02")
	assert_bool(can.call(swift, pichu)).is_false()
	assert_array(await _apply(&"tm01", pichu)).is_equal([true, 1, ["Pichu learned Work Up!"]])
	assert_bool(pichu.knows(&"work_up")).is_true()
	# Known: "learned", neither able nor unable; out of its TMs too, as the
	# reference's.
	assert_object(can.call(tm, pichu)).is_null()
	var eevee := _make(&"eevee")
	eevee.learn(&"work_up")
	assert_object(can.call(tm, eevee)).is_null()
	egg.learn(&"work_up")
	assert_bool(can.call(tm, egg)).is_false()


func test_the_party_says_able_unable_learned_and_stays_open_after_a_tm() -> void:
	_make(&"pichu")
	_make(&"eevee")
	_make(&"pichu").learn(&"work_up")
	_world.bag.add(&"tm01")
	var got := []
	_using(&"tm01", got)
	await _settle()
	var screen := _party_screen()
	assert_array(_notes(screen)).is_equal(["ABLE!", "UNABLE!", "LEARNED"])
	(
		assert_array(
			screen.get_node("Places").get_children().map(
				func(place: WgPartyPlace) -> StringName: return place.note_kind
			)
		)
		. is_equal([&"able", &"unable", &"learned"])
	)
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	_write()
	assert_str(_box_text()).is_equal("Pichu learned Work Up!")
	_press("ui_accept")
	await _settle()
	# Another may learn it: the screen stays, its notes told again.
	assert_object(_party_screen()).is_same(screen)
	assert_array(_notes(screen)).is_equal(["LEARNED", "UNABLE!", "LEARNED"])
	_press("ui_cancel")
	await _settle()
	assert_array(got).is_equal([true])
	assert_int(_world.bag.count(&"tm01")).is_equal(1)


func test_a_consumed_tm_stays_while_one_is_left_and_closes_with_the_last() -> void:
	_make(&"pichu")
	_make(&"pichu")
	_world.bag.add(&"tr01", 2)
	var got := []
	_using(&"tr01", got)
	await _settle()
	var screen := _party_screen()
	for at in 2:
		if at == 1:
			_press("ui_right")
		_press("ui_accept")
		_write()
		_press("ui_accept")
		await _settle()
		_write()
		_press("ui_accept")
		await _settle()
		assert_bool(is_instance_valid(screen) and not screen.is_closed()).is_equal(at == 0)
	assert_array(got).is_equal([true])
	assert_int(_world.bag.count(&"tr01")).is_equal(0)


func test_a_stone_works_on_one_it_makes_evolve_never_an_egg_nor_one_holding_an_everstone() -> void:
	var stone := _world.items.item(&"thunder_stone")
	var can: Callable = _world.items.pokemon_use_of(stone)["can"]
	var pichu := _make(&"pichu")
	var egg := _make(&"pichu")
	egg.steps_left = 10
	var kept := _make(&"pichu")
	kept.held_item = &"everstone"
	(
		assert_array(
			[
				can.call(stone, pichu),
				can.call(stone, _make(&"eevee")),
				can.call(stone, egg),
				can.call(stone, kept),
				can.call(_world.items.item(&"fire_stone"), pichu)
			]
		)
		. is_equal([true, false, false, false, false])
	)
	assert_array(await _apply(&"thunder_stone", pichu)).is_equal([true, 1, []])
	assert_str(pichu.species).is_equal("eevee")
	# Nothing to evolve into: nothing used.
	assert_array(await _apply(&"thunder_stone", kept)).is_equal([false, 0, []])
	# Its notes: a TM's.
	assert_array(_world.items.pokemon_use_of(stone)["notes"]).is_equal(
		["wg.party.apt", "wg.party.not_apt", "wg.party.learned"]
	)


func test_a_stone_s_evolution_may_not_be_cancelled() -> void:
	_world.screens.register(&"evolution", "res://addons/wildgrass/party/evolution_screen.tscn")
	var pichu := _make(&"pichu")
	var stone := _world.items.item(&"thunder_stone")
	var run := [null]
	var using := func() -> void:
		run[0] = await (_world.items.pokemon_use_of(stone)["use"] as Callable).call(stone, pichu)
	using.call()
	var evolving: WgEvolutionScreen = null
	for _frame in 30:
		await get_tree().process_frame
		var open := _world.screens.stack().filter(
			func(each: WgScreen) -> bool: return each is WgEvolutionScreen
		)
		evolving = open[0] if not open.is_empty() else null
		if evolving != null and _world.dialogue.box != null:
			_write()
			if evolving.clock >= 0.0:
				break
	_press("ui_cancel")
	evolving._process(5.0)
	while run[0] == null:
		await get_tree().process_frame
		if (
			_world.dialogue.is_open()
			and _world.dialogue.box != null
			and _world.dialogue.box.state != WgMessageBox.State.IDLE
		):
			_write()
			_press("ui_accept")
	assert_array([run[0], pichu.species]).is_equal([1, &"eevee"])


func test_the_party_says_who_a_stone_works_on_and_stays_while_one_is_left() -> void:
	var pichu := _make(&"pichu")
	_make(&"eevee")
	_world.bag.add(&"thunder_stone", 2)
	var got := []
	_using(&"thunder_stone", got)
	await _settle()
	var screen := _party_screen()
	assert_array(_notes(screen)).is_equal(["ABLE!", "UNABLE!"])
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await _settle()
	assert_str(pichu.species).is_equal("eevee")
	assert_object(_party_screen()).is_same(screen)
	assert_array(_notes(screen)).is_equal(["UNABLE!", "UNABLE!"])
	_press("ui_cancel")
	await _settle()
	assert_array([got, _world.bag.count(&"thunder_stone")]).is_equal([[true], 1])


func test_the_party_stays_after_a_rare_candy_while_the_bag_holds_one_more() -> void:
	_world.screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")
	var pichu := _make(&"pichu")
	_world.bag.add(&"rare_candy", 2)
	var got := []
	_using(&"rare_candy", got)
	await _settle()
	var screen := _party_screen()
	assert_array(_notes(screen)).is_equal(["ABLE!"])
	await _take_candy(func() -> bool: return pichu.level == 11)
	assert_object(_party_screen()).is_same(screen)
	assert_array([_notes(screen), pichu.level, got]).is_equal([["ABLE!"], 11, []])
	# The last one: the screen closes.
	await _take_candy(func() -> bool: return not got.is_empty())
	assert_bool(is_instance_valid(screen)).is_false()
	assert_array([got, pichu.level, _world.bag.count(&"rare_candy")]).is_equal([[true], 12, 0])


## Takes one Rare Candy on the place under the cursor, through the party
## screen: one asked for, every message and stats window read, until `done`.
func _take_candy(done: Callable) -> void:
	_press("ui_accept")
	# 30 seconds by the clock at most, however busy the machine.
	var deadline := Time.get_ticks_msec() + 30_000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if _world.screens.top() is WgLevelUpScreen:
			_press("ui_accept")
			continue
		var box := _world.dialogue.box
		if _world.dialogue.is_open() and box != null and box.state != WgMessageBox.State.IDLE:
			_write()
			_press("ui_accept")
			continue
		if done.call() and not _world.dialogue.is_open():
			break
	await _settle()


## Uses `id` on `pokemon` through its use, answering how many with `ups`
## presses up (null: cancel), reading every message and stats window;
## `[used, said]`.
func _use_candies(id: StringName, pokemon: WgPokemon, ups: Variant) -> Array:
	_world.screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")
	var item := _world.items.item(id)
	var run := [null]
	var said: Array[String] = []
	var using := func() -> void:
		run[0] = await (_world.items.pokemon_use_of(item)["use"] as Callable).call(item, pokemon)
	using.call()
	# 30 seconds by the clock at most, however busy the machine.
	var deadline := Time.get_ticks_msec() + 30_000
	while Time.get_ticks_msec() < deadline:
		if run[0] != null:
			break
		await get_tree().process_frame
		if _world.screens.top() is WgLevelUpScreen:
			_press("ui_accept")
			continue
		var box := _world.dialogue.box
		if not _world.dialogue.is_open() or box == null or box.state == WgMessageBox.State.IDLE:
			continue
		_write()
		if box.state == WgMessageBox.State.NUMBER:
			said.append(_box_text())
			if ups == null:
				_press("ui_cancel")
				continue
			for _up in int(ups):
				_press("ui_up")
		elif said.is_empty() or said.back() != _box_text():
			said.append(_box_text())
		_press("ui_accept")
	return [run[0], said]


func test_a_rare_candy_works_below_the_limit_or_on_one_that_would_evolve() -> void:
	var candy := _world.items.item(&"rare_candy")
	var can: Callable = _world.items.pokemon_use_of(candy)["can"]
	var pichu := _make(&"pichu")
	var egg := _make(&"pichu")
	egg.steps_left = 10
	var eevee := _make(&"eevee")
	assert_array([can.call(candy, pichu), can.call(candy, egg)]).is_equal([true, false])
	_world.pokemon.level_limit = 10
	assert_bool(can.call(candy, eevee)).is_false()
	eevee.form_data().evolutions.append(
		{"species": &"pichu", "form": 0, "conditions": [{"type": &"min_level", "value": 10}]}
	)
	assert_bool(can.call(candy, eevee)).is_true()
	# At the limit: one candy, no level, the evolution.
	_world.bag.add(&"rare_candy", 5)
	var friendship := eevee.friendship
	assert_array(await _use_candies(&"rare_candy", eevee, 0)).is_equal([1, []])
	assert_array([eevee.species, eevee.level, eevee.friendship]).is_equal(
		[&"pichu", 10, friendship + 5]
	)


func test_rare_candies_ask_how_many_and_grow_as_many_levels() -> void:
	var pichu := _make(&"pichu")
	_world.bag.add(&"rare_candy", 3)
	var friendship := pichu.friendship
	var used := await _use_candies(&"rare_candy", pichu, 1)
	assert_array(used).is_equal(
		[
			2,
			[
				"How many Rare Candies would you like to use?",
				"Pichu grew to Lv. 11!",
				"Pichu grew to Lv. 12!"
			]
		]
	)
	assert_array([pichu.level, pichu.friendship]).is_equal([12, friendship + 10])
	# Cancelled: none used.
	assert_array(await _use_candies(&"rare_candy", pichu, null)).is_equal(
		[0, ["How many Rare Candies would you like to use?"]]
	)
	assert_int(pichu.level).is_equal(12)
	# No more than those held.
	_world.bag.add(&"rare_candy", 1)
	assert_int((await _use_candies(&"rare_candy", pichu, 5))[0]).is_equal(2)
	assert_int(pichu.level).is_equal(14)
	# No more than the levels left: one, not asked.
	_world.bag.add(&"rare_candy", 5)
	_world.pokemon.level_limit = 15
	assert_array(await _use_candies(&"rare_candy", pichu, 5)).is_equal(
		[1, ["Pichu grew to Lv. 15!"]]
	)
	# An egg: none used.
	var egg := _make(&"pichu")
	egg.steps_left = 10
	assert_array([(await _use_candies(&"rare_candy", egg, 1))[0], egg.level]).is_equal([0, 10])


func test_exp_candies_ask_how_many_and_give_it_a_level_at_a_time_no_stats_shown() -> void:
	var opened: Array[StringName] = []
	var record := func(named: StringName, _screen: WgScreen) -> void: opened.append(named)
	_world.screens.screen_opened.connect(record)
	var pichu := _make(&"pichu")
	var before := pichu.experience
	_world.bag.add(&"exp_candy", 3)
	assert_bool(_world.items.pokemon_use_of(_world.items.item(&"exp_candy"))["stays"]).is_true()
	assert_array(await _use_candies(&"exp_candy", pichu, 1)).is_equal(
		[
			2,
			[
				"How many Exp. Candies would you like to use?",
				"Pichu grew to Lv. 11!",
				"Pichu grew to Lv. 12!"
			]
		]
	)
	# The stats not shown.
	assert_array([pichu.level, pichu.experience - before, &"level_up" in opened]).is_equal(
		[12, 800, false]
	)
	# Cancelled: none used.
	assert_array(await _use_candies(&"exp_candy", pichu, null)).is_equal(
		[0, ["How many Exp. Candies would you like to use?"]]
	)
	assert_int(pichu.experience - before).is_equal(800)


func test_an_exp_candy_evolves_it_on_the_way_and_it_goes_on_growing() -> void:
	var eevee := _make(&"eevee")
	eevee.form_data().evolutions.append(
		{"species": &"pichu", "form": 0, "conditions": [{"type": &"min_level", "value": 11}]}
	)
	_world.bag.add(&"exp_candy", 2)
	assert_array(await _use_candies(&"exp_candy", eevee, 1)).is_equal(
		[
			2,
			[
				"How many Exp. Candies would you like to use?",
				"Eevee grew to Lv. 11!",
				"Pichu grew to Lv. 12!"
			]
		]
	)
	assert_array([eevee.species, eevee.level]).is_equal([&"pichu", 12])


func test_an_exp_candy_works_below_the_limit_what_goes_past_it_lost() -> void:
	var item := _world.items.item(&"exp_candy")
	var can: Callable = _world.items.pokemon_use_of(item)["can"]
	var pichu := _make(&"pichu")
	var egg := _make(&"pichu")
	egg.steps_left = 10
	assert_array([can.call(item, pichu), can.call(item, egg)]).is_equal([true, false])
	assert_int((await _use_candies(&"exp_candy", egg, 1))[0]).is_equal(0)
	# 331 to the limit: one candy, not asked, the rest lost.
	_world.pokemon.level_limit = 11
	_world.bag.add(&"exp_candy", 5)
	assert_array(await _use_candies(&"exp_candy", pichu, 3)).is_equal(
		[1, ["Pichu grew to Lv. 11!"]]
	)
	(
		assert_array(
			[
				pichu.level,
				pichu.experience_to_limit(),
				pichu.experience_to_next(),
				can.call(item, pichu)
			]
		)
		. is_equal([11, 0, 0, false])
	)
	assert_int((await _use_candies(&"exp_candy", pichu, 1))[0]).is_equal(0)
