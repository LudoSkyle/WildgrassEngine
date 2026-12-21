extends GdUnitTestSuite

# Studio's words for events' scripts (feature 22): scripts as the importer
# writes them, run in a world whose script context is Studio's. Here:
# variables and switches, texts and choices, berry trees, the context's name.
# Their characters: script_context_characters_test.gd; the bag and the
# party: script_context_party_test.gd.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

var _world: World
var _sheet: Texture2D
var _studio: _Studio


func before_test() -> void:
	_world = World.new(self)
	_sheet = _world.sheet


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func test_variables_and_switches_by_number() -> void:
	await _world.run_script("set_gv(26, 3)\nset_gv(26, gv(26) + 2)\nset_gs(4, gv(26) == 5)")
	assert_int(int(_world.story.value(&"variable_26"))).is_equal(5)
	assert_bool(_world.story.has(&"switch_4")).is_true()
	assert_bool(_world.holds("gs(4) and not gs(5) and gv(7) == 0", null)).is_true()


func test_studio_s_names_of_variables_and_switches_give_their_numbers() -> void:
	await _world.run_script(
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
		assert_bool(
			_world.holds("gv(Var.TMP5) == 4 and gs(Sw.Gender) and not gs(Sw.Pokedex)", null)
		)
		. is_true()
	)


func test_local_switches_of_this_event_another_one_and_a_map_by_its_number() -> void:
	_world.maps.current_id = &"field"
	var event := _world.event_at(Vector2i(2, 3), 3)
	await _world.run_script(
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
			_world.holds(
				(
					'get_self_switch("B", 7) and get_self_switch("C", 1, 19) and '
					+ 'not get_self_switch("D")'
				),
				event
			)
		)
		. is_true()
	)
	await _world.run_script('set_self_switch(true, "A", 1, 42)', event)
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("no map numbered 42")
			)
		)
		. has_size(1)
	)


func test_an_event_deleted_forever_stays_deleted_when_its_map_is_built_again() -> void:
	var event := _world.event_at(Vector2i(2, 3), 3)
	var other := _world.event_at(Vector2i(4, 3), 4)
	await _world.run_script(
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


func test_event_calling_tells_whether_an_event_starts_by_calling_a_common_event() -> void:
	var calls := WgEventCallCommon.new()
	calls.common_event = 4
	var nurse := _world.event_at(Vector2i(2, 3), 4)
	nurse.pages[0].commands.assign(
		[WgEventComment.new(), WgEventSetSwitches.new(), WgEventSetVariables.new(), calls]
	)
	var other := _world.event_at(Vector2i(4, 3), 5)
	other.pages[0].commands.assign([WgEventSay.new(), calls])
	var none := _world.event_at(Vector2i(6, 3), 6)
	(
		assert_array(
			[
				_world.holds("event_calling(4, 4)", null),
				_world.holds("event_calling(3, 4)", null),
				_world.holds("event_calling(4, 5)", null),
				_world.holds("event_calling(4, 6)", null),
				_world.holds("event_calling(4, 9)", null)
			]
		)
		. is_equal([true, false, false, false, false])
	)
	assert_object(none).is_not_null()


func test_text_variables_fill_messages_until_reset() -> void:
	await _world.run_script('text.set_variable("[TEAM]", "Fire")\ntext.set_variable("[PKM1]", 7)')
	assert_str(_world.texts.format("{team} {pkm1}")).is_equal("Fire 7")
	await _world.run_script('text.unset_variable("[PKM1]")')
	assert_str(_world.texts.format("{team} {pkm1}")).is_equal("Fire {pkm1}")
	await _world.run_script("text.reset_variables()")
	assert_str(_world.texts.format("{team}")).is_equal("{team}")


func test_numxr_gives_every_number_code_its_value_until_reset() -> void:
	# The daycare's price, as common event 16 says it.
	await _world.run_script("text.set_variable(text.NUMXR, 1250)")
	var price := "The daycare costs {num5_1} $."
	assert_str(_world.texts.format(price)).is_equal("The daycare costs 1250 $.")
	assert_str(_world.texts.format("{num1_0} {num7_7} {num8_0} {num1_8}")).is_equal(
		"1250 1250 {num8_0} {num1_8}"
	)
	await _world.run_script("text.reset_variables()")
	assert_str(_world.texts.format(price)).is_equal("The daycare costs {num5_1} $.")
	await _world.run_script('text.set_variable(text.NUMXR, 3)\ntext.set_variable("[TEAM]", "Fire")')
	await _world.run_script("text.unset_variable(text.NUMXR)")
	assert_str(_world.texts.format("{num3_2} {team}")).is_equal("{num3_2} Fire")


func test_coded_variables_and_plural_branches_as_messages_name_them() -> void:
	await _world.run_script(
		(
			'text.set_variable("[VAR ITEM2(0001)]", "Oran '
			+ 'Berry")\ntext.set_variable("[VAR BERRY(0007)]", '
			+ '"Oran")\ntext.set_plural(true)'
		)
	)
	assert_str(_world.texts.format("{item2_1} {berry_7} Berr{plural_3?ies|y}")).is_equal(
		"Oran Berry Oran Berries"
	)
	await _world.run_script("text.set_plural(false)")
	assert_str(_world.texts.format("Berr{plural_3?ies|y} {plural_7?s|}.")).is_equal("Berry .")
	await _world.run_script("text.set_plural(7, true)")
	assert_str(_world.texts.format("Berr{plural_3?ies|y}{plural_7?s|}.")).is_equal("Berrys.")
	await _world.run_script("text.reset_variables()")
	assert_str(_world.texts.format("{item2_1} Berr{plural_7?ies|y}")).is_equal("{item2_1} Berry")


func test_a_choice_asked_by_the_next_message_into_its_variable() -> void:
	var words := Translation.new()
	words.locale = TranslationServer.get_locale()
	words.add_message("dialogs.3.147", "South")
	TranslationServer.add_translation(words)
	var event := _world.event_at(Vector2i(5, 5), 1)
	var first := WgEventScript.new()
	first.source = 'choice(26, -1, ["North", "3, 147 South", ext_text(3, 148)])'
	var asked := WgEventSay.new()
	asked.text = "Where?"
	var second := WgEventScript.new()
	second.source = 'choice(27, 2, "\\\\c[30]Yes", "\\\\c[18]No\\\\c[0]")'
	# Studio's palette: its color 18, red; none past it.
	var colors: Array[String] = []
	colors.resize(19)
	colors.fill("#ffffff")
	colors[18] = "#e03030"
	_world.dialogue.config().colors = colors
	var again := WgEventSay.new()
	again.text = "Sure?"
	event.pages[0].commands.assign([first, asked, second, again])
	_world.events.start(event)
	for _frame in 3:
		_world.events.advance(1.0 / 60.0)
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	assert_bool(_world.holds('ext_text(3, 147) == "South"', null)).is_true()
	TranslationServer.remove_translation(words)
	var buttons: Array = _world.dialogue.box.get(&"_buttons")
	(
		assert_array(buttons.map(func(button: Button) -> String: return button.text))
		. is_equal(["North", "South", "{text:3:148}"])
	)
	assert_str(_world.dialogue.box.shown_text()).is_equal("Where?")
	for action: String in ["ui_cancel", "ui_down", "ui_accept"]:
		_world.press(action)
	for _frame in 3:
		_world.events.advance(1.0 / 60.0)
	assert_int(int(_world.story.value(&"variable_26"))).is_equal(2)
	_world.dialogue.box.advance(10.0)
	var asked_again: Array = _world.dialogue.box.get(&"_buttons")
	(
		assert_array(asked_again.map(func(button: Button) -> String: return button.text))
		. is_equal(["Yes", "No"])
	)
	# A color of Studio's palette colors its choice; one it has not, none.
	var no: Button = asked_again[1]
	assert_object(no.get_theme_color(&"font_color")).is_equal(Color("#e03030"))
	assert_bool((asked_again[0] as Button).has_theme_color_override(&"font_color")).is_false()
	# Each colour to the next code or the end; 0, the text's own, ends one.
	var colored := '_studio_text("\\\\c[18]No\\\\c[0] x \\\\c[30]y \\\\c[18]z")'
	(
		assert_bool(
			_world.holds(
				colored + ' == "[color=#e03030]No[/color] x y [color=#e03030]z[/color]"', null
			)
		)
		. is_true()
	)
	_world.press("ui_cancel")
	for _frame in 3:
		_world.events.advance(1.0 / 60.0)
	assert_int(int(_world.story.value(&"variable_27"))).is_equal(2)
	(
		assert_array(
			_world.logged_lines(
				"not handled yet: a color Studio's palette has not in a script's text"
			)
		)
		. has_size(1)
	)


func test_ext_text_reads_studio_s_own_text_when_the_game_has_no_key() -> void:
	assert_bool(_world.holds('ext_text(3, 148) == "{text:3:148}"', null)).is_true()
	# With the layer: that line of Studio's texts, in the language shown.
	var rows := "en,fr\n" + "x,x\n".repeat(148) + "North,Nord\n"
	_world.sandbox.write("Data/Text/Dialogs/3.csv", rows)
	_studio = StudioProject.install(_world)
	assert_bool(_world.holds('ext_text(3, 148) == "North"', null)).is_true()
	_world.texts.language = "fr"
	assert_bool(_world.holds('ext_text(3, 148) == "Nord"', null)).is_true()
	_world.texts.language = "en"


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
	return _world.event_at(Vector2i(5, 5), 12)


func test_studio_s_berry_trees_are_the_engine_s_on_this_event() -> void:
	var tree := _berries_world()
	await _world.run_script('init_berry(19, 12, &"oran_berry", 3)\ninit_berry(20, 4, 155)')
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
	await _world.run_script(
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
	await _world.run_script("set_gv(28, take_berries(0))", tree)
	assert_array([_world.story.value(&"variable_28"), _world.bag.count(&"oran_berry")]).is_equal(
		[2, 2]
	)
	await _world.run_script(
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
	await _world.run_script("set_gv(28, take_berries(0))", tree)
	assert_int(_world.story.value(&"variable_28")).is_equal(0)
	# A bag too full to take them: none, the tree stays.
	await _world.run_script("init_berry(19, 12, 155)\nset_gv(28, take_berries(0))", tree)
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
	await _world.run_script("plant_berry(0, 155)", tree)
	(
		assert_array(
			[_world.berries.berry(&"hub", "Event12"), _world.berries.stage(&"hub", "Event12")]
		)
		. is_equal([&"oran_berry", 0])
	)
	# An event that is not there: nothing.
	await _world.run_script(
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
	_world.press("ui_accept")
	await await_idle_frame()
	assert_int(chosen[0]).is_equal(155)
	choose.call()
	_world.press("ui_cancel")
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


func test_studio_s_gender_switch_is_the_trainer_s_gender() -> void:
	_studio = StudioProject.install(_world)
	var changes: Array[StringName] = []
	# The switches only: variable 1, the player's id, follows the gender.
	var record := func(flag: StringName) -> void:
		if str(flag).begins_with("switch_"):
			changes.append(flag)
	_world.story.changed.connect(record)
	await _world.run_script("set_gs(Sw.Gender, true)")
	assert_bool(_world.trainer.girl).is_true()
	_world.trainer.girl = false
	assert_array([_world.holds("gs(1)", null), _world.story.has(&"switch_1")]).is_equal(
		[false, false]
	)
	await _world.run_script("game_trainer.define_gender(true)")
	assert_array([_world.trainer.girl, _world.story.has(&"switch_1")]).is_equal([true, true])
	assert_array(changes).is_equal([&"switch_1", &"switch_1"])
	assert_array(_world.story.state()["flags"]).is_empty()
	_studio.uninstall()
	_studio = null
	assert_bool(_world.story.has(&"switch_1")).is_false()


func test_studio_s_badges_are_six_regions_of_eight_given_taken_and_counted() -> void:
	_studio = StudioProject.install(_world)
	var ids := _world.trainer.config().badges
	assert_array([ids.size(), ids[0], ids[9], ids[47]]).is_equal(
		[48, "badge_1", "badge_10", "badge_48"]
	)
	await _world.run_script("game_trainer.set_badge(1)\ngame_trainer.set_badge(2, 2)")
	(
		assert_array([_world.trainer.has_badge(&"badge_1"), _world.trainer.has_badge(&"badge_10")])
		. is_equal([true, true])
	)
	(
		assert_bool(
			_world.holds("game_trainer.has_badge(2, 2) and game_trainer.badge_obtained(1)", null)
		)
		. is_true()
	)
	assert_bool(_world.holds("game_trainer.has_badge(2)", null)).is_false()
	assert_bool(_world.holds("game_trainer.badge_counter() == 2", null)).is_true()
	await _world.run_script("game_trainer.set_badge(1, 1, false)")
	assert_bool(_world.trainer.has_badge(&"badge_1")).is_false()
	assert_bool(_world.holds("game_trainer.badge_obtained(1)", null)).is_false()
	assert_bool(_world.holds("game_trainer.badge_counter() == 1", null)).is_true()
	# Out of range: logged, nothing.
	_world.logged.clear()
	await _world.run_script(
		"game_trainer.set_badge(0)\ngame_trainer.set_badge(9)\ngame_trainer.set_badge(8, 7)"
	)
	assert_bool(_world.holds("game_trainer.has_badge(1, 0)", null)).is_false()
	assert_int(_world.trainer.badge_count()).is_equal(1)
	assert_array(_world.logged).is_equal(
		[
			"WARN no badge 0 of region 1: a badge is 1 to 8, a region 1 to 6",
			"WARN no badge 9 of region 1: a badge is 1 to 8, a region 1 to 6",
			"WARN no badge 8 of region 7: a badge is 1 to 8, a region 1 to 6",
			"WARN no badge 1 of region 0: a badge is 1 to 8, a region 1 to 6"
		]
	)
