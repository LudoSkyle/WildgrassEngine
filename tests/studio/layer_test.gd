extends GdUnitTestSuite

const EngineWords := preload("res://tests/support/engine_words.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)


func after_test() -> void:
	StudioWords.remove()
	if _studio != null:
		_studio.uninstall()
	EngineWords.reset()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _write_configs() -> void:
	var configs := {
		"display_config":
		{
			"klass": "Configs::Project::Display",
			"gameResolution": {"x": 256, "y": 192},
			"windowScale": 3,
			"isFullscreen": true,
			"tilemapSettings": {}
		},
		"language_config":
		{
			"klass": "Configs::Project::Language",
			"defaultLanguage": "fr",
			"choosableLanguageCode": ["fr", "en"],
			"choosableLanguageTexts": ["Français", "English"]
		},
		"save_config":
		{
			"klass": "Configs::Project::Save",
			"maximumSave": 3,
			"saveKey": 0,
			"saveHeader": "PKPRT",
			"baseFilename": "Saves/Pokemon_Party",
			"isCanSaveOnAnySave": true
		},
		"game_options_config":
		{
			"klass": "Configs::Project::GameOptions",
			"order": ["message_speed", "volume", "battle_style", "screen_scale"]
		},
		"settings_config":
		{"klass": "Configs::Project::Settings", "maxBagItemCount": 999, "pokemonMaxLevel": 100},
		"stats": {"klass": "Configs::Stats", "max_total_ev": 300, "max_stat_ev": 100},
	}
	for file: String in configs:
		_world.sandbox.write_json("Data/configs/%s.json" % file, configs[file])


func test_a_studio_project_is_recognised_by_its_file_unless_the_setting_says_otherwise() -> void:
	var studio := StudioProject.Studio.new(_world.paths, _world.logger, _world.config, _world.hooks)
	_world.sandbox.set_setting("wildgrass/paths/studio", _world.sandbox.root)
	assert_bool(studio.is_project()).is_false()
	_world.sandbox.write("project.studio", "{}")
	assert_bool(studio.is_project()).is_true()
	_world.sandbox.set_setting(StudioProject.Studio.SETTING, "off")
	assert_bool(studio.is_project()).is_false()
	DirAccess.remove_absolute(_world.sandbox.root + "project.studio")
	_world.sandbox.set_setting(StudioProject.Studio.SETTING, "on")
	assert_bool(studio.is_project()).is_true()


func test_studio_s_effort_limits_are_the_pokemon_config_s() -> void:
	_write_configs()
	_studio = StudioProject.install(_world)
	var pokemon := _world.config.get_config(&"pokemon") as WgPokemonConfig
	assert_array([pokemon.max_level, pokemon.max_ev, pokemon.max_ev_total]).is_equal(
		[100, 100, 300]
	)


func test_studio_s_configs_become_the_engine_s() -> void:
	_write_configs()
	_studio = StudioProject.install(_world)
	var display := _world.config.get_config(&"display") as WgDisplayConfig
	assert_that(display.resolution).is_equal(Vector2i(256, 192))
	assert_int(display.window_scale).is_equal(3)
	assert_bool(display.fullscreen).is_true()
	var language := _world.config.get_config(&"language") as WgLanguageConfig
	assert_str(language.default).is_equal("fr")
	assert_array(language.choosable).is_equal(["fr", "en"])
	assert_array(language.names).is_equal(["Français", "English"])
	var save := _world.save.config()
	assert_int(save.slots).is_equal(3)
	assert_str(save.file).is_equal("Saves/Pokemon_Party")
	assert_bool(save.save_anywhere).is_true()
	# Studio's one volume shown as the three, its screen's scale not at all,
	# the menu's style before the language, the controls last.
	assert_array(_world.options.config().order).is_equal(
		[
			"message_speed",
			"music_volume",
			"effects_volume",
			"cries_volume",
			"battle_style",
			"menu_style",
			"language",
			"controls"
		]
	)
	(
		assert_array(
			[_world.options.config().message_speeds, _world.options.config().message_speed]
		)
		. is_equal([[1.0, 2.0, 3.0], 3])
	)
	assert_float(_world.dialogue.config().letters_per_second).is_equal(60.0)
	assert_int(_world.items.bag_config().max_count).is_equal(999)
	assert_str(_world.items.bag_config().info).is_equal("compact")
	assert_array(_world.logged).is_empty()


func test_the_project_s_own_config_wins_field_by_field() -> void:
	_write_configs()
	_world.sandbox.write_json("config/save.json", {"slots": 1})
	_studio = StudioProject.install(_world)
	assert_int(_world.save.config().slots).is_equal(1)
	assert_str(_world.save.config().file).is_equal("Saves/Pokemon_Party")


func test_a_save_key_is_logged_and_a_broken_config_too() -> void:
	_world.sandbox.write_json("Data/configs/save_config.json", {"saveKey": 1234})
	_world.sandbox.write("Data/configs/display_config.json", "nope")
	_studio = StudioProject.install(_world)
	_world.save.config()
	_world.config.get_config(&"display")
	(
		assert_array(_world.logged)
		. is_equal(
			[
				(
					"WARN save_config.json: saveKey is for Studio's binary "
					+ "saves; games are written as JSON, not encrypted"
				),
				"ERROR display_config.json: not a JSON object",
			]
		)
	)


func test_studio_s_title_becomes_the_engine_s_the_project_s_own_winning() -> void:
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_world.sandbox.write_json(
		"Data/configs/scene_title_config.json",
		{
			"klass": "Configs::Project::SceneTitle",
			"introMovieMapId": 2,
			"bgmName": "audio/bgm/title.ogg",
			"bgmDuration": 88200,
			"isLanguageSelectionEnabled": true,
			"additionalSplashes": ["workshop", "studio"],
			"controlWaitTime": 0.5
		}
	)
	_world.sandbox.write_json(
		"Data/configs/infos_config.json",
		{"klass": "Configs::Project::Infos", "gameTitle": "Mirage", "gameVersion": 256}
	)
	_world.sandbox.write("graphics/titles/title.png", "")
	_world.sandbox.write_json("config/title.json", {"controls_delay": 1.0})
	_world.sandbox.write_json("Data/Studio/maps/intro.json", {"klass": "Map", "id": 2})
	_world.sandbox.write_json("Data/Studio/maps/hall.json", {"klass": "Map", "id": 1})
	_studio = StudioProject.install(_world)
	var title := _world.title.config()
	assert_str(title.intro_map).is_equal("intro")
	# The music's 88 200 samples, at 44 100 a second when its file says none.
	assert_float(title.restart_seconds).is_equal(2.0)
	assert_str(String(title.music)).is_equal(_world.sandbox.root + "audio/bgm/title.ogg")
	var titles := _world.sandbox.root + "graphics/titles/"
	assert_array(title.splashes).is_equal([titles + "workshop.png", titles + "studio.png"])
	assert_bool(title.choose_language).is_true()
	assert_float(title.controls_delay).is_equal(1.0)
	assert_str(title.name).is_equal("Mirage")
	assert_bool(title.show_prompt).is_false()
	assert_str(title.logo).is_equal(titles + "title.png")
	assert_str(title.background).is_empty()
	assert_array(_world.logged).is_empty()


func test_the_title_s_words_are_studio_s() -> void:
	var lines := PackedStringArray(["en,fr"])
	for row in 127:
		lines.append("x,x")
	lines[1] = "New game,Nouvelle partie"
	lines[23] = "Erase,Effacer"
	lines[27] = "Exit,Quitter"
	_world.sandbox.write("Data/Text/Dialogs/9000.csv", "\n".join(lines) + "\n")
	_world.sandbox.write("Data/Text/Dialogs/100025.csv", "en,fr\nCONTINUE,Continuer\n")
	var title_lines := PackedStringArray(["en,fr"])
	for row in 114:
		title_lines.append("x,x")
	title_lines[78] = "PLAY,JOUER"
	title_lines[114] = "PRESS START,APPUYEZ SUR START"
	_world.sandbox.write("Data/Text/Dialogs/100032.csv", "\n".join(title_lines) + "\n")
	_studio = StudioProject.install(_world)
	_world.texts.language = "fr"
	var words: Array[String] = []
	for key: String in [
		"wg.title.play",
		"wg.title.prompt",
		"wg.title.quit",
		"wg.slots.new_game",
		"wg.slots.continue",
		"wg.slots.erase"
	]:
		words.append(_world.texts.label(key))
	assert_array(words).is_equal(
		["JOUER", "APPUYEZ SUR START", "Quitter", "Nouvelle partie", "Continuer", "Effacer"]
	)


func test_the_naming_screen_s_words_are_studio_s_its_name_in_the_engine_s_way() -> void:
	var lines := PackedStringArray(["en,fr"])
	for row in 164:
		lines.append("x,x")
	lines[163] = "Use your keyboard and press ENTER,Utilisez le clavier"
	lines[164] = "How would you name %<name>s?,Comment renommer %<name>s ?"
	_world.sandbox.write("Data/Text/Dialogs/9000.csv", "\n".join(lines) + "\n")
	_studio = StudioProject.install(_world)
	_world.texts.language = "fr"
	(
		assert_array(
			[
				_world.texts.label("wg.naming.hint"),
				_world.texts.label("wg.naming.phrase", {"name": "Max"})
			]
		)
		. is_equal(["Utilisez le clavier", "Comment renommer Max ?"])
	)


func test_studio_s_pockets_come_in_studio_s_order_with_its_names() -> void:
	_world.sandbox.write(
		"Data/Text/Dialogs/100015.csv",
		(
			"en,fr\nMedicine,Soins\nPoké Balls,Poké Balls\nBattle "
			+ "Items,Objets de combat\nBerries,Baies\nOther "
			+ "Items,Objets\nTMs,CT\nTreasures,Trésors\nIngredients,Ingrédients\nKey "
			+ "Items,Objets rares\n"
		)
	)
	_world.sandbox.write(
		"Data/Text/Dialogs/9000.csv", "en,fr\n" + "x,x\n".repeat(151) + "Favorites,Favoris\n"
	)
	_studio = StudioProject.install(_world)
	_world.texts.language = "fr"
	var names: Array[String] = []
	for pocket: Dictionary in _world.items.bag_config().pockets:
		names.append(_world.texts.label(pocket["name"]))
	assert_array(names).is_equal(
		["Objets", "Poké Balls", "Soins", "CT", "Objets rares", "Baies", "Favoris"]
	)
	assert_bool(_world.items.bag_config().pocket(&"key_items")["reveal"]).is_true()
	assert_bool(_world.items.bag_config().pocket(&"favourites")["registered"]).is_true()


func test_the_engine_s_labels_say_studio_s_words_until_uninstalled() -> void:
	_world.sandbox.write(
		"Data/Text/Dialogs/100014.csv",
		"en,fr,kana\nPOKÉMON,Pokémon,x\nPOKÉDEX,Pokédex,x\nBAG,Sac,バッグ\n"
	)
	_world.sandbox.write_json("config/studio.json", {"columns": {"ja": "kana"}})
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	assert_str(_world.texts.label("wg.menu.bag")).is_equal("BAG")
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.menu.bag")).is_equal("Sac")
	assert_str(_world.texts.label("wg.menu.pokedex")).is_equal("Pokédex")
	_world.texts.language = "ja"
	assert_str(_world.texts.label("wg.menu.bag")).is_equal("バッグ")
	# No line in the project, no text in the game: the key.
	assert_str(_world.texts.label("wg.options.volume")).is_equal("wg.options.volume")
	_studio.uninstall()
	assert_str(_world.texts.label("wg.menu.bag")).is_equal("wg.menu.bag")


func test_running_without_the_key_says_studio_s_words() -> void:
	var lines := PackedStringArray(["en,fr"])
	for line in 68:
		lines.append("line %d,ligne %d" % [line, line])
	lines[10] = "ON,Avec"
	lines[11] = "OFF,Sans"
	lines[67] = "Auto Run,Course Auto"
	lines[68] = "Run without the key.,Courir sans la touche."
	_world.sandbox.write("Data/Text/Dialogs/100042.csv", "\n".join(lines) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	_world.texts.language = "fr"
	var keys := [
		"wg.options.auto_run", "wg.options.auto_run_help", "wg.options.on", "wg.options.off"
	]
	assert_array(keys.map(_world.texts.label)).is_equal(
		["Course Auto", "Courir sans la touche.", "Avec", "Sans"]
	)


func test_the_party_screen_s_lines_say_studio_s_codes_as_the_engine_s_placeholders() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 79:
		match line:
			30:
				rows.append("Do what with [VAR PKNICK(0000)]?,[VAR PKNICK(0000)] sélectionné.")
			78:
				rows.append(
					(
						"Received the [VAR ITEM2(0001)] from [VAR "
						+ "PKNICK(0000)].,[VAR PKNICK(0000)] vous a remis [VAR "
						+ "1400(0001)][VAR ITEM2(0001)] !"
					)
				)
			_:
				rows.append("x,x")
	_world.sandbox.write("Data/Text/Dialogs/100023.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {"pokemon": "Pichu", "item": "Potion"}
	assert_str(_world.texts.label("wg.party.taken", values)).is_equal(
		"Received the Potion from Pichu."
	)
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.party.taken", values)).is_equal("Pichu vous a remis Potion !")
	assert_str(_world.texts.label("wg.party.selected", values)).is_equal("Pichu sélectionné.")
	var party := _world.config.get_config(&"party") as WgPartyConfig
	assert_array([party.chosen_value, party.hold_pockets]).is_equal(
		["variable_43", ["items", "balls", "medicine", "berries"]]
	)


func test_the_summary_s_nature_and_memo_lines_say_their_words_as_studio_s() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 26:
		match line:
			0:
				rows.append(
					(
						"This Pokémon is pretty [VAR COLOR(0002)]Hardy[VAR "
						+ "COLOR(0000)] by nature.,[VAR COLOR(0002)]Hardi[VAR "
						+ "COLOR(0000)] de nature."
					)
				)
			25:
				rows.append(
					(
						'"On [VAR NUM2(0001)]/[VAR NUM2(0002)]/[VAR NUM2(0000)], '
						+ "[VAR COLOR(0002)][VAR 0105(0004)][VAR COLOR(0000)]! Lv. "
						+ '[VAR NUM3(0003)].","Rencontré au N. [VAR NUM3(0003)] le '
						+ "[VAR NUM2(0002)]/[VAR NUM2(0001)]/[VAR NUM2(0000)]. "
						+ "Provenance : [VAR COLOR(0002)][VAR 0105(0004)][VAR "
						+ 'COLOR(0000)]"'
					)
				)
			_:
				rows.append("x,x")
	_world.sandbox.write("Data/Text/Dialogs/100028.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var met := {"day": "14", "month": "11", "year": "2023", "zone": "Route 1", "level": 5}
	assert_str(_world.texts.label("wg.summary.nature", {"nature": "Lonely"})).is_equal(
		"This Pokémon is pretty Lonely by nature."
	)
	assert_str(_world.texts.label("wg.summary.met", met)).is_equal("On 11/14/2023, Route 1! Lv. 5.")
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.summary.nature", {"nature": "Solo"})).is_equal(
		"Solo de nature."
	)
	assert_str(_world.texts.label("wg.summary.met", met)).is_equal(
		"Rencontré au N. 5 le 14/11/2023.\nProvenance : Route 1"
	)


func test_an_item_s_words_name_the_player_and_its_gender_as_studio_s() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 47:
		match line:
			43:
				rows.append(
					(
						'"Your father’s words echo in your mind... “[VAR '
						+ 'TRNAME(0000)]! This isn’t the time for that!”","Si papa '
						+ "était là, il dirait : « Voyons [VAR "
						+ "GENDBR(00FF,0806)]fistonma fille, ce n’est pas le moment ! "
						+ '»"'
					)
				)
			46:
				rows.append(
					(
						"[VAR TRNAME(0000)] used the [VAR ITEM2(0001)].,[VAR "
						+ "TRNAME(0000)] utilise [VAR 1400(0001)][VAR ITEM2(0001)] !"
					)
				)
			_:
				rows.append("x,x")
	_world.sandbox.write("Data/Text/Dialogs/100022.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	_world.trainer.name = "Ash"
	assert_str(_world.texts.label("wg.bag.used", {"item": "Old Rod"})).is_equal(
		"Ash used the Old Rod."
	)
	assert_str(_world.texts.label("wg.bag.not_now")).is_equal(
		"Your father’s words echo in your mind... “Ash! This isn’t the time for that!”"
	)
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.bag.used", {"item": "Canne"})).is_equal("Ash utilise Canne !")
	assert_str(_world.texts.label("wg.bag.not_now")).is_equal(
		"Si papa était là, il dirait : « Voyons fiston, ce n’est pas le moment ! »"
	)
	_world.story.set_flag(&"switch_1")
	assert_str(_world.texts.label("wg.bag.not_now")).is_equal(
		"Si papa était là, il dirait : « Voyons ma fille, ce n’est pas le moment ! »"
	)


func test_the_battles_words_are_studio_s_lines_the_player_s_a_wild_one_s_and_a_trainer_s() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 31:
		match line:
			0:
				rows.append("[VAR PKNICK(0000)] fainted!,[VAR PKNICK(0000)] est K.O. !")
			1:
				rows.append(
					"The wild [VAR PKNICK(0000)] fainted!,Le [VAR PKNICK(0000)] sauvage est K.O. !"
				)
			2:
				rows.append("The opposing [VAR PKNICK(0000)] fainted!,x")
			30:
				rows.append("[VAR PKNICK(0000)]'s Defense rose!,x")
			_:
				rows.append("x,x")
	_world.sandbox.write("Data/Text/Dialogs/100019.csv", "\n".join(rows) + "\n")
	# This file has an index first, as Studio writes it: not a language.
	var moves := PackedStringArray(["Index,en"])
	for line in 14:
		moves.append(
			(
				"%d,%s"
				% [
					line,
					"The wild [VAR PKNAME(0000)] used [VAR MOVE(0000)]!" if line == 13 else "x"
				]
			)
		)
	_world.sandbox.write("Data/Text/Dialogs/8999.csv", "\n".join(moves) + "\n")
	var screen := PackedStringArray(["en,fr"])
	# A number's code differs by language; English says a plural.
	var lines := {
		43:
		[
			"[VAR 010C(0000)] gained [VAR NUM7(0001,002C)] Exp. Point[VAR NUMBRNCH(0001,0100)]s!",
			"[VAR 010C(0000)] a gagné [VAR NUM7(0001,E07F)] Points Exp. !"
		],
		45: ["The rest of your team gained Exp. Points thanks to the Exp. Share!", "x"],
		56: ["[VAR TRNAME(0000)] has no more Pokémon that can fight!", "x"],
		57:
		[
			"[VAR TRNAME(0000)] panicked and dropped $[VAR NUM5(0001,002C)]...",
			"Dans la panique, [VAR TRNAME(0000)] fait tomber [VAR NUM5(0001,E07F)] $ !"
		],
		71: ["What will [VAR 010C(0000)] do?", "x"],
	}
	for line in 72:
		var said: Array = lines.get(line, ["x", "x"])
		screen.append('"%s","%s"' % said)
	_world.sandbox.write("Data/Text/Dialogs/100018.csv", "\n".join(screen) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {"pokemon": "Pichu", "move": "Tackle"}
	# The screen's words: the player's name, the Pokémon that chooses.
	assert_str(_world.texts.label("wg.battle.lost.no_more", {"player": "Red"})).is_equal(
		"Red has no more Pokémon that can fight!"
	)
	assert_str(_world.texts.label("wg.battle.what_will", values)).is_equal("What will Pichu do?")
	assert_str(_world.texts.label("wg.battle.fainted", values)).is_equal("Pichu fainted!")
	assert_str(_world.texts.label("wg.battle.fainted.wild", values)).is_equal(
		"The wild Pichu fainted!"
	)
	assert_str(_world.texts.label("wg.battle.fainted.foe", values)).is_equal(
		"The opposing Pichu fainted!"
	)
	assert_str(_world.texts.label("wg.battle.used.wild", values)).is_equal(
		"The wild Pichu used Tackle!"
	)
	# Three lines a stat, after the change's first.
	assert_str(_world.texts.label("wg.battle.stat.defense.rose", values)).is_equal(
		"Pichu's Defense rose!"
	)
	# Experience and money (step 3).
	(
		assert_array(
			[
				_world.texts.label(
					"wg.battle.gained", {"pokemon": "Pichu", "exp": 1, "plural": false}
				),
				_world.texts.label(
					"wg.battle.gained", {"pokemon": "Pichu", "exp": 42, "plural": true}
				),
				_world.texts.label("wg.battle.gained.shared"),
				_world.texts.label("wg.battle.lost.dropped", {"player": "Red", "money": 40})
			]
		)
		. is_equal(
			[
				"Pichu gained 1 Exp. Point!",
				"Pichu gained 42 Exp. Points!",
				"The rest of your team gained Exp. Points thanks to the Exp. Share!",
				"Red panicked and dropped $40..."
			]
		)
	)
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.battle.fainted.wild", values)).is_equal(
		"Le Pichu sauvage est K.O. !"
	)
	(
		assert_array(
			[
				_world.texts.label(
					"wg.battle.gained", {"pokemon": "Pichu", "exp": 42, "plural": true}
				),
				_world.texts.label("wg.battle.lost.dropped", {"player": "Red", "money": 40})
			]
		)
		. is_equal(["Pichu a gagné 42 Points Exp. !", "Dans la panique, Red fait tomber 40 $ !"])
	)
	assert_bool(TranslationServer.get_loaded_locales().has("index")).is_false()


func test_the_bag_s_and_the_catch_s_words_are_studio_s_lines() -> void:
	var battle := {
		34:
		[
			"[VAR TRNAME(0000)] used [VAR iCOLOR2(0001)][VAR ITEM2(0001)].",
			(
				"[VAR TRNAME(0000)] utilise[VAR NUMBRNCH(0000,0200)]nt [VAR "
				+ "1402(0001)][VAR ITEM2(0001)] !"
			)
		],
		67: ["Gotcha! [VAR PKNAME(0000)] was caught!", "Et hop ! [VAR PKNAME(0000)] attrapé !"],
	}
	var rows := PackedStringArray(["en,fr"])
	for line in 72:
		rows.append('"%s","%s"' % battle.get(line, ["x", "x"]))
	_world.sandbox.write("Data/Text/Dialogs/100018.csv", "\n".join(rows) + "\n")
	var fled := PackedStringArray(["en,fr"])
	for line in 111:
		fled.append(
			(
				(
					'"You used [VAR 1302(0001,0000)][VAR 0109(0001)].","Vous '
					+ 'utilisez [VAR 1402(0001,0000)][VAR ITEM2(0001)] !"'
				)
				if line == 110
				else "x,x"
			)
		)
	_world.sandbox.write("Data/Text/Dialogs/100053.csv", "\n".join(fled) + "\n")
	_world.sandbox.write(
		"Data/Text/Dialogs/100030.csv",
		(
			'en,fr\nx,x\n"[VAR PKNICK(0000)] has been transferred to '
			+ '[VAR BOX(0001)]!","[VAR PKNICK(0000)] transféré dans la '
			+ '[VAR BOX(0001)] !"\n'
		)
	)
	_world.sandbox.write(
		"Data/Text/Dialogs/100016.csv", "en,fr,ja\nBox 1,Boîte 1,ボックス１\nBox 2,Boîte 2,ボックス２\n"
	)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {"player": "Red", "item": "Potion", "pokemon": "Pichu", "box": "Box 3"}
	var said := func() -> Array:
		var keys := [
			"wg.battle.item.used", "wg.battle.caught", "wg.battle.item.fled", "wg.box.sent"
		]
		return keys.map(func(key: String) -> String: return _world.texts.label(key, values))
	assert_array(said.call()).is_equal(
		[
			"Red used Potion.",
			"Gotcha! Pichu was caught!",
			"You used Potion.",
			"Pichu has been transferred to Box 3!"
		]
	)
	assert_str(_world.texts.label("wg.box.name", {"number": 16})).is_equal("Box 16")
	_world.texts.language = "fr"
	# The player is one: the plural branch's singular.
	assert_array(said.call()).is_equal(
		[
			"Red utilise Potion !",
			"Et hop ! Pichu attrapé !",
			"Vous utilisez Potion !",
			"Pichu transféré dans la Box 3 !"
		]
	)
	assert_str(_world.texts.label("wg.box.name", {"number": 16})).is_equal("Boîte 16")
	_world.texts.language = "ja"
	assert_str(_world.texts.label("wg.box.name", {"number": 16})).is_equal("ボックス16")
	# The boxes' names: Studio's lines.
	assert_str(_world.boxes.name(1)).is_equal("ボックス２")


func test_the_pokedex_s_look_says_studio_s_words() -> void:
	var rows := PackedStringArray(["en"])
	for line in 34:
		rows.append("word %d" % line)
	_world.sandbox.write("Data/Text/Dialogs/9000.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var keys := ["button_infos", "button_list", "button_quit", "button_habitat", "button_forms"]
	keys.append_array(["button_cry", "button_back", "seen", "caught"])
	var said := keys.map(
		func(key: String) -> String: return _world.texts.label("wg.pokedex." + key)
	)
	assert_array(said).is_equal(
		[
			"word 6",
			"word 8",
			"word 9",
			"word 10",
			"word 11",
			"word 12",
			"word 13",
			"word 20",
			"word 21"
		]
	)
	# The world map's: its lines 31 to 33.
	var world_map := ["unknown_zone", "next_map", "zoom"].map(
		func(key: String) -> String: return _world.texts.label("wg.world_map." + key)
	)
	assert_array(world_map).is_equal(["word 31", "word 32", "word 33"])
	# The entry's number: Studio's line with its three figures.
	var numbers := PackedStringArray(["en"])
	for line in 7:
		numbers.append("No. [VAR NUM3(0000)]" if line == 6 else "x")
	_world.sandbox.write("Data/Text/Dialogs/100050.csv", "\n".join(numbers) + "\n")
	_studio.uninstall()
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	assert_str(_world.texts.label("wg.pokedex.number", {"number": "007"})).is_equal("No. 007")


func test_the_money_beside_the_box_says_studio_s_words_each_language_its_own() -> void:
	var rows := PackedStringArray(["en,fr,ko"])
	for line in 10:
		rows.append("x,x,x")
	rows[7] = "Money,Argent,Don"
	rows[10] = '"$[VAR NUM7(0000,002C)]","[VAR NUM7(0000,E07F)] $","[VAR NUM7(0000,0000)] W"'
	_world.sandbox.write("Data/Text/Dialogs/100011.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var said := [
		_world.texts.label("wg.money.title"),
		_world.texts.label("wg.money.amount", {"money": 12000}),
	]
	_world.texts.language = "fr"
	(
		said
		. append_array(
			[
				_world.texts.label("wg.money.title"),
				_world.texts.label("wg.money.amount", {"money": 12000}),
			]
		)
	)
	_world.texts.language = "ko"
	said.append(_world.texts.label("wg.money.amount", {"money": 12000}))
	assert_array(said).is_equal(["Money", "$12,000", "Argent", "12\u202f000 $", "12,000 W"])


func test_a_word_s_pauses_wait_as_studio_s_a_branch_it_does_not_name_keeps_its_forms() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 102:
		rows.append(
			(
				(
					'"1, [WAIT 20]2, and[WAIT 30]... Ta-da! Point[VAR NUMBRNCH(0003,0100)]s '
					+ "[VAR PKNICK(0000)] "
					+ "forgot how to use [VAR MOVE(0001)]. And... [VAR "
					+ 'PKNICK(0000)] learned [VAR MOVE(0002)]!",x'
				)
				if line == 101
				else "x,x"
			)
		)
	_world.sandbox.write("Data/Text/Dialogs/100022.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	(
		assert_str(
			_world.texts.label(
				"wg.teach.forgot", {"pokemon": "Pichu", "old": "Tackle", "move": "Zap"}
			)
		)
		. is_equal(
			(
				"1, [pause=0.333]2, and[pause=0.5]... Ta-da! Points Pichu forgot "
				+ "how to use Tackle. And... Pichu learned Zap!"
			)
		)
	)


func test_installed_once_only() -> void:
	_world.sandbox.write_json("Data/configs/save_config.json", {"saveKey": 1234})
	_studio = StudioProject.install(_world)
	_studio.install(_world.services)
	_world.save.config()
	assert_bool(_studio.installed).is_true()
	assert_int(_world.logged.size()).is_equal(1)


func test_a_godot_project_never_meets_the_layer() -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	assert_object(engine.module(&"studio")).is_not_null()
	assert_bool(engine.module(&"studio").is_installed()).is_false()
	assert_str(engine.texts.label("wg.menu.bag")).is_equal("Bag")


func test_studio_s_keys_and_its_map_s_menu_and_run_then_taken_back() -> void:
	_studio = StudioProject.install(_world)
	var actions := (_world.config.get_config(&"movement") as WgMovementConfig).actions
	(
		assert_array([actions["menu"], actions["run"], actions["shortcuts"], actions["interact"]])
		. is_equal(["menu", "ui_cancel", "ui_focus_prev", "ui_accept"])
	)
	var v := InputEventKey.new()
	v.physical_keycode = KEY_V
	v.pressed = true
	assert_bool(InputMap.event_is_action(v, "menu", true)).is_true()
	assert_bool(InputMap.event_is_action(v, "ui_focus_next", true)).is_true()
	_studio.uninstall()
	_studio = null
	# The engine's `menu` stays (feature 44), Studio's V gone.
	assert_bool(InputMap.event_is_action(v, "menu", true)).is_false()
	assert_bool(InputMap.event_is_action(v, "ui_focus_next", true)).is_false()
	var kept := _world.config.get_config(&"movement") as WgMovementConfig
	assert_str(kept.actions["menu"]).is_equal("menu")


func test_studio_s_berry_trees_sheets_are_its_characters() -> void:
	_studio = StudioProject.install(_world)
	var config := _world.config.get_config(&"berries") as WgBerriesConfig
	assert_array([config.planted_sheet, config.sheets]).is_equal(
		["res://graphics/characters/z_bp.png", "res://graphics/characters/z_b{number}.png"]
	)


func test_studio_s_sound_design_becomes_the_engine_s_named_sounds() -> void:
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"klass": "Configs::Project::SoundDesign",
			"soundEffects":
			{
				"decision": {"name": "audio/se/select.wav", "pitch": 100, "volume": 80},
				"buzzer": {"name": "audio/se/buzzer.ogg", "pitch": 90, "volume": 100},
				"cursor": {"name": "audio/se/Choose.wav", "pitch": 100, "volume": 80},
				"battleStart": {"name": "audio/se/start.ogg", "pitch": 100, "volume": 80}
			},
			"musicEffects":
			{
				"receiveKeyItem": {"name": "audio/me/key.ogg", "volume": 100, "pitch": 100},
				"gameOver": {"name": "", "pitch": 100, "volume": 100}
			},
			"backgroundMusic":
			{"acroBike": {"name": "audio/bgm/bicycle.ogg", "volume": 100, "pitch": 100}},
			"backgroundSound": {}
		}
	)
	_world.sandbox.write_json(
		"Data/configs/scene_title_config.json", {"bgmName": "audio/bgm/title.ogg"}
	)
	_world.sandbox.write("audio/se/select.wav", "select")
	_world.sandbox.write("audio/se/choose.wav", "choose")
	_studio = StudioProject.install(_world)
	var audio := _world.audio.config()
	var root := _world.sandbox.root
	assert_that(audio.folders).is_equal(
		{"music": "bgm", "ambience": "bgs", "jingles": "me", "effects": "se"}
	)
	assert_that(audio.sounds["confirm"]).is_equal(
		{"kind": "effect", "name": root + "audio/se/select.wav", "volume": 80.0, "pitch": 100.0}
	)
	# Found as Studio finds it, whatever its case; one with no file kept as named.
	assert_str(audio.sounds["cursor"]["name"]).is_equal(root + "audio/se/choose.wav")
	assert_str(audio.sounds["buzzer"]["name"]).is_equal(root + "audio/se/buzzer.ogg")
	assert_that(audio.sounds["key_item"]).is_equal(
		{"kind": "jingle", "name": root + "audio/me/key.ogg", "volume": 100.0, "pitch": 100.0}
	)
	assert_str(audio.sounds["acro_bike"]["kind"]).is_equal("music")
	assert_str(audio.sounds["battle_start"]["name"]).is_equal(root + "audio/se/start.ogg")
	assert_bool(audio.sounds.has("game_over")).is_false()
	# The menu opens with the decision sound.
	assert_that(audio.sounds["menu"]).is_equal(audio.sounds["confirm"])
	# So does the first message of a talk.
	assert_that(audio.sounds["talk"]).is_equal(audio.sounds["confirm"])
	assert_str(_world.title.config().music).is_equal(root + "audio/bgm/title.ogg")
	(
		assert_str(_world.audio.path_of(&"effects", StringName(audio.sounds["confirm"]["name"])))
		. is_equal(root + "audio/se/select.wav")
	)


func test_the_battles_sounds_switches_and_variables_are_the_reference_s() -> void:
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"klass": "Configs::Project::SoundDesign",
			"soundEffects":
			{
				"sendingBall": {"name": "audio/se/fall.wav", "pitch": 100, "volume": 100},
				"statFallDown": {"name": "audio/se/down.mp3", "pitch": 100, "volume": 100},
				"moveVeryEffective": {"name": "audio/se/hitplus.wav", "pitch": 100, "volume": 100},
				"experienceGain": {"name": "audio/se/exp_sound.wav", "pitch": 100, "volume": 100}
			},
			"backgroundMusic":
			{
				"baseWildBattle": {"name": "audio/bgm/wild.ogg", "volume": 100, "pitch": 100},
				"baseWildDefeat": {"name": "audio/bgm/won.ogg", "volume": 90, "pitch": 100}
			}
		}
	)
	_world.sandbox.write("audio/se/Down.wav", "down")
	_world.sandbox.write("audio/se/pokeopenbreak.wav", "open")
	_studio = StudioProject.install(_world)
	var sounds := _world.audio.config().sounds
	# A ball's sounds: the reference's files, one at its pitch (feature 33).
	assert_that(sounds["ball_caught"]).is_equal(
		{
			"kind": "effect",
			"name": _world.sandbox.root + "audio/se/pokeopenbreak.wav",
			"volume": 100.0,
			"pitch": 180.0
		}
	)
	assert_that(sounds["ball_break"]["pitch"]).is_equal(100.0)
	var root := _world.sandbox.root
	(
		assert_array(
			[
				sounds["send_out"]["name"],
				sounds["stat_fall"]["name"],
				sounds["move_very_effective"]["name"],
				sounds["wild_battle"]["name"],
				sounds["wild_victory"]["kind"]
			]
		)
		. is_equal(
			[
				root + "audio/se/fall.wav",
				root + "audio/se/down.mp3",
				root + "audio/se/hitplus.wav",
				root + "audio/bgm/wild.ogg",
				"music"
			]
		)
	)
	# A Pokémon fainting plays the project's Down, as the reference.
	assert_that(sounds["faint"]).is_equal(
		{"kind": "effect", "name": root + "audio/se/Down.wav", "volume": 100.0, "pitch": 100.0}
	)
	assert_str(sounds["experience_gain"]["name"]).is_equal(root + "audio/se/exp_sound.wav")
	var rules := _world.battles.config()
	(
		assert_array(
			[
				rules.no_escape_flag,
				rules.no_experience_flag,
				rules.scaled_experience_flag,
				rules.hard_experience_flag,
				rules.no_ball_flag
			]
		)
		. is_equal(["switch_41", "switch_42", "switch_50", "switch_40", "switch_45"])
	)
	(
		assert_array(
			[
				rules.return_map_variable,
				rules.return_x_variable,
				rules.return_y_variable,
				rules.defeat_common_event
			]
		)
		. is_equal(["variable_47", "variable_48", "variable_49", 3])
	)
	# What the balls read (feature 33).
	(
		assert_array(
			[
				rules.no_catch_flag,
				rules.cave_condition,
				rules.surfing_condition,
				rules.night_condition
			]
		)
		. is_equal(["switch_43", "on:system_tag=cave", "ride:surf", "switch_12"])
	)
	# What a Safari battle throws (feature 53).
	assert_str(_world.battles.safari_config().mud_picture).ends_with("graphics/ball/ball_s2.png")
	assert_str(_world.services.safari.config().mode_variable).is_equal("variable_50")
	(
		assert_array(
			[
				_world.party.config().stored_flag,
				_world.party.config().poison_faint_flag,
				_world.boxes.config().current_value,
				_world.bag.config().battle_pockets
			]
		)
		. is_equal(
			["switch_9", "switch_77", "variable_4", ["items", "balls", "medicine", "berries"]]
		)
	)


func test_a_menu_sound_the_project_names_is_kept() -> void:
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"klass": "Configs::Project::SoundDesign",
			"soundEffects":
			{
				"decision": {"name": "audio/se/select.wav", "pitch": 100, "volume": 80},
				"menu": {"name": "audio/se/menu.wav", "pitch": 100, "volume": 100}
			}
		}
	)
	_studio = StudioProject.install(_world)
	assert_str(_world.audio.config().sounds["menu"]["name"]).is_equal(
		_world.sandbox.root + "audio/se/menu.wav"
	)


func test_a_label_in_another_language_reads_studio_s_texts_in_it() -> void:
	_world.sandbox.write(
		"Data/Text/Dialogs/100014.csv", "en,fr\nPOKÉMON,Pokémon\nPOKÉDEX,Pokédex\nBAG,Sac\n"
	)
	_world.sandbox.write("Data/Text/Dialogs/100000.csv", "en,fr\nEgg,Œuf\nBulbasaur,Bulbizarre\n")
	_studio = StudioProject.install(_world)
	_world.texts.language = "en"
	assert_str(_world.texts.label_in("fr", "{text:100000:1}")).is_equal("Bulbizarre")
	assert_str(_world.texts.label_in("fr", "wg.menu.bag")).is_equal("Sac")
	assert_str(_world.texts.label("{text:100000:1}")).is_equal("Bulbasaur")


func test_a_studio_text_is_given_in_a_language_when_its_cell_is_not_empty() -> void:
	_world.sandbox.write("Data/Text/Dialogs/100000.csv", "en,fr\nEgg,Œuf\nBulbasaur,\n")
	_studio = StudioProject.install(_world)
	assert_bool(_world.texts.is_given_in("fr", "{text:100000:0}")).is_true()
	assert_bool(_world.texts.is_given_in("fr", "{text:100000:1}")).is_false()
	assert_bool(_world.texts.is_given_in("en", "{text:100000:1}")).is_true()
	assert_bool(_world.texts.is_given_in("en", "{text:100000:9}")).is_false()


func test_studio_s_ribbons_and_summary_pages_are_the_engine_s() -> void:
	_world.sandbox.write_json(
		"Data/configs/settings_config.json",
		{"showContestSummaryPage": false, "showRibbonsSummaryPage": true}
	)
	_world.sandbox.write("Data/Text/Dialogs/100075.csv", "en,fr\nKalos Ribbon,Ruban Kalos\nB,B\n")
	_world.sandbox.write("Data/Text/Dialogs/100077.csv", "en,fr\nthe Kalos Champion,le Maître\n,\n")
	_studio = StudioProject.install(_world)
	var summary := _world.config.get_config(&"summary") as WgSummaryConfig
	assert_array([summary.contest_page, summary.ribbons_page, summary.max_condition]).is_equal(
		[false, true, 255]
	)
	var kalos := _world.services.ribbons.find(&"kalos_champion")
	assert_str(_world.texts.label(kalos.name)).is_equal("Kalos Ribbon")
	assert_str(_world.texts.label(kalos.title)).is_equal("the Kalos Champion")
	# A title line saying nothing: no title.
	assert_bool(_world.services.ribbons.find(&"champion").gives_title()).is_false()
	assert_bool(_world.services.ribbons.has(&"once_in_a_lifetime")).is_true()
