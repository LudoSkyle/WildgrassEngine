extends GdUnitTestSuite

# A triple battle's words in a Studio project (feature 33): three wild
# Pokémon appearing, the player's three sent out, a trainer's three;
# Studio's lines, in English and in French.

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


## Writes Studio's file `file` with `lines` (`{line: [en, fr]}`).
func _write(file: int, lines: Dictionary, count: int) -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in count:
		rows.append('"%s","%s"' % lines.get(line, ["x", "x"]))
	_world.sandbox.write("Data/Text/Dialogs/%d.csv" % file, "\n".join(rows) + "\n")


func test_a_triple_s_words_are_studio_s_lines() -> void:
	_write(
		100073,
		{
			3:
			[
				"A wild [VAR PKNAME(0000)], [VAR PKNAME(0001)] and [VAR PKNAME(0002)] appeared!",
				(
					"Un [VAR PKNAME(0000)], un [VAR PKNAME(0001)] et un [VAR PKNAME(0002)]"
					+ " sauvages apparaissent !"
				)
			]
		},
		4
	)
	_write(
		100018,
		{
			14:
			[
				"Go! [VAR PKNICK(0000)], [VAR PKNICK(0001)], and [VAR PKNICK(0002)]!",
				"[VAR PKNICK(0000)], [VAR PKNICK(0001)] et [VAR PKNICK(0002)] ! Go !"
			],
			17:
			[
				(
					"[VAR 010E(0000)] [VAR TRNAME(0001)] sent out [VAR PKNICK(0002)],"
					+ " [VAR PKNICK(0003)], and [VAR PKNICK(0004)]!"
				),
				(
					"[VAR 019E(0000)] envoie[VAR NUMBRNCH(0000,0200)]nt un [VAR PKNICK(0002)],"
					+ " un [VAR PKNICK(0003)] et un [VAR PKNICK(0004)] !"
				)
			],
		},
		80
	)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {
		"title": "Triplés",
		"name": "Mia",
		"pokemon": "Pikachu",
		"other": "Évoli",
		"third": "Pichu",
	}
	var expected := {
		"wg.wild.appeared.three":
		[
			"A wild Rattata, Pidgey and Abra appeared!",
			"Un Rattata, un Pidgey et un Abra sauvages apparaissent !"
		],
		"wg.battle.go.three": ["Go! Pikachu, Évoli, and Pichu!", "Pikachu, Évoli et Pichu ! Go !"],
		"wg.battle.trainer.sent_out.three":
		[
			"Triplés Mia sent out Pikachu, Évoli, and Pichu!",
			# A lone trainer's three: the plural, as the reference says them.
			"Triplés Mia envoient un Pikachu, un Évoli et un Pichu !"
		],
	}
	for language: int in 2:
		_world.texts.language = ["en", "fr"][language]
		for key: String in expected:
			var given := values.duplicate()
			if key == "wg.wild.appeared.three":
				given = {"name": "Rattata", "other": "Pidgey", "third": "Abra"}
			assert_str(_world.texts.label(key, given)).is_equal(expected[key][language])


func test_a_shift_s_and_ally_switch_s_words_are_studio_s_lines() -> void:
	_write(
		100059,
		{
			316:
			[
				"[VAR PKNICK(0000)] moved to the center!",
				"[VAR BD06(0000)][VAR PKNICK(0000)] s’est déplacé au milieu !"
			],
			318:
			[
				"The opposing [VAR PKNICK(0000)] moved to the center!",
				(
					"[VAR BD06(0000)][VAR 1002][VAR 1401(0000,0001)][VAR PKNICK(0000)]"
					+ " ennemi s’est déplacé au milieu !"
				)
			],
		},
		320
	)
	_write(
		100019,
		{
			1143:
			[
				"[VAR PKNICK(0000)] and [VAR PKNICK(0001)] switched places!",
				"[VAR PKNICK(0000)] et [VAR PKNICK(0001)] échangent leur place !"
			],
			1144:
			[
				"The wild [VAR PKNICK(0000)] and [VAR PKNICK(0001)] switched places!",
				"Les [VAR PKNICK(0000)] et [VAR PKNICK(0001)] sauvages échangent leur place !"
			],
			1145:
			[
				"The opposing [VAR PKNICK(0000)] and [VAR PKNICK(0001)] switched places!",
				"Les [VAR PKNICK(0000)] et [VAR PKNICK(0001)] ennemis échangent leur place !"
			],
		},
		1146
	)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {"pokemon": "Pikachu", "other": "Évoli"}
	var expected := {
		"wg.battle.shift": ["Pikachu moved to the center!", "Pikachu s’est déplacé au milieu !"],
		"wg.battle.shift.foe":
		# A Pokémon's name has no gender given: no article before it.
		["The opposing Pikachu moved to the center!", "Pikachu ennemi s’est déplacé au milieu !"],
		"wg.battle.ally_switch":
		["Pikachu and Évoli switched places!", "Pikachu et Évoli échangent leur place !"],
		"wg.battle.ally_switch.wild":
		[
			"The wild Pikachu and Évoli switched places!",
			"Les Pikachu et Évoli sauvages échangent leur place !"
		],
		"wg.battle.ally_switch.foe":
		[
			"The opposing Pikachu and Évoli switched places!",
			"Les Pikachu et Évoli ennemis échangent leur place !"
		],
	}
	for language: int in 2:
		_world.texts.language = ["en", "fr"][language]
		for key: String in expected:
			assert_str(_world.texts.label(key, values)).is_equal(expected[key][language])


func test_the_shift_button_s_word_is_studio_s_line() -> void:
	_write(100032, {4: ["SHIFT", "DÉPLACER"]}, 5)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	for language: int in 2:
		_world.texts.language = ["en", "fr"][language]
		assert_str(_world.texts.label("wg.battle.shift.button")).is_equal(
			["SHIFT", "DÉPLACER"][language]
		)


func test_three_trainers_challenge_in_studio_s_line_each_class_at_its_place() -> void:
	_write(
		100073,
		{
			0:
			[
				(
					"You are challenged by [VAR 010E(0000)] [VAR TRNAME(0001)],"
					+ " [VAR 010E(0001)] [VAR TRNAME(0002)] and [VAR 010E(0002)]"
					+ " [VAR TRNAME(0003)]!"
				),
				"[VAR 019E(0000)], [VAR 019E(0001)] et [VAR 019E(0002)] veulent se battre !"
			]
		},
		4
	)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {
		"title": "Gamin",
		"name": "Léo",
		"other_title": "Fillette",
		"other_name": "Mia",
		"third_title": "Montagnard",
		"third_name": "Hugo",
	}
	var expected := [
		"You are challenged by Gamin Léo, Fillette Mia and Montagnard Hugo!",
		"Gamin Léo, Fillette Mia et Montagnard Hugo veulent se battre !"
	]
	for language: int in 2:
		_world.texts.language = ["en", "fr"][language]
		assert_str(_world.texts.label("wg.battle.trainer.challenge.three", values)).is_equal(
			expected[language]
		)
