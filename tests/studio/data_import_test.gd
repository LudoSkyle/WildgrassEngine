extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Generation := preload("res://tests/support/generation.gd")
const StudioData := preload("res://addons/wildgrass/studio/studio_data.gd")
const StudioQuests := preload("res://addons/wildgrass/studio/studio_quests.gd")
const StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")

var _world: World
var _importer: StudioData


func before_test() -> void:
	_world = World.new(self)
	_importer = StudioData.new(_world.sandbox.root + "Data")
	_importer.texts_file = _world.sandbox.root + "locale/data.csv"


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _texts(file: int, lines: Dictionary) -> void:
	var rows := PackedStringArray(["en,fr"])
	for at in (lines.keys().max() as int) + 1:
		rows.append(lines.get(at, "[~ 0],[~ 0]"))
	_world.sandbox.write("Data/Text/Dialogs/%d.csv" % file, "\n".join(rows) + "\n")


func test_moves_become_the_game_s_resources_their_texts_keys() -> void:
	_world.sandbox.write_json(
		"Data/Studio/moves/pound.json",
		{
			"klass": "Move",
			"id": 1,
			"dbSymbol": "pound",
			"type": "normal",
			"power": 40,
			"category": "physical",
			"isDirect": true
		}
	)
	_texts(100006, {1: "Pound,Écras'Face"})
	_texts(100007, {1: '"Pounds, hard.",Écrase.'})
	assert_int(_importer.write_moves()).is_equal(1)
	var pound := load(_world.sandbox.root + "moves/pound.tres") as WgMove
	assert_array([pound.id, pound.number, pound.power, pound.type]).is_equal(
		[&"pound", 1, 40, &"normal"]
	)
	assert_array(pound.flags).is_equal([&"contact"])
	assert_array([pound.name, pound.description, pound.contest_description]).is_equal(
		["move.pound.name", "move.pound.description", ""]
	)
	assert_str(_importer.write_translations()).is_equal(_world.sandbox.root + "locale/data.csv")
	var written := FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv").split(
		"\n"
	)
	assert_array(Array(written.slice(0, 3))).is_equal(
		[
			"keys,en,fr",
			'move.pound.description,"Pounds, hard.",Écrase.',
			"move.pound.name,Pound,Écras'Face"
		]
	)
	assert_array(_importer.problems).is_empty()


func test_abilities_and_natures_and_their_texts() -> void:
	_world.sandbox.write_json(
		"Data/Studio/abilities/levitate.json",
		{"klass": "Ability", "id": 26, "dbSymbol": "levitate", "textId": 2}
	)
	_world.sandbox.write_json(
		"Data/Studio/natures/adamant.json",
		{
			"klass": "Nature",
			"id": 1,
			"dbSymbol": "adamant",
			"stats": {"atk": 110, "ats": 90},
			"flavors": {"liked": "spicy", "disliked": "dry"}
		}
	)
	_texts(100004, {2: "Levitate,Lévitation"})
	_texts(100005, {2: "Floats.,Flotte."})
	_texts(100008, {1: "Adamant,Rigide"})
	assert_int(_importer.write_abilities()).is_equal(1)
	assert_int(_importer.write_natures()).is_equal(1)
	var levitate := load(_world.sandbox.root + "abilities/levitate.tres") as WgAbility
	assert_array([levitate.number, levitate.name, levitate.description]).is_equal(
		[26, "ability.levitate.name", "ability.levitate.description"]
	)
	var adamant := load(_world.sandbox.root + "natures/adamant.tres") as WgNature
	(
		assert_array(
			[
				adamant.name,
				adamant.factor(&"attack"),
				adamant.factor(&"special_attack"),
				adamant.liked_flavor
			]
		)
		. is_equal(["nature.adamant.name", 110, 90, &"spicy"])
	)
	_importer.write_translations()
	assert_str(FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv")).contains(
		"nature.adamant.name,Adamant,Rigide"
	)


func test_the_game_reads_them_with_no_studio_file() -> void:
	_world.sandbox.write_json(
		"Data/Studio/moves/pound.json", {"klass": "Move", "id": 1, "dbSymbol": "pound", "power": 40}
	)
	_texts(100006, {1: "Pound,Écras'Face"})
	_importer.write_moves()
	DirAccess.remove_absolute(_world.sandbox.root + "Data/Studio/moves/pound.json")
	assert_int(_world.moves.find(&"pound").power).is_equal(40)
	assert_str(_world.moves.find(&"pound").name).is_equal("move.pound.name")


func test_zones_become_the_game_s_their_names_keyed() -> void:
	_world.sandbox.write_json(
		"Data/Studio/zones/zone_2.json",
		{"id": 2, "dbSymbol": "zone_2", "klass": "Zone", "maps": [20], "panelId": 7}
	)
	_world.sandbox.write_json(
		"Data/Studio/zones/zone_0.json",
		{"id": 0, "dbSymbol": "zone_0", "klass": "Zone", "maps": [2], "panelId": 0}
	)
	_texts(100010, {0: "——,——", 2: "Seaside Route,Route Bordemer"})
	assert_int(_importer.write_zones()).is_equal(2)
	var route := load(_world.sandbox.root + "zones/zone_2.tres") as WgZone
	var intro := load(_world.sandbox.root + "zones/zone_0.tres") as WgZone
	(
		assert_array([route.id, route.name, route.banner, route.shows_banner, intro.shows_banner])
		. is_equal([&"zone_2", "zone.zone_2.name", &"panel_7", true, false])
	)
	# Studio's number kept, for a Pokémon caught in a zone a script numbers.
	assert_array([StudioZones.number_of(route), StudioZones.number_of(intro)]).is_equal([2, 0])
	_importer.write_translations()
	assert_str(FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv")).contains(
		"zone.zone_2.name,Seaside Route,Route Bordemer"
	)


func test_quests_become_the_game_s_their_texts_keyed_the_pokemon_asked_kept() -> void:
	(
		_world
		. sandbox
		. write_json(
			"Data/Studio/quests/quest_2.json",
			{
				"klass": "Quest",
				"id": 2,
				"dbSymbol": "quest_2",
				"objectives":
				[
					{
						"objectiveMethodName": "objective_catch_pokemon",
						"objectiveMethodArgs":
						[
							[
								{"type": "pokemon", "value": "froslass"},
								{"type": "minLevel", "value": 30}
							],
							1
						],
					}
				],
				"earnings": [{"earningMethodName": "earning_money", "earningArgs": [3000]}],
			}
		)
	)
	_texts(100045, {2: "A ghost's regrets,Les regrets d'un fantôme"})
	_texts(100046, {2: "Catch it.,Attrape-le."})
	assert_int(_importer.write_quests()).is_equal(1)
	var quest := load(_world.sandbox.root + "quests/quest_2.tres") as WgQuest
	(
		assert_array(
			[
				StudioQuests.number_of(quest),
				quest.name,
				quest.description,
				quest.objectives[0].target,
				quest.objectives[0].conditions,
				quest.earnings[0].args
			]
		)
		. is_equal(
			[
				2,
				"quest.quest_2.name",
				"quest.quest_2.description",
				"froslass",
				{"min_level": 30},
				[3000.0]
			]
		)
	)
	_importer.write_translations()
	var written := FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv")
	assert_str(written).contains("quest.quest_2.name,A ghost's regrets,Les regrets d'un fantôme")
	assert_str(written).contains("quest.quest_2.description,Catch it.,Attrape-le.")


func test_wild_groups_become_the_game_s_encounter_tables() -> void:
	_world.sandbox.write_json(
		"Data/Studio/groups/group_2.json",
		{
			"klass": "Group",
			"id": 2,
			"dbSymbol": "group_2",
			"systemTag": "TallGrass",
			"terrainTag": 0,
			"tool": null,
			"customConditions": [],
			"stepsAverage": 0,
			"vsType": "double",
			"encounters":
			[
				{
					"specie": "scyther",
					"form": 0,
					"shinySetup": {"kind": "automatic", "rate": -1},
					"levelSetup":
					{"kind": "minmax", "level": {"minimumLevel": 24, "maximumLevel": 27}},
					"randomEncounterChance": 1
				}
			]
		}
	)
	assert_int(_importer.write_encounters()).is_equal(1)
	var table := load(_world.sandbox.root + "encounters/group_2.tres") as WgEncounterTable
	assert_array([table.id, table.terrain, table.count, table.pokemon]).is_equal(
		[
			&"group_2",
			&"tall_grass",
			2,
			[
				{
					"species": &"scyther",
					"form": 0,
					"min_level": 24,
					"max_level": 27,
					"weight": 1.0,
					"shiny_rate": 0
				}
			]
		]
	)


func test_the_moments_switches_as_the_reference_s_unless_the_game_has_its_own() -> void:
	assert_str(_importer.write_daytime_config()).is_equal(
		_world.sandbox.root + "config/daytime.json"
	)
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/daytime.json")
	)
	assert_array(written["moment_flags"]["dusk"]).is_equal(["switch_14"])
	assert_str(written["on_flag"]).is_equal("switch_10")
	assert_str(written["tone_set"]).is_equal("default")
	assert_array((written["tone_sets"] as Dictionary).keys()).has_size(6)
	assert_that(written["moment_values"]["dawn"]).is_equal({"variable_17": 2.0})
	assert_str(_importer.write_daytime_config()).is_empty()


func test_the_party_screen_s_config_unless_the_game_has_its_own() -> void:
	# Its evolutions as Studio's settings say (feature 29).
	_world.sandbox.write_json(
		"Data/configs/settings_config.json", {"isAlwaysUseForm0ForEvolution": true}
	)
	assert_str(_importer.write_party_config()).is_equal(_world.sandbox.root + "config/party.json")
	(
		assert_that(
			JSON.parse_string(
				FileAccess.get_file_as_string(_world.sandbox.root + "config/party.json")
			)
		)
		. is_equal(
			{
				"chosen_value": "variable_43",
				"hold_pockets": ["items", "balls", "medicine", "berries"],
				"evolution_checks": "res://addons/wildgrass/studio/studio_evolution_checks.gd",
				"evolutions_of": "zero",
				"stored_flag": "switch_9",
				"poison_faint_flag": "switch_77"
			}
		)
	)
	# The game's own kept; what it lacks added (feature 33), then nothing.
	_world.sandbox.write_json("config/party.json", {"size": 3})
	assert_str(_importer.write_party_config()).is_equal(_world.sandbox.root + "config/party.json")
	(
		assert_that(
			JSON.parse_string(
				FileAccess.get_file_as_string(_world.sandbox.root + "config/party.json")
			)
		)
		. is_equal({"size": 3.0, "stored_flag": "switch_9", "poison_faint_flag": "switch_77"})
	)
	assert_str(_importer.write_party_config()).is_empty()


func test_the_highest_level_unless_the_game_has_its_own() -> void:
	_world.sandbox.write_json("Data/configs/settings_config.json", {"pokemonMaxLevel": 120})
	assert_str(_importer.write_config()).is_equal(_world.sandbox.root + "config/pokemon.json")
	(
		assert_that(
			JSON.parse_string(
				FileAccess.get_file_as_string(_world.sandbox.root + "config/pokemon.json")
			)
		)
		. is_equal({"max_level": 120.0})
	)
	_world.sandbox.write_json("Data/configs/settings_config.json", {"pokemonMaxLevel": 90})
	assert_str(_importer.write_config()).is_empty()
	(
		assert_that(
			JSON.parse_string(
				FileAccess.get_file_as_string(_world.sandbox.root + "config/pokemon.json")
			)
		)
		. is_equal({"max_level": 120.0})
	)


func test_the_effort_limits_go_with_the_highest_level() -> void:
	_world.sandbox.write_json("Data/configs/settings_config.json", {"pokemonMaxLevel": 100})
	_world.sandbox.write_json("Data/configs/stats.json", {"max_total_ev": 300, "max_stat_ev": 100})
	_importer.write_config()
	(
		assert_that(
			JSON.parse_string(
				FileAccess.get_file_as_string(_world.sandbox.root + "config/pokemon.json")
			)
		)
		. is_equal({"max_level": 100.0, "max_ev": 100.0, "max_ev_total": 300.0})
	)


func test_the_bag_s_config_as_studio_s_bag_unless_the_game_has_its_own() -> void:
	_world.sandbox.write_json("Data/configs/settings_config.json", {"maxBagItemCount": 999})
	assert_str(_importer.write_bag_config()).is_equal(_world.sandbox.root + "config/bag.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/bag.json")
	)
	(
		assert_array(
			(written["pockets"] as Array).map(
				func(pocket: Dictionary) -> String: return pocket["id"]
			)
		)
		. is_equal(["items", "balls", "medicine", "tms", "key_items", "berries", "favourites"])
	)
	var numbered := (written["pockets"] as Array).map(
		func(pocket: Dictionary) -> bool: return pocket.get("numbered", false)
	)
	assert_array(numbered).is_equal([false, false, false, true, false, true, false])
	assert_dict(written["pockets"][4]).is_equal(
		{"id": "key_items", "name": "wg.pocket.key_items", "reveal": true}
	)
	assert_dict(written["pockets"][6]).is_equal(
		{"id": "favourites", "name": "wg.pocket.favourites", "registered": true}
	)
	assert_array([written["info"], written["max_count"], written["battle_pockets"]]).is_equal(
		["compact", 999.0, ["items", "balls", "medicine", "berries"]]
	)
	_world.sandbox.write_json("config/bag.json", {"max_count": 5, "battle_pockets": ["balls"]})
	assert_str(_importer.write_bag_config()).is_empty()
	_world.sandbox.write_json("config/bag.json", {"max_count": 5})
	assert_str(_importer.write_bag_config()).is_equal(_world.sandbox.root + "config/bag.json")
	(
		assert_that(
			JSON.parse_string(
				FileAccess.get_file_as_string(_world.sandbox.root + "config/bag.json")
			)
		)
		. is_equal({"max_count": 5.0, "battle_pockets": ["items", "balls", "medicine", "berries"]})
	)
	# Its whole numbers written back whole.
	assert_str(FileAccess.get_file_as_string(_world.sandbox.root + "config/bag.json")).contains(
		'"max_count": 5\n'
	)


func test_the_boxes_names_keyed_with_their_words_and_the_current_box_s_variable() -> void:
	_world.sandbox.write(
		"Data/Text/Dialogs/100016.csv",
		(
			"en,fr\n"
			+ "".join(
				range(15).map(
					func(at: int) -> String: return "Box %d,Boîte %d\n" % [at + 1, at + 1]
				)
			)
		)
	)
	assert_str(_importer.write_boxes_config()).is_equal(_world.sandbox.root + "config/boxes.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/boxes.json")
	)
	(
		assert_array(
			[
				written["current_value"],
				(written["names"] as Array).size(),
				written["names"][0],
				written["names"][14]
			]
		)
		. is_equal(["variable_4", 15, "box.1.name", "box.15.name"])
	)
	assert_str(_importer.write_boxes_config()).is_empty()


func test_the_doll_s_pictures_copied_into_the_game_named_in_its_battle_config() -> void:
	assert_str(_importer.write_battle_pictures()).is_empty()
	_world.sandbox.write("graphics/pokedex/pokefront/substitute.png", "front")
	_world.sandbox.write("graphics/pokedex/pokeback/substitute.png", "back")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/graphics/")
	_world.sandbox.write_json("config/battle.json", {"no_escape_flag": "switch_41"})
	var path := _importer.write_battle_pictures()
	assert_str(path).is_equal(_world.sandbox.root + "config/battle.json")
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var game := _world.sandbox.root + "game/graphics/pokedex/"
	(
		assert_dict(written)
		. is_equal(
			{
				"no_escape_flag": "switch_41",
				"substitute_front": game + "pokefront/substitute.png",
				"substitute_back": game + "pokeback/substitute.png",
			}
		)
	)
	assert_str(FileAccess.get_file_as_string(game + "pokeback/substitute.png")).is_equal("back")
	# The game's own kept.
	assert_str(_importer.write_battle_pictures()).is_empty()


func test_the_safari_s_bait_and_mud_copied_into_the_game_named_in_its_safari_config() -> void:
	assert_str(_importer.write_safari_pictures()).is_empty()
	_world.sandbox.write("graphics/ball/ball_s1.png", "bait")
	_world.sandbox.write("graphics/ball/ball_s2.png", "mud")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/graphics/")
	var path := _importer.write_safari_pictures()
	assert_str(path).is_equal(_world.sandbox.root + "config/safari.json")
	var game := _world.sandbox.root + "game/graphics/ball/"
	assert_dict(JSON.parse_string(FileAccess.get_file_as_string(path))).is_equal(
		{"bait_picture": game + "ball_s1.png", "mud_picture": game + "ball_s2.png"}
	)
	assert_str(FileAccess.get_file_as_string(game + "ball_s2.png")).is_equal("mud")


func test_the_sound_design_s_files_copied_into_the_game_unless_it_has_its_own() -> void:
	_world.sandbox.set_setting("wildgrass/paths/audio", _world.sandbox.root + "game/audio/")
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"klass": "Configs::Project::SoundDesign",
			"soundEffects":
			{
				"cursor": {"name": "audio/se/Choose.wav", "pitch": 100, "volume": 80},
				"decision": {"name": "audio/se/select", "pitch": 100, "volume": 80},
				"buzzer": {"name": "audio/se/gone.ogg", "pitch": 100, "volume": 100},
				"shop": {"name": "audio/se/tune.mid", "pitch": 100, "volume": 100},
				"statRise": {"name": "audio/se/moves/Rise.mp3", "pitch": 100, "volume": 100}
			},
			"musicEffects":
			{"receiveKeyItem": {"name": "audio/me/Key.ogg", "volume": 90, "pitch": 110}}
		}
	)
	_world.sandbox.write("audio/se/choose.wav", "choose")
	_world.sandbox.write("audio/se/select.wav", "select")
	_world.sandbox.write("audio/se/tune.mid", "tune")
	_world.sandbox.write("audio/me/key.ogg", "key")
	_world.sandbox.write("audio/se/moves/rise.mp3", "rise")
	var game := _world.sandbox.root + "game/audio/"
	assert_str(_importer.write_audio_config()).is_equal(_world.sandbox.root + "config/audio.json")
	var audio_json := FileAccess.get_file_as_string(_world.sandbox.root + "config/audio.json")
	var sounds: Dictionary = JSON.parse_string(audio_json)["sounds"]
	(
		assert_that(sounds)
		. is_equal(
			{
				"cursor": {"kind": "effect", "name": "choose.wav", "volume": 80.0, "pitch": 100.0},
				"confirm": {"kind": "effect", "name": "select.wav", "volume": 80.0, "pitch": 100.0},
				"menu": {"kind": "effect", "name": "select.wav", "volume": 80.0, "pitch": 100.0},
				"talk": {"kind": "effect", "name": "select.wav", "volume": 80.0, "pitch": 100.0},
				"key_item": {"kind": "jingle", "name": "key.ogg", "volume": 90.0, "pitch": 110.0},
				"stat_rise":
				{"kind": "effect", "name": "rise.mp3", "volume": 100.0, "pitch": 100.0},
				# The mining game's, its own file: the cursor's sound.
				"mining_tool":
				{"kind": "effect", "name": "choose.wav", "volume": 100.0, "pitch": 100.0},
			}
		)
	)
	(
		assert_array(
			[
				FileAccess.get_file_as_string(game + "effects/choose.wav"),
				FileAccess.get_file_as_string(game + "effects/select.wav"),
				FileAccess.get_file_as_string(game + "jingles/key.ogg")
			]
		)
		. is_equal(["choose", "select", "key"])
	)
	assert_bool(FileAccess.file_exists(game + "effects/tune.mid")).is_false()
	assert_array(_importer.problems.slice(0, 3)).is_equal(
		[
			"sound audio/se/gone.ogg: no file, left out",
			"sound audio/se/tune.mid: Godot does not play it, left out",
			"sound audio/se/Down: no file, left out"
		]
	)
	# A game with its own: only the roles it lacks (feature 33), its own kept.
	_world.sandbox.write("audio/se/pokemove.wav", "shake")
	_world.sandbox.write_json(
		"config/audio.json",
		{
			"fade_seconds": 2,
			"sounds":
			{
				"cursor": {"kind": "effect", "name": "mine.wav"},
				"buzzer": {"kind": "effect", "name": "no.wav"}
			}
		}
	)
	_importer.problems.clear()
	assert_str(_importer.write_audio_config()).is_equal(_world.sandbox.root + "config/audio.json")
	var kept: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/audio.json")
	)
	(
		assert_array(
			[
				kept["fade_seconds"],
				kept["sounds"]["cursor"]["name"],
				kept["sounds"]["confirm"]["name"],
				kept["sounds"]["ball_shake"]["name"]
			]
		)
		. is_equal([2.0, "mine.wav", "select.wav", "pokemove.wav"])
	)
	assert_str(FileAccess.get_file_as_string(game + "effects/pokemove.wav")).is_equal("shake")
	# Its own roles not said again.
	assert_array(_importer.problems).not_contains(["sound audio/se/gone.ogg: no file, left out"])
	assert_str(_importer.write_audio_config()).is_empty()


func test_no_sound_design_writes_no_audio_config() -> void:
	assert_str(_importer.write_audio_config()).is_empty()
	assert_bool(FileAccess.file_exists(_world.sandbox.root + "config/audio.json")).is_false()


func test_a_broken_file_is_a_problem() -> void:
	_world.sandbox.write_json(
		"Data/Studio/moves/pound.json", {"klass": "Move", "id": 1, "dbSymbol": "tackle"}
	)
	assert_int(_importer.write_moves()).is_equal(0)
	assert_array(_importer.problems).is_equal(["pound.json: not a Studio move"])


func _pichu() -> void:
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/graphics/")
	_world.sandbox.set_setting("wildgrass/paths/audio", _world.sandbox.root + "game/audio/")
	(
		_world
		. sandbox
		. write_json(
			"Data/Studio/pokemon/pichu.json",
			{
				"klass": "Specie",
				"id": 172,
				"dbSymbol": "pichu",
				"forms":
				[
					{
						"form": 0,
						"formTextId": {"name": 0, "description": 0},
						"type1": "electric",
						"type2": "__undef__",
						"baseHp": 20,
						"resources":
						{"front": "0172", "frontShiny": "0172s", "icon": "0172", "cry": "0172.ogg"}
					},
					{
						"form": 1,
						"formTextId": {"name": 3, "description": 0},
						"type1": "electric",
						"type2": "__undef__"
					},
				]
			}
		)
	)
	_world.sandbox.write("graphics/pokedex/pokefront/0172.png", "front")
	_world.sandbox.write("graphics/pokedex/pokefrontshiny/0172s.png", "shiny")
	_world.sandbox.write("audio/se/cries/0172.ogg", "cry")
	_texts(100000, {172: "Pichu,Pichu"})
	_texts(100001, {172: "Tiny Mouse,Minisouris"})
	_texts(100002, {172: "Small.,Petit."})
	_texts(100067, {3: "Spiky,Pointu"})


func test_species_become_the_game_s_their_pictures_and_cry_copied() -> void:
	_pichu()
	assert_int(_importer.write_species()).is_equal(1)
	var pichu := load(_world.sandbox.root + "pokemon/pichu.tres") as WgSpecies
	assert_array([pichu.number, pichu.name, pichu.genus, pichu.description]).is_equal(
		[172, "species.pichu.name", "species.pichu.genus", "species.pichu.description"]
	)
	var form := pichu.forms[0]
	assert_array([form.name, form.description, form.base_stats[&"hp"]]).is_equal(["", "", 20])
	var game := _world.sandbox.root + "game/"
	(
		assert_that(form.pictures)
		. is_equal(
			{
				&"front": game + "graphics/pokedex/pokefront/0172.png",
				&"front_shiny": game + "graphics/pokedex/pokefrontshiny/0172s.png",
				&"cry": game + "audio/cries/0172.ogg",
			}
		)
	)
	(
		assert_str(
			FileAccess.get_file_as_string(game + "graphics/pokedex/pokefrontshiny/0172s.png")
		)
		. is_equal("shiny")
	)
	assert_str(FileAccess.get_file_as_string(game + "audio/cries/0172.ogg")).is_equal("cry")
	assert_int(_importer.copied).is_equal(3)
	assert_str(pichu.forms[1].name).is_equal("species.pichu.form_1.name")
	_importer.write_translations()
	var words := FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv")
	for line: String in [
		"species.pichu.genus,Tiny Mouse,Minisouris", "species.pichu.form_1.name,Spiky,Pointu"
	]:
		assert_str(words).contains(line)
	assert_array(_importer.problems).is_empty()


func test_species_imported_twice_are_the_same_files_their_forms_named_by_place() -> void:
	_pichu()
	var path := _world.sandbox.root + "pokemon/pichu.tres"
	_importer.write_species()
	var first := FileAccess.get_file_as_string(path)
	# Read between the two, as a game or an earlier step may have.
	assert_object(load(path)).is_not_null()
	_importer.write_species()
	assert_str(FileAccess.get_file_as_string(path)).is_equal(first)
	assert_str(first).contains(
		'[sub_resource type="Resource" id="Resource_%08x"]' % "forms/0".hash()
	)
	assert_str(first).contains(
		'[sub_resource type="Resource" id="Resource_%08x"]' % "forms/1".hash()
	)


func test_the_index_reads_the_species_as_written_not_as_read_before() -> void:
	_pichu()
	_importer.write_species()
	# Held, so Godot keeps it as the file's.
	var read := load(_world.sandbox.root + "pokemon/pichu.tres") as WgSpecies
	assert_int(read.number).is_equal(172)
	var studio := _world.sandbox.root + "Data/Studio/pokemon/pichu.json"
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(studio))
	data["id"] = 999
	_world.sandbox.write_json("Data/Studio/pokemon/pichu.json", data)
	_importer.write_species()
	var index: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "pokemon/index.json")
	)
	assert_int(int((index as Dictionary)["pichu"])).is_equal(999)


func test_a_species_file_that_cannot_be_read_is_a_problem_left_out_of_the_index() -> void:
	_pichu()
	_world.sandbox.write("pokemon/broken.tres", "[gd_resource broken")
	_importer.write_species()
	var index: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "pokemon/index.json")
	)
	assert_array((index as Dictionary).keys()).is_equal(["pichu"])
	assert_array(_importer.problems).contains(
		["%spokemon/broken.tres: cannot be read, not in the index" % _world.sandbox.root]
	)


func test_a_file_copied_already_the_same_is_not_copied_again() -> void:
	_pichu()
	_importer.write_species()
	_importer.copied = 0
	_world.sandbox.write("audio/se/cries/0172.ogg", "another cry")
	_importer.write_species()
	assert_int(_importer.copied).is_equal(1)
	(
		assert_str(FileAccess.get_file_as_string(_world.sandbox.root + "game/audio/cries/0172.ogg"))
		. is_equal("another cry")
	)


func test_items_become_the_game_s_their_icons_copied_studio_s_number_kept() -> void:
	_world.sandbox.write_json(
		"Data/Studio/items/stardust.json",
		{
			"klass": "Item",
			"id": 90,
			"dbSymbol": "stardust",
			"icon": "090",
			"price": 3000,
			"socket": 1,
			"isLimited": true
		}
	)
	_world.sandbox.write_json(
		"Data/Studio/items/hm03.json",
		{
			"klass": "TechItem",
			"id": 422,
			"dbSymbol": "hm03",
			"icon": "422",
			"socket": 3,
			"isLimited": false,
			"move": "surf"
		}
	)
	_world.sandbox.write("graphics/icons/090.png", "icon")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/graphics/")
	_world.sandbox.write_json(
		"Data/Studio/moves/surf.json", {"klass": "Move", "id": 57, "dbSymbol": "surf"}
	)
	_texts(100012, {90: "Stardust,Poussière Étoile", 422: "HM03,CS03"})
	_texts(100006, {57: "Surf,Surf"})
	_texts(9001, {90: "Stardusts,Poussières Étoile"})
	assert_int(_importer.write_items()).is_equal(2)
	var stardust := load(_world.sandbox.root + "items/stardust.tres") as WgItem
	var game := _world.sandbox.root + "game/"
	(
		assert_array(
			[
				stardust.name,
				stardust.plural,
				stardust.pocket,
				stardust.price,
				stardust.stacks,
				stardust.data["number"],
				stardust.icon_path
			]
		)
		. is_equal(
			[
				"item.stardust.name",
				"item.stardust.plural",
				&"items",
				3000,
				true,
				90,
				game + "graphics/icons/090.png"
			]
		)
	)
	assert_str(FileAccess.get_file_as_string(game + "graphics/icons/090.png")).is_equal("icon")
	# A TM's move kept; an icon Studio has not, none.
	var hm := load(_world.sandbox.root + "items/hm03.tres") as WgItem
	assert_array([hm.kind, hm.data["move"], hm.icon_path, hm.consumed]).is_equal(
		[&"tech", "surf", "", false]
	)
	_importer.write_translations()
	var words := FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv")
	for line: String in [
		"item.stardust.name,Stardust,Poussière Étoile",
		"item.stardust.plural,Stardusts,Poussières Étoile",
		"item.hm03.name,HM03 Surf,CS03 Surf"
	]:
		assert_str(words).contains(line)


func test_a_ball_s_sheet_is_copied_into_the_game_its_path_the_game_s() -> void:
	for named: Array in [["poke_ball", 4, "ball_1"], ["lost_ball", 6, "ball_9"]]:
		_world.sandbox.write_json(
			"Data/Studio/items/%s.json" % named[0],
			{
				"klass": "BallItem",
				"id": named[1],
				"dbSymbol": named[0],
				"socket": 3,
				"spriteFilename": named[2]
			}
		)
	_world.sandbox.write("graphics/ball/ball_1.png", "sheet")
	var game := _world.sandbox.root + "game/graphics/"
	_world.sandbox.set_setting("wildgrass/paths/graphics", game)
	assert_int(_importer.write_items()).is_equal(2)
	var ball := load(_world.sandbox.root + "items/poke_ball.tres") as WgItem
	# The game's path, never Studio's project's.
	assert_str(str(ball.data["ball_sheet"])).is_equal(game + "ball/ball_1.png")
	assert_str(FileAccess.get_file_as_string(game + "ball/ball_1.png")).is_equal("sheet")
	var text := FileAccess.get_file_as_string(_world.sandbox.root + "items/poke_ball.tres")
	assert_str(text).not_contains(_world.sandbox.root + "graphics/")
	# A sheet Studio has not: none.
	var lost := load(_world.sandbox.root + "items/lost_ball.tres") as WgItem
	assert_bool(lost.data.has("ball_sheet")).is_false()


func test_a_berry_s_short_name_is_keyed_as_the_item_s_other_texts() -> void:
	_world.sandbox.write_json(
		"Data/Studio/items/oran_berry.json",
		{
			"id": 155,
			"dbSymbol": "oran_berry",
			"socket": 4,
			"klass": "ConstantHealItem",
			"hpCount": 10,
			"isBerry": true,
			"berryData": {"minYield": 2, "maxYield": 5, "growth": 16, "drainRate": 7}
		}
	)
	_texts(100012, {155: "Oran Berry,Baie Oran"})
	_texts(100040, {6: "Oran,Oran"})
	assert_int(_importer.write_items()).is_equal(1)
	var oran := load(_world.sandbox.root + "items/oran_berry.tres") as WgItem
	assert_str(str(oran.data["berry"]["tag"])).is_equal("item.oran_berry.berry_tag")
	_importer.write_translations()
	assert_str(FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv")).contains(
		"item.oran_berry.berry_tag,Oran,Oran"
	)


func test_types_and_their_names() -> void:
	_world.sandbox.write_json(
		"Data/Studio/types/fire.json",
		{
			"klass": "Type",
			"id": 2,
			"dbSymbol": "fire",
			"textId": 2,
			"color": "#ff0000",
			"damageTo": [{"defensiveType": "grass", "factor": 2}]
		}
	)
	_texts(100003, {2: "Fire,Feu"})
	assert_int(_importer.write_types()).is_equal(1)
	var fire := load(_world.sandbox.root + "types/fire.tres") as WgType
	assert_array([fire.name, fire.factor_against(&"grass")]).is_equal(["type.fire.name", 2.0])


func test_world_maps_become_the_game_s_their_names_keyed_their_pictures_copied() -> void:
	_world.sandbox.write_json("Data/Studio/zones/zone_4.json", {"id": 4, "dbSymbol": "zone_4"})
	_world.sandbox.write_json(
		"Data/Studio/worldmaps/worldmap_0.json",
		{
			"id": 0,
			"dbSymbol": "worldmap_0",
			"image": "worldmap/worldmaps/world_map",
			"grid": [[4, -1]],
			"regionName": {"csvFileId": 9, "csvTextIndex": 1}
		}
	)
	_world.sandbox.write_json(
		"Data/Studio/worldmaps/worldmap_1.json",
		{"id": 1, "dbSymbol": "worldmap_1", "image": "worldmap/worldmaps/none", "grid": [[4]]}
	)
	_texts(100009, {0: "Kanto,Kanto", 1: "the Isle of Making,L'Île du Making"})
	_world.sandbox.write("graphics/interface/worldmap/worldmaps/world_map.png", "map")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/graphics/")
	assert_int(_importer.write_world_maps()).is_equal(2)
	var island := load(_world.sandbox.root + "world_maps/worldmap_0.tres") as WgWorldMap
	var game := _world.sandbox.root + "game/graphics/interface/worldmap/worldmaps/"
	assert_array([island.id, island.name, island.width, island.grid, island.image_path]).is_equal(
		[&"worldmap_0", "world_map.worldmap_0.name", 2, [&"zone_4", &""], game + "world_map.png"]
	)
	assert_str(FileAccess.get_file_as_string(game + "world_map.png")).is_equal("map")
	# A picture Studio has not: none.
	var other := load(_world.sandbox.root + "world_maps/worldmap_1.tres") as WgWorldMap
	assert_str(other.image_path).is_empty()
	# Each keeps its number for Studio's scripts.
	assert_array([StudioZones.number_of(island), StudioZones.number_of(other)]).is_equal([0, 1])
	_importer.write_translations()
	assert_str(FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv")).contains(
		"world_map.worldmap_0.name,the Isle of Making,L'Île du Making"
	)


func test_ribbons_become_the_game_s_their_texts_keyed_an_empty_title_none() -> void:
	_texts(
		100075,
		{0: "Kalos Champion Ribbon,Ruban Maître de Kalos", 1: "Champion Ribbon,Ruban Maître"}
	)
	_texts(100076, {0: "For the Champion.,Pour le Maître.", 1: "Also.,Aussi."})
	_texts(100077, {0: "the Kalos Champion,le Maître de Kalos", 1: ","})
	_world.sandbox.write("graphics/interface/ribbons/kalos_champion_ribbon.png", "ribbon")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/graphics/")
	assert_int(_importer.write_ribbons()).is_equal(107)
	var kalos := load(_world.sandbox.root + "ribbons/kalos_champion.tres") as WgRibbon
	var game := _world.sandbox.root + "game/graphics/interface/ribbons/"
	(
		assert_array(
			[kalos.id, kalos.number, kalos.name, kalos.description, kalos.title, kalos.picture_path]
		)
		. is_equal(
			[
				&"kalos_champion",
				0,
				"ribbon.kalos_champion.name",
				"ribbon.kalos_champion.description",
				"ribbon.kalos_champion.title",
				game + "kalos_champion_ribbon.png"
			]
		)
	)
	assert_str(FileAccess.get_file_as_string(game + "kalos_champion_ribbon.png")).is_equal("ribbon")
	# A title line saying nothing: no title; a picture Studio has not: none.
	var champion := load(_world.sandbox.root + "ribbons/champion.tres") as WgRibbon
	assert_array([champion.number, champion.title, champion.picture_path]).is_equal([1, "", ""])
	var last := load(_world.sandbox.root + "ribbons/once_in_a_lifetime.tres") as WgRibbon
	assert_int(last.number).is_equal(106)
	_importer.write_translations()
	var words := FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv")
	for line: String in [
		"ribbon.kalos_champion.name,Kalos Champion Ribbon,Ruban Maître de Kalos",
		"ribbon.kalos_champion.title,the Kalos Champion,le Maître de Kalos",
		"ribbon.champion.description,Also.,Aussi."
	]:
		assert_str(words).contains(line)
	assert_str(words).not_contains("ribbon.champion.title")


func test_the_weather_drawn_on_every_map_as_studio_s_unless_the_game_says_otherwise() -> void:
	var path := _world.sandbox.root + "config/weather.json"
	assert_str(_importer.write_weather_config()).is_equal(path)
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	(
		assert_array([written["outside_only"], snappedf(written["zone_fade_seconds"], 0.0001)])
		. is_equal([false, snappedf(40.0 / 60.0, 0.0001)])
	)
	_world.sandbox.write_json(
		"config/weather.json", {"outside_only": true, "zone_fade_seconds": 0.0}
	)
	assert_str(_importer.write_weather_config()).is_equal(path)
	written = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert_array([written["outside_only"], written["zone_fade_seconds"]]).is_equal([true, 0.0])
	assert_array(written["weather_flags"]["snow"]).is_equal(["switch_59"])
	assert_str(_importer.write_weather_config()).is_empty()


func test_the_summary_s_config_as_studio_s_settings_unless_the_game_has_its_own() -> void:
	_world.sandbox.write_json(
		"Data/configs/settings_config.json",
		{"showContestSummaryPage": true, "showRibbonsSummaryPage": false}
	)
	_world.sandbox.write_json("Data/configs/conditions.json", {"max_condition_value": 200})
	var path := _world.sandbox.root + "config/summary.json"
	assert_str(_importer.write_summary_config()).is_equal(path)
	assert_that(JSON.parse_string(FileAccess.get_file_as_string(path))).is_equal(
		{"contest_page": true, "ribbons_page": false, "max_condition": 200.0}
	)
	assert_str(_importer.write_summary_config()).is_empty()
	# Without Studio's: no pages, the conditions' limit 255.
	assert_dict(StudioData.summary_config({}, {})).is_equal(
		{"contest_page": false, "ribbons_page": false, "max_condition": 255}
	)


func test_a_move_imported_has_the_values_of_the_game_s_generation() -> void:
	_world.sandbox.write_json(
		"Data/Studio/moves/recover.json",
		{"klass": "Move", "id": 105, "dbSymbol": "recover", "pp": 10}
	)
	Generation.follow(_world, 6)
	assert_int(_importer.write_moves()).is_equal(1)
	assert_int((load(_world.sandbox.root + "moves/recover.tres") as WgMove).pp).is_equal(10)
