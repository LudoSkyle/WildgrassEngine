extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioQuests := preload("res://addons/wildgrass/studio/studio_quests.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	(
		_world
		. sandbox
		. write_json(
			"Data/Studio/quests/quest_0.json",
			{
				"klass": "Quest",
				"id": 0,
				"dbSymbol": "quest_0",
				"isPrimary": true,
				"resolution": "default",
				"objectives":
				[
					{
						"objectiveMethodName": "objective_speak_to",
						"objectiveMethodArgs": [0, "Malo"],
						"textFormatMethodName": "text_speak_to",
						"hiddenByDefault": false
					}
				],
				"earnings":
				[
					{
						"earningMethodName": "earning_money",
						"earningArgs": [5000],
						"textFormatMethodName": "text_earn_money"
					},
					{
						"earningMethodName": "earning_item",
						"earningArgs": ["poke_ball", 10],
						"textFormatMethodName": "text_earn_item"
					},
				],
			}
		)
	)
	(
		_world
		. sandbox
		. write_json(
			"Data/Studio/quests/quest_2.json",
			{
				"klass": "Quest",
				"id": 2,
				"dbSymbol": "quest_2",
				"isPrimary": false,
				"resolution": "default",
				"objectives":
				[
					{
						"objectiveMethodName": "objective_beat_npc",
						"objectiveMethodArgs": [1, "Jules", 2],
						"textFormatMethodName": "text_beat_npc",
						"hiddenByDefault": false
					},
					{
						"objectiveMethodName": "objective_catch_pokemon",
						"objectiveMethodArgs": [[{"type": "pokemon", "value": "froslass"}], 1],
						"textFormatMethodName": "text_catch_pokemon",
						"hiddenByDefault": true
					},
					{
						"objectiveMethodName": "objective_obtain_item",
						"objectiveMethodArgs": ["potion", 3],
						"textFormatMethodName": "text_obtain_item",
						"hiddenByDefault": false
					},
					{
						"objectiveMethodName": "objective_hatch_egg",
						"objectiveMethodArgs": [null, 2],
						"textFormatMethodName": "text_hatch_egg",
						"hiddenByDefault": false
					},
					{
						"objectiveMethodName": "objective_custom",
						"objectiveMethodArgs": [0, 1],
						"textFormatMethodName": "text_custom",
						"hiddenByDefault": false
					},
				],
				"earnings": [],
			}
		)
	)
	_world.sandbox.write(
		"Data/Text/Dialogs/100045.csv",
		(
			"en,fr\nTo the Tower!,Direction la Tour !\n[~ 1],[~ 1]\nA "
			+ "ghost's regrets,Les regrets d'un fantôme\n"
		)
	)
	_world.sandbox.write(
		"Data/Text/Dialogs/100070.csv", "en,fr\nFind the key,Trouver la clé\nRing the bell,Sonner\n"
	)
	_studio = StudioProject.install(_world)


func after_test() -> void:
	_studio.uninstall()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func test_studio_quests_are_read_as_they_are() -> void:
	var first := _world.quests.quest(&"quest_0")
	assert_bool(first.primary).is_true()
	assert_str(first.objectives[0].kind).is_equal("speak_to")
	assert_str(first.objectives[0].target).is_equal("0")
	assert_int(first.objectives[0].amount).is_equal(1)
	assert_array(first.objectives[0].args).is_equal([0.0, "Malo"])
	assert_str(first.earnings[1].kind).is_equal("item")
	assert_array(first.earnings[1].args).is_equal(["poke_ball", 10.0])
	var second := _world.quests.quest(&"quest_2")
	assert_bool(second.primary).is_false()
	assert_array([StudioQuests.number_of(first), StudioQuests.number_of(second)]).is_equal([0, 2])
	assert_int(StudioQuests.number_of(WgQuest.new())).is_equal(-1)
	assert_dict(second.objectives[1].conditions).is_empty()
	var read: Array[String] = []
	for objective in second.objectives:
		read.append(
			(
				"%s %s x%d%s"
				% [
					objective.kind,
					objective.target,
					objective.amount,
					" hidden" if objective.hidden else ""
				]
			)
		)
	assert_array(read).is_equal(
		[
			"beat_npc 1 x2",
			"catch_pokemon froslass x1 hidden",
			"obtain_item potion x3",
			"hatch_egg  x2",
			"custom 0 x1"
		]
	)


func test_a_studio_quest_name_follows_the_language() -> void:
	var second := _world.quests.quest(&"quest_2")
	_world.texts.language = "fr"
	assert_str(_world.texts.format(second.name)).is_equal("Les regrets d'un fantôme")
	_world.texts.language = "en"
	assert_str(_world.texts.format(second.name)).is_equal("A ghost's regrets")


func test_the_debug_tools_list_studio_s_quests() -> void:
	var labels: Array = _world.debug_tools.quest_lines().map(
		func(line: Dictionary) -> String: return line["label"]
	)
	assert_array(labels).contains(["A ghost's regrets"])


func test_a_studio_quest_plays_like_any_other() -> void:
	var given: Array[String] = []
	_world.quests.add_earning(
		&"money", func(amount: float) -> void: given.append("money %d" % amount)
	)
	_world.quests.add_earning(
		&"item", func(item: String, count: float) -> void: given.append("%s x%d" % [item, count])
	)
	assert_bool(_world.quests.start(&"quest_0")).is_true()
	_world.quests.complete(&"quest_0", 0)
	_world.quests.claim(&"quest_0")
	assert_array(given).is_equal(["money 5000", "poke_ball x10"])


func test_a_quest_the_game_registers_wins_and_bad_files_are_logged() -> void:
	var own := WgQuest.new()
	own.id = &"quest_0"
	own.name = "My own"
	_world.quests.register(own)
	_world.sandbox.write("Data/Studio/quests/broken.json", "{ not json")
	_world.sandbox.write_json(
		"Data/Studio/quests/odd.json",
		{
			"klass": "Quest",
			"id": 9,
			"dbSymbol": "odd",
			"objectives":
			[{"objectiveMethodName": "objective_dance", "objectiveMethodArgs": ["salsa"]}]
		}
	)
	assert_str(_world.quests.quest(&"quest_0").name).is_equal("My own")
	assert_str(_world.quests.quest(&"odd").objectives[0].target).is_equal("salsa")
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"ERROR %sData/Studio/quests/broken.json: not a Studio quest" % _world.sandbox.root,
				"WARN odd: unknown objective kind 'dance'",
			]
		)
	)


func test_a_pokemon_to_catch_is_asked_as_the_reference_reads_it() -> void:
	var asked := [
		[{"type": "pokemon", "value": 478}, {"type": "type", "value": "ice"}],
		[
			{"type": "type", "value": "ice"},
			{"type": "type", "value": "ghost"},
			{"type": "nature", "value": "bold"},
			{"type": "minLevel", "value": 10},
			{"type": "maxLevel", "value": 20},
			{"type": "level", "value": 15},
			{"type": "odd", "value": 1},
			"not a condition",
		],
		{"id": "snorunt", "min_level": 3},
		"glalie",
		null,
	]
	var read: Array = []
	for one: Variant in asked:
		var objective := WgQuestObjective.new()
		objective.args = [one, 1]
		StudioQuests._ask_catch(objective)
		read.append([objective.target, objective.conditions])
	(
		assert_array(read)
		. is_equal(
			[
				["", {"number": 478, "types": ["ice"]}],
				[
					"",
					{
						"types": ["ice", "ghost"],
						"nature": "bold",
						"min_level": 10,
						"max_level": 20,
						"level": 15
					}
				],
				["snorunt", {"min_level": 3}],
				["glalie", {}],
				["", {}],
			]
		)
	)
	var empty := WgQuestObjective.new()
	StudioQuests._ask_catch(empty)
	assert_array([empty.target, empty.conditions]).is_equal(["", {}])


func test_the_banner_looks_as_the_reference_draws_it() -> void:
	var skins := _world.sandbox.root + "skins/"
	DirAccess.make_dir_recursive_absolute(skins)
	var colors := Image.create(16, 3, false, Image.FORMAT_RGBA8)
	colors.set_pixel(0, 1, Color("#f8f8f8"))
	colors.set_pixel(0, 2, Color("#606060"))
	colors.set_pixel(12, 1, Color("#e0a000"))
	colors.set_pixel(12, 2, Color("#704000"))
	colors.set_pixel(13, 1, Color("#40c040"))
	colors.set_pixel(13, 2, Color("#206020"))
	colors.save_png(skins + "_colors.png")
	var look := {
		"fonts": {"0": {"file": "PokemonDS.ttf", "size": 13}},
		"fonts_folder": "res://fonts",
		"skins_folder": skins,
		"interface_folder": "res://interface",
	}
	(
		assert_dict(StudioQuests.banner_config(look))
		. is_equal(
			{
				"background": "res://interface/quest/quest_bg.png",
				"font": "res://fonts/PokemonDS.ttf",
				"font_size": 13,
				"pixel_font": true,
				"style": "window",
				"colors": {"started": "#40c040", "finished": "#e0a000", "failed": "#e0a000"},
				"shadows": {"started": "#206020", "finished": "#704000", "failed": "#704000"},
				"name_color": "#f8f8f8",
				"name_shadow": "#606060",
			}
		)
	)
	# No palette, or one too small: no colours; no font: none.
	look["skins_folder"] = _world.sandbox.root + "none/"
	look["fonts"] = {}
	(
		assert_dict(StudioQuests.banner_config(look))
		. is_equal(
			{
				"background": "res://interface/quest/quest_bg.png",
				"font": "",
				"font_size": 0,
				"pixel_font": true,
				"style": "window",
			}
		)
	)
	Image.create(13, 3, false, Image.FORMAT_RGBA8).save_png(skins + "_colors.png")
	look["skins_folder"] = skins
	assert_bool(StudioQuests.banner_config(look).has("colors")).is_false()
	var short := Image.create(16, 2, false, Image.FORMAT_RGBA8)
	short.save_png(skins + "_colors.png")
	assert_bool(StudioQuests.banner_config(look).has("colors")).is_false()


func test_a_studio_project_gives_the_banner_its_look() -> void:
	var banner := _world.config.get_config(&"quest_banner") as WgQuestBannerConfig
	assert_str(banner.background).ends_with("quest/quest_bg.png")
	assert_bool(banner.pixel_font).is_true()


func test_the_book_names_whom_to_speak_to_or_beat_and_says_a_quest_s_own_goal_its_text() -> void:
	var goals := _world.quests.quest(&"quest_2").objectives
	assert_array([_world.quests.quest(&"quest_0").objectives[0].name, goals[0].name]).is_equal(
		["Malo", "Jules"]
	)
	assert_array([goals[2].name, goals[2].text, goals[4].name]).is_equal(["", "", ""])
	assert_str(goals[4].text).is_equal("{text:100070:1}")
	var book := _world.screens.open(&"quests", {}) as WgQuestBookScreen
	assert_array([book.goal_text(&"quest_0", 0), book.goal_text(&"quest_2", 4)]).is_equal(
		["Speak to Malo", "Ring the bell"]
	)
