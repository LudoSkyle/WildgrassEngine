extends GdUnitTestSuite

# A trainer's battle in a Studio project (feature 33, steps 7a to 7c): its
# words in Studio's lines, its class and its name, one code in French, its
# plural branches said for one trainer, the money's lines; its musics from
# Studio's sound design.

const EngineWords := preload("res://tests/support/engine_words.gd")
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


func test_a_trainer_s_words_name_its_class_and_name_said_for_one_in_french() -> void:
	var lines := {
		8:
		[
			"You are challenged by [VAR 010E(0000)] [VAR TRNAME(0001)]!",
			"[VAR 019E(0000)] veu[VAR NUMBRNCH(0000,0300)]lent se battre !"
		],
		15:
		[
			"[VAR 010E(0000)] [VAR TRNAME(0001)] sent out [VAR PKNICK(0002)]!",
			"[VAR 019E(0000)] envoie[VAR NUMBRNCH(0000,0200)]nt un [VAR PKNICK(0002)] !"
		],
		21:
		[
			(
				"[VAR 010E(0000)] [VAR TRNAME(0001)] is about to send in [VAR PKNICK(0002)]."
				+ " Will you switch your Pokémon?"
			),
			(
				"[VAR 019E(0000)] envoie[VAR NUMBRNCH(0000,0200)]nt un [VAR PKNICK(0002)]."
				+ " Voulez-vous changer de Pokémon ?"
			)
		],
		31:
		[
			"[VAR 010E(0000)] [VAR TRNAME(0001)] withdrew [VAR PKNICK(0002)]!",
			"[VAR 019E(0000)] retire[VAR NUMBRNCH(0000,0200)]nt le [VAR PKNICK(0002)]\u00a0!"
		],
		46:
		["You defeated [VAR 010E(0000)] [VAR TRNAME(0001)]!", "Vous avez battu [VAR 019E(0000)] !"],
		58:
		[
			"[VAR TRNAME(0000)] gave $[VAR NUM5(0001,002C)] to the winner...",
			"[VAR TRNAME(0000)] donne [VAR NUM5(0001,E07F)] $ au vainqueur."
		],
		60:
		[
			"[VAR TRNAME(0000)] received $[VAR NUM6(0001,002C)] for winning!",
			"[VAR TRNAME(0000)] remporte [VAR NUM6(0001,E07F)] $ !"
		],
	}
	var rows := PackedStringArray(["en,fr"])
	for line in 80:
		rows.append('"%s","%s"' % lines.get(line, ["x", "x"]))
	_world.sandbox.write("Data/Text/Dialogs/100018.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {"title": "Gamin", "name": "Farouk", "pokemon": "Rattata", "player": "Red"}
	var expected := {
		"wg.battle.trainer.challenge":
		["You are challenged by Gamin Farouk!", "Gamin Farouk veut se battre !"],
		"wg.battle.trainer.sent_out":
		["Gamin Farouk sent out Rattata!", "Gamin Farouk envoie un Rattata !"],
		"wg.battle.trainer.switch_offer":
		[
			"Gamin Farouk is about to send in Rattata. Will you switch your Pokémon?",
			"Gamin Farouk envoie un Rattata. Voulez-vous changer de Pokémon ?"
		],
		"wg.battle.trainer.withdrew":
		["Gamin Farouk withdrew Rattata!", "Gamin Farouk retire le Rattata\u00a0!"],
		"wg.battle.trainer.defeated":
		["You defeated Gamin Farouk!", "Vous avez battu Gamin Farouk !"],
		"wg.battle.trainer.paid": ["Red gave $40 to the winner...", "Red donne 40 $ au vainqueur."],
		"wg.battle.trainer.prize": ["Red received $40 for winning!", "Red remporte 40 $ !"],
	}
	values["money"] = 40
	for language: int in 2:
		_world.texts.language = ["en", "fr"][language]
		for key: String in expected:
			assert_str(_world.texts.label(key, values)).is_equal(expected[key][language])


func test_a_trainer_s_battle_and_victory_musics_are_studio_s_sound_design_s() -> void:
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"klass": "Configs::Project::SoundDesign",
			"backgroundMusic":
			{
				"baseTrainerBattle": {"name": "audio/bgm/trainer.ogg", "volume": 90, "pitch": 100},
				"baseTrainerDefeatBattle": {"name": "audio/bgm/beaten.ogg"}
			}
		}
	)
	_studio = StudioProject.install(_world)
	var sounds := _world.audio.config().sounds
	var root := _world.sandbox.root
	assert_that(sounds["trainer_battle"]).is_equal(
		{"kind": "music", "name": root + "audio/bgm/trainer.ogg", "volume": 90.0, "pitch": 100.0}
	)
	assert_str(sounds["trainer_victory"]["name"]).is_equal(root + "audio/bgm/beaten.ogg")
	assert_str(sounds["trainer_victory"]["kind"]).is_equal("music")


func test_a_trainer_s_eye_music_and_its_exclamation_are_studio_s_sound_design_s() -> void:
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"klass": "Configs::Project::SoundDesign",
			"backgroundMusic": {"defaultEye": {"name": "audio/bgm/eye.ogg"}},
			"soundEffects": {"defaultExclamation": {"name": "audio/se/jump.ogg"}}
		}
	)
	_studio = StudioProject.install(_world)
	var sounds := _world.audio.config().sounds
	var root := _world.sandbox.root
	assert_array([sounds["trainer_eye"]["name"], sounds["trainer_eye"]["kind"]]).is_equal(
		[root + "audio/bgm/eye.ogg", "music"]
	)
	assert_array([sounds["exclamation"]["name"], sounds["exclamation"]["kind"]]).is_equal(
		[root + "audio/se/jump.ogg", "effect"]
	)


func test_the_battle_style_option_s_words_are_studio_s() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 20:
		rows.append('"x%d","y%d"' % [line, line])
	rows[13] = '"BATTLE STYLE","Style de combat"'
	rows[14] = '"SWITCH","Choix"'
	rows[15] = '"SET","Défini"'
	rows[16] = '"You can choose.","Permet de choisir."'
	_world.sandbox.write("Data/Text/Dialogs/100042.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	_world.texts.language = "fr"
	var said := []
	for key: String in [
		"wg.options.battle_style",
		"wg.options.switch",
		"wg.options.set",
		"wg.options.battle_style_help"
	]:
		said.append(_world.texts.label(key))
	assert_array(said).is_equal(["Style de combat", "Choix", "Défini", "Permet de choisir."])
