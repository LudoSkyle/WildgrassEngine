extends GdUnitTestSuite

# The words of the later games' moves and abilities in a Studio project:
# every value its lines say named in each language, French's "de" before a
# name (code 1408), the `\r` Studio keeps in its lines.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

## Studio's lines, file: {line: [English, French, German]}.
const LINES := {
	100018:
	{259: ["It exploded!", "Explose avec [VAR MOVE(0000)] !", "[VAR MOVE(0000)] explodiert!"]},
	100053:
	{
		110:
		[
			"You used [VAR 1302(0001,0000)][VAR 0109(0001)].",
			"Vous utilisez [VAR ITEM2(0001)] !",
			"Du setzt [VAR 1606(0001,0000)][VAR 0110(0001)] ein."
		]
	},
	100059:
	{
		1213:
		[
			"The wild [VAR PKNICK(0000)]’s type changed to [VAR 0103(0001)]!",
			"[VAR PKNICK(0000)] sauvage prend le type [VAR 0103(0001)] !",
			"[VAR PKNICK(0000)] (wild) nimmt den Typ [VAR 0103(0001)] an!"
		],
		2022:
		[
			"x",
			(
				"[VAR PKNICK(0000)] corrode [VAR ITEM2(0002)] "
				+ "[VAR 1408(0001,0001)][VAR PKNICK(0001)] !"
			),
			"x"
		],
	},
	100066:
	{
		1470:
		[
			"[VAR PKNICK(0000)] is about to be attacked by its [VAR 0109(0001)]!",
			"[VAR PKNICK(0000)] est attaqué par son propre [VAR ITEM2(0001)] !",
			"[VAR PKNICK(0000)] wird von seinem Item [VAR 0109(0001)] angegriffen!"
		],
		1614:
		[
			"Being hit by [VAR MOVE(0001)] charged [VAR PKNICK(0000)] with power!",
			"[VAR PKNICK(0000)] a été touché par [VAR MOVE(0001)] et se charge !",
			"[VAR PKNICK(0000)] wurde von [VAR MOVE(0001)] getroffen!"
		],
		1622:
		[
			(
				"[VAR PKNICK(0000)] was swallowed by [VAR PKNICK(0001)] and\\r became\\r "
				+ "[VAR PKNICK(0001)]’s\\r commander!"
			),
			"[VAR PKNICK(0000)] a été avalé par [VAR PKNICK(0001)] !",
			"[VAR PKNICK(0000)] wurde von [VAR PKNICK(0001)] verschluckt!"
		],
		1654:
		["[VAR PKNICK(0000)] weakened the Defense\\r of\\r all\\r surrounding Pokémon!", "x", "x"],
		1702: ["x", "L’Attaque [VAR 1408(0000,0001)][VAR PKNICK(0000)] est renforcée !", "x"],
	},
	100067: {0: ["All\\r of\\r it \\r here\\nlor there\\r", "Tout\\r ici", "\\red \\rx"]},
}

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	for file: int in LINES:
		var lines: Dictionary = LINES[file]
		var rows := PackedStringArray(["en,fr,de"])
		for line in int(lines.keys().max()) + 1:
			rows.append('"%s","%s","%s"' % lines.get(line, ["x", "x", "x"]))
		_world.sandbox.write("Data/Text/Dialogs/%d.csv" % file, "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)


func after_test() -> void:
	_studio.uninstall()
	EngineWords.reset()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


## `label` in `language`, said with `values`, named as the battle screen
## names them.
func _said(language: String, label: String, values := {}) -> String:
	_world.texts.language = language
	return _world.texts.label(label, _world.texts.named(values))


func test_no_value_of_a_line_is_lost_whichever_code_says_it() -> void:
	var values := {
		"pokemon": "Pichu", "item": "Orb", "move": "Ember", "type": "Fire", "target": "Dondozo"
	}
	var expected := {
		"wg.battle.powder.exploded": ["It exploded!", "Explose avec Ember !", "Ember explodiert!"],
		"wg.battle.item.fled": ["You used Orb.", "Vous utilisez Orb !", "Du setzt Orb ein."],
		"wg.battle.mimicry.wild":
		[
			"The wild Pichu’s type changed to Fire!",
			"Pichu sauvage prend le type Fire !",
			"Pichu (wild) nimmt den Typ Fire an!"
		],
		"wg.battle.poltergeist":
		[
			"Pichu is about to be attacked by its Orb!",
			"Pichu est attaqué par son propre Orb !",
			"Pichu wird von seinem Item Orb angegriffen!"
		],
		"wg.battle.charged_up":
		[
			"Being hit by Ember charged Pichu with power!",
			"Pichu a été touché par Ember et se charge !",
			"Pichu wurde von Ember getroffen!"
		],
		"wg.battle.commander":
		[
			"Pichu was swallowed by Dondozo and became Dondozo’s commander!",
			"Pichu a été avalé par Dondozo !",
			"Pichu wurde von Dondozo verschluckt!"
		],
	}
	for label: String in expected:
		var said: Array[String] = []
		for language: String in ["en", "fr", "de"]:
			said.append(_said(language, label, values))
		assert_array(said).is_equal(expected[label])


func test_french_says_de_before_a_name_elided_before_a_vowel_the_target_s_too() -> void:
	var attack := "wg.battle.heightened.attack"
	# The game gives no "de": nothing is said in its place.
	assert_str(_said("fr", attack, {"pokemon": "Pichu"})).is_equal(
		"L’Attaque Pichu est renforcée !"
	)
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("wg.article.of.any", "de ")
	french.add_message("wg.article.of.elided", "d’")
	for species: Array in [["swellow", "Hélédelle", "m'"], ["yanma", "Yanma", "m*"]]:
		french.add_message("species.%s.name" % species[0], species[1])
		french.add_message("species.%s.gender" % species[0], species[2])
	TranslationServer.add_translation(french)
	var said: Array[String] = []
	for named: String in ["Pichu", "Évoli", "species.swellow.name", "species.yanma.name"]:
		said.append(_said("fr", attack, {"pokemon": named}))
	var corroded := {"pokemon": "Évoli", "target": "Pichu", "item": "Orbe"}
	said.append(_said("fr", "wg.battle.corroded", corroded))
	(
		assert_array(said)
		. is_equal(
			[
				"L’Attaque de Pichu est renforcée !",
				"L’Attaque d’Évoli est renforcée !",
				"L’Attaque d’Hélédelle est renforcée !",
				"L’Attaque de Yanma est renforcée !",
				"Évoli corrode Orbe de Pichu !",
			]
		)
	)


func test_the_return_marks_studio_s_lines_keep_are_not_said_the_spaces_single() -> void:
	assert_str(_said("en", "wg.battle.sword_of_ruin", {"pokemon": "Pichu"})).is_equal(
		"Pichu weakened the Defense of all surrounding Pokémon!"
	)
	# A text of the game, read by its line; one with no Italian, English's.
	assert_str(_said("en", "{text:100067:0}")).is_equal("All of it here\nor there")
	assert_str(_said("fr", "{text:100067:0}")).is_equal("Tout ici")
	assert_str(_said("it", "{text:100067:0}")).is_equal("All of it here\nor there")
	# Only before a space or the end.
	assert_str(_said("de", "{text:100067:0}")).is_equal("\\red \\rx")
