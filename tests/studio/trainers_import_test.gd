extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Bytes := preload("res://tests/support/sound_bytes.gd")
const StudioData := preload("res://addons/wildgrass/studio/studio_data.gd")
const StudioTrainers := preload("res://addons/wildgrass/studio/studio_trainers.gd")
const StudioBattleWords := preload("res://addons/wildgrass/studio/studio_battle_words.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

var _world: World
var _importer: StudioData
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	_importer = StudioData.new(_world.sandbox.root + "Data")
	_importer.texts_file = _world.sandbox.root + "locale/data.csv"
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/graphics/")
	_world.sandbox.set_setting("wildgrass/paths/audio", _world.sandbox.root + "game/audio/")


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func _texts(file: int, lines: Dictionary) -> void:
	var rows := PackedStringArray(["en,fr"])
	for at in (lines.keys().max() as int) + 1:
		rows.append(lines.get(at, "[~ 0],[~ 0]"))
	_world.sandbox.write("Data/Text/Dialogs/%d.csv" % file, "\n".join(rows) + "\n")


func _trainer(number: int, fields := {}) -> void:
	var data := {
		"klass": "TrainerBattleSetup",
		"id": number,
		"dbSymbol": "trainer_%d" % number,
		"vsType": 1,
		"isCouple": false,
		"baseMoney": 30,
		"bagEntries": [],
		"battleId": 0,
		"ai": 1,
		"party": [],
		"resources":
		{
			"sprite": "",
			"artworkFull": "",
			"artworkSmall": "",
			"character": "",
			"musics": {"encounter": "", "victory": "", "defeat": "", "bgm": ""}
		},
		"additionalDialogs": [],
		"classSymbol": "scout"
	}
	data.merge(fields, true)
	_world.sandbox.write_json("Data/Studio/trainers/trainer_%d.json" % number, data)


## The pictures trainer `number`'s file names, by field: Godot reads them
## once it imported them, which a test does not.
func _pictures(number: int) -> Dictionary:
	var text := FileAccess.get_file_as_string(
		_world.sandbox.root + "trainers/trainer_%d.tres" % number
	)
	var paths := {}
	for found in RegEx.create_from_string('path="([^"]+)" id="([^"]+)"').search_all(text):
		paths[found.get_string(2)] = found.get_string(1)
	var fields := {}
	for found in RegEx.create_from_string('\n([a-z_]+) = ExtResource[(]"([^"]+)"[)]').search_all(
		text
	):
		if paths.has(found.get_string(2)) and found.get_string(1) != "script":
			fields[found.get_string(1)] = paths[found.get_string(2)]
	return fields


func _scout() -> void:
	_world.sandbox.write_json(
		"Data/Studio/trainerClasses/scout.json",
		{"klass": "TrainerClass", "id": 10, "dbSymbol": "scout"}
	)


func test_a_trainer_becomes_the_game_s_its_texts_keyed_its_class_once() -> void:
	_scout()
	_trainer(10, {"baseMoney": 30, "ai": 3, "bagEntries": [{"dbSymbol": "full_heal", "amount": 2}]})
	_trainer(13, {"baseMoney": 10})
	_texts(100062, {10: "Gary,Gary", 13: "John,Jean"})
	_texts(100078, {10: "Scout,Scout"})
	_texts(100048, {10: "Ouch!,Aïe !", 13: "Punished!,Puni !"})
	_texts(100047, {10: "I beat you!,Je t'ai battu !"})
	assert_int(_importer.write_trainers()).is_equal(2)
	var gary := load(_world.sandbox.root + "trainers/trainer_10.tres") as WgTrainer
	(
		assert_array(
			[
				gary.id,
				gary.title,
				gary.name,
				gary.won_text,
				gary.lost_text,
				gary.money,
				gary.ai,
				gary.bag,
				gary.double
			]
		)
		. is_equal(
			[
				&"trainer_10",
				"trainer_class.scout.name",
				"trainer.trainer_10.name",
				"trainer.trainer_10.won_text",
				"trainer.trainer_10.lost_text",
				30,
				3,
				{&"full_heal": 2},
				false
			]
		)
	)
	(
		assert_bool(gary.has_meta(StudioTrainers.FILES) or gary.has_meta(StudioTrainers.CLASS))
		. is_false()
	)
	# A line saying nothing: no text.
	var john := load(_world.sandbox.root + "trainers/trainer_13.tres") as WgTrainer
	assert_array([john.title, john.lost_text]).is_equal(["trainer_class.scout.name", ""])
	_importer.write_translations()
	var words := FileAccess.get_file_as_string(_world.sandbox.root + "locale/data.csv")
	assert_str(words).contains("trainer_class.scout.name,Scout,Scout")
	assert_str(words).contains("trainer.trainer_13.name,John,Jean")
	assert_str(words).contains("trainer.trainer_10.won_text,Ouch!,Aïe !")
	assert_str(words).contains("trainer.trainer_10.lost_text,I beat you!,Je t'ai battu !")
	assert_array(_importer.problems).is_empty()


func test_its_party_as_studio_s_levels_shininess_and_extra_settings() -> void:
	_scout()
	var extras := [
		{"type": "evs", "value": {"hp": 0, "atk": 50, "dfe": 0, "spd": 50, "ats": 0, "dfs": 4}},
		{"type": "ivs", "value": {"hp": 15, "atk": 15, "dfe": 15, "spd": 15, "ats": 15, "dfs": 15}},
		{"type": "itemHeld", "value": "life_orb"},
		{"type": "loyalty", "value": 150},
		{"type": "moves", "value": ["psychic", "__undef__", "psycho_cut", "__undef__"]},
		{"type": "originalTrainerName", "value": "Jeanne"},
		{"type": "originalTrainerId", "value": 7},
		{"type": "ability", "value": "steadfast"},
		{"type": "nature", "value": "quirky"},
		{"type": "gender", "value": 1},
		{"type": "givenName", "value": "Blade"},
		{"type": "caughtWith", "value": "ultra_ball"},
		{"type": "rareness", "value": 3},
		{"type": "conditions", "value": {"coolness": 1}},
	]
	var party := [
		{
			"specie": "gallade",
			"form": 0,
			"shinySetup": {"kind": "automatic", "rate": -1},
			"levelSetup": {"kind": "fixed", "level": 33},
			"randomEncounterChance": 1,
			"expandPokemonSetup": extras
		},
		{
			"specie": "beedrill",
			"form": 1,
			"shinySetup": {"kind": "rate", "rate": 0},
			"levelSetup": {"kind": "minmax", "level": {"minimumLevel": 30, "maximumLevel": 32}},
			"randomEncounterChance": 1,
			"expandPokemonSetup":
			[{"type": "moves", "value": ["__undef__", "__undef__", "__undef__", "__undef__"]}]
		},
		{
			"specie": "whirlipede",
			"form": 0,
			"shinySetup": {"kind": "rate", "rate": 0.25},
			"levelSetup": {"kind": "fixed", "level": 29},
			"randomEncounterChance": 1,
			"expandPokemonSetup": [{"type": "moves", "value": ["__remove__", "poison_sting"]}]
		},
	]
	_trainer(1, {"party": party, "vsType": 2})
	_importer.write_trainers()
	var trainer := load(_world.sandbox.root + "trainers/trainer_1.tres") as WgTrainer
	assert_bool(trainer.double).is_true()
	assert_bool(trainer.party[0]["moves"][0] is StringName).is_true()
	(
		assert_array(trainer.party)
		. is_equal(
			[
				{
					"species": &"gallade",
					"form": 0,
					"level": 33,
					"evs":
					{
						&"hp": 0,
						&"attack": 50,
						&"defense": 0,
						&"speed": 50,
						&"special_attack": 0,
						&"special_defense": 4
					},
					"ivs":
					{
						&"hp": 15,
						&"attack": 15,
						&"defense": 15,
						&"speed": 15,
						&"special_attack": 15,
						&"special_defense": 15
					},
					"held_item": &"life_orb",
					"friendship": 150,
					"moves": [&"psychic", null, &"psycho_cut", null],
					"trainer_name": "Jeanne",
					"trainer_id": 7,
					"ability": &"steadfast",
					"nature": &"quirky",
					"gender": 1,
					"nickname": "Blade",
					"ball": &"ultra_ball",
				},
				{
					"species": &"beedrill",
					"form": 1,
					"min_level": 30,
					"max_level": 32,
					"shiny": false
				},
				{
					"species": &"whirlipede",
					"form": 0,
					"level": 29,
					"shiny_chance": 0.25,
					"moves": [&"", &"poison_sting"]
				},
			]
		)
	)
	# Studio's `__undef__` keeps the move learned by level, `__remove__`
	# takes its place away.
	assert_bool(trainer.party[2]["moves"][0] is StringName).is_true()


func test_its_pictures_and_musics_copied_into_the_game_as_studio_finds_them() -> void:
	_scout()
	_trainer(
		9,
		{
			"resources":
			{
				"sprite": "Dragon-tamer-02",
				"artworkFull": "027_big",
				"artworkSmall": "027_sma",
				"character": "",
				"musics":
				{
					"encounter": "Spotted - Youngster.ogg",
					"victory": "win.ogg",
					"defeat": "lose.mid",
					"bgm": "xy_trainer_battle.ogg"
				}
			}
		}
	)
	_world.sandbox.write("graphics/battlers/dragon-tamer-02.png", "sprite")
	_world.sandbox.write("graphics/battlers/027_big.png", "big")
	_world.sandbox.write("graphics/battlebacks/vs_bar/bar_hgss_dragon-tamer-02.png", "hgss")
	_world.sandbox.write("graphics/battlebacks/vs_bar/mugshot_dragon-tamer-02.png", "mugshot")
	_world.sandbox.write("audio/bgm/spotted - youngster.ogg", "eye")
	_world.sandbox.write("audio/bgm/xy_trainer_battle.ogg", "battle")
	_world.sandbox.write("audio/bgm/lose.mid", "lose")
	assert_int(_importer.write_trainers()).is_equal(1)
	var game := _world.sandbox.root + "game/graphics/"
	assert_dict(_pictures(9)).is_equal(
		{
			"picture": game + "battlers/dragon-tamer-02.png",
			"artwork_big": game + "battlers/027_big.png",
			"vs_bar": game + "battlebacks/vs_bar/bar_hgss_dragon-tamer-02.png",
			"mugshot": game + "battlebacks/vs_bar/mugshot_dragon-tamer-02.png"
		}
	)
	assert_str(FileAccess.get_file_as_string(game + "battlers/027_big.png")).is_equal("big")
	# Studio's musics by their files' names, in the game's music folder; one
	# with no file left out.
	var text := FileAccess.get_file_as_string(_world.sandbox.root + "trainers/trainer_9.tres")
	var trainer := WgTrainer.new()
	for field: String in ["music", "eye_music"]:
		var found := RegEx.create_from_string(field + ' = &"([^"]+)"').search(text)
		trainer.set(field, StringName(found.get_string(1)) if found != null else &"")
	(
		assert_array([trainer.music, trainer.won_music, trainer.lost_music, trainer.eye_music])
		. is_equal([&"xy_trainer_battle.ogg", &"", &"", &"spotted - youngster.ogg"])
	)
	var music := _world.sandbox.root + "game/audio/music/"
	assert_str(FileAccess.get_file_as_string(music + "xy_trainer_battle.ogg")).is_equal("battle")
	assert_array(_importer.problems).contains_exactly_in_any_order(
		[
			"music win.ogg: no file Godot plays, left out",
			"music lose.mid: no file Godot plays, left out"
		]
	)


func test_a_music_holding_an_mp3_named_ogg_is_copied_and_named_mp3() -> void:
	_scout()
	_trainer(
		9,
		{
			"resources":
			{
				"sprite": "",
				"musics": {"encounter": "", "victory": "", "defeat": "", "bgm": "mining.ogg"}
			}
		}
	)
	Bytes.write(_world.sandbox.root + "audio/bgm/mining.ogg", Bytes.mp3())
	assert_int(_importer.write_trainers()).is_equal(1)
	var text := FileAccess.get_file_as_string(_world.sandbox.root + "trainers/trainer_9.tres")
	assert_str(text).contains('music = &"mining.mp3"')
	var music := _world.sandbox.root + "game/audio/music/"
	(
		assert_array(
			[
				FileAccess.file_exists(music + "mining.mp3"),
				FileAccess.file_exists(music + "mining.ogg")
			]
		)
		. is_equal([true, false])
	)


func test_its_bar_of_the_fourth_games_first_and_none_with_no_picture() -> void:
	_scout()
	_trainer(2, {"resources": {"sprite": "dp_27", "musics": {}}})
	_trainer(3, {"resources": {"sprite": "", "artworkFull": "027_big"}})
	_world.sandbox.write("graphics/battlers/dp_27.png", "sprite")
	_world.sandbox.write("graphics/battlebacks/vs_bar/bar_dpp_dp_27.png", "dpp")
	_world.sandbox.write("graphics/battlebacks/vs_bar/bar_hgss_dp_27.png", "hgss")
	_world.sandbox.write("graphics/battlebacks/vs_bar/bar_dpp_.png", "nobody")
	assert_int(_importer.write_trainers()).is_equal(2)
	var bars := _pictures(2)
	assert_str(bars["vs_bar"]).ends_with("vs_bar/bar_dpp_dp_27.png")
	assert_bool(bars.has("mugshot")).is_false()
	assert_dict(_pictures(3)).is_empty()


func test_a_file_not_a_trainer_and_a_number_not_its_symbol_s_are_problems() -> void:
	_scout()
	_world.sandbox.write_json(
		"Data/Studio/trainers/trainer_4.json", {"klass": "TrainerBattleSetup", "id": 4}
	)
	_world.sandbox.write_json(
		"Data/Studio/trainers/trainer_5.json",
		{"klass": "TrainerBattleSetup", "id": 6, "dbSymbol": "trainer_5", "classSymbol": "nobody"}
	)
	assert_int(_importer.write_trainers()).is_equal(1)
	(
		assert_array(_importer.problems)
		. contains_exactly_in_any_order(
			[
				"trainer_4.json: not a Studio trainer",
				"trainer trainer_5: its scripts' number 6 finds trainer_6",
				"trainer class nobody: none in Studio's classes",
			]
		)
	)
	var five := load(_world.sandbox.root + "trainers/trainer_5.tres") as WgTrainer
	assert_str(five.title).is_equal("nobody")


func test_its_battle_id_gives_its_battles_the_game_s_script_once_translated() -> void:
	_scout()
	var folder := _world.sandbox.root + "battle_scripts"
	_world.sandbox.set_setting(StudioBattleWords.BATTLE_SCRIPTS_SETTING, folder)
	_world.sandbox.write("battle_scripts/00003.gd", "extends WgBattleScript\n")
	_trainer(10, {"battleId": 3})
	_trainer(11, {"battleId": 4})
	_trainer(12, {"battleId": 4})
	_trainer(13)
	assert_int(_importer.write_trainers()).is_equal(4)
	var ten := load(_world.sandbox.root + "trainers/trainer_10.tres") as WgTrainer
	assert_str(ten.battle_script.resource_path).is_equal(folder.path_join("00003.gd"))
	for number: int in [11, 12, 13]:
		var trainer := load(_world.sandbox.root + "trainers/trainer_%d.tres" % number) as WgTrainer
		assert_object(trainer.battle_script).is_null()
	# Studio's script 4 not translated yet: said once, whoever names it.
	assert_array(_importer.problems).contains_exactly(
		[
			(
				"battle script %s is not translated yet: its trainers fight without"
				% folder.path_join("00004.gd")
			)
		]
	)


func test_a_studio_project_read_in_place_gives_its_trainers_their_files_read_there() -> void:
	_scout()
	_trainer(
		13,
		{
			"party":
			[
				{
					"specie": "raticate",
					"form": 0,
					"shinySetup": {"kind": "automatic", "rate": -1},
					"levelSetup": {"kind": "fixed", "level": 29},
					"randomEncounterChance": 1,
					"expandPokemonSetup": []
				}
			],
			"resources":
			{
				"sprite": "dp_07",
				"artworkFull": "",
				"artworkSmall": "",
				"character": "",
				"musics": {"encounter": "", "victory": "", "defeat": "", "bgm": "battle.ogg"}
			}
		}
	)
	var picture := Image.create(2, 3, false, Image.FORMAT_RGBA8)
	# In place, the game's graphics are Studio's.
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "game/graphics/battlers")
	picture.save_png(_world.sandbox.root + "game/graphics/battlers/dp_07.png")
	_world.sandbox.write("audio/bgm/battle.ogg", "battle")
	_studio = StudioProject.install(_world)
	var john := _world.battles.trainers.find(&"trainer_13")
	assert_array([john.name, john.title, john.party.size(), john.music]).is_equal(
		["{text:100062:13}", "{text:100078:10}", 1, &"battle.ogg"]
	)
	assert_object(john.picture).is_not_null()
	assert_int(john.picture.get_height()).is_equal(3)
	assert_bool(john.has_meta(StudioTrainers.FILES)).is_false()
	assert_array(_world.battles.trainers.ids()).contains([&"trainer_13"])


func test_a_trainer_of_kind_three_fights_three_at_a_time_one_of_two_two() -> void:
	_trainer(1, {"vsType": 3})
	_trainer(2, {"vsType": 2})
	_importer.write_trainers()
	var three := load(_world.sandbox.root + "trainers/trainer_1.tres") as WgTrainer
	var two := load(_world.sandbox.root + "trainers/trainer_2.tres") as WgTrainer
	assert_array([three.triple, three.double, two.triple, two.double]).is_equal(
		[true, false, false, true]
	)
