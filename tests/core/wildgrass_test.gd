extends GdUnitTestSuite

const _Engine := preload("res://addons/wildgrass/wildgrass.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const GameHooks := preload("res://tests/support/game_hooks.gd")
const RecordingDisplay := preload("res://tests/support/recording_display.gd")
const _Modules := preload("res://addons/wildgrass/core/modules/modules.gd")

var _sandbox: Sandbox


func before_test() -> void:
	_sandbox = Sandbox.new()
	_sandbox.use_data_folder()


func after_test() -> void:
	_sandbox.cleanup()


func _start_engine() -> _Engine:
	var engine: _Engine = auto_free(_Engine.new())
	engine.log.echo = false
	return engine


func test_the_autoload_provides_every_service() -> void:
	var engine: _Engine = get_tree().root.get_node("Wildgrass")
	for service: Object in [
		engine.paths,
		engine.log,
		engine.config,
		engine.display,
		engine.hooks,
		engine.clock,
		engine.texts,
		engine.screens,
		engine.maps,
		engine.tiles,
		engine.walkers,
		engine.followers,
		engine.dialogue,
		engine.story,
		engine.quests,
		engine.items,
		engine.bag,
		engine.save,
		engine.menu,
		engine.options,
		engine.controls,
		engine.title,
		engine.species,
		engine.types,
		engine.moves,
		engine.abilities,
		engine.natures,
		engine.ribbons,
		engine.trainer,
		engine.pokemon,
		engine.party,
		engine.screen,
		engine.pokedex,
		engine.encounters,
		engine.audio,
		engine.daytime,
		engine.weather,
		engine.reflections,
		engine.ride,
		engine.zones,
		engine.debug,
		engine.particles,
		engine.player_look,
		engine.lights
	]:
		assert_object(service).is_not_null()
	assert_bool(engine.config.is_registered(&"display")).is_true()
	assert_bool(engine.config.is_registered(&"log")).is_true()
	assert_bool(engine.config.is_registered(&"dialogue")).is_true()
	assert_bool(engine.config.is_registered(&"language")).is_true()
	assert_bool(engine.config.is_registered(&"save")).is_true()
	assert_bool(engine.config.is_registered(&"title")).is_true()
	assert_bool(engine.config.is_registered(&"footprints")).is_false()
	assert_bool(engine.config.is_registered(&"reflections")).is_true()
	assert_bool(engine.config.is_registered(&"pokemon")).is_true()
	assert_bool(engine.config.is_registered(&"party")).is_true()
	assert_bool(engine.config.is_registered(&"lights")).is_true()
	assert_bool(engine.config.is_registered(&"overlays")).is_true()
	var driver := engine.get_node("Reflections")
	assert_object(driver.get(&"reflections")).is_same(engine.reflections)
	assert_int(driver.process_priority).is_greater(0)
	# The particles and the player's look move on once every walker has.
	var after := engine.get_node("AfterWalkers")
	var particles_id := func(call: Callable) -> int:
		return call.get_object_id() if call.get_object() == engine.particles else 0
	assert_array((after.get(&"calls") as Array).map(particles_id)).contains(
		[engine.particles.get_instance_id()]
	)
	assert_int(after.process_priority).is_greater(0)
	# The lights tick once every walker has moved, and are drawn after.
	var lights_id := func(call: Callable) -> int:
		return call.get_object_id() if call.get_object() == engine.lights else 0
	assert_array((after.get(&"calls") as Array).map(lights_id)).contains(
		[engine.lights.get_instance_id()]
	)
	var lights_view := engine.get_node("Lights")
	assert_object(lights_view.get(&"lights")).is_same(engine.lights)
	assert_int(lights_view.process_priority).is_greater(after.process_priority)
	# The overlays' clocks tick with them; their view draws after the walkers.
	var overlays_id := func(call: Callable) -> int:
		return call.get_object_id() if call.get_object() == engine.overlays else 0
	assert_array((after.get(&"calls") as Array).map(overlays_id)).contains(
		[engine.overlays.get_instance_id()]
	)
	var overlays_view := engine.get_node("Overlays")
	assert_object(overlays_view.get(&"overlays")).is_same(engine.overlays)
	assert_int(overlays_view.process_priority).is_greater(after.process_priority)
	assert_array(engine.save.part_names()).is_equal(
		[
			&"story",
			&"quests",
			&"bag",
			&"berries",
			&"shops",
			&"trainer",
			&"pokemon",
			&"party",
			&"pokerus",
			&"boxes",
			&"daycare",
			&"safari",
			&"field_steps",
			&"clock",
			&"daytime",
			&"temporary_forms",
			&"weather",
			&"pokedex",
			&"encounters",
			&"honey_trees",
			&"zones",
			&"nuzlocke",
			&"hall_of_fame",
			&"mining",
			&"followers",
			&"ride",
			&"tiles",
			&"map",
			&"lights",
			&"overlays",
			&"screen",
			&"look",
			&"protagonists",
			&"audio",
			&"lists",
			&"timer",
			&"messages"
		]
	)
	assert_array(engine.hooks.names(&"save_summary")).is_equal(
		[
			&"wildgrass_clock",
			&"wildgrass_map",
			&"wildgrass_pokedex",
			&"wildgrass_zone",
			&"wildgrass_trainer",
			&"wildgrass_party",
			&"wildgrass_look"
		]
	)
	# The tests run in a debug build: the Debug entry shows.
	assert_array(engine.menu.entries()).is_equal(
		[&"pokedex", &"pokemon", &"bag", &"trainer_card", &"options", &"save", &"debug", &"exit"]
	)
	assert_str(engine.screens.scene_path(&"trainer_card")).is_equal(
		"res://addons/wildgrass/party/trainer_card_screen.tscn"
	)
	assert_bool(engine.config.is_registered(&"debug")).is_true()
	assert_str(engine.screens.scene_path(&"debug")).is_equal(
		"res://addons/wildgrass/debug/debug_screen.tscn"
	)
	assert_str(engine.screens.scene_path(&"species_view")).is_equal(
		"res://addons/wildgrass/debug/species_view_screen.tscn"
	)
	assert_bool(engine.debug.has_tool(&"fill_bag")).is_true()
	assert_object(engine.walkers.menu).is_same(engine.menu)
	assert_bool(engine.config.is_registered(&"options")).is_true()
	for id: StringName in [
		&"message_speed", &"message_frame", &"volume", &"language", &"auto_run", &"battle_style"
	]:
		assert_bool(engine.options.has_option(id)).is_true()
	assert_str(engine.options.file_path).is_equal("user://test_options.json")
	assert_str(engine.screens.scene_path(&"message_box")).is_equal(
		"res://addons/wildgrass/dialogue/message_box.tscn"
	)
	assert_str(engine.screens.scene_path(&"location_banner")).is_equal(
		"res://addons/wildgrass/maps/location_banner.tscn"
	)
	assert_str(engine.screens.scene_path(&"field_move")).is_equal(
		"res://addons/wildgrass/party/field_move_screen.tscn"
	)
	assert_str(engine.screens.scene_path(&"boxes")).is_equal(
		"res://addons/wildgrass/party/boxes_screen.tscn"
	)


func test_an_option_added_before_the_engine_is_ready_keeps_the_player_s_value() -> void:
	var engine := _start_engine()
	_sandbox.write_json("options.json", {"mine": 3})
	engine.options.file_path = _sandbox.root + "options.json"
	engine.options.add_option(&"mine", {"values": [1, 2, 3], "default": 1})
	add_child(engine)
	assert_int(engine.options.value(&"mine")).is_equal(3)
	engine.options.write()
	var kept: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(engine.options.file_path)
	)
	assert_float(kept["mine"]).is_equal(3.0)
	await engine.ready_for_game
	remove_child(engine)


func test_engine_ready_hooks_run_once_after_the_scene_is_ready_then_the_signal() -> void:
	var engine := _start_engine()
	var order: Array[String] = []
	engine.hooks.add(&"engine_ready", &"test", func() -> void: order.append("hook"))
	engine.ready_for_game.connect(func() -> void: order.append("signal"))
	add_child(engine)
	order.append("ready")
	await engine.ready_for_game
	assert_array(order).is_equal(["ready", "hook", "signal"])
	# Once: the engine taken out of the tree and put back starts nothing again.
	remove_child(engine)
	add_child(engine)
	await await_idle_frame()
	await await_idle_frame()
	assert_array(order).is_equal(["ready", "hook", "signal"])


func test_a_screen_registered_by_an_engine_ready_hook_is_read_as_the_engine_starts() -> void:
	var engine := _start_engine()
	var path := _sandbox.scene("probe.tscn", WgScreen)
	engine.hooks.add(
		&"engine_ready", &"test", func() -> void: engine.screens.register(&"probe", path)
	)
	add_child(engine)
	await engine.ready_for_game
	(
		assert_bool(
			(
				(engine.screens.get(&"_requested") as Dictionary).has(path)
				or (engine.screens.get(&"_kept") as Dictionary).has(path)
			)
		)
		. is_true()
	)


func test_a_project_setting_replaces_a_service() -> void:
	_sandbox.set_setting("wildgrass/services/hooks", "res://tests/support/game_hooks.gd")
	assert_object(_start_engine().hooks).is_instanceof(GameHooks)


func test_a_replacement_that_does_not_extend_the_service_is_refused() -> void:
	_sandbox.set_setting("wildgrass/services/hooks", "res://tests/support/sample_config.gd")
	var engine := _start_engine()
	assert_object(engine.hooks).is_not_instanceof(GameHooks)
	assert_object(engine.hooks).is_instanceof(preload("res://addons/wildgrass/core/hooks/hooks.gd"))


func test_a_service_setting_that_replaces_nothing_is_warned_of_once() -> void:
	for service: String in ["honey_trees", "pary", "hooks", "studio", "data"]:
		_sandbox.set_setting(
			"wildgrass/services/" + service,
			"res://tests/support/game_hooks.gd" if service != "studio" and service != "data" else ""
		)
	_sandbox.set_setting("wildgrass/services/unknown", "")
	var engine := _start_engine()
	var warned: Array[String] = []
	engine.log.logged.connect(
		func(level: int, channel: StringName, message: String) -> void:
			if channel == &"engine":
				warned.append("%d %s" % [level, message])
	)
	add_child(engine)
	await engine.ready_for_game
	(
		assert_array(warned)
		. contains_exactly_in_any_order(
			[
				_replaces_nothing("honey_trees"),
				_replaces_nothing("pary"),
			]
		)
	)


func _replaces_nothing(service: String) -> String:
	var setting := _Engine.SERVICE_SETTING_PREFIX + service
	var why := "no replaceable service has that name"
	return "%d project setting %s replaces nothing: %s" % [WgLogService.Level.WARN, setting, why]


func test_a_service_a_module_makes_is_replaceable_and_not_warned_of() -> void:
	_sandbox.set_setting("wildgrass/services/studio", "res://addons/wildgrass/studio/studio.gd")
	_sandbox.set_setting(
		"wildgrass/services/data", "res://addons/wildgrass/core/data/data_loader.gd"
	)
	var engine := _start_engine()
	var warned: Array[String] = []
	engine.log.logged.connect(
		func(_level: int, _channel: StringName, message: String) -> void: warned.append(message)
	)
	engine.services.warn_unused_settings()
	assert_array(warned).is_empty()


func test_without_display_config_the_engine_s_own_screen_is_applied() -> void:
	_sandbox.set_setting("wildgrass/services/display", "res://tests/support/recording_display.gd")
	var engine := _start_engine()
	add_child(engine)
	var applied := (engine.display as RecordingDisplay).applied
	assert_array(applied).has_size(1)
	assert_array([applied[0].resolution, applied[0].window_scale, applied[0].fullscreen]).is_equal(
		[Vector2i(320, 240), 2, false]
	)


func test_a_window_chosen_in_godot_s_settings_stands_unless_a_display_config_is_given() -> void:
	_sandbox.set_setting("wildgrass/services/display", "res://tests/support/recording_display.gd")
	for setting: Array in [
		["display/window/size/viewport_width", 1280], ["display/window/stretch/mode", "viewport"]
	]:
		_sandbox.set_setting(setting[0], setting[1])
		var engine := _start_engine()
		add_child(engine)
		(
			assert_array((engine.display as RecordingDisplay).applied)
			. override_failure_message(setting[0])
			. is_empty()
		)
		# Its pointer shown all the same.
		assert_array((engine.display as RecordingDisplay).pointers).has_size(1)
		remove_child(engine)
		_sandbox.set_setting(setting[0], ProjectSettings.property_get_revert(setting[0]))
	_sandbox.set_setting("display/window/size/viewport_width", 1280)
	_sandbox.write_json("config/display.json", {"window_scale": 3})
	var engine := _start_engine()
	add_child(engine)
	var applied := (engine.display as RecordingDisplay).applied
	assert_array(applied).has_size(1)
	assert_int(applied[0].window_scale).is_equal(3)


func test_the_trainer_card_entry_shows_while_the_trainer_config_s_condition_holds() -> void:
	_sandbox.write_json("config/trainer.json", {"card_condition": "card_given"})
	var engine := _start_engine()
	var shown := func() -> Array:
		return engine.menu.shown().map(func(entry: Dictionary) -> StringName: return entry["id"])
	assert_array(shown.call()).not_contains([&"trainer_card"])
	engine.story.set_flag(&"card_given")
	assert_array(shown.call()).contains([&"trainer_card"])


func test_the_pokedex_entry_shows_while_the_pokedex_config_s_condition_holds() -> void:
	_sandbox.write_json("config/pokedex.json", {"condition": "dex_given"})
	var engine := _start_engine()
	var shown := func() -> Array:
		return engine.menu.shown().map(func(entry: Dictionary) -> StringName: return entry["id"])
	assert_array(shown.call()).not_contains([&"pokedex"])
	engine.story.set_flag(&"dex_given")
	assert_array(shown.call()).contains([&"pokedex"])


func test_the_trainer_card_entry_opens_the_card_then_comes_back_to_the_menu() -> void:
	var engine := _start_engine()
	add_child(engine)
	var entry := {}
	for shown: Dictionary in engine.menu.shown():
		if shown["id"] == &"trainer_card":
			entry = shown
	var done := [null]
	var run := func() -> void: done[0] = await (entry["callable"] as Callable).call()
	run.call()
	var card := engine.screens.top()
	assert_object(card).is_instanceof(WgTrainerCardScreen)
	assert_object(done[0]).is_null()
	card.close()
	await await_idle_frame()
	assert_object(engine.screens.top()).is_null()
	# False: back to the menu.
	assert_that(done[0]).is_equal(false)
	remove_child(engine)


func test_game_time_advances_with_frames() -> void:
	var engine := _start_engine()
	add_child(engine)
	await await_idle_frame()
	await await_idle_frame()
	assert_float(engine.clock.seconds).is_greater(0.0)


func test_the_screen_draws_the_day_s_tone_each_frame() -> void:
	var engine := _start_engine()
	add_child(engine)
	engine.screen.day_tone = Vector4(9, 9, 9, 9)
	await await_idle_frame()
	await await_idle_frame()
	assert_that(engine.screen.day_tone).is_equal(engine.daytime.map_tone())
	# A scene's tone takes the day's tint's place, which comes back as it goes.
	engine.screen.tone_to(Vector4(10, 0, 0, 200))
	await await_idle_frame()
	await await_idle_frame()
	assert_array([engine.daytime.tint_share, engine.screen.day_share]).is_equal([0.0, 0.0])
	assert_that(engine.daytime.map_tone()).is_equal(Vector4.ZERO)
	engine.screen.tone_to(Vector4.ZERO)
	await await_idle_frame()
	await await_idle_frame()
	assert_float(engine.daytime.tint_share).is_equal(1.0)


func test_a_game_that_autosaves_gets_the_option_and_its_waits_end_with_frames() -> void:
	_sandbox.write_json("config/save.json", {"autosave": true})
	var engine := _start_engine()
	add_child(engine)
	assert_bool(engine.options.has_option(&"autosave")).is_true()
	engine.services.autosave.waiting = true
	await await_idle_frame()
	await await_idle_frame()
	assert_bool(engine.services.autosave.waiting).is_false()
	# A quiet write's thread done, the frames say it.
	var quiet: Array[int] = []
	engine.save.written_quietly.connect(func(slot: int) -> void: quiet.append(slot))
	assert_bool(engine.save.write_quietly(1)).is_true()
	for _frame in 120:
		if not engine.save.is_writing():
			break
		await await_idle_frame()
	assert_array(quiet).is_equal([1])


func test_an_engine_ended_finishes_the_quiet_write_under_way() -> void:
	var engine := _Engine.new()
	engine.log.echo = false
	var quiet: Array[int] = []
	engine.save.written_quietly.connect(func(slot: int) -> void: quiet.append(slot))
	assert_bool(engine.save.write_quietly(1)).is_true()
	engine.free()
	assert_array(quiet).is_equal([1])


func test_berry_trees_follow_the_maps_the_events_and_the_frames_and_water_from_the_bag() -> void:
	var engine := _start_engine()
	add_child(engine)
	assert_object(engine.events.berries).is_same(engine.berries)
	# An event's trainer battle (feature 33).
	assert_object(engine.events.battles).is_same(engine.battles)
	assert_object(engine.berries._maps).is_same(engine.maps)
	var can := WgItem.new()
	can.id = &"test_can"
	can.kind = &"watering_can"
	assert_bool(engine.items.use_of(can) == engine.berries.use_watering_can).is_true()
	await await_idle_frame()
	await await_idle_frame()
	assert_float(engine.berries._since_look).is_greater(0.0)


func test_an_item_of_kind_event_is_used_by_the_events() -> void:
	var engine := _start_engine()
	add_child(engine)
	var rod := WgItem.new()
	rod.id = &"test_rod"
	rod.kind = &"event"
	assert_bool(engine.items.use_of(rod) == engine.events.commons.use_item).is_true()


func test_game_time_stops_while_the_tree_is_paused() -> void:
	var engine := _start_engine()
	add_child(engine)
	await await_idle_frame()
	get_tree().paused = true
	var before := engine.clock.seconds
	await await_idle_frame()
	await await_idle_frame()
	var during := engine.clock.seconds
	get_tree().paused = false
	assert_float(during).is_equal(before)


func test_the_engine_declares_exactly_its_public_classes_none_of_them_godot_ones() -> void:
	var names: Array[String] = []
	var modules := _Modules.folders()
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var path := str(entry["path"])
		if path.begins_with("res://addons/wildgrass/") and not _in_module(path, modules):
			names.append(str(entry["class"]))
	names.sort()
	assert_array(names).is_equal(
		[
			"WgAbilitiesService",
			"WgAbility",
			"WgAbilityEffect",
			"WgAnimatedPicture",
			"WgAudioConfig",
			"WgAudioService",
			"WgAutosave",
			"WgBagConfig",
			"WgBagScreen",
			"WgBagService",
			"WgBattle",
			"WgBattleAnimation",
			"WgBattleAnimationScene",
			"WgBattleAnimationsConfig",
			"WgBattleBall",
			"WgBattleBanner",
			"WgBattleBar",
			"WgBattleChoice",
			"WgBattleConfig",
			"WgBattleEffect",
			"WgBattleEvent",
			"WgBattlePartyBalls",
			"WgBattleScreen",
			"WgBattleScript",
			"WgBattleSetup",
			"WgBattleTransition",
			"WgBattleVs",
			"WgBattler",
			"WgBattlesService",
			"WgBerriesConfig",
			"WgBerriesService",
			"WgBoxDetails",
			"WgBoxPlace",
			"WgBoxesConfig",
			"WgBoxesScreen",
			"WgBoxesService",
			"WgCallingConfig",
			"WgCamera",
			"WgCharacterSprite",
			"WgClockService",
			"WgCommonEvent",
			"WgConfig",
			"WgConfigService",
			"WgControlsConfig",
			"WgControlsScreen",
			"WgControlsService",
			"WgCreditsConfig",
			"WgCreditsScreen",
			"WgDataService",
			"WgDaycareService",
			"WgDaytimeConfig",
			"WgDaytimeService",
			"WgDebugConfig",
			"WgDebugScreen",
			"WgDebugService",
			"WgDebugToolsService",
			"WgDex",
			"WgDialogueConfig",
			"WgDialogueService",
			"WgDisplayConfig",
			"WgDisplayService",
			"WgDoor",
			"WgEncounterTable",
			"WgEncounters",
			"WgEncountersConfig",
			"WgEncountersService",
			"WgEvent",
			"WgEventBattleBackground",
			"WgEventBattleMusic",
			"WgEventBlockEnd",
			"WgEventBoxes",
			"WgEventBreak",
			"WgEventButtonInput",
			"WgEventCall",
			"WgEventCallCommon",
			"WgEventChangeItems",
			"WgEventChangeMoney",
			"WgEventCharacterAnimation",
			"WgEventChoices",
			"WgEventCommand",
			"WgEventComment",
			"WgEventElse",
			"WgEventEncounters",
			"WgEventErase",
			"WgEventExit",
			"WgEventFadeSound",
			"WgEventFieldMove",
			"WgEventFogOpacity",
			"WgEventFogTone",
			"WgEventFreezeScreen",
			"WgEventIf",
			"WgEventInputNumber",
			"WgEventJump",
			"WgEventLabel",
			"WgEventLoop",
			"WgEventMapFog",
			"WgEventMemorizeSound",
			"WgEventMessageStyle",
			"WgEventMessageWindow",
			"WgEventMoveRoute",
			"WgEventNameInput",
			"WgEventOpenMenu",
			"WgEventOpenSave",
			"WgEventOverlay",
			"WgEventPage",
			"WgEventPanorama",
			"WgEventPicture",
			"WgEventPlayerGraphic",
			"WgEventPlayerTransparent",
			"WgEventRaw",
			"WgEventRepeat",
			"WgEventRestoreSound",
			"WgEventReturnToTitle",
			"WgEventRide",
			"WgEventSafari",
			"WgEventSay",
			"WgEventScreenFlash",
			"WgEventScreenShake",
			"WgEventScreenTone",
			"WgEventScreenTransition",
			"WgEventScript",
			"WgEventScrollMap",
			"WgEventSetEventLocation",
			"WgEventSetLocalSwitch",
			"WgEventSetSwitches",
			"WgEventSetTile",
			"WgEventSetVariables",
			"WgEventShop",
			"WgEventSound",
			"WgEventStopEffects",
			"WgEventTextOptions",
			"WgEventTimer",
			"WgEventTrainerBattle",
			"WgEventTrainerSight",
			"WgEventTransfer",
			"WgEventVideo",
			"WgEventWait",
			"WgEventWaitForMoves",
			"WgEventWeather",
			"WgEventWhen",
			"WgEventWhenCancel",
			"WgEventWildBattle",
			"WgEventsService",
			"WgEvolutionScreen",
			"WgExperience",
			"WgFieldMoveScreen",
			"WgFieldMoves",
			"WgFieldSteps",
			"WgFlyer",
			"WgFollower",
			"WgFollowersService",
			"WgGraveyardScreen",
			"WgHallOfFameEntry",
			"WgHallOfFameScreen",
			"WgHallOfFameService",
			"WgHatchingScreen",
			"WgHoneyTrees",
			"WgHooksService",
			"WgImportModule",
			"WgInteractable",
			"WgItem",
			"WgItemBall",
			"WgItemEffect",
			"WgItemEffectsService",
			"WgItemReveal",
			"WgItemsService",
			"WgLanguageChoiceScreen",
			"WgLanguageConfig",
			"WgLevelUpScreen",
			"WgLight",
			"WgLightsConfig",
			"WgLightsService",
			"WgLocationBanner",
			"WgLogConfig",
			"WgLogService",
			"WgMap",
			"WgMapConfig",
			"WgMapLink",
			"WgMapsService",
			"WgMenuConfig",
			"WgMenuScreen",
			"WgMenuService",
			"WgMessageBox",
			"WgMiningConfig",
			"WgMiningGrid",
			"WgMiningPiece",
			"WgMiningScreen",
			"WgMiningService",
			"WgModuleEditor",
			"WgMoon",
			"WgMove",
			"WgMoveProcedure",
			"WgMoveReminderScreen",
			"WgMoveRoute",
			"WgMoveSlot",
			"WgMoveStep",
			"WgMoveTeachingScreen",
			"WgMovementConfig",
			"WgMovesService",
			"WgNamingScreen",
			"WgNature",
			"WgNaturesService",
			"WgNightLight",
			"WgNuzlockeConfig",
			"WgNuzlockeService",
			"WgOptionsConfig",
			"WgOptionsScreen",
			"WgOptionsService",
			"WgOverlay",
			"WgOverlaysConfig",
			"WgOverlaysService",
			"WgParticle",
			"WgParticleState",
			"WgParticlesConfig",
			"WgParticlesService",
			"WgPartyConfig",
			"WgPartyPlace",
			"WgPartyScreen",
			"WgPartyService",
			"WgPathsService",
			"WgPatrol",
			"WgPicturePuzzleScreen",
			"WgPlayerInput",
			"WgPlayerLook",
			"WgPlayerLookService",
			"WgPokedexConfig",
			"WgPokedexEntryScreen",
			"WgPokedexScreen",
			"WgPokedexService",
			"WgPokemon",
			"WgPokemonConfig",
			"WgPokemonService",
			"WgPokerus",
			"WgProtagonistsService",
			"WgQuest",
			"WgQuestBanner",
			"WgQuestBannerConfig",
			"WgQuestBookScreen",
			"WgQuestEarning",
			"WgQuestObjective",
			"WgQuestsService",
			"WgReflectionsConfig",
			"WgReflectionsService",
			"WgRibbon",
			"WgRibbonsService",
			"WgRideConfig",
			"WgRideService",
			"WgRoadblock",
			"WgRoamer",
			"WgRoaming",
			"WgRulesConfig",
			"WgSafariConfig",
			"WgSafariService",
			"WgSaveConfig",
			"WgSaveScreen",
			"WgSaveService",
			"WgSaveSlotsScreen",
			"WgScreen",
			"WgScreenService",
			"WgScreensService",
			"WgScriptContext",
			"WgServices",
			"WgShopScreen",
			"WgShopsConfig",
			"WgShopsService",
			"WgShortcutsScreen",
			"WgShowIf",
			"WgSign",
			"WgSlotMachineScreen",
			"WgSpawnPoint",
			"WgSpecies",
			"WgSpeciesForm",
			"WgSpeciesService",
			"WgSpeciesViewScreen",
			"WgSplashScreen",
			"WgStoryService",
			"WgSummaryConfig",
			"WgSummaryScreen",
			"WgTalk",
			"WgTemporaryForms",
			"WgTextsService",
			"WgTilesService",
			"WgTimerDisplay",
			"WgTitleConfig",
			"WgTitleScreen",
			"WgTitleService",
			"WgTrainer",
			"WgTrainerCardScreen",
			"WgTrainerConfig",
			"WgTrainerService",
			"WgTransition",
			"WgTrigger",
			"WgTwinkle",
			"WgType",
			"WgTypesService",
			"WgVideoScreen",
			"WgVoltorbFlipBoard",
			"WgVoltorbFlipScreen",
			"WgWalker",
			"WgWalkerController",
			"WgWalkersService",
			"WgWander",
			"WgWeather",
			"WgWeatherConfig",
			"WgWeatherLayer",
			"WgWeatherService",
			"WgWorldMap",
			"WgWorldMapScreen",
			"WgWornShadow",
			"WgZone",
			"WgZonesService"
		]
	)
	for found_name in names:
		(
			assert_bool(ClassDB.class_exists(found_name))
			. override_failure_message("%s is a Godot class" % found_name)
			. is_false()
		)


func test_the_map_host_is_y_sorted_so_the_lower_map_draws_on_top() -> void:
	assert_bool(_start_engine().map_host.y_sort_enabled).is_true()


func test_display_config_and_log_config_are_applied_at_start() -> void:
	_sandbox.set_setting("wildgrass/services/display", "res://tests/support/recording_display.gd")
	_sandbox.write_json("config/display.json", {"window_scale": 3})
	_sandbox.write_json("config/log.json", {"level": "error"})
	var engine := _start_engine()
	add_child(engine)
	var display := engine.display as RecordingDisplay
	assert_array(display.applied).has_size(1)
	assert_int(display.applied[0].window_scale).is_equal(3)
	assert_int(engine.log.level).is_equal(engine.log.Level.ERROR)


func test_a_traveller_left_out_of_the_tree_goes_with_the_engine() -> void:
	var engine := _Engine.new()
	engine.log.echo = false
	var traveller := Node2D.new()
	engine.maps.traveller = traveller
	engine.free()
	assert_bool(is_instance_valid(traveller)).is_false()
	var kept := _start_engine()
	var standing := Node2D.new()
	add_child(standing)
	kept.maps.traveller = standing
	kept.free()
	assert_bool(is_instance_valid(standing)).is_true()
	standing.free()


func test_an_engine_ended_at_once_reads_no_file_more() -> void:
	var folder := _sandbox.root + "items/"
	DirAccess.make_dir_recursive_absolute(folder)
	_sandbox.set_setting("wildgrass/paths/items", folder)
	for index in 40:
		ResourceSaver.save(WgItem.new(), folder + "item_%d.tres" % index)
	var engine := _Engine.new()
	engine.log.echo = false
	var reader := engine.data._files
	var reading := reader._thread != null
	engine.free()
	assert_array([reading, reader._thread, reader._queue.has_more()]).is_equal([true, null, false])


func test_the_engine_reads_every_screen_as_it_starts_and_ends_leaving_none_in_godot_s_threads(
) -> void:
	var engine := _Engine.new()
	engine.log.echo = false
	add_child(engine)
	await await_idle_frame()
	var paths: Array[String] = []
	for screen_name: StringName in [&"bag", &"menu", &"message_box", &"title"]:
		paths.append(engine.screens.scene_path(screen_name))
	# Asked as it starts: still to read by the engine's thread, or read.
	var asked := paths.filter(
		func(path: String) -> bool:
			return (
				(engine.screens.get(&"_requested") as Dictionary).has(path)
				or (engine.screens.get(&"_kept") as Dictionary).has(path)
			)
	)
	assert_array(asked).is_equal(paths)
	# Each frame takes what is read and prepares a screen. Waited for by
	# the clock, not a count of frames: a busy machine reads slower.
	var deadline := Time.get_ticks_msec() + 30_000
	while not engine.screens.is_prepared() and Time.get_ticks_msec() < deadline:
		await await_idle_frame()
	assert_bool(engine.screens.is_prepared()).is_true()
	assert_dict(engine.screens.get(&"_kept") as Dictionary).contains_keys(paths)
	engine.free()
	var still := paths.filter(
		func(path: String) -> bool:
			return (
				ResourceLoader.load_threaded_get_status(path)
				!= ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			)
	)
	assert_array(still).is_empty()


func test_the_national_pokedex_is_ordered_once_the_data_is_read() -> void:
	var engine := _start_engine()
	add_child(engine)
	await engine.data.wait()
	assert_object(engine.pokedex.get(&"_national")).is_not_null()


func test_the_title_shows_once_ready_only_when_the_config_says_so() -> void:
	var quiet := _start_engine()
	add_child(quiet)
	await await_idle_frame()
	assert_array(quiet.screens.stack()).is_empty()
	_sandbox.write_json("config/title.json", {"show_at_start": true})
	var engine := _start_engine()
	add_child(engine)
	await await_idle_frame()
	assert_object(engine.screens.top()).is_instanceof(WgTitleScreen)
	assert_object(engine.title.screen).is_same(engine.screens.top())


func test_the_default_language_is_set_at_start() -> void:
	var locale := TranslationServer.get_locale()
	_sandbox.write_json("config/language.json", {"default": "es", "choosable": ["es", "en"]})
	add_child(_start_engine())
	assert_str(TranslationServer.get_locale()).is_equal("es")
	TranslationServer.set_locale(locale)


## A service is chosen as the engine is built: assigning one later would
## link it to no other service. It is refused, said, and the engine's kept.
func test_a_service_assigned_after_the_build_is_refused_and_said() -> void:
	var engine := _start_engine()
	var errors: Array[String] = []
	engine.log.logged.connect(
		func(level: int, channel: StringName, message: String) -> void:
			if level == WgLogService.Level.ERROR:
				errors.append("%s %s" % [channel, message])
	)
	var party := engine.party
	engine.party = null
	assert_object(engine.party).is_same(party)
	assert_array(errors).is_equal(
		[
			(
				(
					"engine Wildgrass.party cannot be replaced once the engine "
					+ "is built: name a subclass in the project setting %sparty"
				)
				% _Engine.SERVICE_SETTING_PREFIX
			)
		]
	)
	# Every service's name, the same.
	var names: Array[StringName] = []
	for property: Dictionary in engine.get_property_list():
		if (
			property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE
			and str(property["class_name"]).ends_with("Service")
			and property["name"] != "data"
		):
			names.append(property["name"])
	assert_int(names.size()).is_equal(58)
	for service_name in names:
		var kept: Object = engine.get(service_name)
		engine.set(service_name, null)
		assert_object(engine.get(service_name)).is_same(kept)
	assert_int(errors.size()).is_equal(59)


func test_a_missing_asset_is_logged_once() -> void:
	var engine := _start_engine()
	add_child(engine)
	var warnings: Array[String] = []
	engine.log.logged.connect(
		func(_level: int, channel: StringName, message: String) -> void:
			warnings.append("%s %s" % [channel, message])
	)
	engine.paths.report_missing("res://graphics/a.png", "WgMessageBox")
	engine.paths.report_missing("res://graphics/a.png", "WgMessageBox")
	assert_array(warnings).is_equal(["paths res://graphics/a.png, requested by WgMessageBox"])


static func _in_module(path: String, modules: Array[String]) -> bool:
	for folder in modules:
		if path.begins_with(folder):
			return true
	return false


func test_the_party_and_the_boxes_ask_the_data_for_icons_and_the_boxes_prepare_each_frame() -> void:
	var engine := _start_engine()
	assert_bool(engine.party.fetch == Callable(engine.data, &"fetch")).is_true()
	assert_bool(engine.boxes.fetch == Callable(engine.data, &"fetch")).is_true()
	add_child(engine)
	engine.boxes._preparing.append(Vector3i(0, 0, 0))
	await await_idle_frame()
	assert_array(engine.boxes._preparing).is_empty()
