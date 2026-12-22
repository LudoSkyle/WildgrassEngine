extends GdUnitTestSuite

# RPG Maker's commands of a Studio event written as the engine's (feature 10
# quater), those of lot 13: the timer, items, encounters, a button input,
# the player's transparency, the menu and the save screen; the party's
# Pokémon read by Conditional Branch and Control Variables.

const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const MarshalWriter := preload("res://tests/support/marshal_writer.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")

var _events := StudioEvents.new("")
var _sandbox: Sandbox


func before_test() -> void:
	_sandbox = Sandbox.new()
	_events = StudioEvents.new(_sandbox.root + "Data")


func after_test() -> void:
	_sandbox.cleanup()


func _built(code: int, parameters: Array) -> WgEventCommand:
	var made := _events.build_commands([{"code": code, "indent": 0, "parameters": parameters}])
	return made[0]


func test_control_timer_starts_on_its_seconds_or_stops() -> void:
	var started := _built(124, [0, 95]) as WgEventTimer
	assert_array([started.start, started.seconds]).is_equal([true, 95])
	var stopped := _built(124, [1, 95]) as WgEventTimer
	assert_array([stopped.start, stopped.seconds]).is_equal([false, 0])
	assert_dict(_events.raw_counts).is_empty()


func test_change_items_gives_or_takes_its_item_by_number_an_amount_or_a_variable() -> void:
	var given := _built(126, [4, 0, 0, 3]) as WgEventChangeItems
	assert_array([given.item, given.take, given.by_variable, given.amount]).is_equal(
		[&"item_4", false, false, 3]
	)
	var taken := _built(126, [17, 1, 1, 9]) as WgEventChangeItems
	assert_array([taken.item, taken.take, taken.by_variable, taken.variable]).is_equal(
		[&"item_17", true, true, 9]
	)


func test_change_encounter_forbids_on_0_and_allows_on_1() -> void:
	assert_bool((_built(136, [0]) as WgEventEncounters).allowed).is_false()
	assert_bool((_built(136, [1]) as WgEventEncounters).allowed).is_true()


func test_button_input_listens_to_studio_s_buttons_by_their_numbers() -> void:
	var asked := _built(105, [7]) as WgEventButtonInput
	assert_int(asked.variable).is_equal(7)
	(
		assert_dict(asked.buttons)
		. is_equal(
			{
				&"ui_accept": 13,
				&"ui_cancel": 12,
				&"ui_focus_next": 14,
				&"ui_focus_prev": 15,
				&"button_l": 17,
				&"button_r": 18,
				&"ui_up": 8,
				&"ui_down": 2,
				&"ui_left": 4,
				&"ui_right": 6,
				&"button_l2": 16,
				&"button_r2": 25,
			}
		)
	)
	assert_array(asked.buttons.keys().slice(0, 2)).is_equal([&"ui_accept", &"ui_cancel"])


func test_the_transparent_flag_the_menu_and_the_save_screen_are_the_engine_s() -> void:
	assert_bool((_built(208, [0]) as WgEventPlayerTransparent).on).is_true()
	assert_bool((_built(208, [1]) as WgEventPlayerTransparent).on).is_false()
	assert_object(_built(351, [])).is_instanceof(WgEventOpenMenu)
	assert_object(_built(352, [])).is_instanceof(WgEventOpenSave)
	assert_dict(_events.raw_counts).is_empty()


func test_game_over_stays_raw_counted() -> void:
	assert_int((_built(353, []) as WgEventRaw).code).is_equal(353)
	assert_dict(_events.raw_counts).is_equal({"Game Over": 1})


func _variables(operand: int, index: int, which: int) -> WgEventSetVariables:
	return _built(122, [3, 3, 0, operand, index, which]) as WgEventSetVariables


## What Control Variables reads of operand `operand`, value by value: the
## stat, or -1 for a constant 0.
func _reads(operand: int, count: int) -> Array[int]:
	var read: Array[int] = []
	for which in count:
		var made := _variables(operand, 2, which)
		if made.operand == WgEventSetVariables.Operand.POKEMON:
			assert_int(made.value).is_equal(2)
			read.append(made.pokemon_value)
		else:
			assert_array([made.operand, made.value]).is_equal(
				[WgEventSetVariables.Operand.CONSTANT, 0]
			)
			read.append(-1)
	return read


func test_an_actor_s_value_is_the_party_pokemon_s_at_its_index_sp_and_stages_0() -> void:
	var stat := WgEventSetVariables.Stat
	(
		assert_array(_reads(4, 15))
		. is_equal(
			[
				stat.LEVEL,
				stat.EXPERIENCE,
				stat.HP,
				-1,
				stat.MAX_HP,
				-1,
				stat.FRIENDSHIP,
				-1,
				stat.SPEED,
				stat.SPECIAL_ATTACK,
				stat.ATTACK,
				stat.DEFENSE,
				stat.SPECIAL_DEFENSE,
				-1,
				-1,
			]
		)
	)
	assert_int(_variables(4, 0, -2).operand).is_equal(WgEventSetVariables.Operand.CONSTANT)
	assert_dict(_events.raw_counts).is_empty()


func test_an_enemy_s_value_is_the_party_pokemon_s_too() -> void:
	var stat := WgEventSetVariables.Stat
	(
		assert_array(_reads(5, 13))
		. is_equal(
			[
				stat.HP,
				-1,
				stat.MAX_HP,
				-1,
				stat.FRIENDSHIP,
				-1,
				stat.SPEED,
				stat.SPECIAL_ATTACK,
				stat.ATTACK,
				stat.DEFENSE,
				stat.SPECIAL_DEFENSE,
				-1,
				-1,
			]
		)
	)


func test_an_operand_of_no_kind_stays_unsupported_by_its_number() -> void:
	var made := _built(122, [3, 3, 0, 9, 0, 0]) as WgEventSetVariables
	assert_array([made.operand, made.about]).is_equal(
		[WgEventSetVariables.Operand.UNSUPPORTED, "of type 9"]
	)
	assert_dict(_events.raw_counts).is_equal({"operand: of type 9": 1})


func _test(parameters: Array) -> WgEventIf:
	return _built(111, parameters) as WgEventIf


func test_an_actor_condition_tests_the_party_pokemon_at_its_index() -> void:
	_sandbox.write_json("Data/Studio/moves/surf.json", {"id": 57, "dbSymbol": "surf"})
	_sandbox.write_json("Data/Studio/abilities/static.json", {"id": 9, "dbSymbol": "static"})
	_sandbox.write_json("Data/Studio/items/potion.json", {"id": 17, "dbSymbol": "potion"})
	var checks := WgEventIf.Check
	var made: Array = []
	for parameters: Array in [
		[4, 1, 0],
		[4, 2, 1, "Sparky"],
		[4, 0, 2, 57],
		[4, 0, 3, 17],
		[4, 0, 4, 9],
		[4, 0, 5, 8],
		[4, 0, 2, 999],
		[4, 0, 4, 998],
		[4, 0, 5, 0],
	]:
		var test := _test(parameters)
		assert_int(test.kind).is_equal(WgEventIf.Kind.POKEMON)
		made.append([test.number, test.check, test.what])
	(
		assert_array(made)
		. is_equal(
			[
				[1, checks.ALIVE, &""],
				[2, checks.NAMED, &"Sparky"],
				[0, checks.KNOWS, &"surf"],
				[0, checks.HOLDS, &"potion"],
				[0, checks.ABILITY, &"static"],
				[0, checks.STATUS, &"toxic"],
				[0, checks.KNOWS, &"move_999"],
				[0, checks.ABILITY, &"ability_998"],
				[0, checks.STATUS, &""],
			]
		)
	)
	assert_dict(_events.raw_counts).is_empty()


func test_the_reference_s_status_numbers() -> void:
	var read: Array[StringName] = []
	for number in 11:
		read.append(_test([4, 0, 5, number]).what)
	(
		assert_array(read)
		. is_equal(
			[
				&"",
				&"poison",
				&"paralysis",
				&"burn",
				&"sleep",
				&"freeze",
				&"confusion",
				&"flinch",
				&"toxic",
				&"fainted",
				&"status_10",
			]
		)
	)


func test_an_enemy_condition_tests_the_party_pokemon_alive_or_its_status() -> void:
	var alive := _test([5, 3, 0])
	var poisoned := _test([5, 1, 1, 1])
	(
		assert_array(
			[
				[alive.kind, alive.number, alive.check],
				[poisoned.kind, poisoned.number, poisoned.check, poisoned.what],
			]
		)
		. is_equal(
			[
				[WgEventIf.Kind.POKEMON, 3, WgEventIf.Check.ALIVE],
				[WgEventIf.Kind.POKEMON, 1, WgEventIf.Check.STATUS, &"poison"],
			]
		)
	)


func test_tests_the_engine_has_not_stay_unsupported_counted_by_name() -> void:
	var abouts: Array[String] = []
	for parameters: Array in [[4, 0, 6], [5, 0, 2, 1], [13, 0]]:
		var test := _test(parameters)
		assert_int(test.kind).is_equal(WgEventIf.Kind.UNSUPPORTED)
		abouts.append(test.about)
	(
		assert_array(abouts)
		. is_equal(
			[
				"actor condition 6",
				"enemy condition 2",
				"condition of type 13",
			]
		)
	)
	(
		assert_dict(_events.raw_counts)
		. is_equal(
			{
				"condition: actor condition 6": 1,
				"condition: enemy condition 2": 1,
				"condition: condition of type 13": 1,
			}
		)
	)


func test_a_weapon_or_an_armor_is_never_held() -> void:
	for parameters: Array in [[9, 1], [10, 1]]:
		var test := _test(parameters)
		assert_array([test.kind, test.source]).is_equal([WgEventIf.Kind.SCRIPT, "false"])
	assert_dict(_events.raw_counts).is_empty()


func test_commands_doing_nothing_in_studio_are_comments_not_counted() -> void:
	for code: int in [127, 128, 311, 312, 313, 314, 315, 316, 317, 318, 319, 321, 340]:
		var made := _built(code, [0, 0, 0, 1]) as WgEventComment
		assert_str(made.text).is_equal(
			"%s: does nothing in Pokémon Studio" % StudioEvents.COMMANDS[code]
		)
	assert_dict(_events.raw_counts).is_empty()


func test_an_actor_s_name_is_changed_in_the_story_the_player_s_as_its_name() -> void:
	assert_str((_built(320, [1, "Ann"]) as WgEventScript).source).is_equal(
		'game_trainer.name = "Ann"'
	)
	assert_str((_built(320, [3, 'Al "x"']) as WgEventScript).source).is_equal(
		'set_value(&"studio_actor_3_name", "Al \\"x\\"")'
	)


func test_another_actor_is_named_from_its_own_name_beside_its_sheet() -> void:
	DirAccess.make_dir_recursive_absolute(_sandbox.root + "Data")
	var file := FileAccess.open(_sandbox.root + "Data/Actors.rxdata", FileAccess.WRITE)
	var actors := [
		null,
		{"class": "RPG::Actor", "id": 1, "name": "Red", "character_name": "hero"},
		{"class": "RPG::Actor", "id": 2, "name": "Blue", "character_name": "rival"},
	]
	file.store_buffer(MarshalWriter.bytes_of(actors))
	file.close()
	var asked: Array[String] = []
	var picture := PlaceholderTexture2D.new()
	_events.texture_of = func(path: String) -> Texture2D:
		asked.append(path)
		return picture
	var made := _built(303, [2, 7]) as WgEventNameInput
	assert_array([made.letters, made.value, made.first]).is_equal(
		[7, &"studio_actor_2_name", "Blue"]
	)
	assert_object(made.sheet).is_same(picture)
	assert_array(asked).is_equal([_events.sheet_path("rival")])
	assert_str(String((_built(303, [1, 7]) as WgEventNameInput).value)).is_empty()
	assert_dict(_events.raw_counts).is_empty()
