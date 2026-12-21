extends GdUnitTestSuite

# The items that change an ability or a nature, and Sacred Ash's revival of
# the whole party (features 8 and 25, the bilan's batch 4): Pokémon made by
# the tests' maker, the message box written at once.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _names := Translation.new()
var _played: Array = []


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_world.sandbox.write_json(
		"config/bag.json", {"pockets": [{"id": "medicine", "name": "Medicine"}]}
	)
	_names.locale = "en"
	for id: StringName in [&"pichu", &"eevee", &"rockruff", &"ditto", &"zygarde"]:
		_names.add_message("test.species.%s" % id, String(id).capitalize())
	for id: StringName in [&"static", &"lightning_rod", &"keen_eye", &"own_tempo", &"limber"]:
		_names.add_message("test.ability.%s" % id, String(id).capitalize())
	TranslationServer.add_translation(_names)
	_species(&"pichu", [&"static", &"keen_eye", &"lightning_rod"])
	_species(&"eevee", [&"keen_eye", &"keen_eye", &"static"])
	_species(&"rockruff", [&"keen_eye", &"limber", &"own_tempo"])
	_species(&"ditto", [&"limber", &"limber", &"limber"])
	_species(&"zygarde", [&"static", &"keen_eye", &"limber"])
	for id: StringName in [&"static", &"lightning_rod", &"keen_eye", &"own_tempo", &"limber"]:
		var ability := WgAbility.new()
		ability.id = id
		ability.name = "test.ability.%s" % id
		_world.abilities.register(ability)
	var move := WgMove.new()
	move.id = &"tackle"
	move.pp = 35
	_world.moves.register(move)
	var natures: Array = [
		[&"hardy", {}],
		[&"adamant", {&"attack": 110, &"special_attack": 90}],
		[&"serious", {}],
		[&"lonely", {&"attack": 110, &"defense": 90}],
	]
	for at in natures.size():
		var nature := WgNature.new()
		nature.id = natures[at][0]
		nature.number = at
		nature.stats.assign(natures[at][1])
		_world.natures.register(nature)
	_item(&"ability_capsule", "Ability Capsule", &"ability", {"swap": "first"})
	_item(
		&"capsule_ruled",
		"Ruled Capsule",
		&"ability",
		{"swap": "first", "refused": ["zygarde", "rockruff:own_tempo"]}
	)
	_item(&"ability_patch", "Ability Patch", &"ability", {"swap": "hidden"})
	_item(&"adamant_mint", "Adamant Mint", &"nature", {"nature": &"adamant"})
	_item(&"serious_mint", "Serious Mint", &"nature", {"nature": &"serious"})
	_item(&"lonely_mint", "Lonely Mint", &"nature", {"nature": &"lonely"})
	_item(&"sacred_ash", "Sacred Ash", &"revive_all", {"pp": true})
	_item(&"grey_ash", "Grey Ash", &"revive_all", {"pp": false})
	_item(&"plain_ash", "Plain Ash", &"revive_all", {})
	_played.clear()
	var audio := FakeAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	audio.played = _played
	_world.party.audio = audio


func after_test() -> void:
	TranslationServer.remove_translation(_names)
	_world.root.free()
	_world.cleanup()


func _species(id: StringName, abilities: Array[StringName]) -> void:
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
	form.abilities.assign(abilities)
	form.female_rate = -1.0
	species.forms.append(form)
	_world.species.register(species)


func _item(id: StringName, item_name: String, kind: StringName, data: Dictionary) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.name = item_name
	item.kind = kind
	item.pocket = &"medicine"
	item.usable = true
	item.consumed = true
	item.data = data
	_world.items.register(item)
	return item


func _make(species: StringName, options := {}) -> WgPokemon:
	var pokemon := _world.pokemon.make(species, 10, {"moves": [&"tackle"]})
	for key: String in options:
		pokemon.set(key, options[key])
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
	var running := func() -> void: run[0] = await callable.call()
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


func test_the_capsule_swaps_the_first_and_second_abilities_with_the_level_up_sound() -> void:
	var pichu := _make(&"pichu", {"ability_index": 0, "ability": &"static"})
	assert_array(await _apply(&"ability_capsule", pichu)).is_equal(
		[1, ["Pichu acquired Keen Eye!"]]
	)
	assert_array([pichu.ability_index, pichu.ability]).is_equal([1, &"keen_eye"])
	assert_array(_played).is_equal([&"level_up"])
	await _apply(&"ability_capsule", pichu)
	assert_array([pichu.ability_index, pichu.ability]).is_equal([0, &"static"])
	# An ability given, not by its place: its place is found.
	var given := _make(&"pichu", {"ability_index": -1, "ability": &"keen_eye"})
	await _apply(&"ability_capsule", given)
	assert_array([given.ability_index, given.ability]).is_equal([0, &"static"])


func test_the_capsule_is_refused_to_an_egg_a_hidden_ability_one_ability_and_the_listed() -> void:
	assert_bool(_can(&"ability_capsule", _make(&"pichu", {"steps_left": 10}))).is_false()
	var hidden := _make(&"pichu", {"ability_index": 2, "ability": &"lightning_rod"})
	assert_bool(_can(&"ability_capsule", hidden)).is_false()
	assert_bool(_can(&"ability_capsule", _make(&"eevee", {"ability_index": 0}))).is_false()
	var foreign := _make(&"pichu", {"ability_index": -1, "ability": &"limber"})
	assert_bool(_can(&"ability_capsule", foreign)).is_false()
	var zygarde := _make(&"zygarde", {"ability_index": 0, "ability": &"static"})
	assert_bool(_can(&"ability_capsule", zygarde)).is_true()
	assert_bool(_can(&"capsule_ruled", zygarde)).is_false()
	var tempo := _make(&"rockruff", {"ability_index": 1, "ability": &"own_tempo"})
	tempo.ability = &"own_tempo"
	assert_bool(_can(&"capsule_ruled", tempo)).is_false()
	var plain := _make(&"rockruff", {"ability_index": 1, "ability": &"limber"})
	assert_bool(_can(&"capsule_ruled", plain)).is_true()


func test_the_patch_swaps_the_hidden_ability_and_the_first() -> void:
	var pichu := _make(&"pichu", {"ability_index": 1, "ability": &"keen_eye"})
	assert_array(await _apply(&"ability_patch", pichu)).is_equal(
		[1, ["Pichu acquired Lightning Rod!"]]
	)
	assert_array([pichu.ability_index, pichu.ability]).is_equal([2, &"lightning_rod"])
	await _apply(&"ability_patch", pichu)
	assert_array([pichu.ability_index, pichu.ability]).is_equal([0, &"static"])
	# Three abilities alike: nothing to swap; an egg: nothing.
	assert_bool(_can(&"ability_patch", _make(&"ditto", {"ability_index": 0}))).is_false()
	assert_bool(_can(&"ability_patch", _make(&"pichu", {"steps_left": 5}))).is_false()


func test_a_mint_of_the_same_stats_is_refused_and_one_used_plays_the_level_up_sound() -> void:
	var hardy := _make(&"pichu", {"nature": 0})
	assert_bool(_can(&"serious_mint", hardy)).is_false()
	assert_bool(_can(&"adamant_mint", hardy)).is_true()
	var adamant := _make(&"pichu", {"nature": 1})
	assert_bool(_can(&"serious_mint", adamant)).is_true()
	assert_bool(_can(&"lonely_mint", adamant)).is_true()
	await _apply(&"lonely_mint", adamant)
	assert_int(adamant.nature).is_equal(3)
	assert_array(_played).is_equal([&"level_up"])


func test_sacred_ash_revives_every_fainted_one_fully_and_is_used_up_once() -> void:
	var pichu := _make(&"pichu", {"hp": 0, "status": &"poison"})
	pichu.moves[0].pp = 3
	var eevee := _make(&"eevee")
	eevee.hp = 1
	var rockruff := _make(&"rockruff", {"hp": 0})
	var egg := _make(&"ditto", {"steps_left": 10})
	egg.hp = 0
	_world.bag.add(&"sacred_ash", 2)
	assert_array(await _run(_world.bag.use.bind(&"sacred_ash"))).is_equal(
		[
			true,
			[
				"%s used the Sacred Ash." % _world.trainer.name,
				"Pichu recovered from fainting!",
				"Rockruff recovered from fainting!"
			]
		]
	)
	assert_array([pichu.hp, pichu.status, pichu.moves[0].pp]).is_equal(
		[pichu.max_hp(), &"", pichu.moves[0].max_pp]
	)
	assert_int(rockruff.hp).is_equal(rockruff.max_hp())
	# The living and the egg are left as they were.
	assert_array([eevee.hp, egg.hp]).is_equal([1, 0])
	assert_int(_world.bag.count(&"sacred_ash")).is_equal(1)


func test_sacred_ash_with_none_fainted_is_not_for_now_and_pp_may_be_kept() -> void:
	_make(&"pichu")
	_world.bag.add(&"sacred_ash", 1)
	assert_array(await _run(_world.bag.use.bind(&"sacred_ash"))).is_equal(
		[false, ["%s! This isn't the time for that!" % _world.trainer.name]]
	)
	assert_int(_world.bag.count(&"sacred_ash")).is_equal(1)
	var fainted := _make(&"eevee", {"hp": 0})
	fainted.moves[0].pp = 3
	_world.bag.add(&"grey_ash", 1)
	await _run(_world.bag.use.bind(&"grey_ash"))
	assert_array([fainted.hp, fainted.moves[0].pp]).is_equal([fainted.max_hp(), 3])
	# Without `pp`, the PP are kept too.
	fainted.hp = 0
	_world.bag.add(&"plain_ash", 1)
	await _run(_world.bag.use.bind(&"plain_ash"))
	assert_array([fainted.hp, fainted.moves[0].pp]).is_equal([fainted.max_hp(), 3])


## The audio service as the uses ask it: what it plays.
class FakeAudio:
	extends WgAudioService
	var played: Array = []

	func play(role: StringName) -> void:
		played.append(role)
