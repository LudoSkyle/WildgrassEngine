## Writes a Studio project's species, types, moves, abilities, natures,
## ribbons, items, zones, quests, wild groups and trainers into this Godot
## project, as its own resources and translations, with the species'
## pictures and cries, the items', ribbons' and trainers' pictures, the
## doll's (Substitute), the trainers' musics, the sound design's files and
## the moves' animations, the title and the credits (features 23, 22, 15,
## 26, 33, 47 and 11):
##   godot --headless --path <game> \
##     -s res://addons/wildgrass/studio/import_data.gd -- <Studio Data folder>
## A resource already there is written over.
extends SceneTree

const _StudioData := preload("res://addons/wildgrass/studio/studio_data.gd")
const _StudioAnimations := preload("res://addons/wildgrass/studio/studio_animations.gd")
const _StudioAnimationTables := preload("res://addons/wildgrass/studio/studio_animation_tables.gd")
const _StudioTitle := preload("res://addons/wildgrass/studio/studio_title.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Usage: -- <Studio Data folder>")
		quit(1)
		return
	# The engine reads the game's data in Godot's threads as it starts: the
	# import would write the very files being read, some read half written.
	# Every read ends first. (The engine's node, not its name: a `-s` script
	# is compiled before the engine is made.)
	var engine := root.get_node_or_null(^"Wildgrass")
	var reading: Variant = engine.get(&"data") if engine != null else null
	if reading is WgDataService:
		(reading as WgDataService).stop()
	var importer := _StudioData.new(args[0])
	print("%d species, %d types written" % [importer.write_species(), importer.write_types()])
	print(
		(
			"%d moves, %d abilities, %d natures written"
			% [importer.write_moves(), importer.write_abilities(), importer.write_natures()]
		)
	)
	print(
		(
			"%d items, %d zones, %d wild groups written"
			% [importer.write_items(), importer.write_zones(), importer.write_encounters()]
		)
	)
	print("%d ribbons written" % importer.write_ribbons())
	print("%d world maps written" % importer.write_world_maps())
	print("%d trainers written" % importer.write_trainers())
	print("%d quests written" % importer.write_quests())
	var boxes := importer.write_boxes_config()
	if not boxes.is_empty():
		print("the boxes' names: %s" % boxes)
	var translations := importer.write_translations()
	if not translations.is_empty():
		print(
			(
				"their words: %s; list its translations in Project Settings > Localization"
				% translations
			)
		)
	var dolls := importer.write_battle_pictures()
	if not dolls.is_empty():
		print("the doll's pictures (Substitute): %s" % dolls)
	var lures := importer.write_safari_pictures()
	if not lures.is_empty():
		print("the Safari's Bait and Mud: %s" % lures)
	print("%d pictures, cries and icons copied; Godot imports them and the words" % importer.copied)
	var audio := importer.write_audio_config()
	var title := _StudioTitle.write_title(
		args[0], _Paths.new(false).root(&"config"), importer.problems, importer.extras
	)
	print("the title and the credits, their pictures and musics: %d files written" % title.size())
	var animations := _StudioAnimations.new(args[0])
	print("%d sheets and sounds of the moves' animations copied" % animations.write_media().size())
	var tables := _StudioAnimationTables.new(args[0])
	print(
		(
			"%d sheets, pictures and sounds of the other animations copied"
			% tables.write_media().size()
		)
	)
	var output: Array = []
	OS.execute(
		OS.get_executable_path(),
		["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"],
		output,
		true
	)
	var config := importer.write_config()
	if not config.is_empty():
		print("the highest level: %s" % config)
	var party := importer.write_party_config()
	if not party.is_empty():
		print("the party screen's: %s" % party)
	if not audio.is_empty():
		print("the sound design: %s" % audio)
	var bag := importer.write_bag_config()
	if not bag.is_empty():
		print("the bag's: %s" % bag)
	var summary := importer.write_summary_config()
	if not summary.is_empty():
		print("the summary's pages: %s" % summary)
	var display := importer.write_display_config()
	if not display.is_empty():
		print("the display's vsync, mouse and pointer: %s" % display)
	var daytime := importer.write_daytime_config()
	if not daytime.is_empty():
		print("the moments' switches: %s" % daytime)
	var weather := importer.write_weather_config()
	if not weather.is_empty():
		print("the weather on every map: %s" % weather)
	print("%d moves' animations written" % animations.write_animations())
	print("%d statuses', stats' and weathers' animations written" % tables.write_animations())
	var table := animations.write_config(tables.rows(), importer.extras.config("battle_animations"))
	if not table.is_empty():
		print("the moves' animations: %s" % table)
	importer.problems.append_array(animations.problems)
	importer.problems.append_array(tables.problems)
	for problem in importer.problems:
		printerr(problem)
	quit(0 if importer.problems.is_empty() else 1)
