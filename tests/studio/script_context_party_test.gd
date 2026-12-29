extends GdUnitTestSuite

# Studio's words for events' scripts (feature 22), on the bag and the party:
# items picked up and given, the bag, the party's Pokémon, adding one, the
# party menu.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const _PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")


## A maker whose draws the test writes, in order; none left: 0.
class ScriptedMaker:
	extends _PokemonMaker
	var rolls: Array[int] = []

	func draw(_from: int, _to: int) -> int:
		return rolls.pop_front() if not rolls.is_empty() else 0


var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Pikachu (25) and Eevee (133), two forms each, and the moves they learn.
func _party_data() -> void:
	for pair: Array in [[&"pikachu", 25, "Pikachu"], [&"eevee", 133, "Eevee"]]:
		var species := WgSpecies.new()
		species.id = pair[0]
		species.number = pair[1]
		species.name = pair[2]
		for number in 2:
			var form := WgSpeciesForm.new()
			form.form = number
			form.base_stats.assign(
				{
					&"hp": 35,
					&"attack": 55,
					&"defense": 40,
					&"speed": 90,
					&"special_attack": 50,
					&"special_defense": 50
				}
			)
			form.abilities.assign([&"static", &"static", &"lightning_rod"])
			form.female_rate = 50.0
			(
				form
				. moves
				. assign(
					[
						{"move": &"tackle", "how": &"level", "level": 1},
						{"move": &"tail_whip", "how": &"level", "level": 1},
						{"move": &"quick_attack", "how": &"level", "level": 5},
					]
				)
			)
			species.forms.append(form)
		_world.species.register(species)
	for id: StringName in [&"tackle", &"tail_whip", &"quick_attack", &"thunderbolt", &"growl"]:
		var move := WgMove.new()
		move.id = id
		move.pp = 20
		_world.moves.register(move)
	for pair: Array in [[&"hardy", 0], [&"modest", 15]]:
		var nature := WgNature.new()
		nature.id = pair[0]
		nature.number = pair[1]
		_world.natures.register(nature)
	_world.trainer.reset()
	_world.pokemon.reset()


## Studio's item messages as an imported game has them, a few items, a
## move, the trainer Lyra, Studio's palette (color 11 red).
func _items_world() -> Translation:
	var words := Translation.new()
	words.locale = "en"
	words.add_message("dialogs.100041.0", "{trname_0} obtained {icolor2_1}{item2_1}!")
	words.add_message("dialogs.100041.1", "{trname_0} obtained the {item2_1}!")
	words.add_message("dialogs.100041.3", "{trname_0} obtained {item2_1} {bd00_7}{move_2}{bd01}!")
	words.add_message("dialogs.100041.4", "{trname_0} found {count_1}{bd00_7}{item2_1}{bd01}!")
	words.add_message(
		"dialogs.100041.7", "Too bad, {player}! There is no more room for {item2_0} in your Bag!"
	)
	TranslationServer.add_translation(words)
	var colors := []
	colors.resize(12)
	colors.fill("#ffffff")
	colors[11] = "#ff0000"
	_world.dialogue.config().colors = colors
	_world.items.bag_config().max_count = 3
	for spec: Array in [
		[&"stardust", "Stardust", "Stardusts", &"items", &"", 90],
		[&"intriguing_stone", "Intriguing Stone", "", &"key_items", &"", 697],
		# A TM's name ends with its move, as the import writes it.
		[&"hm03", "HM03 Surf", "", &"tms", &"tech", 422]
	]:
		var item := WgItem.new()
		item.id = spec[0]
		item.name = spec[1]
		item.plural = spec[2]
		item.pocket = spec[3]
		item.kind = spec[4]
		item.consumed = spec[0] == &"stardust"
		item.stacks = true
		item.data["number"] = spec[5]
		if spec[0] == &"hm03":
			item.data["move"] = "surf"
		_world.items.register(item)
	var surf := WgMove.new()
	surf.id = &"surf"
	surf.name = "Surf"
	_world.moves.register(surf)
	_world.trainer.name = "Lyra"
	_world.texts.set_value(&"player", "Lyra")
	return words


## Runs `source` as event 4's list, the box written out; then switch 9.
func _list(source: String, before: Array[WgEventCommand] = []) -> WgEvent:
	var event := _world.event_at(Vector2i(3, 3), 4)
	var commands: Array[WgEventCommand] = before.duplicate()
	commands.append_array([_said_script(source), Events.switch_on(9)])
	event.pages[0].commands.assign(commands)
	_world.events.start(event)
	for _frame in 3:
		_world.events.advance(1.0 / 60.0)
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	return event


static func _said_script(source: String) -> WgEventScript:
	var made := WgEventScript.new()
	made.source = source
	return made


## The box's words as written (its colors), and whether a speaker shows.
func _box() -> Array:
	var box := _world.dialogue.box
	var speaker: Control = box.get(&"_speaker")
	return [
		(box.get(&"_text") as RichTextLabel).text.strip_edges(), speaker != null and speaker.visible
	]


func _read_on(frames := 3) -> void:
	_world.press("ui_accept")
	for _frame in frames:
		_world.events.advance(1.0 / 60.0)


func test_an_item_picked_up_is_in_the_bag_its_event_gone_for_good_as_studio_s_words_show() -> void:
	var words := _items_world()
	# Malo spoke before: the item's words are the game's, no speaker.
	var malo := WgEventSay.new()
	malo.text = "[speaker=Malo]Look!"
	var gifts := _gifts()
	var event := _list('pick_item(&"stardust")', [malo] as Array[WgEventCommand])
	assert_bool(_box()[1]).is_true()
	_read_on(3)
	_world.dialogue.box.advance(10.0)
	# Said once the script ended, as the reference's: the item already in the
	# bag, the ball already gone; its name in Studio's color 11, the codes
	# the reference cleans out, none; the game's voice, no speaker.
	assert_array(_box()).is_equal(["Lyra found 1 [color=#ff0000]Stardust[/color]!", false])
	# Received once, its jingle with it.
	assert_array(gifts).is_equal(["stardust 1"])
	(
		assert_array([_world.bag.count(&"stardust"), event.erased, _world.story.has(&"switch_9")])
		. is_equal([1, true, false])
	)
	# Read, the list waits Studio's 2 ticks.
	_read_on(2)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_read_on(1)
	assert_bool(_world.story.has(&"switch_9")).is_true()
	TranslationServer.remove_translation(words)


func test_items_given_stay_their_event_a_key_item_and_a_tm_with_their_own_words() -> void:
	var words := _items_world()
	var event := _list(
		(
			'give_item(&"stardust", 2)\ngive_item(&"intriguing_stone")\n'
			+ 'give_item(&"intriguing_stone")\ngive_item(&"hm03")'
		)
	)
	var said: Array = [_box()[0]]
	for _message in 3:
		_read_on(4)
		_world.dialogue.box.advance(10.0)
		said.append(_box()[0])
	(
		assert_array(said)
		. is_equal(
			[
				"Lyra obtained [color=#ff0000]Stardusts[/color]!",
				"Lyra obtained the [color=#ff0000]Intriguing Stone[/color]!",
				"Lyra obtained the [color=#ff0000]Intriguing Stone[/color]!",
				"Lyra obtained [color=#ff0000]HM03[/color] [color=#ff0000]Surf[/color]!",
			]
		)
	)
	# The TM's move said once, as the reference's message; its name without
	# the move, as the reference's `item_name`.
	assert_bool(_world.holds('item_name(&"hm03") == "HM03"', event)).is_true()
	# Two key items not consumed, held twice as in Studio.
	(
		assert_array(
			[
				_world.bag.count(&"stardust"),
				_world.bag.count(&"intriguing_stone"),
				_world.bag.count(&"hm03"),
				event.erased
			]
		)
		. is_equal([2, 2, 1, false])
	)
	TranslationServer.remove_translation(words)


# A key item given shows on its own message, as a gift in a message; an
# item of another pocket does not.
func test_a_key_item_given_shows_while_its_message_is_written() -> void:
	var words := _items_world()
	_list('give_item(&"stardust")\ngive_item(&"intriguing_stone")')
	assert_object(_world.screens.top() as WgItemReveal).is_null()
	_read_on(4)
	_world.dialogue.box.advance(10.0)
	var shown := _world.screens.top() as WgItemReveal
	assert_object(shown).is_not_null()
	assert_str(String(shown.item.id)).is_equal("intriguing_stone")
	assert_str(_box()[0]).is_equal("Lyra obtained the [color=#ff0000]Intriguing Stone[/color]!")
	TranslationServer.remove_translation(words)


func test_no_room_says_so_and_gives_nothing_the_ball_staying() -> void:
	var words := _items_world()
	_world.bag.add(&"stardust", 3)
	var gifts := _gifts()
	var event := _list("pick_item(90)")
	assert_array(_box()).is_equal(
		[
			"Too bad, Lyra! There is no more room for [color=#ff0000]Stardust[/color] in your Bag!",
			false
		]
	)
	_read_on(3)
	assert_array([_world.bag.count(&"stardust"), event.erased]).is_equal([3, false])
	assert_array([gifts, _world.logged_lines("does not fit")]).is_equal([[], []])
	TranslationServer.remove_translation(words)


func test_studio_s_bag_is_changed_and_counted_silently_by_symbol_or_number() -> void:
	_items_world()
	await _world.run_script(
		(
			'bag.add_item(&"stardust", 2)\nbag.add_item(697)\nset_gs(4, '
			+ 'bag.contain_item(&"stardust", 2) and '
			+ "bag.has_item(697))\nset_gv(5, "
			+ 'bag.item_quantity(&"stardust"))\nbag.remove_item(&"stardust")\nset_gv(6, '
			+ 'bag.item_quantity(&"stardust"))'
		)
	)
	(
		assert_array(
			[
				_world.story.has(&"switch_4"),
				_world.story.value(&"variable_5"),
				_world.story.value(&"variable_6"),
				_world.bag.count(&"intriguing_stone")
			]
		)
		. is_equal([true, 2, 0, 1])
	)
	assert_bool(_world.dialogue.is_busy()).is_false()


func test_studio_s_bag_refuses_past_its_limit_and_says_so_in_the_log() -> void:
	_items_world()
	await _world.run_script('bag.add_item(&"stardust", 100)')
	assert_int(_world.bag.count(&"stardust")).is_equal(0)
	var each_line := func(line: String) -> bool:
		return line == "WARN stardust x100 does not fit in the bag"
	assert_array(_world.logged.filter(each_line)).has_size(1)


func test_a_bag_locked_by_studio_s_scripts_hides_the_menu_s_bag_until_unlocked() -> void:
	await _world.run_script("bag.locked = true")
	assert_bool(_world.story.has(&"bag_locked")).is_true()
	assert_bool(_world.holds("bag.locked", null)).is_true()
	(
		assert_array(
			_world.menu.shown().map(func(entry: Dictionary) -> StringName: return entry["id"])
		)
		. not_contains([&"bag"])
	)
	await _world.run_script("bag.locked = false")
	assert_bool(_world.story.has(&"bag_locked")).is_false()


func test_actors_as_studio_s_scripts_see_the_party() -> void:
	_party_data()
	_world.party.add(_world.pokemon.make(&"pikachu", 10, {"nickname": "Sparky"}))
	var egg := _world.pokemon.make(&"eevee", 1)
	egg.steps_left = 100
	_world.party.add(egg)
	(
		assert_bool(
			_world.holds(
				(
					"actors.size() == 2 and not actors.empty() and "
					+ 'actors.at(0).db_symbol == &"pikachu" and '
					+ "actors.at(-1).egg() and actors.at(2) == null"
				),
				null
			)
		)
		. is_true()
	)
	(
		assert_bool(
			_world.holds(
				(
					'actors.at(0).name == "Pikachu" and actors.at(0).given_name '
					+ '== "Sparky" and actors.at(0).id == 25 and '
					+ "actors.at(0).level == 10"
				),
				null
			)
		)
		. is_true()
	)
	(
		assert_bool(
			_world.holds(
				(
					"actors.any(func(p): return p.egg()) and "
					+ 'actors.find(func(p): return p.egg()).db_symbol == &"eevee" '
					+ "and actors.index(func(p): return p.dead()) == 1"
				),
				null
			)
		)
		. is_true()
	)
	(
		assert_bool(
			_world.holds(
				(
					"actors.count() == 2 and actors.count(func(p): return "
					+ "p.level == 10) == 1 and actors.find(func(p): return p.level "
					+ "== 3) == null and actors.index(func(p): return false) == -1"
				),
				null
			)
		)
		. is_true()
	)
	await _world.run_script(
		(
			"actors.at(0).form = 1\nactors.at(0).loyalty = "
			+ '300\nactors.at(0).given_name = "Pikachu"\nactors.at(1).form '
			+ "= 9\nactors.at(0).shiny = true"
		)
	)
	var pikachu := _world.party.at(0)
	(
		assert_array(
			[pikachu.form, pikachu.friendship, pikachu.nickname, pikachu.is_shiny(), egg.form]
		)
		. is_equal([1, 255, "", true, 0])
	)
	await _world.run_script('actors.at(0).given_name = "Volt"\nactors.at(0).hp = 0')
	assert_str(pikachu.nickname).is_equal("Volt")
	(
		assert_bool(
			_world.holds(
				(
					"actors.at(0).dead() and actors.at(0).hp == 0 and "
					+ "actors.at(0).max_hp > 0 and actors.at(-2).loyalty == 255"
				),
				null
			)
		)
		. is_true()
	)
	pikachu.status = &"burn"
	await _world.run_script("actors.at(0).cure()")
	assert_that(pikachu.status).is_equal(&"")
	pikachu.moves.assign([WgMoveSlot.of(&"thunder_shock", 30)])
	pikachu.moves[0].pp = 1
	await _world.run_script(
		"for skill in actors.at(0).skills_set:\n\tif skill != null:\n\t\tskill.pp = skill.ppmax + 5"
	)
	assert_int(pikachu.moves[0].pp).is_equal(pikachu.moves[0].max_pp)


func test_the_party_s_words_as_studio_calls_them() -> void:
	_world.sandbox.write_json("config/party.json", {"size": 2})
	_party_data()
	(
		assert_bool(
			_world.holds(
				"pokemon_party.empty() and pokemon_party.size() == 0 and not pokemon_party.full()",
				null
			)
		)
		. is_true()
	)
	_world.party.add(_world.pokemon.make(&"pikachu", 10))
	_world.party.add(_world.pokemon.make(&"eevee", 10))
	_world.party.at(0).set_hp(0)
	(
		assert_bool(
			_world.holds(
				(
					"pokemon_party.full() and pokemon_party.pokemon_alive() == 1 "
					+ "and pokemon_party.pokemon_alive(1) == 0"
				),
				null
			)
		)
		. is_true()
	)
	await _world.run_script("pokemon_party.heal_party()")
	assert_int(_world.party.alive_count()).is_equal(2)


func test_has_pokemon_looks_for_a_species_by_name_or_number_its_level_form_and_shininess() -> void:
	_party_data()
	assert_bool(_world.holds('pokemon_party.has_pokemon(&"eevee")', null)).is_false()
	var eevee := _world.pokemon.make(&"eevee", 10, {"form": 1, "shiny": false})
	eevee.steps_left = 5
	_world.party.add(_world.pokemon.make(&"pikachu", 12))
	_world.party.add(eevee)
	var asked := {
		'pokemon_party.has_pokemon(&"eevee")': true,
		"pokemon_party.has_pokemon(133)": true,
		"pokemon_party.has_pokemon(132)": false,
		'pokemon_party.has_pokemon("pikachu", 12)': true,
		'pokemon_party.has_pokemon("pikachu", 11)': false,
		'pokemon_party.has_pokemon(&"eevee", null, 1)': true,
		'pokemon_party.has_pokemon(&"eevee", null, 0)': false,
		'pokemon_party.has_pokemon(&"eevee", 10, 1, false)': true,
		'pokemon_party.has_pokemon(&"eevee", null, null, true)': false,
	}
	var found := {}
	for script: String in asked:
		found[script] = _world.holds(script, null)
	assert_dict(found).is_equal(asked)


func test_a_hash_s_move_removed_takes_its_place_away() -> void:
	_party_data()
	await _world.run_script(
		(
			'add_pokemon(pokemon_from_hash({id = &"pikachu", level = 30, moves = '
			+ '[&"__remove__", &"__undef__", &"thunderbolt"]}))'
		)
	)
	var moves := _world.party.at(0).moves.map(
		func(slot: WgMoveSlot) -> StringName: return slot.move
	)
	# It knew three: the first taken away, the third Thunderbolt.
	assert_array(moves).is_equal([&"tail_whip", &"thunderbolt"])


func test_a_pokemon_from_studio_s_hash() -> void:
	_party_data()
	await _world.run_script(
		(
			(
				'add_pokemon(pokemon_from_hash({id = &"pikachu", level = 30, '
				+ 'shiny = true, form = 1, given_name = "Volt", '
			)
			+ (
				'captured_with = &"great_ball", ball = &"ultra_ball", '
				+ "captured_at = 5, captured_level = 2, trainer_name = "
				+ '"Bimbo", '
			)
			+ (
				'trainer_id = 45218, gender = 1, nature = &"modest", stats = '
				+ "[1, 2, 3, 4, 5, 6], bonus = [10, 20], conditions = [0, 0, "
				+ "7], "
			)
			+ (
				'item = &"light_ball", ability = &"lightning_rod", moves = '
				+ '[&"thunderbolt", "tackle", 0, &"growl"], loyalty = 99, '
				+ "form_extra = null}))"
			)
		)
	)
	var made := _world.party.at(0)
	(
		assert_array(
			[
				made.species,
				made.level,
				made.is_shiny(),
				made.form,
				made.nickname,
				made.ball,
				made.caught_at,
				made.caught_level
			]
		)
		. is_equal([&"pikachu", 30, true, 1, "Volt", &"great_ball", 5, 2])
	)
	(
		assert_array(
			[
				made.trainer_name,
				made.trainer_id,
				made.caught_by_player,
				made.gender,
				made.nature,
				made.held_item,
				made.ability,
				made.friendship
			]
		)
		. is_equal(
			["Bimbo", 45218, false, WgPokemon.Gender.MALE, 1, &"light_ball", &"lightning_rod", 99]
		)
	)
	assert_dict(made.ivs).is_equal(
		{
			&"hp": 1,
			&"attack": 2,
			&"defense": 3,
			&"speed": 4,
			&"special_attack": 5,
			&"special_defense": 6
		}
	)
	assert_dict(made.evs).is_equal(
		{
			&"hp": 10,
			&"attack": 20,
			&"defense": 0,
			&"speed": 0,
			&"special_attack": 0,
			&"special_defense": 0
		}
	)
	assert_int(made.conditions[&"cute"]).is_equal(7)
	(
		assert_array(made.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"thunderbolt", &"tail_whip", &"quick_attack", &"growl"])
	)
	await _world.run_script(
		(
			"add_pokemon(pokemon_from_hash({id = 25, level = 5, shiny = "
			+ 'true, no_shiny = true, ball = &"ultra_ball", captured_in = '
			+ "17}))"
		)
	)
	(
		assert_array(
			[_world.party.at(1).species, _world.party.at(1).is_shiny(), _world.party.at(1).ball]
		)
		. is_equal([&"pikachu", false, &"ultra_ball"])
	)
	(
		assert_array(
			_world.logged_lines("not handled yet: the key 'captured_in' of a Pokémon's hash")
		)
		. is_empty()
	)
	assert_bool(_world.holds('pokemon_from_hash({id = &"mew", level = 5}) == null', null)).is_true()
	assert_array(_world.logged_lines("no species 'mew' to make")).has_size(1)


func test_add_pokemon_as_studio_adds_one() -> void:
	_world.sandbox.write_json("config/party.json", {"size": 5, "stored_flag": "switch_9"})
	_party_data()
	_world.story.set_flag(&"switch_9")
	await _world.run_script('add_pokemon(&"pikachu", 5, true)')
	assert_bool(_world.story.has(&"switch_9")).is_false()
	await _world.run_script(
		(
			'add_pokemon(133, 6, 0)\nadd_pokemon(&"pikachu", 7, '
			+ '1)\nadd_pokemon(&"pikachu", 0)\nadd_pokemon(&"pikachu", 101)'
		)
	)
	(
		assert_array(
			_world.party.all().map(
				func(made: WgPokemon) -> Array: return [made.species, made.level, made.is_shiny()]
			)
		)
		. is_equal([[&"pikachu", 5, true], [&"eevee", 6, false], [&"pikachu", 7, true]])
	)
	assert_array(_world.logged_lines("level 0 is out of bounds")).has_size(1)
	assert_array(_world.logged_lines("level 101 is out of bounds")).has_size(1)
	await _world.run_script(
		'add_specific_pokemon({id = &"eevee", level = 8})\nadd_pokemon(&"pikachu", 9)'
	)
	(
		assert_array(
			_world.party.all().slice(3).map(func(made: WgPokemon) -> int: return made.level)
		)
		. is_equal([8, 9])
	)
	# A full party: to a box, the stored switch on (feature 33).
	await _world.run_script('set_gs(3, add_pokemon(&"eevee", 4) == null)')
	(
		assert_array(
			[
				_world.story.has(&"switch_3"),
				_world.story.has(&"switch_9"),
				_world.boxes.at(0, 0).species
			]
		)
		. is_equal([false, true, &"eevee"])
	)
	_world.boxes.config().count = 1
	_world.boxes.config().size = 1
	_world.boxes.config().grows = false
	await _world.run_script('set_gs(3, add_pokemon(&"eevee", 4) == null)')
	assert_bool(_world.story.has(&"switch_3")).is_true()
	(
		assert_array(_world.logged_lines("eevee not received: the party and the boxes are full"))
		. has_size(1)
	)


func test_add_rename_pokemon_asks_its_nickname_on_the_naming_screen() -> void:
	_party_data()
	var icon := ImageTexture.create_from_image(Image.create(64, 32, false, Image.FORMAT_RGBA8))
	_world.species.form(&"pikachu").pictures[&"icon"] = icon
	var done := [false]
	var run := func() -> void:
		await _world.run_script('await add_rename_pokemon(&"pikachu", 9, false, 6)')
		done[0] = true
	run.call()
	var naming := _world.screens.top() as WgNamingScreen
	assert_object(naming).is_not_null()
	assert_array([naming.max_length, "".join(naming.chars)]).is_equal([6, "Pikachu".left(6)])
	# Its icon, moving as on the party screen.
	var cut := (naming.get_node("Window/Character") as TextureRect).texture as AtlasTexture
	assert_object(cut.atlas).is_same(icon)
	naming._process(0.2)
	assert_float(cut.region.position.x).is_equal(32.0)
	for _letter in naming.chars.size():
		naming.remove_char()
	for letter in "Volt":
		naming.add_char(letter)
	naming.confirm()
	await get_tree().process_frame
	assert_bool(done[0]).is_true()
	assert_array([_world.party.at(0).level, _world.party.at(0).nickname]).is_equal([9, "Volt"])


func test_add_pokemon_s_shiny_chances_drawn_once_by_the_maker() -> void:
	_party_data()
	var maker := ScriptedMaker.new(
		_world.logger,
		_world.config,
		_world.species,
		_world.natures,
		_world.moves,
		_world.bag,
		_world.trainer,
		_world.zones
	)
	maker.reset()
	_world.events.pokemon = maker
	# A code of 0 is shiny: 0 never is. 3 is one chance in three, the code
	# drawn once at that rate: its last 16 bits times 3 below 0x10000.
	maker.rolls.assign([0])
	await _world.run_script('add_pokemon(&"eevee", 5, 0)')
	maker.rolls.assign([21845])
	await _world.run_script('add_pokemon(&"eevee", 5, 3)')
	maker.rolls.assign([21846])
	await _world.run_script('add_pokemon(&"eevee", 5, 3)')
	maker.rolls.assign([0xFFFF])
	await _world.run_script('add_pokemon(&"eevee", 5, true)')
	(
		assert_array(_world.party.all().map(func(made: WgPokemon) -> bool: return made.is_shiny()))
		. is_equal([false, true, false, true])
	)


## Runs `source` aside; `ended` gets true once it ends.
func _running(source: String, ended: Array) -> void:
	await _world.run_script(source)
	ended.append(true)


func _settle() -> void:
	for _frame in 3:
		await get_tree().process_frame


## Asks what to do with the Pokémon under the cursor, then takes choice `at`.
func _take_choice(at: int) -> void:
	_world.press("ui_accept")
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	for _down in at:
		_world.press("ui_down")
	_world.press("ui_accept")
	await _settle()


func test_call_party_menu_chooses_into_its_variable_and_the_list_waits() -> void:
	_party_data()
	for id: StringName in [&"pikachu", &"eevee"]:
		_world.party.add(_world.pokemon.make(id, 5))
	var ended := []
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	var running := func() -> void:
		await run.run_script("await call_party_menu(45)")
		ended.append(true)
	running.call()
	await _settle()
	assert_array(ended).is_empty()
	assert_str((_world.screens.top() as WgPartyScreen).mode).is_equal("choose")
	_world.press("ui_right")
	await _take_choice(0)
	await _settle()
	assert_array(ended).is_equal([true])
	(
		assert_array([_world.story.value(&"variable_45"), _world.story.value(&"party_chosen")])
		. is_equal([1, 1])
	)
	# Then two ticks, as the reference.
	assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)


func test_call_party_menu_s_select_makes_a_team_of_variable_6_s_count_in_game_temp() -> void:
	_party_data()
	for id: StringName in [&"pikachu", &"eevee"]:
		_world.party.add(_world.pokemon.make(id, 5))
	await _world.run_script("set_gv(6, 1)")
	var ended := []
	# Pikachu, Studio's number 25, can't enter.
	_running('await call_party_menu(27, actors, &"select", [25])', ended)
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_array([screen.count, screen.excluded]).is_equal([1, [&"pikachu"]])
	_world.press("ui_right")
	await _take_choice(0)
	await _take_choice(1)
	await _settle()
	assert_array(ended).is_equal([true])
	assert_int(_world.story.value(&"variable_27")).is_equal(-1)
	(
		assert_bool(
			_world.holds(
				(
					"game_temp.temp_team.size() == 1 and "
					+ 'game_temp.temp_team[0].db_symbol == &"eevee" and not '
					+ "game_temp.temp_team.is_empty()"
				),
				null
			)
		)
		. is_true()
	)


func test_call_party_menu_s_item_and_hold_use_or_give_an_item_by_id_or_number() -> void:
	_party_data()
	var pikachu := _world.pokemon.make(&"pikachu", 5)
	_world.party.add(pikachu)
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.name = "Potion"
	potion.kind = &"heal"
	potion.pocket = &"medicine"
	potion.usable = true
	potion.data = {"hp": 20, "number": 17}
	_world.items.register(potion)
	_world.bag.add(&"potion", 3)
	var ended := []
	_running('set_gv(43, 5)\nawait call_party_menu(43, actors, &"hold", &"potion")', ended)
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_array([screen.mode, screen.item]).is_equal([&"give", &"potion"])
	await _until_ended(ended)
	assert_array([_world.story.value(&"variable_43"), pikachu.held_item]).is_equal([0, &"potion"])
	# Studio's number of the item; cancelled, none.
	pikachu.hp = 1
	_running('set_gv(44, 5)\nawait call_party_menu(44, actors, &"item", 17)', ended)
	await _settle()
	screen = _world.screens.top() as WgPartyScreen
	assert_array([screen.mode, screen.item]).is_equal([&"use", &"potion"])
	await _until_ended(ended)
	assert_array([_world.story.value(&"variable_44"), pikachu.hp]).is_equal([0, pikachu.max_hp()])
	_running('set_gv(45, 5)\nawait call_party_menu(45, actors, &"hold", &"potion")', ended)
	await _settle()
	_world.press("ui_cancel")
	await _settle()
	assert_int(_world.story.value(&"variable_45")).is_equal(-1)


func test_call_party_menu_shows_another_party_given_to_choose_a_team_use_and_give() -> void:
	_party_data()
	_world.party.add(_world.pokemon.make(&"pikachu", 5))
	_world.party.add(_world.pokemon.make(&"eevee", 5))
	var ended := []
	await _world.run_script("set_gv(6, 1)")
	var modes := {
		'&"map"': &"choose",
		'&"select"': &"team",
		'&"item", &"potion"': &"use",
		'&"hold", &"potion"': &"give",
	}
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.kind = &"heal"
	potion.usable = true
	potion.data = {"hp": 20}
	_world.items.register(potion)
	for mode: String in modes:
		_running("await call_party_menu(43, [actors.at(1)], %s)" % mode, ended)
		await _settle()
		var screen := _world.screens.top() as WgPartyScreen
		assert_array([screen.mode, screen.shown()]).is_equal([modes[mode], [_world.party.at(1)]])
		_world.press("ui_cancel")
		await _settle()
	assert_int(ended.size()).is_equal(4)
	assert_array(_world.logged_lines("showing another party")).is_empty()
	# One chosen: its index in the array, not in the party.
	_running('await call_party_menu(43, [actors.at(1)], &"map")', ended)
	await _settle()
	await _take_choice(0)
	await _settle()
	assert_int(_world.story.value(&"variable_43")).is_equal(0)


func test_call_party_menu_shows_the_player_s_party_logged_where_it_takes_no_other() -> void:
	_party_data()
	_world.party.add(_world.pokemon.make(&"pikachu", 5))
	_world.party.add(_world.pokemon.make(&"eevee", 5))
	var ended := []
	for source: String in [
		'[actors.at(1)], &"menu"',
		'[actors.at(1)], &"absofusion", [25, [133]]',
		'[actors.at(1)], &"separate", 25',
		'[], &"map"',
		'[actors.at(1), null], &"map"',
		'3, &"map"',
		"actors.all() + actors.all() + actors.all() + actors.all()",
	]:
		_world.logged.clear()
		_world.events._reported.clear()
		_running("await call_party_menu(43, %s)" % source, ended)
		await _settle()
		assert_array((_world.screens.top() as WgPartyScreen).shown()).is_equal(_world.party.all())
		assert_int(_world.logged_lines("showing another party").size()).is_equal(1)
		_world.press("ui_cancel")
		await _settle()
	assert_int(ended.size()).is_equal(7)


func test_call_party_menu_s_other_modes_open_it_as_the_menu() -> void:
	_party_data()
	_world.party.add(_world.pokemon.make(&"pikachu", 5))
	var ended := []
	_running('set_gv(43, 0)\nawait call_party_menu(43, actors, &"spin")', ended)
	await _settle()
	assert_str((_world.screens.top() as WgPartyScreen).mode).is_equal("menu")
	_world.press("ui_cancel")
	await _settle()
	assert_array(ended).is_equal([true])
	assert_int(_world.story.value(&"variable_43")).is_equal(-1)
	assert_array(_world.logged_lines("the party screen's mode")).is_empty()


## Takes the first Pokémon, reading each message, until the script ends.
func _until_ended(ended: Array) -> void:
	var count := ended.size()
	_world.press("ui_accept")
	for _frame in 120:
		if ended.size() > count:
			return
		await get_tree().process_frame
		var box := _world.dialogue.box
		if box != null and box.visible and _world.screens.top() == box:
			box.set_process(false)
			box.advance(10.0)
			_world.press("ui_accept")


func test_call_party_menu_s_absofusion_and_separate_open_the_fuse_and_separate_modes() -> void:
	_party_data()
	_world.party.add(_world.pokemon.make(&"pikachu", 5))
	var opened: Array = []
	var ended := []
	for source: String in [
		'await call_party_menu(43, actors, &"absofusion", [25, [&"eevee", 133]])',
		'await call_party_menu(44, actors, &"separate", 133)',
		'await call_party_menu(45, actors, &"absofusion")',
	]:
		_running("set_gv(%d, 0)\n%s" % [43 + opened.size(), source], ended)
		await _settle()
		var screen := _world.screens.top() as WgPartyScreen
		opened.append([screen.mode, screen.base, screen.partners])
		_world.press("ui_cancel")
		await _settle()
	(
		assert_array(opened)
		. is_equal(
			[
				[&"fuse", &"pikachu", [&"eevee", &"eevee"]],
				[&"separate", &"eevee", []],
				[&"fuse", &"", []],
			]
		)
	)
	assert_array(ended).is_equal([true, true, true])
	var chosen: Array = []
	for number: int in [43, 44, 45]:
		chosen.append(_world.story.value(StringName("variable_%d" % number)))
	assert_array(chosen).is_equal([-1, -1, -1])


## What the bag announces as given, as `"id count"`, from now on.
func _gifts() -> Array[String]:
	var gifts: Array[String] = []
	_world.bag.given.connect(
		func(id: StringName, count: int) -> void: gifts.append("%s %d" % [id, count])
	)
	return gifts


func test_the_pc_holds_a_pokemon_able_to_fight_as_studio_s_scripts_ask_battle_boxes_too() -> void:
	_party_data()
	var boxes := _world.party.boxes
	boxes.config().battle_boxes = 1
	var asks := func() -> bool: return _world.holds("storage.any_pokemon_alive()", null)
	assert_bool(asks.call()).is_false()
	var fainted := _world.pokemon.make(&"pikachu", 10)
	boxes.put(0, 0, fainted)
	fainted.hp = 0
	var egg := _world.pokemon.make(&"eevee", 1)
	egg.steps_left = 100
	boxes.put(1, 3, egg)
	assert_bool(asks.call()).is_false()
	boxes.battle_put(0, 2, _world.pokemon.make(&"eevee", 5))
	assert_bool(asks.call()).is_true()
	boxes.battle_take(0, 2)
	fainted.hp = 1
	assert_bool(asks.call()).is_true()


func test_call_party_menu_given_a_move_notes_who_can_learn_it() -> void:
	_party_data()
	_world.party.add(_world.pokemon.make(&"pikachu", 5))
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	run.run_script('await call_party_menu(43, null, &"map", {move = &"cut", anyone = true})')
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_array([screen.mode, screen.lesson, screen.anyone]).is_equal([&"choose", &"cut", true])
	screen.close()
	await _settle()
