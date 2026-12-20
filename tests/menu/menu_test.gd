extends GdUnitTestSuite

signal entry_done

const World := preload("res://tests/support/walking_world.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")

var _world: World
var _player: WgWalker
var _calls: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_calls = []
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 5), WgPlayerInput.new())
	_world.maps.traveller = _player


func after_test() -> void:
	Input.action_release("menu")
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _write() -> void:
	if _world.dialogue.box != null:
		_world.dialogue.box.set_process(false)
		_world.dialogue.box.advance(10.0)


func _labels(screen: WgMenuScreen) -> Array[String]:
	var shown: Array[String] = []
	for button: Node in screen.get_node("Panel/Margin/Entries").get_children():
		shown.append((button as Button).text)
	return shown


func _pressed(screen: WgMenuScreen) -> int:
	return screen.get_node("Panel/Margin/Entries").get_children().find_custom(
		func(button: Button) -> bool: return button.button_pressed
	)


func _mark(name: String, close: bool) -> bool:
	_calls.append(name)
	return close


func test_entries_go_before_exit_or_another_and_an_id_taken_again_stays_in_place() -> void:
	var menu := _world.menu
	assert_array(menu.entries()).is_equal([&"bag", &"options", &"save", &"exit"])
	menu.add_entry(&"dex", "Pokédex", _mark.bind("dex", false), "", &"bag")
	menu.add_entry(&"card", "Card", _mark.bind("card", false))
	menu.add_entry(&"last", "Last", _mark.bind("last", false), "", &"nowhere")
	menu.add_entry(&"dex", "Dex", _mark.bind("dex", true))
	assert_array(menu.entries()).is_equal(
		[&"dex", &"bag", &"options", &"save", &"card", &"exit", &"last"]
	)
	assert_bool(menu.remove_entry(&"last")).is_true()
	assert_bool(menu.remove_entry(&"last")).is_false()
	assert_str(menu.shown()[0]["text"]).is_equal("Dex")


func test_the_menu_key_opens_it_with_the_entries_whose_condition_holds() -> void:
	_world.story.set_flag(&"save_disabled")
	Input.action_press("menu")
	_player.advance(0.0)
	Input.action_release("menu")
	var screen := _world.screens.top() as WgMenuScreen
	assert_object(screen).is_not_null()
	assert_array(_labels(screen)).is_equal(["Bag", "Options", "Exit"])
	assert_object(_world.menu.open()).is_null()


func test_the_menu_key_opens_it_only_standing_still_held_by_nothing_with_no_warp() -> void:
	# A key pressed by a test before, in this frame, still counts as just pressed.
	await await_idle_frame()
	# Mid-step: not before the step ends.
	assert_bool(_player.step(Vector2i.RIGHT)).is_true()
	_player.advance(0.01)
	assert_bool(await _menu_by_key()).is_false()
	_player.advance(1.0)
	assert_bool(_player.is_moving).is_false()
	# Held by an interaction or a list.
	var hold := _world.walkers.occupy(_player, self)
	assert_bool(await _menu_by_key()).is_false()
	_world.walkers.release(_player, hold)
	# A warp running.
	_world.maps.is_changing = true
	assert_bool(await _menu_by_key()).is_false()
	_world.maps.is_changing = false
	assert_bool(await _menu_by_key()).is_true()


## True if the menu key pressed on the map opens a screen, closed then.
func _menu_by_key() -> bool:
	await _key_on_map("menu")
	var top := _world.screens.top()
	if top != null:
		top.close()
	return top != null


func test_the_cursor_stays_on_its_entry_when_one_is_added_before_it() -> void:
	var screen := _world.menu.open() as WgMenuScreen
	_press("ui_down")
	_press("ui_down")
	assert_str(screen.selected()).is_equal("save")
	screen.close()
	_world.menu.add_entry(&"dex", "Dex", func() -> bool: return false, "", &"bag")
	screen = _world.menu.open() as WgMenuScreen
	assert_str(screen.selected()).is_equal("save")


## Presses `action` for one frame of the player's: its key on the map; the
## next frame, it no longer counts as just pressed.
func _key_on_map(action: String) -> void:
	Input.action_press(action)
	_player.advance(0.0)
	Input.action_release(action)
	await await_idle_frame()


func test_an_entry_s_key_opens_it_from_the_map_the_menu_not_shown() -> void:
	# A key pressed by a test before, in this frame, still counts as just pressed.
	await await_idle_frame()
	for action: String in ["open_dex", "open_save"]:
		InputMap.add_action(action)
	_world.menu.add_entry(&"dex", "Dex", _mark.bind("dex", false), "", &"bag")
	_world.menu.keys = {"dex": "open_dex", "save": "open_save", "card": "no_card_key", "gone": ""}
	await _key_on_map("open_dex")
	assert_array(_calls).is_equal(["dex"])
	assert_object(_world.screens.top()).is_null()
	# Not an entry hidden by its condition, nor while a screen is open or the menu shut.
	_world.story.set_flag(&"save_disabled")
	await _key_on_map("open_save")
	assert_array(_world.screens.stack()).is_empty()
	assert_bool(_world.menu.open_entry(&"save")).is_false()
	_world.story.clear_flag(&"save_disabled")
	_world.menu.enabled = false
	assert_bool(_world.menu.open_entry(&"save")).is_false()
	_world.menu.enabled = true
	_world.menu.open()
	await _key_on_map("open_dex")
	assert_array(_calls).is_equal(["dex"])
	assert_bool(_world.menu.open_entry(&"dex")).is_false()
	_world.screens.top().close()
	assert_bool(_world.menu.open_entry(&"nowhere")).is_false()
	assert_bool(_world.menu.open_entry(&"save")).is_true()
	assert_object(_world.screens.top()).is_not_null()
	assert_bool(_world.screens.top() is WgMenuScreen).is_false()
	# An action Godot does not have, said once; an empty one does nothing.
	_world.menu.pressed_entry()
	_world.menu.pressed_entry()
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("no input action")
			)
		)
		. is_equal(["WARN no input action 'no_card_key' (menu config, keys.card)"])
	)
	_world.screens.top().close()
	# A key held opens its entry once, as it is pressed.
	_calls.clear()
	Input.action_press("open_dex")
	_player.advance(0.0)
	await await_idle_frame()
	_player.advance(0.0)
	Input.action_release("open_dex")
	assert_array(_calls).is_equal(["dex"])
	for action: String in ["open_dex", "open_save"]:
		InputMap.erase_action(action)


func test_the_entries_keys_come_from_the_menu_config_none_by_default() -> void:
	var config := _world.config.get_config(&"menu") as WgMenuConfig
	assert_dict(config.keys).is_empty()
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	(
		assert_bool(
			is_same(engine.menu.keys, (engine.config.get_config(&"menu") as WgMenuConfig).keys)
		)
		. is_true()
	)


func test_it_stays_shut_while_disabled() -> void:
	_world.menu.enabled = false
	assert_object(_world.menu.open()).is_null()
	assert_array(_world.screens.stack()).is_empty()


func test_the_flag_menu_disabled_shuts_it_saved_with_the_game() -> void:
	var menu := _world.menu
	_world.story.set_flag(&"menu_disabled")
	assert_bool(menu.is_shut()).is_true()
	assert_object(menu.open()).is_null()
	assert_bool(menu.open_entry(&"bag")).is_false()
	assert_object(menu.open_shortcuts()).is_null()
	assert_array(_world.screens.stack()).is_empty()
	# Saved with the game, unlike `enabled`; a new game starts without it.
	_world.save.write(1)
	_world.save.new_game(2)
	assert_bool(menu.is_shut()).is_false()
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))
	(file["parts"] as Dictionary).erase("map")
	FileAccess.open(_world.save.path_of(1), FileAccess.WRITE).store_string(JSON.stringify(file))
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_bool(menu.is_shut()).is_true()
	assert_bool(menu.enabled).is_true()
	_world.story.clear_flag(&"menu_disabled")
	assert_object(menu.open()).is_not_null()


func test_a_new_game_a_game_loaded_or_back_to_the_title_opens_it_again() -> void:
	var menu := _world.menu
	# A game saved; its map, built here with no id, left out of the file.
	_world.save.write(1)
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))
	(file["parts"] as Dictionary).erase("map")
	FileAccess.open(_world.save.path_of(1), FileAccess.WRITE).store_string(JSON.stringify(file))
	menu.enabled = false
	_world.save.new_game(2)
	assert_bool(menu.enabled).is_true()
	menu.enabled = false
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_bool(menu.enabled).is_true()
	# Back to the title emits it (MNU-050).
	menu.enabled = false
	_world.title.back_to_title.emit()
	assert_bool(menu.enabled).is_true()
	# A game's own new_game handler may shut it: it runs after the engine's.
	_world.hooks.add(&"new_game", &"test", func(_slot: int) -> void: menu.enabled = false)
	_world.save.new_game(2)
	assert_bool(menu.enabled).is_false()
	_world.hooks.remove(&"new_game", &"test")


func test_the_cursor_moves_round_and_is_kept_then_falls_back_when_its_entry_is_gone() -> void:
	var screen := _world.menu.open() as WgMenuScreen
	assert_str(screen.selected()).is_equal("bag")
	_press("ui_up")
	assert_str(screen.selected()).is_equal("exit")
	assert_int(_pressed(screen)).is_equal(3)
	_press("ui_down")
	_press("ui_down")
	_press("ui_down")
	assert_str(screen.selected()).is_equal("save")
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	screen = _world.menu.open() as WgMenuScreen
	assert_str(screen.selected()).is_equal("save")
	screen.close()
	_world.story.set_flag(&"save_disabled")
	screen = _world.menu.open() as WgMenuScreen
	assert_str(screen.selected()).is_equal("bag")


func test_an_entry_is_awaited_keys_waiting_then_it_closes_the_menu_or_stays() -> void:
	_world.menu.add_entry(
		&"wait",
		"Wait",
		func() -> bool:
			await entry_done
			_world.story.set_flag(&"save_disabled")
			return false,
		"",
		&"bag"
	)
	_world.menu.add_entry(&"leave", "Leave", _mark.bind("leave", true), "", &"bag")
	var screen := _world.menu.open() as WgMenuScreen
	var made := screen._buttons.duplicate()
	_press("ui_accept")
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()
	entry_done.emit()
	assert_bool(screen.is_closed()).is_false()
	# Save gone: the buttons made again; the same entries keep them.
	assert_array(_labels(screen)).is_equal(["Wait", "Leave", "Bag", "Options", "Exit"])
	assert_array(screen._buttons).is_not_equal(made)
	made = screen._buttons.duplicate()
	screen.refresh()
	assert_array(screen._buttons).is_equal(made)
	_press("ui_down")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_array(_calls).is_equal(["leave"])


func test_bag_opens_above_and_comes_back_to_the_menu_and_exit_closes() -> void:
	var screen := _world.menu.open() as WgMenuScreen
	_press("ui_accept")
	assert_str(_world.screens.top().screen_name).is_equal("bag")
	assert_bool(screen.visible).is_false()
	_press("ui_cancel")
	assert_object(_world.screens.top()).is_same(screen)
	assert_bool(screen.visible).is_true()
	_press("ui_up")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()


func test_a_screen_crossfading_back_to_the_menu_keeps_it_hidden_until_it_has_gone() -> void:
	var screen := _world.menu.open() as WgMenuScreen
	screen.crossfade_back = 2.0 / 60.0
	_press("ui_accept")
	var bag := _world.screens.top()
	bag.crossfade = 4.0 / 60.0
	_press("ui_cancel")
	_world.screens.advance(1.0 / 60.0)
	assert_array([_world.screens.top() == bag, screen.visible]).is_equal([true, false])
	_world.screens.advance(1.0 / 60.0)
	assert_array([_world.screens.top() == screen, screen.visible]).is_equal([true, true])


func test_save_closes_the_menu_once_saved_only() -> void:
	var screen := _world.menu.open() as WgMenuScreen
	_press("ui_down")
	_press("ui_down")
	_press("ui_accept")
	await get_tree().process_frame
	_write()
	assert_bool(screen.visible).is_false()
	_press("ui_cancel")
	await get_tree().process_frame
	assert_object(_world.screens.top()).is_same(screen)
	assert_bool(screen.visible).is_true()
	assert_bool(screen.is_closed()).is_false()
	_press("ui_accept")
	await get_tree().process_frame
	_write()
	_press("ui_accept")
	_write()
	_world.dialogue.box.advance(2.0)
	assert_bool(_world.save.has(1)).is_true()
	assert_bool(screen.is_closed()).is_true()


func test_its_labels_are_translated_and_follow_the_language() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("wg.menu.bag", "Sac")
	TranslationServer.add_translation(french)
	var screen := _world.menu.open() as WgMenuScreen
	assert_array(_labels(screen)).is_equal(["Bag", "Options", "Save", "Exit"])
	_world.texts.language = "fr"
	assert_array(_labels(screen)).is_equal(["Sac", "Options", "Save", "Exit"])
	TranslationServer.remove_translation(french)


func test_opened_alone_the_screen_uses_the_engine_s_services() -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	assert_str(engine.screens.scene_path(&"menu")).is_equal(
		"res://addons/wildgrass/menu/menu_screen.tscn"
	)
	var screen := engine.screens.open(&"menu") as WgMenuScreen
	assert_object(screen.menu).is_same(engine.menu)
	assert_object(screen.texts).is_same(engine.texts)
	screen.close()


func test_a_scene_without_a_list_leaves_no_button_without_a_parent() -> void:
	var screen := _world.menu.open() as WgMenuScreen
	screen.list = ^"Missing"
	screen.refresh()
	assert_array(screen._buttons).is_empty()
	assert_that(screen.selected()).is_not_equal(&"")


func test_the_pokemon_entry_follows_the_pokedex_shows_with_a_party_map_move_runs_common_event(
) -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	var entries: Array[StringName] = engine.menu.entries()
	assert_int(entries.find(&"pokemon")).is_equal(entries.find(&"pokedex") + 1)
	assert_int(entries.find(&"pokemon")).is_equal(entries.find(&"bag") - 1)
	assert_str(engine.screens.scene_path(&"party")).is_equal(
		"res://addons/wildgrass/party/party_screen.tscn"
	)
	var shown: Callable = func() -> Array:
		return engine.menu.shown().map(func(entry: Dictionary) -> StringName: return entry["id"])
	assert_array(shown.call()).not_contains([&"pokemon"])
	var species := WgSpecies.new()
	species.id = &"test_cutter"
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
	species.forms.append(form)
	engine.species.register(species)
	var cut := WgMove.new()
	cut.id = &"test_cut"
	cut.map_use = 7
	engine.moves.register(cut)
	var pokemon := WgPokemon.new()
	pokemon.species = &"test_cutter"
	pokemon.level = 5
	pokemon.moves.append(WgMoveSlot.of(&"test_cut", 30))
	engine.party.add(pokemon)
	engine.story.set_value(&"party_chosen", -1)
	assert_array(shown.call()).contains([&"pokemon"])
	var opening: Array = [null]
	var opened := func() -> void: opening[0] = await engine._open_party()
	opened.call()
	await get_tree().process_frame
	for action: String in ["ui_accept", "ui_accept"]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		engine.screens.handle_input(event)
		if engine.dialogue.box != null:
			engine.dialogue.box.set_process(false)
			engine.dialogue.box.advance(10.0)
	# Asked before the engine's events take it, next frame.
	var wanted: int = engine.events.commons.wanted
	for _frame in 3:
		await get_tree().process_frame
	assert_that(opening[0]).is_equal(true)
	assert_int(engine.story.value(&"party_chosen")).is_equal(0)
	assert_int(wanted).is_equal(7)
	engine.events.commons.wanted = 0
	engine.party.reset()
	engine.story.reset()


## Records the sounds the pointer plays.
class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func test_the_pointer_over_an_entry_chooses_it_and_a_click_runs_it_each_with_its_sound() -> void:
	var sounds := Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	var screen := _world.menu.open() as WgMenuScreen
	await get_tree().process_frame
	var buttons := screen.get_node(screen.list).get_children()
	assert_int((buttons[3] as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	var moved := InputEventMouseMotion.new()
	moved.relative = Vector2(0, 2)
	(buttons[3] as Control).gui_input.emit(moved)
	screen.point_at(3)
	assert_array([screen.selected(), _pressed(screen)]).is_equal([&"exit", 3])
	# A row brought under a still pointer is not chosen.
	(buttons[0] as Control).gui_input.emit(InputEventMouseMotion.new())
	assert_str(screen.selected()).is_equal("exit")
	screen.point_at(0)
	screen.point_at(9)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	(buttons[3] as Control).gui_input.emit(click)
	assert_array(sounds.played).is_equal([&"cursor", &"cursor", &"confirm"])
	assert_bool(screen.is_closed()).is_true()


func test_hidden_for_an_entry_s_screen_the_menu_takes_no_pointer() -> void:
	var screen := _world.menu.open() as WgMenuScreen
	await get_tree().process_frame
	await screen.hide_for_entry()
	screen.point_at(2)
	screen.click_on(3)
	assert_str(screen.selected()).is_equal(String(_world.menu.shown()[0]["id"]))
	assert_bool(screen.is_closed()).is_false()


func test_the_wheel_moves_round_and_the_right_button_closes_the_menu() -> void:
	var screen := _world.menu.open() as WgMenuScreen
	await get_tree().process_frame
	var actions := _world.dialogue.config().actions
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	assert_bool(_world.screens.handle_pointer_key(wheel, actions)).is_true()
	assert_str(screen.selected()).is_equal("exit")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	_world.screens.handle_pointer_key(wheel, actions)
	_world.screens.handle_pointer_key(wheel, actions)
	assert_int(_pressed(screen)).is_equal(1)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	assert_bool(_world.screens.handle_pointer_key(right, actions)).is_true()
	assert_bool(screen.is_closed()).is_true()


func test_keys_taken_while_an_entry_runs_make_no_sound() -> void:
	_world.menu.add_entry(
		&"wait",
		"Wait",
		func() -> bool:
			await entry_done
			return false,
		"",
		&"bag"
	)
	var screen := _world.menu.open() as WgMenuScreen
	assert_bool(_event("ui_down").has_meta(&"quiet")).is_false()
	_press("ui_up")
	_press("ui_accept")
	assert_bool(_event("ui_down").has_meta(&"quiet")).is_true()
	assert_bool(screen.is_busy()).is_true()
	entry_done.emit()
	assert_bool(screen.is_busy()).is_false()


func test_a_locked_bag_hides_the_bag_entry() -> void:
	_world.story.set_flag(&"bag_locked")
	var screen := _world.menu.open() as WgMenuScreen
	assert_array(_labels(screen)).is_equal(["Options", "Save", "Exit"])


func test_a_cursor_not_kept_starts_on_the_first_entry_at_each_opening_but_stays_through_an_entry(
) -> void:
	_world.menu.keep_cursor = false
	var screen := _world.menu.open() as WgMenuScreen
	_press("ui_down")
	_press("ui_up")
	_press("ui_up")
	assert_str(screen.selected()).is_equal("exit")
	screen.close()
	screen = _world.menu.open() as WgMenuScreen
	assert_str(screen.selected()).is_equal("bag")
	_press("ui_down")
	_press("ui_accept")
	assert_str(_world.screens.top().screen_name).is_equal("options")
	_press("ui_cancel")
	assert_str(screen.selected()).is_equal("options")


func test_the_engine_s_bag_entry_hides_while_the_bag_is_locked() -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	var shown: Callable = func() -> Array:
		return engine.menu.shown().map(func(entry: Dictionary) -> StringName: return entry["id"])
	assert_array(shown.call()).contains([&"bag"])
	engine.story.set_flag(&"bag_locked")
	assert_array(shown.call()).not_contains([&"bag"])
	engine.story.reset()


func test_the_menu_config_keeps_the_cursor_by_default() -> void:
	assert_bool((_world.config.get_config(&"menu") as WgMenuConfig).keep_cursor).is_true()
	assert_bool((get_tree().root.get_node("Wildgrass") as _Engine).menu.keep_cursor).is_true()


func _event(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)
	return event
