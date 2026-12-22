extends GdUnitTestSuite

# The items that change a Pokémon's form out of battle (the bilan's batch
# 5): Gracidea, the Reveal Glass, the Prison Bottle (the `form` kind), and
# the words of an item given, taken or moved that changes a form.

const World := preload("res://tests/support/walking_world.gd")
const HeldItems := preload("res://addons/wildgrass/party/party_screen_held_items.gd")

var _world: World
var _names := Translation.new()
var _cries: Array = []


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_world.sandbox.write_json(
		"config/bag.json",
		{"pockets": [{"id": "medicine", "name": "Medicine"}, {"id": "items", "name": "Items"}]}
	)
	_names.locale = "en"
	for id: StringName in [&"shaymin", &"tornadus", &"hoopa", &"giratina", &"pichu"]:
		_names.add_message("test.species.%s" % id, String(id).capitalize())
	TranslationServer.add_translation(_names)
	for id: StringName in [&"shaymin", &"tornadus", &"hoopa", &"giratina", &"pichu"]:
		_species(id)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var move := WgMove.new()
	move.id = &"tackle"
	move.pp = 35
	_world.moves.register(move)
	_item(
		&"gracidea",
		"Gracidea",
		{
			"species": ["shaymin"],
			"form": 1,
			"moments": ["dawn", "day"],
			"not_frozen": true,
			"not_fainted": true,
		}
	)
	_item(&"reveal_glass", "Reveal Glass", {"species": ["tornadus"], "form": 1, "back": true})
	var bottle := {"species": ["hoopa"], "form": 1, "back": true, "days": 3}
	_item(&"prison_bottle", "Prison Bottle", bottle)
	_item(&"far_bottle", "Far Bottle", {"species": ["hoopa"], "form": 5})
	for id: StringName in [&"griseous_orb", &"oran_berry"]:
		var held := WgItem.new()
		held.id = id
		held.name = String(id).capitalize()
		held.pocket = &"items"
		held.holdable = true
		_world.items.register(held)
	_cries.clear()
	var audio := FakeAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	audio.cries = _cries
	_world.party.audio = audio
	_world.services.daytime.forced_hour = 12.0


func after_test() -> void:
	TranslationServer.remove_translation(_names)
	_world.root.free()
	_world.cleanup()


## A species of two forms, the second's HP twice the first's.
func _species(id: StringName) -> void:
	var species := WgSpecies.new()
	species.id = id
	species.name = "test.species.%s" % id
	for number in 2:
		var form := WgSpeciesForm.new()
		form.form = number
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 50
		form.base_stats[&"hp"] = 50 * (number + 1)
		form.abilities.assign([&"natural_cure"])
		form.female_rate = -1.0
		species.forms.append(form)
	_world.species.register(species)


func _item(id: StringName, item_name: String, data: Dictionary) -> void:
	var item := WgItem.new()
	item.id = id
	item.name = item_name
	item.kind = &"form"
	item.pocket = &"medicine"
	item.usable = true
	item.consumed = false
	item.data = data
	_world.items.register(item)


func _make(species: StringName) -> WgPokemon:
	var pokemon := _world.pokemon.make(species, 50, {"form": 0, "moves": [&"tackle"]})
	_world.party.add(pokemon)
	return pokemon


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Runs `callable`, its messages written and read; [what it returned, the
## lines said].
func _run(callable: Callable) -> Array:
	var said: Array[String] = []
	var run := [null]
	var running := func() -> void:
		var found: Variant = await callable.call()
		run[0] = found if found != null else true
	running.call()
	while run[0] == null:
		await get_tree().process_frame
		if _world.dialogue.is_open() and _world.dialogue.box != null:
			_world.dialogue.box.set_process(false)
			_world.dialogue.box.advance(10.0)
			var text := _world.dialogue.box.shown_text()
			if said.is_empty() or said.back() != text:
				said.append(text)
			_press("ui_accept")
	return [run[0], said]


func _can(id: StringName, pokemon: WgPokemon) -> bool:
	var item := _world.items.item(id)
	return bool((_world.items.pokemon_use_of(item)["can"] as Callable).call(item, pokemon))


func _apply(id: StringName, pokemon: WgPokemon) -> Array:
	var item := _world.items.item(id)
	var how := _world.items.pokemon_use_of(item)
	return await _run(func() -> int: return await (how["use"] as Callable).call(item, pokemon))


func test_gracidea_makes_shaymin_sky_its_share_of_hp_kept_its_cry_played() -> void:
	var shaymin := _make(&"shaymin")
	shaymin.hp = shaymin.max_hp() / 2
	var share := float(shaymin.hp) / shaymin.max_hp()
	var before := shaymin.max_hp()
	assert_array(await _apply(&"gracidea", shaymin)).is_equal([1, ["Shaymin changed Forme!"]])
	assert_int(shaymin.form).is_equal(1)
	assert_int(shaymin.max_hp()).is_greater(before)
	assert_int(shaymin.hp).is_equal(roundi(share * shaymin.max_hp()))
	assert_array(_cries).is_equal([[&"shaymin", 1]])
	# Sky already: refused.
	assert_bool(_can(&"gracidea", shaymin)).is_false()


func test_gracidea_is_refused_by_night_frozen_fainted_to_an_egg_or_another_species() -> void:
	var shaymin := _make(&"shaymin")
	assert_bool(_can(&"gracidea", shaymin)).is_true()
	_world.services.daytime.forced_hour = 6.8
	assert_bool(_can(&"gracidea", shaymin)).is_true()
	for hour: float in [22.0, 19.5]:
		_world.services.daytime.forced_hour = hour
		assert_bool(_can(&"gracidea", shaymin)).override_failure_message(str(hour)).is_false()
	# The day and night off, or not followed: any hour.
	var config := _world.services.daytime.config()
	assert_array(Array(config.load_data({"on_flag": "switch_99"}, "test"))).is_empty()
	assert_bool(_can(&"gracidea", shaymin)).is_true()
	assert_array(Array(config.load_data({"on_flag": ""}, "test"))).is_empty()
	assert_bool(_can(&"gracidea", shaymin)).is_false()
	_world.services.item_effects.daytime = null
	assert_bool(_can(&"gracidea", shaymin)).is_true()
	shaymin.status = &"freeze"
	assert_bool(_can(&"gracidea", shaymin)).is_false()
	shaymin.status = &"burn"
	assert_bool(_can(&"gracidea", shaymin)).is_true()
	shaymin.hp = 0
	assert_bool(_can(&"gracidea", shaymin)).is_false()
	assert_bool(_can(&"gracidea", _make(&"pichu"))).is_false()
	var egg := _make(&"shaymin")
	egg.steps_left = 100
	assert_bool(_can(&"gracidea", egg)).is_false()


func test_the_reveal_glass_turns_tornadus_therian_and_back() -> void:
	var tornadus := _make(&"tornadus")
	await _apply(&"reveal_glass", tornadus)
	assert_int(tornadus.form).is_equal(1)
	assert_bool(_can(&"reveal_glass", tornadus)).is_true()
	await _apply(&"reveal_glass", tornadus)
	assert_int(tornadus.form).is_equal(0)
	assert_array(_cries).is_equal([[&"tornadus", 1], [&"tornadus", 0]])


func test_the_prison_bottle_unbinds_hoopa_for_3_days_and_binds_it_back() -> void:
	var hoopa := _make(&"hoopa")
	assert_bool(_can(&"far_bottle", hoopa)).is_false()
	assert_array(await _apply(&"prison_bottle", hoopa)).is_equal([1, ["Hoopa changed Forme!"]])
	assert_array([hoopa.form, hoopa.form_days]).is_equal([1, 3])
	assert_bool(_can(&"prison_bottle", hoopa)).is_true()
	await _apply(&"prison_bottle", hoopa)
	assert_array([hoopa.form, hoopa.form_days]).is_equal([0, 0])
	assert_array(_cries).is_equal([[&"hoopa", 1], [&"hoopa", 0]])
	# Fainted, it stays so.
	var fainted := _make(&"hoopa")
	fainted.hp = 0
	await _apply(&"prison_bottle", fainted)
	assert_array([fainted.form, fainted.hp]).is_equal([1, 0])


func test_an_item_given_or_taken_that_changes_the_form_says_so_after() -> void:
	_world.bag.add(&"griseous_orb")
	_world.bag.add(&"oran_berry")
	var giratina := _make(&"giratina")
	var screen := _world.screens.open(&"party", {"mode": &"menu"}) as WgPartyScreen
	assert_array((await _run(HeldItems.hand.bind(screen, &"oran_berry")))[1]).is_equal(
		["Giratina is now holding the Oran Berry."]
	)
	assert_array((await _run(HeldItems.hand.bind(screen, &"griseous_orb")))[1]).is_equal(
		["Took the Pokémon's Oran Berry and gave it the Griseous Orb.", "Giratina changed Forme!"]
	)
	assert_int(giratina.form).is_equal(1)
	assert_array((await _run(HeldItems.take.bind(screen)))[1]).is_equal(
		["Received the Griseous Orb from Giratina.", "Giratina changed Forme!"]
	)
	assert_int(giratina.form).is_equal(0)


func test_items_moved_between_two_that_change_forms_say_the_picked_one_s_first() -> void:
	var first := _make(&"giratina")
	var second := _make(&"giratina")
	var plain := _make(&"pichu")
	second.held_item = &"griseous_orb"
	second.nickname = "Gira"
	plain.held_item = &"oran_berry"
	var screen := _world.screens.open(&"party", {"mode": &"menu"}) as WgPartyScreen
	screen._picked = 1
	screen.index = 0
	assert_array((await _run(HeldItems.swap.bind(screen)))[1]).is_equal(
		["Gira changed Forme!", "Giratina changed Forme!"]
	)
	assert_array([first.form, second.form, screen._busy]).is_equal([1, 0, false])
	# None changed: nothing said.
	screen._picked = 2
	screen.index = 1
	assert_array((await _run(HeldItems.swap.bind(screen)))[1]).is_empty()
	assert_array([second.held_item, plain.held_item]).is_equal([&"oran_berry", &""])


## The audio service as the uses ask it: the cries it plays.
class FakeAudio:
	extends WgAudioService
	var cries: Array = []

	func cry(species: StringName, form := 0, _volume := 1.0, _force := false) -> bool:
		cries.append([species, form])
		return true
