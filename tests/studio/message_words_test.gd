## Studio's message words in events' scripts: `message` and its choices,
## `yes_no_choice`, `show_message` by name, `name_player`.
extends GdUnitTestSuite

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _StudioBattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")

var _world: World
var _words := Translation.new()
## The choices each message shown asked, their words.
var _asked: Array = []
var _studio: _Studio


func before_test() -> void:
	_world = World.new(self)
	_words.locale = TranslationServer.get_locale()
	_words.add_message("dialogs.8999.15", "Got {pknick_0} ({pkname_0}), then {pknick_1}!")
	_words.add_message("dialogs.100041.9", "{item2_0} in the bag, {num1_0}, {team}.")
	_words.add_message("dialogs.100043.0", "Your name?")
	_words.add_message("dialogs.100043.7", "Who are you?")
	TranslationServer.add_translation(_words)


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


func test_a_message_waits_until_read_the_player_turned_to_the_event() -> void:
	var event := _world.event_at(Vector2i(3, 6))
	var said := await _play('set_gv(4, await message("Hello"))', [["ui_accept"]], event)
	assert_array(said).is_equal(["Hello"])
	assert_int(_world.events.story.value(&"variable_4")).is_equal(0)
	assert_object(_world.player.facing).is_equal(Vector2i.LEFT)
	# Studio's switch 28 keeps the player as it stands.
	_world.player.facing = Vector2i.UP
	_world.events.story.set_flag(&"switch_28")
	await _play('message("Again")', [["ui_accept"]], event)
	assert_object(_world.player.facing).is_equal(Vector2i.UP)


func test_a_message_waits_for_the_map_to_show() -> void:
	var event := _world.event_at(Vector2i(3, 6))
	_world.player.facing = Vector2i.UP
	_world.maps.is_changing = true
	_world.run_script('message("Hello")', event)
	assert_bool(_world.dialogue.is_busy()).is_false()
	assert_object(_world.player.facing).is_equal(Vector2i.UP)
	_world.maps.is_changing = false
	_world.maps.map_changed.emit(_world.maps.current)
	assert_bool(_world.dialogue.is_busy()).is_true()
	assert_object(_world.player.facing).is_equal(Vector2i.LEFT)
	_world.dialogue.close()


func test_a_message_s_choices_return_the_one_taken_and_cancel_takes_cancel_type_s() -> void:
	var event := _world.event_at(Vector2i(3, 6))
	var source := 'set_gv(4, await message("Pick", %d, "A", "B", "C"))'
	var said := await _play(source % 0, [["ui_down", "ui_down", "ui_accept"]], event)
	assert_array(said).is_equal(["Pick"])
	assert_int(_world.events.story.value(&"variable_4")).is_equal(2)
	await _play(source % 2, [["ui_cancel"]], event)
	assert_int(_world.events.story.value(&"variable_4")).is_equal(1)
	# 0: cancelling takes nothing, the choice stays.
	await _play(source % 0, [["ui_cancel", "ui_accept"]], event)
	assert_int(_world.events.story.value(&"variable_4")).is_equal(0)


func test_yes_no_choice_is_true_on_the_yes_its_cancel_the_no() -> void:
	var event := _world.event_at(Vector2i(3, 6))
	var source := 'set_gs(7, await yes_no_choice("Sure?"%s))'
	await _play(source % "", [["ui_accept"]], event)
	assert_bool(_world.events.story.has(&"switch_7")).is_true()
	await _play(source % "", [["ui_cancel"]], event)
	assert_bool(_world.events.story.has(&"switch_7")).is_false()
	await _play(source % "", [["ui_down", "ui_accept"]], event)
	assert_bool(_world.events.story.has(&"switch_7")).is_false()
	_asked.clear()
	await _play(source % ', "Boy", "Girl"', [["ui_accept"]], event)
	assert_array(_asked).is_equal([["Boy", "Girl"]])
	assert_bool(_world.events.story.has(&"switch_7")).is_true()


func test_without_a_dialogue_a_message_is_minus_one_and_a_yes_no_false() -> void:
	_world.events.dialogue = null
	await _world.run_script(
		'set_gv(4, await message("Hello"))\nset_gs(7, not await yes_no_choice("Sure?"))'
	)
	assert_int(_world.events.story.value(&"variable_4")).is_equal(-1)
	assert_bool(_world.events.story.has(&"switch_7")).is_true()
	assert_array(_world.logged_lines("messages (no dialogue)")).has_size(1)


func test_show_message_says_a_system_message_its_values_from_its_options() -> void:
	var event := _world.event_at(Vector2i(3, 6))
	var species := WgSpecies.new()
	species.id = &"pikachu"
	species.name = "Pikachu"
	species.forms.append(WgSpeciesForm.new())
	_world.species.register(species)
	var pokemon := _world.pokemon.make(&"pikachu", 5)
	pokemon.nickname = "Sparky"
	_world.party.add(pokemon)
	_world.party.add(_world.pokemon.make(&"pikachu", 7))
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.name = "Potion"
	potion.data = {"number": 17}
	_world.items.register(potion)
	var said := await _play(
		(
			'await show_message(&"received_pokemon",'
			+ ' {pokemon = party.at(0), pokemon_1 = party.at(1), header = "Wow! "})'
		),
		[["ui_accept"]],
		event
	)
	assert_array(said).is_equal(["Wow! Got Sparky (Pikachu), then Pikachu!"])
	var options := '{"item": 17, "num1": 3, "[TEAM]": "Rockets"}'
	said = await _play(
		'await show_message(&"bag_store_item_in_pocket", %s)' % options, [["ui_accept"]], event
	)
	assert_array(said).is_equal(["Potion in the bag, 3, Rockets."])
	# A line not imported: Studio's own.
	_world.sandbox.write("Data/Text/Dialogs/9003.csv", "en\nzero\nNot open today.\n")
	_studio = StudioProject.install(_world)
	said = await _play('await show_message(&"pokemon_shop_unavailable")', [["ui_accept"]], event)
	assert_array(said).is_equal(["Not open today."])
	said = await _play('await show_message(&"nothing")', [], event)
	assert_array(said).is_empty()
	assert_array(_world.logged_lines("show_message of nothing")).has_size(1)


func test_name_player_names_the_trainer_and_gives_its_look_and_gender() -> void:
	var done := [false]
	var run := func() -> void:
		await _world.run_script('await name_player("Red", "hero_f_walk", 5)')
		done[0] = true
	run.call()
	var naming := _world.screens.top() as WgNamingScreen
	assert_object(naming).is_not_null()
	assert_int(naming.max_length).is_equal(5)
	assert_str(naming.result).is_equal("Red")
	assert_str(_phrase(naming)).is_equal("Your name?")
	for letter in "dy":
		naming.add_char(letter)
	naming.confirm()
	await get_tree().process_frame
	assert_bool(done[0]).is_true()
	assert_str(_world.events.trainer.name).is_equal("Reddy")
	assert_bool(_world.events.trainer.girl).is_true()
	assert_str(str(_world.events.story.value(_StudioBattlePlayer.APPEARANCE_SET))).is_equal("hero")


func test_name_player_s_keywords_its_question_and_no_look() -> void:
	_world.events.story.set_value(_StudioBattlePlayer.APPEARANCE_SET, "kept")
	var run := func() -> void:
		await _world.run_script(
			'await name_player("Ash", "rival_m", {message = [43, 7], set_appearance = false})'
		)
	run.call()
	var naming := _world.screens.top() as WgNamingScreen
	assert_int(naming.max_length).is_equal(12)
	assert_str(_phrase(naming)).is_equal("Who are you?")
	naming.confirm()
	await get_tree().process_frame
	assert_str(_world.events.trainer.name).is_equal("Ash")
	assert_str(str(_world.events.story.value(_StudioBattlePlayer.APPEARANCE_SET))).is_equal("kept")
	assert_bool(_world.events.trainer.girl).is_false()


## Runs `source` as `event`'s, each message read and answered with the next
## `keys` pressed; the texts shown.
func _play(source: String, keys: Array, event: WgEvent = null) -> Array[String]:
	var done := [false]
	var run := func() -> void:
		await _world.run_script(source, event)
		done[0] = true
	run.call()
	var said: Array[String] = []
	var left := keys.duplicate()
	for _frame in 120:
		if done[0]:
			break
		var box := _world.dialogue.box
		if box != null and box.visible and _world.screens.top() == box and not left.is_empty():
			box.advance(10.0)
			said.append(box.shown_text())
			var answers: Array = box.get(&"_answers")
			_asked.append(answers.map(func(answer: Dictionary) -> String: return answer["text"]))
			for key: String in left.pop_front():
				_world.press(key)
		await get_tree().process_frame
	return said


## The question `naming` asks.
func _phrase(naming: WgNamingScreen) -> String:
	var label := naming.get_node_or_null(naming.phrase) as Label
	return label.text if label != null else ""
