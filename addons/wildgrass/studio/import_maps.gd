## Imports a Studio project's maps into this Godot project (feature 10 ter):
##   godot --headless --path <game> \
##     -s res://addons/wildgrass/studio/import_maps.gd \
##     -- <Studio Data folder> [map dbSymbol…]
## The textures are written first and imported by Godot, then the TileSet
## and the maps.
extends SceneTree

const _StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _StudioParticles := preload("res://addons/wildgrass/studio/studio_particles.gd")
const _LinePeople := preload("res://addons/wildgrass/studio/studio_line_people.gd")
const _StudioKeys := preload("res://addons/wildgrass/studio/studio_keys.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Usage: -- <Studio Data folder> [map dbSymbol…]")
		quit(1)
		return
	var importer := _StudioMaps.new(args[0])
	importer.scripts_folder = "res://studio/scripts"
	importer.battle_scripts_folder = "res://studio/battle_scripts"
	var wanted: Array[String] = []
	wanted.assign(args.slice(1))
	if wanted.is_empty():
		wanted = importer.map_symbols()
	var written := importer.write_textures(wanted)
	written.append_array(importer.write_sounds(wanted))
	written.append_array(importer.write_sheets(wanted))
	written.append_array(importer.write_effects(wanted))
	written.append_array(importer.write_media(wanted))
	var particles := _StudioParticles.new(args[0])
	written.append_array(particles.write_media())
	if not written.is_empty():
		print("%d textures and sounds written; Godot imports them" % written.size())
		var output: Array = []
		OS.execute(
			OS.get_executable_path(),
			["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"],
			output,
			true
		)
	var imported := 0
	for symbol in wanted:
		if importer.import_map(symbol):
			imported += 1
			print("%s: imported" % symbol)
	importer.save_tile_set()
	print("%d common events written" % importer.write_common_events())
	print("%d particles written (res://particles/)" % particles.write_particles())
	importer.problems.append_array(particles.problems)
	var numbers := importer.write_map_numbers()
	if not numbers.is_empty():
		print("map numbers, for transfers: %s" % numbers)
	var actors := _LinePeople.write(args[0])
	if not actors.is_empty():
		print("the actors who may follow the player: %s" % actors)
	var movement := importer.write_movement()
	if not movement.is_empty():
		print("Studio's paces, cadence and map keys: %s" % movement)
	var battle := importer.write_battle()
	if not battle.is_empty():
		print("the battles' switches and variables, the return point: %s" % battle)
	var nuzlocke := importer.configs.write_nuzlocke(importer.config_folder)
	if not nuzlocke.is_empty():
		print("the Nuzlocke mode's switches 16 and 46: %s" % nuzlocke)
	var safari := importer.configs.write_safari(importer.config_folder)
	if not safari.is_empty():
		print("the Safari's variable 50: %s" % safari)
	var ride := importer.configs.write_ride(importer.config_folder)
	if not ride.is_empty():
		print("the surfing events, waterfall and whirlpool, switch 4: %s" % ride)
	var particle_set := importer.configs.write_particles_config(importer.config_folder)
	if not particle_set.is_empty():
		print("the particles' set named by variable 9: %s" % particle_set)
	var reflections := importer.configs.write_reflections(importer.config_folder)
	if not reflections.is_empty():
		print("the reflections under the tiles, off by switch 51: %s" % reflections)
	var lights := importer.configs.write_lights(importer.config_folder)
	if not lights.is_empty():
		print("Flash's switch 55, growing the player's light: %s" % lights)
	var pokedex := importer.configs.write_pokedex(importer.config_folder)
	if not pokedex.is_empty():
		print("the Pokédex's list of the species seen and its menu switch: %s" % pokedex)
	var options := importer.configs.write_options(importer.config_folder)
	if not options.is_empty():
		print("Studio's options and their message speeds: %s" % options)
	var inputs := _StudioKeys.settings(
		func(setting: String) -> Dictionary: return ProjectSettings.get_setting(setting, {})
	)
	if not inputs.is_empty():
		# The file's [input] only: ProjectSettings.save() writes every setting
		# as the running game holds it, which is not what the project says.
		var project := ConfigFile.new()
		if project.load("res://project.godot") == OK:
			for setting: String in inputs:
				project.set_value("input", setting.trim_prefix("input/"), inputs[setting])
			project.save("res://project.godot")
			print(
				(
					"Studio's keys added to %d input actions (Project Settings > Input Map)"
					% inputs.size()
				)
			)
	var berries := importer.write_berries()
	if not berries.is_empty():
		print("Studio's berry trees' sheets: %s" % berries)
	var start := importer.write_start()
	if not start.is_empty():
		print("a new game starts as Studio's: %s" % start)
	var colors := importer.write_text_colors()
	if not colors.is_empty():
		print("Studio's text colors: %s" % colors)
	var pictures := importer.media.write_message_pictures(importer.messages.pictures.keys())
	if not pictures.is_empty():
		print("%d pictures of messages written" % pictures.size())
	var look := importer.write_look()
	if not look.is_empty() or not pictures.is_empty():
		# The pictures they copied, imported by Godot as the others.
		OS.execute(
			OS.get_executable_path(),
			["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"],
			[],
			true
		)
	if not look.is_empty():
		print(
			(
				(
					"Studio's look: %s; point Project Settings > "
					+ "wildgrass/screens/message_box to "
					+ "res://addons/wildgrass/studio/look/studio_message_box.tscn "
					+ "wildgrass/screens/menu to "
					+ "res://addons/wildgrass/studio/look/studio_menu_screen.tscn, "
					+ "wildgrass/screens/bag to "
					+ "res://addons/wildgrass/studio/look/studio_bag_screen.tscn, "
					+ "wildgrass/screens/party to "
					+ "res://addons/wildgrass/studio/look/studio_party_screen.tscn, "
					+ "wildgrass/screens/summary to "
					+ "res://addons/wildgrass/studio/look/studio_summary_screen.tscn, "
					+ "wildgrass/screens/pokedex to "
					+ "res://addons/wildgrass/studio/look/studio_pokedex_screen.tscn, "
					+ "wildgrass/screens/pokedex_entry to "
					+ "res://addons/wildgrass/studio/look/studio_pokedex_entry_screen.tscn, "
					+ "wildgrass/screens/level_up to "
					+ "res://addons/wildgrass/studio/look/studio_level_up_screen.tscn, "
					+ "wildgrass/screens/move_teaching to "
					+ "res://addons/wildgrass/studio/look/studio_move_teaching_screen.tscn, "
					+ "wildgrass/screens/evolution to "
					+ "res://addons/wildgrass/studio/look/studio_evolution_screen.tscn, "
					+ "wildgrass/screens/hatching to "
					+ "res://addons/wildgrass/studio/look/studio_hatching_screen.tscn, "
					+ "wildgrass/screens/field_move to "
					+ "res://addons/wildgrass/studio/look/studio_field_move_screen.tscn, "
					+ "wildgrass/screens/options to "
					+ "res://addons/wildgrass/studio/look/studio_options_screen.tscn, "
					+ "wildgrass/screens/controls to "
					+ "res://addons/wildgrass/studio/look/studio_controls_screen.tscn, "
					+ "wildgrass/screens/save to "
					+ "res://addons/wildgrass/studio/look/studio_save_screen.tscn, "
					+ "wildgrass/screens/save_slots to "
					+ "res://addons/wildgrass/studio/look/studio_save_slots_screen.tscn, "
					+ "wildgrass/screens/trainer_card to "
					+ "res://addons/wildgrass/studio/look/studio_trainer_card_screen.tscn, "
					+ "wildgrass/screens/shop to "
					+ "res://addons/wildgrass/studio/look/studio_shop_screen.tscn, "
					+ "wildgrass/screens/graveyard to "
					+ "res://addons/wildgrass/studio/look/studio_graveyard_screen.tscn, "
					+ "wildgrass/screens/hall_of_fame to "
					+ "res://addons/wildgrass/studio/look/studio_hall_of_fame_screen.tscn, "
					+ "wildgrass/screens/mystery_gift to "
					+ "res://addons/wildgrass/studio/look/studio_mystery_gift_screen.tscn, "
					+ "wildgrass/screens/mystery_gift_online to "
					+ "res://addons/wildgrass/studio/look/studio_mystery_gift_online_screen.tscn, "
					+ "wildgrass/screens/mystery_gift_received to "
					+ "res://addons/wildgrass/studio/look/"
					+ "studio_mystery_gift_received_screen.tscn, "
					+ "wildgrass/screens/mystery_gift_opening to "
					+ "res://addons/wildgrass/studio/look/studio_mystery_gift_opening_screen.tscn, "
					+ "wildgrass/screens/quests to "
					+ "res://addons/wildgrass/studio/look/studio_quest_book_screen.tscn, "
					+ "wildgrass/screens/move_reminder to "
					+ "res://addons/wildgrass/studio/look/studio_move_reminder_screen.tscn, "
					+ "wildgrass/screens/world_map to "
					+ "res://addons/wildgrass/studio/look/studio_world_map_screen.tscn, "
					+ "wildgrass/screens/mining to "
					+ "res://addons/wildgrass/studio/look/studio_mining_screen.tscn, "
					+ "wildgrass/screens/credits to "
					+ "res://addons/wildgrass/studio/look/studio_credits_screen.tscn, "
					+ "wildgrass/screens/picture_puzzle to "
					+ "res://addons/wildgrass/studio/look/studio_picture_puzzle_screen.tscn, "
					+ "wildgrass/screens/slot_machine to "
					+ "res://addons/wildgrass/studio/look/studio_slot_machine_screen.tscn, "
					+ "wildgrass/screens/voltorb_flip to "
					+ "res://addons/wildgrass/studio/look/studio_voltorb_flip_screen.tscn, "
					+ "wildgrass/screens/shortcuts to "
					+ "res://addons/wildgrass/studio/look/studio_shortcuts_screen.tscn "
					+ "and wildgrass/screens/location_banner to "
					+ "res://addons/wildgrass/studio/look/studio_location_banner.tscn; "
					+ "wildgrass/screens/naming to "
					+ "res://addons/wildgrass/studio/look/studio_naming_screen.tscn; "
					+ "wildgrass/screens/boxes to "
					+ "res://addons/wildgrass/studio/look/studio_boxes_screen.tscn; "
					+ "wildgrass/screens/item_reveal to "
					+ "res://addons/wildgrass/studio/look/studio_item_reveal.tscn; "
					+ "wildgrass/screens/debug to "
					+ "res://addons/wildgrass/studio/look/studio_debug_screen.tscn; "
					+ "wildgrass/screens/quest_banner to "
					+ "res://addons/wildgrass/studio/look/studio_quest_banner.tscn; "
					+ "wildgrass/screens/battle to "
					+ "res://addons/wildgrass/studio/look/studio_battle_screen.tscn "
					+ "and wildgrass/screens/battle_transition to "
					+ "res://addons/wildgrass/studio/look/studio_battle_transition.tscn"
				)
				% look
			)
		)
	print(
		(
			"%d battle scripts to translate in %s/to_translate/"
			% [
				importer.events.write_battle_scripts(importer.battle_scripts_folder),
				importer.battle_scripts_folder
			]
		)
	)
	var translations := importer.write_translations(wanted.size() < importer.map_symbols().size())
	if not translations.is_empty():
		print(
			(
				(
					"the words of messages and choices: %s; list its "
					+ "translations in Project Settings > Localization"
				)
				% translations
			)
		)
	# Every map's events, whichever were imported.
	var counts := importer.write_event_report(importer.map_symbols())
	print(
		(
			"%d events, %d commands, %d not run yet (maps/events.txt)"
			% [counts["events"], counts["commands"], counts["raw"]]
		)
	)
	print(
		(
			"%d scripts to translate in %s/to_translate/"
			% [counts["to_translate"], importer.scripts_folder]
		)
	)
	if str(ProjectSettings.get_setting(WgScriptContext.SETTING, "")).is_empty():
		print(
			(
				"scripts are written with Studio's words: name %s in Project Settings > %s"
				% [_Studio.SCRIPT_CONTEXT, WgScriptContext.SETTING]
			)
		)
	for problem in importer.problems:
		printerr(problem)
	print("%d of %d maps imported" % [imported, wanted.size()])
	quit(0 if imported == wanted.size() else 1)
