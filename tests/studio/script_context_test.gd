# gdlint: disable=max-file-lines
# Over 1000 lines since the 100-column reformat: split by subject next.
extends GdUnitTestSuite

# Studio's words for events' scripts (feature 22): scripts as the importer
# writes them, run in a world whose script context is Studio's.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const Moves := preload("res://tests/events/moves_test.gd")
const T := preload("res://tests/support/tile_builder.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")


## A maker whose draws the test writes, in order; none left: 0.
class ScriptedMaker:
	extends _PokemonMaker
	var rolls: Array[int] = []

	func draw(_from: int, _to: int) -> int:
		return rolls.pop_front() if not rolls.is_empty() else 0


var _world: World
var _player: WgWalker
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self, {"numbers": {"19": "hub", "20": "harbour"}})
	_world.sandbox.set_setting(WgScriptContext.SETTING, _Studio.SCRIPT_CONTEXT)
	_world.map({Vector2i(9, 9): T.WALL}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 6), WgPlayerInput.new())
	_player.facing = Vector2i.UP
	_world.maps.traveller = _player
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _event(cell: Vector2i, number := 1, facing := Vector2i.DOWN) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	var page := Events.page([], {"direction": facing})
	page.sheet = _sheet
	event.pages = [page]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


## Runs `source` as a list of `event` would, and waits for it.
func _script(source: String, event: WgEvent = null) -> void:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	await run.run_script(source)


func _holds(source: String, event: WgEvent) -> bool:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	return run.check_script(source)


func test_variables_and_switches_by_number() -> void:
	await _script("set_gv(26, 3)\nset_gv(26, gv(26) + 2)\nset_gs(4, gv(26) == 5)")
	assert_int(int(_world.story.value(&"variable_26"))).is_equal(5)
	assert_bool(_world.story.has(&"switch_4")).is_true()
	assert_bool(_holds("gs(4) and not gs(5) and gv(7) == 0", null)).is_true()


func test_studio_s_names_of_variables_and_switches_give_their_numbers() -> void:
	await _script(
		(
			"set_gv(Var.TMP5, 4)\nset_gv(Var.Party_Menu_Sel, "
			+ "2)\nset_gs(Sw.Gender, true)\nset_gs(Sw.BT_NoEscape, true)"
		)
	)
	(
		assert_array(
			[int(_world.story.value(&"variable_30")), int(_world.story.value(&"variable_43"))]
		)
		. is_equal([4, 2])
	)
	assert_array([_world.story.has(&"switch_1"), _world.story.has(&"switch_41")]).is_equal(
		[true, true]
	)
	(
		assert_bool(_holds("gv(Var.TMP5) == 4 and gs(Sw.Gender) and not gs(Sw.Pokedex)", null))
		. is_true()
	)


func test_characters_as_studio_sees_them_from_their_map_s_origin() -> void:
	var event := _event(Vector2i(2, 3), 3)
	assert_bool(_holds("gp.x == 5 and gp.y == 6 and gp.direction == 8", event)).is_true()
	(
		assert_bool(
			_holds(
				(
					"ge().x == 2 and get_character(3).y == 3 and ge(3).direction "
					+ "== 2 and get_character(-1) != null"
				),
				event
			)
		)
		. is_true()
	)
	assert_bool(_holds("ge(9) == null", event)).is_true()
	await _script("gp.moveto(1, 1)\ngp.direction = 6\nge().moveto(4, 4)", event)
	assert_that(_player.cell).is_equal(Vector2i(1, 1))
	assert_that(_player.facing).is_equal(Vector2i.RIGHT)
	assert_that(event.cell).is_equal(Vector2i(4, 4))


func test_characters_are_counted_from_their_map_s_origin_not_the_world_s() -> void:
	_world.maps.current.position = Vector2(32, 16)
	_player.place_at(Vector2i(7, 7))
	var event := _event(Vector2i(2, 3), 3)
	assert_bool(_holds("gp.x == 5 and gp.y == 6 and ge().x == 2 and ge().y == 3", event)).is_true()
	await _script("gp.moveto(1, 1)", event)
	assert_that(_player.cell).is_equal(Vector2i(3, 2))


func test_local_switches_of_this_event_another_one_and_a_map_by_its_number() -> void:
	_world.maps.current_id = &"field"
	var event := _event(Vector2i(2, 3), 3)
	await _script(
		(
			'set_self_switch(true, "A")\nset_self_switch(true, "B", '
			+ '7)\nset_self_switch(true, "C", 1, '
			+ '19)\nset_self_switch(true, "D", 0, 19)'
		),
		event
	)
	assert_bool(_world.story.has(_world.story.local(event, &"A"))).is_true()
	assert_bool(_world.story.has(&"hub/event_1:C")).is_true()
	assert_bool(_world.story.has(&"hub/event_3:D")).is_true()
	(
		assert_bool(
			_holds(
				(
					'get_self_switch("B", 7) and get_self_switch("C", 1, 19) and '
					+ 'not get_self_switch("D")'
				),
				event
			)
		)
		. is_true()
	)
	await _script('set_self_switch(true, "A", 1, 42)', event)
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("no map numbered 42")
			)
		)
		. has_size(1)
	)


func test_seeing_the_player_as_studio_s_words_say() -> void:
	var watcher := _event(Vector2i(5, 2), 1)
	(
		assert_bool(
			_holds("player_spotted(4) and trainer_spotted(4) and not player_spotted(3)", watcher)
		)
		. is_true()
	)
	assert_bool(_holds("player_spotted_directional({up = 1, down = 4})", watcher)).is_true()
	assert_bool(_holds("player_spotted_directional({up = 4, down = 2})", watcher)).is_false()
	(
		assert_bool(
			_holds(
				'detect_player(4, &"down") and detect_player(4, 2) and not detect_player(4, &"up")',
				watcher
			)
		)
		. is_true()
	)
	(
		assert_bool(
			_holds(
				(
					"detect_player_rect(0, 4) and detect_player_circle(16) and "
					+ "not detect_player_circle(15)"
				),
				watcher
			)
		)
		. is_true()
	)
	_player.place_at(Vector2i(6, 4))
	assert_bool(_holds("player_spotted_rect(4, 1)", watcher)).is_true()
	assert_int(_world.events.commons.wanted).is_equal(2)


func test_an_event_deleted_forever_stays_deleted_when_its_map_is_built_again() -> void:
	var event := _event(Vector2i(2, 3), 3)
	var other := _event(Vector2i(4, 3), 4)
	await _script(
		(
			"delete_this_event_forever()\nset_gv(1, 1 if "
			+ "delete_event_forever(4) else 0)\nset_gv(2, 1 if "
			+ "delete_event(8) else 0)"
		),
		event
	)
	assert_bool(event.erased).is_true()
	assert_bool(other.erased).is_true()
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(1)
	assert_int(int(_world.story.value(&"variable_2"))).is_equal(0)
	event.erased = false
	other.erased = false
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	assert_bool(event.erased).is_true()
	assert_bool(other.erased).is_true()


func test_text_variables_fill_messages_until_reset() -> void:
	await _script('text.set_variable("[TEAM]", "Fire")\ntext.set_variable("[PKM1]", 7)')
	assert_str(_world.texts.format("{team} {pkm1}")).is_equal("Fire 7")
	await _script('text.unset_variable("[PKM1]")')
	assert_str(_world.texts.format("{team} {pkm1}")).is_equal("Fire {pkm1}")
	await _script("text.reset_variables()")
	assert_str(_world.texts.format("{team}")).is_equal("{team}")


func test_coded_variables_and_plural_branches_as_messages_name_them() -> void:
	await _script(
		(
			'text.set_variable("[VAR ITEM2(0001)]", "Oran '
			+ 'Berry")\ntext.set_variable("[VAR BERRY(0007)]", '
			+ '"Oran")\ntext.set_plural(true)'
		)
	)
	assert_str(_world.texts.format("{item2_1} {berry_7} Berr{plural_3?ies|y}")).is_equal(
		"Oran Berry Oran Berries"
	)
	await _script("text.set_plural(false)")
	assert_str(_world.texts.format("Berr{plural_3?ies|y} {plural_7?s|}.")).is_equal("Berry .")
	await _script("text.set_plural(7, true)")
	assert_str(_world.texts.format("Berr{plural_3?ies|y}{plural_7?s|}.")).is_equal("Berrys.")
	await _script("text.reset_variables()")
	assert_str(_world.texts.format("{item2_1} Berr{plural_7?ies|y}")).is_equal("{item2_1} Berry")


func _berries_world() -> WgEvent:
	_world.sandbox.write_json(
		"config/bag.json",
		{
			"max_count": 3,
			"pockets": [{"id": "items", "name": "Items"}, {"id": "berries", "name": "Berries"}]
		}
	)
	var oran := WgItem.new()
	oran.id = &"oran_berry"
	oran.name = "Oran Berry"
	oran.pocket = &"berries"
	oran.stacks = true
	oran.data = {
		"number": 155,
		"berry":
		{
			"growth_hours": 16.0,
			"drain_hours": 7.0,
			"min_yield": 2,
			"max_yield": 5,
			"tag": "{oran_tag}"
		}
	}
	_world.texts.set_value(&"oran_tag", "Oran")
	_world.items.register(oran)
	_world.maps._ids[_world.maps.current] = &"hub"
	_world.maps.current_id = &"hub"
	_world.daytime.forced_minutes = 100.0
	_world.berries.texture_of = func(_path: String) -> Texture2D: return _sheet
	return _event(Vector2i(5, 5), 12)


func test_studio_s_berry_trees_are_the_engine_s_on_this_event() -> void:
	var tree := _berries_world()
	await _script('init_berry(19, 12, &"oran_berry", 3)\ninit_berry(20, 4, 155)')
	(
		assert_array(
			[
				_world.berries.stage(&"hub", "Event12"),
				_world.berries.stage(&"harbour", "Event4"),
				_world.berries.stage(&"hub", "Event4")
			]
		)
		. is_equal([3, 4, -1])
	)
	await _script(
		(
			"set_gv(26, berry_stage(0))\nset_gv(27, "
			+ "berry_number(0))\nset_gv(28, berry_tag(0))\nset_gv(29, "
			+ "item_name(gv(27)))\nset_gv(30, 1 if berry_here(12) else "
			+ '0)\nset_gv(31, item_name(&"nothing"))'
		),
		tree
	)
	var variable_value := func(number: int) -> Variant:
		return _world.story.value(StringName("variable_%d" % number))
	assert_array([26, 27, 28, 29, 30, 31].map(variable_value)).is_equal(
		[3, 155, "Oran", "Oran Berry", 1, ""]
	)
	_world.daytime.forced_minutes += 240.0
	await _script("set_gv(28, take_berries(0))", tree)
	assert_array([_world.story.value(&"variable_28"), _world.bag.count(&"oran_berry")]).is_equal(
		[2, 2]
	)
	await _script(
		(
			"set_gv(26, berry_stage(0))\nset_gv(27, "
			+ "berry_number(0))\nset_gv(28, berry_tag(0))\nset_gv(30, 1 if "
			+ "berry_here(0) else 0)"
		),
		tree
	)
	var each_number := func(number: int) -> Variant:
		return _world.story.value(StringName("variable_%d" % number))
	assert_array([26, 27, 28, 30].map(each_number)).is_equal([0, 0, "", 0])
	await _script("set_gv(28, take_berries(0))", tree)
	assert_int(_world.story.value(&"variable_28")).is_equal(0)
	# A bag too full to take them: none, the tree stays.
	await _script("init_berry(19, 12, 155)\nset_gv(28, take_berries(0))", tree)
	(
		assert_array(
			[
				_world.story.value(&"variable_28"),
				_world.berries.stage(&"hub", "Event12"),
				_world.bag.count(&"oran_berry")
			]
		)
		. is_equal([0, 4, 2])
	)
	await _script("plant_berry(0, 155)", tree)
	(
		assert_array(
			[_world.berries.berry(&"hub", "Event12"), _world.berries.stage(&"hub", "Event12")]
		)
		. is_equal([&"oran_berry", 0])
	)
	# An event that is not there: nothing.
	await _script(
		"plant_berry(40, 155)\nset_gv(26, berry_stage(40))\nset_gv(28, take_berries(40))", tree
	)
	assert_array([_world.story.value(&"variable_26"), _world.story.value(&"variable_28")]).is_equal(
		[0, 0]
	)


func test_choosing_a_berry_opens_the_bag_on_its_berries_studio_s_number_or_none() -> void:
	var tree := _berries_world()
	_world.bag.add(&"oran_berry")
	var chosen := [0]
	var choose := func() -> void:
		var run := _Run.new(_world.events)
		run.setup([] as Array[WgEventCommand], tree)
		await run.run_script("set_gv(26, await choose_berry())")
		chosen[0] = _world.story.value(&"variable_26")
	choose.call()
	var bag := _world.screens.top() as WgBagScreen
	assert_array([bag.mode, bag.pockets]).is_equal([&"plant", [&"berries"]])
	_press("ui_accept")
	await await_idle_frame()
	assert_int(chosen[0]).is_equal(155)
	choose.call()
	_press("ui_cancel")
	await await_idle_frame()
	assert_int(chosen[0]).is_equal(-1)


func test_the_studio_layer_names_its_context_unless_the_game_names_one() -> void:
	_world.sandbox.set_setting(WgScriptContext.SETTING, "")
	var studio: WgStudioService = _Studio.new(
		World.Paths.new(false), _world.logger, _world.config, _world.hooks
	)
	studio.name_script_context()
	assert_str(str(ProjectSettings.get_setting(WgScriptContext.SETTING))).is_equal(
		_Studio.SCRIPT_CONTEXT
	)
	studio.uninstall()
	assert_str(str(ProjectSettings.get_setting(WgScriptContext.SETTING))).is_empty()
	_world.sandbox.set_setting(WgScriptContext.SETTING, "res://game_context.gd")
	var other: Object = _Studio.new(
		World.Paths.new(false), _world.logger, _world.config, _world.hooks
	)
	other.call(&"name_script_context")
	assert_str(str(ProjectSettings.get_setting(WgScriptContext.SETTING))).is_equal(
		"res://game_context.gd"
	)
	other.call(&"uninstall")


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


func _logged(text: String) -> Array:
	return _world.logged.filter(func(line: String) -> bool: return line.contains(text))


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
		[&"hm03", "HM03", "", &"tms", &"tech", 422]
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
	var event := _event(Vector2i(3, 3), 4)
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
	_press("ui_accept")
	for _frame in frames:
		_world.events.advance(1.0 / 60.0)


func test_an_item_picked_up_is_in_the_bag_its_event_gone_for_good_as_studio_s_words_show() -> void:
	var words := _items_world()
	# Malo spoke before: the item's words are the game's, no speaker.
	var malo := WgEventSay.new()
	malo.text = "[speaker=Malo]Look!"
	var event := _list('pick_item(&"stardust")', [malo] as Array[WgEventCommand])
	assert_bool(_box()[1]).is_true()
	_read_on(3)
	_world.dialogue.box.advance(10.0)
	# Said once the script ended, as the reference's: the item already in the
	# bag, the ball already gone; its name in Studio's color 11, the codes
	# the reference cleans out, none; the game's voice, no speaker.
	assert_array(_box()).is_equal(["Lyra found 1 [color=#ff0000]Stardust[/color]!", false])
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


func test_no_room_says_so_and_gives_nothing_the_ball_staying() -> void:
	var words := _items_world()
	_world.bag.add(&"stardust", 3)
	var event := _list("pick_item(90)")
	assert_array(_box()).is_equal(
		[
			"Too bad, Lyra! There is no more room for [color=#ff0000]Stardust[/color] in your Bag!",
			false
		]
	)
	_read_on(3)
	assert_array([_world.bag.count(&"stardust"), event.erased]).is_equal([3, false])
	TranslationServer.remove_translation(words)


func test_studio_s_bag_is_changed_and_counted_silently_by_symbol_or_number() -> void:
	_items_world()
	await _script(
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
	await _script('bag.add_item(&"stardust", 100)')
	assert_int(_world.bag.count(&"stardust")).is_equal(0)
	var each_line := func(line: String) -> bool:
		return line == "WARN stardust x100 does not fit in the bag"
	assert_array(_world.logged.filter(each_line)).has_size(1)


func test_a_bag_locked_by_studio_s_scripts_hides_the_menu_s_bag_until_unlocked() -> void:
	await _script("bag.locked = true")
	assert_bool(_world.story.has(&"bag_locked")).is_true()
	assert_bool(_holds("bag.locked", null)).is_true()
	(
		assert_array(
			_world.menu.shown().map(func(entry: Dictionary) -> StringName: return entry["id"])
		)
		. not_contains([&"bag"])
	)
	await _script("bag.locked = false")
	assert_bool(_world.story.has(&"bag_locked")).is_false()


func test_actors_as_studio_s_scripts_see_the_party() -> void:
	_party_data()
	_world.party.add(_world.pokemon.make(&"pikachu", 10, {"nickname": "Sparky"}))
	var egg := _world.pokemon.make(&"eevee", 1)
	egg.steps_left = 100
	_world.party.add(egg)
	(
		assert_bool(
			_holds(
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
			_holds(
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
			_holds(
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
			_holds(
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
	await _script(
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
	await _script('actors.at(0).given_name = "Volt"\nactors.at(0).hp = 0')
	assert_str(pikachu.nickname).is_equal("Volt")
	(
		assert_bool(
			_holds(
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
	await _script("actors.at(0).cure()")
	assert_that(pikachu.status).is_equal(&"")


func test_the_party_s_words_as_studio_calls_them() -> void:
	_world.sandbox.write_json("config/party.json", {"size": 2})
	_party_data()
	(
		assert_bool(
			_holds(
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
			_holds(
				(
					"pokemon_party.full() and pokemon_party.pokemon_alive() == 1 "
					+ "and pokemon_party.pokemon_alive(1) == 0"
				),
				null
			)
		)
		. is_true()
	)
	await _script("pokemon_party.heal_party()")
	assert_int(_world.party.alive_count()).is_equal(2)


func test_a_pokemon_from_studio_s_hash() -> void:
	_party_data()
	await _script(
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
	await _script(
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
	assert_array(_logged("not handled yet: the key 'captured_in' of a Pokémon's hash")).has_size(1)
	assert_bool(_holds('pokemon_from_hash({id = &"mew", level = 5}) == null', null)).is_true()
	assert_array(_logged("no species 'mew' to make")).has_size(1)


func test_add_pokemon_as_studio_adds_one() -> void:
	_world.sandbox.write_json("config/party.json", {"size": 5, "stored_flag": "switch_9"})
	_party_data()
	_world.story.set_flag(&"switch_9")
	await _script('add_pokemon(&"pikachu", 5, true)')
	assert_bool(_world.story.has(&"switch_9")).is_false()
	await _script(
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
	assert_array(_logged("level 0 is out of bounds")).has_size(1)
	assert_array(_logged("level 101 is out of bounds")).has_size(1)
	await _script('add_specific_pokemon({id = &"eevee", level = 8})\nadd_pokemon(&"pikachu", 9)')
	(
		assert_array(
			_world.party.all().slice(3).map(func(made: WgPokemon) -> int: return made.level)
		)
		. is_equal([8, 9])
	)
	# A full party: to a box, the stored switch on (feature 33).
	await _script('set_gs(3, add_pokemon(&"eevee", 4) == null)')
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
	await _script('set_gs(3, add_pokemon(&"eevee", 4) == null)')
	assert_bool(_world.story.has(&"switch_3")).is_true()
	assert_array(_logged("eevee not received: the party and the boxes are full")).has_size(1)


func test_add_rename_pokemon_asks_its_nickname_on_the_naming_screen() -> void:
	_party_data()
	var done := [false]
	var run := func() -> void:
		await _script('await add_rename_pokemon(&"pikachu", 9, false, 6)')
		done[0] = true
	run.call()
	var naming := _world.screens.top() as WgNamingScreen
	assert_object(naming).is_not_null()
	assert_array([naming.max_length, "".join(naming.chars)]).is_equal([6, "Pikachu".left(6)])
	for _letter in naming.chars.size():
		naming.remove_char()
	for letter in "Volt":
		naming.add_char(letter)
	naming.confirm()
	await get_tree().process_frame
	assert_bool(done[0]).is_true()
	assert_array([_world.party.at(0).level, _world.party.at(0).nickname]).is_equal([9, "Volt"])


func test_a_choice_asked_by_the_next_message_into_its_variable() -> void:
	var words := Translation.new()
	words.locale = TranslationServer.get_locale()
	words.add_message("dialogs.3.147", "South")
	TranslationServer.add_translation(words)
	var event := _event(Vector2i(5, 5), 1)
	var first := WgEventScript.new()
	first.source = 'choice(26, -1, ["North", "3, 147 South", ext_text(3, 148)])'
	var asked := WgEventSay.new()
	asked.text = "Where?"
	var second := WgEventScript.new()
	second.source = 'choice(27, 2, "Yes", "\\\\c[18]No")'
	var again := WgEventSay.new()
	again.text = "Sure?"
	event.pages[0].commands.assign([first, asked, second, again])
	_world.events.start(event)
	for _frame in 3:
		_world.events.advance(1.0 / 60.0)
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	assert_bool(_holds('ext_text(3, 147) == "South"', null)).is_true()
	TranslationServer.remove_translation(words)
	var buttons: Array = _world.dialogue.box.get(&"_buttons")
	(
		assert_array(buttons.map(func(button: Button) -> String: return button.text))
		. is_equal(["North", "South", "{text:3:148}"])
	)
	assert_str(_world.dialogue.box.shown_text()).is_equal("Where?")
	for action: String in ["ui_cancel", "ui_down", "ui_accept"]:
		_press(action)
	for _frame in 3:
		_world.events.advance(1.0 / 60.0)
	assert_int(int(_world.story.value(&"variable_26"))).is_equal(2)
	_world.dialogue.box.advance(10.0)
	var asked_again: Array = _world.dialogue.box.get(&"_buttons")
	(
		assert_array(asked_again.map(func(button: Button) -> String: return button.text))
		. is_equal(["Yes", "No"])
	)
	_press("ui_cancel")
	for _frame in 3:
		_world.events.advance(1.0 / 60.0)
	assert_int(int(_world.story.value(&"variable_27"))).is_equal(2)
	assert_array(_logged("not handled yet: Studio's colors in a script's text")).has_size(1)


func test_ext_text_reads_studio_s_own_text_when_the_game_has_no_key() -> void:
	assert_bool(_holds('ext_text(3, 148) == "{text:3:148}"', null)).is_true()


func _press(action: String) -> void:
	var pressed := InputEventAction.new()
	pressed.action = action
	pressed.pressed = true
	_world.screens.handle_input(pressed)


func test_add_pokemon_s_shiny_chances_as_studio_draws_them() -> void:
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
	# A code of 0 is shiny: 0 never is; 3 is one chance in three, drawn first.
	maker.rolls.assign([0])
	await _script('add_pokemon(&"eevee", 5, 0)')
	maker.rolls.assign([0, 0xFFFF])
	await _script('add_pokemon(&"eevee", 5, 3)')
	maker.rolls.assign([1, 0xFFFF])
	await _script('add_pokemon(&"eevee", 5, 3)')
	maker.rolls.assign([0xFFFF])
	await _script('add_pokemon(&"eevee", 5, true)')
	(
		assert_array(_world.party.all().map(func(made: WgPokemon) -> bool: return made.is_shiny()))
		. is_equal([false, true, false, true])
	)


func test_a_character_lifted_and_its_shadow_in_studio_s_screen_units() -> void:
	var event := _event(Vector2i(2, 3), 4)
	_player.add_child(_shadow_of())
	await _script(
		(
			"gp.offset_screen_y -= 16\ngp.offset_shadow_screen_y = "
			+ "gp.offset_screen_y\nget_character(4).offset_screen_x = "
			+ "6\ngp.shadow_disabled = true"
		),
		event
	)
	(
		assert_array(
			[_player.look_offset, _player.shadow_offset, _player.shadow_shown, event.look_offset]
		)
		. is_equal([Vector2(0, -8), Vector2(0, -8), false, Vector2(3, 0)])
	)
	(
		assert_bool(
			_holds(
				(
					"gp.offset_screen_y == -16 and gp.offset_shadow_screen_y == "
					+ "-16 and ge(4).offset_screen_x == 6 and gp.shadow_disabled"
				),
				event
			)
		)
		. is_true()
	)
	(
		assert_bool(
			_holds(
				(
					"ge(4).offset_screen_y == 0 and ge(4).offset_shadow_screen_x "
					+ "== 0 and not ge(4).shadow_disabled"
				),
				event
			)
		)
		. is_true()
	)
	await _script(
		"gp.offset_screen_y = null\ngp.offset_shadow_screen_x = 3\ngp.leave_cycling_state()", event
	)
	assert_array([_player.look_offset, _player.shadow_offset]).is_equal(
		[Vector2.ZERO, Vector2(1.5, -8)]
	)


func test_a_character_s_z_under_1_draws_it_below_from_1_up_puts_it_on_a_level() -> void:
	var event := _event(Vector2i(2, 3), 7)
	await _script("ge(7).z = 0", event)
	assert_array([event.below, event.z_index]).is_equal([true, -1])
	assert_bool(_holds("ge(7).z == 0 and gp.z == 1", event)).is_true()
	await _script("ge(7).z = -1\ngp.z = 2", event)
	assert_array([event.below, _player.below, _player.level]).is_equal([true, false, 1])
	assert_bool(_holds("ge(7).z == 0 and gp.z == 2", event)).is_true()
	await _script("ge(7).z = 1\ngp.z = 1", event)
	assert_array([event.below, event.z_index, _player.level]).is_equal([false, 0, 0])


func test_reset_follower_puts_the_player_s_line_back() -> void:
	var vulpix := WgSpecies.new()
	vulpix.id = &"vulpix"
	vulpix.forms.append(WgSpeciesForm.new())
	vulpix.forms[0].pictures[&"character"] = _sheet
	_world.species.register(vulpix)
	var pokemon := _world.followers.follow_pokemon(&"vulpix")
	pokemon.place_at(Vector2i(9, 9))
	var event := _event(Vector2i(2, 3), 4)
	await _script("ge(4).reset_follower()", event)
	assert_that(pokemon.cell).is_equal(Vector2i(9, 9))
	await _script("gp.reset_follower()", event)
	assert_that(pokemon.cell).is_equal(_player.cell)
	_world.followers.reset()


func test_gm_nudges_the_view_in_studio_s_map_units() -> void:
	await _script("gm.scroll_up(16)\ngm.scroll_left(256)\ngm.scroll_right(64)\ngm.scroll_down(8)")
	assert_that(_world.screen.scroll_offset).is_equal(Vector2(-24, -1))


func test_follow_me_turns_the_line_off_and_back_as_it_was() -> void:
	await _script("follow_me.smart_disable()")
	assert_bool(_world.followers.enabled).is_false()
	await _script("follow_me.smart_enable()")
	assert_bool(_world.followers.enabled).is_true()
	# As the reference's, what was remembered stays: the line comes back on.
	_world.followers.enabled = false
	await _script("follow_me.smart_disable()\nfollow_me.smart_enable()")
	assert_bool(_world.followers.enabled).is_true()
	_world.story.clear_flag(&"follow_me_was_on")
	_world.followers.enabled = false
	await _script("follow_me.smart_disable()\nfollow_me.smart_enable()")
	assert_bool(_world.followers.enabled).is_false()
	_world.followers.enabled = true
	await _script("follow_me.smart_disable()")
	assert_bool(_world.story.has(&"follow_me_was_on")).is_true()
	_world.followers.enabled = false
	await _script("follow_me.update()\nfollow_me.reset_position()\nfollow_me.smart_enable()")
	assert_bool(_world.followers.enabled).is_true()


func test_a_sheet_animated_as_studio_shares_its_duration_out() -> void:
	var event := _event(Vector2i(2, 3), 4)
	await _script("get_character(4).animate_from_charset([0, 1], 20, {reverse = true})", event)
	# Eight cells, 20 frames: 3 ticks each, from the last backwards.
	var sprite := event.get_node("Sprite") as AnimatedSprite2D
	assert_array([sprite.animation, sprite.frame, event.facing]).is_equal(
		[&"walk_left", 3, Vector2i.LEFT]
	)
	for _tick in 2:
		event.advance(1.0 / 60.0)
	assert_int(sprite.frame).is_equal(3)
	event.advance(1.0 / 60.0)
	assert_int(sprite.frame).is_equal(2)
	await _script(
		"animate_from_charset([2], 8, {repeat = 3, last_frame_delay = true, reset_at_end = true})",
		event
	)
	assert_bool(event.is_sheet_animation_ending()).is_true()
	assert_array([sprite.animation, sprite.frame]).is_equal([&"walk_right", 0])
	await _script("ge(4).cancel_charset_animation()", event)
	assert_bool(event.is_sheet_animating()).is_false()


func test_the_player_hands_its_pokemon_over_and_takes_them_back_on_its_pokecenter_sheet() -> void:
	var walk := ImageTexture.create_from_image(Image.create(128, 128, false, Image.FORMAT_RGBA8))
	var pose := ImageTexture.create_from_image(Image.create(128, 128, false, Image.FORMAT_RGBA8))
	var player := WgWalker.new()
	player.walkers = _world.walkers
	player.position = _world.tiles.center_of(Vector2i(3, 3))
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	sprite.sheet = walk
	player.add_child(sprite)
	_world.maps.current.entities_node().add_child(player)
	player.set_process(false)
	player.facing = Vector2i.UP
	_world.maps.traveller = player
	_world.trainer.reset()
	var look := WgPlayerLook.new()
	look.boy.assign({&"walk": walk, &"pokecenter": pose})
	_world.player_look.set_look(look)
	# A drawing each 12 ticks; the look keeps off the pose meanwhile.
	var seen := func(ticks: Array) -> Array:
		var found := []
		for tick in 61:
			if tick in ticks:
				found.append([sprite.sheet == pose, sprite.frame, player.facing])
			player.advance(1.0 / 60.0)
			_world.player_look.apply()
		return found
	await _script("gp.enter_in_giving_pokemon_state()")
	assert_array(await seen.call([0, 12, 36, 48, 60])).is_equal(
		[
			[true, 0, Vector2i.DOWN],
			[true, 1, Vector2i.DOWN],
			[true, 3, Vector2i.DOWN],
			[true, 3, Vector2i.LEFT],
			[false, 0, Vector2i.UP]
		]
	)
	assert_bool(player.is_posing()).is_false()
	await _script("gp.enter_in_taking_pokemon_state()")
	assert_array(await seen.call([0, 36, 48, 60])).is_equal(
		[
			[true, 3, Vector2i.LEFT],
			[true, 0, Vector2i.LEFT],
			[true, 0, Vector2i.DOWN],
			[false, 0, Vector2i.UP]
		]
	)
	# Stopped, it stands as before at once.
	await _script("gp.enter_in_giving_pokemon_state()")
	player.stop_sheet_animation()
	assert_array([sprite.sheet == walk, player.facing, player.is_posing()]).is_equal(
		[true, Vector2i.UP, false]
	)
	# Another character, though the look has the pose; a look without it:
	# nothing.
	var event := _event(Vector2i(2, 3), 4)
	await _script("ge(4).enter_in_taking_pokemon_state()", event)
	assert_array([event.is_sheet_animating(), event.is_posing()]).is_equal([false, false])
	look.boy.erase(&"pokecenter")
	await _script("gp.enter_in_giving_pokemon_state()")
	assert_bool(player.is_sheet_animating()).is_false()
	assert_array(_world.logged).contains(
		["WARN not handled yet: the player's Pokémon centre pose (no pokecenter sheet)"]
	)


func test_event_calling_tells_whether_an_event_starts_by_calling_a_common_event() -> void:
	var calls := WgEventCallCommon.new()
	calls.common_event = 4
	var nurse := _event(Vector2i(2, 3), 4)
	nurse.pages[0].commands.assign(
		[WgEventComment.new(), WgEventSetSwitches.new(), WgEventSetVariables.new(), calls]
	)
	var other := _event(Vector2i(4, 3), 5)
	other.pages[0].commands.assign([WgEventSay.new(), calls])
	var none := _event(Vector2i(6, 3), 6)
	(
		assert_array(
			[
				_holds("event_calling(4, 4)", null),
				_holds("event_calling(3, 4)", null),
				_holds("event_calling(4, 5)", null),
				_holds("event_calling(4, 6)", null),
				_holds("event_calling(4, 9)", null)
			]
		)
		. is_equal([true, false, false, false, false])
	)
	assert_object(none).is_not_null()


func test_waiting_for_a_character_by_studio_s_numbers() -> void:
	var event := _event(Vector2i(2, 3), 4)
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	await run.run_script("wait_event(0)\nwait_event()\nwait_charset_animation(4)")
	assert_int(run.holds.size()).is_equal(3)
	(
		assert_array(run.holds.map(func(until: Callable) -> bool: return until.call()))
		. is_equal([false, false, false])
	)
	_world.events.routes.force_route(_player, Moves.route([WgMoveStep.Kind.MOVE_LEFT]))
	event.animate_sheet([Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i], 5)
	(
		assert_array(run.holds.map(func(until: Callable) -> bool: return until.call()))
		. is_equal([true, false, true])
	)


func test_paths_as_studio_asks_for_them() -> void:
	var event := _event(Vector2i(2, 3), 4)
	await _script(
		(
			"get_character(4).find_path({to = [7, 3], radius = 1, tries "
			+ '= &"infinity", running = true})'
		),
		event
	)
	var path := _world.events.routes._movers[event].path
	assert_array([path.target_cell, path.radius, path.tries, path.running]).is_equal(
		[Vector2i(7, 3), 1, -1, true]
	)
	# From the map's origin, not the world's.
	_world.maps.current.position = Vector2(32, 16)
	await _script("get_character(4).find_path({to = [7, 3]})", event)
	assert_that(_world.events.routes._movers[event].path.target_cell).is_equal(Vector2i(9, 4))
	_world.maps.current.position = Vector2.ZERO
	await _script("find_path({to = gp})", event)
	assert_object(_world.events.routes._movers[event].path.target).is_same(_player)
	await _script("stop_path()", event)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	await _script("gp.find_path({to = [5, 1]})\ngp.stop_path()", event)
	assert_bool(_world.events.routes.is_forced(_player)).is_false()


func test_a_character_set_to_follow_and_the_line_let_go() -> void:
	var first := _event(Vector2i(2, 3), 4)
	var second := _event(Vector2i(2, 4), 5)
	await _script("get_character(4).set_follower(gp)\nge(5).set_follower(ge(4))", first)
	assert_array([_world.walkers.led_by(first), _world.walkers.led_by(second)]).is_equal(
		[_player, first]
	)
	await _script("ge(5).reset_follower()", first)
	assert_array([_world.walkers.led_by(first), _world.walkers.led_by(second)]).is_equal(
		[null, null]
	)
	await _script("get_character(4).set_follower(gp)\nget_character(4).set_follower(null)", first)
	assert_object(_world.walkers.led_by(first)).is_null()


func test_a_route_s_step_animates_and_waits_for_the_character_moving() -> void:
	_world.events.routes.run_step_script(
		_player, "animate_from_charset([3], 8)\nwait_charset_animation()"
	)
	assert_bool(_player.is_sheet_animating()).is_true()
	assert_bool(_player.wait_for_sheet).is_true()


func test_emotions_as_studio_shows_them_and_waits() -> void:
	var event := _event(Vector2i(2, 3), 4)
	_player.add_child(_shadow_of())
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	_player.add_child(sprite)
	var feeling := WgParticle.new()
	feeling.enter = WgParticleState.new()
	feeling.enter.actions = [{"texture": _sheet, "offset_y": 10}]
	_world.particles._loaded[&"joy"] = feeling
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	await run.run_script('emotion(&"joy", -1, 20, {oy_offset = 6})')
	var shown := _world.particles.shown[0]
	assert_array([shown.walker, shown.offset.y, run.wait_left]).is_equal(
		[_player, 16.0, 20.0 / 60.0]
	)
	# Ruby's `emotion(:joy, wait=70, oy_offset: 4)`: 70 is the character; none.
	run.wait_left = 0.0
	await run.run_script('emotion(&"joy", 70, {oy_offset = 4})')
	assert_array([_world.particles.shown.size(), run.wait_left]).is_equal([1, 0.0])
	# Its keyword arguments in place of the wait: the wait is Studio's 34.
	await run.run_script('emotion(&"joy", -1, {oy_offset = 4})')
	assert_array([_world.particles.shown[1].offset.y, run.wait_left]).is_equal([14.0, 34.0 / 60.0])
	_world.particles.shown.pop_back()
	await run.run_script('emotion(&"joy")\nemotion_on_multiple_npc(&"joy", [-1, 4], 50)')
	(
		assert_array(
			_world.particles.shown.map(
				func(item: WgParticlesService.Shown) -> WgWalker: return item.walker
			)
		)
		. is_equal([_player, event, _player, event])
	)
	assert_float(run.wait_left).is_equal_approx(50.0 / 60.0, 0.0001)
	# A character's: its route waits.
	_world.events.routes.force_route(event, Moves.route([WgMoveStep.Kind.WAIT]))
	await _script('ge(4).emotion(&"joy", 12, {oy_offset = 2})', event)
	(
		assert_array(
			[_world.particles.shown.size(), _world.events.routes._movers[event]._wait_ticks]
		)
		. is_equal([5, 12])
	)
	# A route's step imposed on the event, as Ruby's `emotion(:joy, wait=70,
	# oy_offset: 4)` is written: `ge()` is the event moving, 70 its wait.
	_world.events.routes.force_route(event, Moves.route([WgMoveStep.Kind.WAIT]))
	_world.events.routes.run_step_script(event, 'ge().emotion(&"joy", 70, {oy_offset = 4})')
	(
		assert_array(
			[
				_world.particles.shown.size(),
				_world.particles.shown[5].walker,
				_world.particles.shown[5].offset.y,
				_world.events.routes._movers[event]._wait_ticks
			]
		)
		. is_equal([6, event, 14.0, 70])
	)


func test_the_trainer_and_the_player_s_look_as_studio_s_scripts_set_them() -> void:
	_world.trainer.reset()
	await _script('game_trainer.define_gender(true)\ngame_trainer.name = "Lyra"')
	(
		assert_array([_world.trainer.girl, _world.trainer.girl_name, _world.story.has(&"switch_1")])
		. is_equal([true, "Lyra", true])
	)
	assert_bool(_holds('game_trainer.name == "Lyra"', null)).is_true()
	await _script("game_trainer.set_gender(false)")
	assert_array([_world.trainer.girl, _world.story.has(&"switch_1")]).is_equal([false, false])
	var folder := _world.sandbox.root + "graphics/characters/"
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in ["player_m_walk", "player_f_walk", "player_f_run"]:
		Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(folder + name + ".png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	var event := _event(Vector2i(2, 3), 4)
	await _script('ge(4).set_appearance_set("player")', event)
	assert_object(_world.player_look.look).is_null()
	await _script('gp.set_appearance_set("player")', event)
	var look := _world.player_look.look
	assert_array([look.boy.keys(), look.girl.keys()]).is_equal([[&"walk"], [&"walk", &"run"]])


func _shadow_of() -> Sprite2D:
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	return shadow


## Runs `source` aside; `ended` gets true once it ends.
func _running(source: String, ended: Array) -> void:
	await _script(source)
	ended.append(true)


func _settle() -> void:
	for _frame in 3:
		await get_tree().process_frame


## Asks what to do with the Pokémon under the cursor, then takes choice `at`.
func _take_choice(at: int) -> void:
	_press("ui_accept")
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	for _down in at:
		_press("ui_down")
	_press("ui_accept")
	await _settle()


func test_call_party_menu_chooses_into_its_variable_and_the_list_waits() -> void:
	_party_data()
	for id: StringName in [&"pikachu", &"eevee"]:
		_world.party.add(_world.pokemon.make(id, 5))
	var ended := []
	_running("await call_party_menu(45)", ended)
	await _settle()
	assert_array(ended).is_empty()
	assert_str((_world.screens.top() as WgPartyScreen).mode).is_equal("choose")
	_press("ui_right")
	await _take_choice(0)
	await _settle()
	assert_array(ended).is_equal([true])
	(
		assert_array([_world.story.value(&"variable_45"), _world.story.value(&"party_chosen")])
		. is_equal([1, 1])
	)


func test_call_party_menu_s_select_makes_a_team_of_variable_6_s_count_in_game_temp() -> void:
	_party_data()
	for id: StringName in [&"pikachu", &"eevee"]:
		_world.party.add(_world.pokemon.make(id, 5))
	await _script("set_gv(6, 1)")
	var ended := []
	# Pikachu, Studio's number 25, can't enter.
	_running('await call_party_menu(27, actors, &"select", [25])', ended)
	await _settle()
	var screen := _world.screens.top() as WgPartyScreen
	assert_array([screen.count, screen.excluded]).is_equal([1, [&"pikachu"]])
	_press("ui_right")
	await _take_choice(0)
	await _take_choice(1)
	await _settle()
	assert_array(ended).is_equal([true])
	assert_int(_world.story.value(&"variable_27")).is_equal(-1)
	(
		assert_bool(
			_holds(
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


func test_call_party_menu_s_other_modes_are_told_not_handled() -> void:
	_party_data()
	_world.party.add(_world.pokemon.make(&"pikachu", 5))
	await _script('set_gv(43, 0)\nawait call_party_menu(43, actors, &"separate", &"kyurem")')
	assert_int(_world.story.value(&"variable_43")).is_equal(-1)
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("the party screen's mode separate")
			)
		)
		. is_not_empty()
	)
