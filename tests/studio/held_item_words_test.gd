extends GdUnitTestSuite

# A held item's battle words in Studio's French (feature 33, step 6g): its
# article and its plural branch as the item's gender and number say, its
# `.wild` and `.foe` lines too; a Mega Evolution's (step 11); the trainer
# card's words (feature 35).

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

const GENDERS: Array[String] = ["m", "f", "elided", "plural"]
## The game's French articles, `wg.article.<form>.m`, `.f`, `.elided`, `.plural`.
const ARTICLES := {
	"definite": ["le ", "la ", "l’", "les "],
	"definite_capital": ["Le ", "La ", "L’", "Les "],
	"indefinite": ["un ", "une ", "un ", "des "],
	"indefinite_capital": ["Un ", "Une ", "Un ", "Des "],
	"to_definite": ["au ", "à la ", "à l’", "aux "],
	"to_definite_capital": ["Au ", "À la ", "À l’", "Aux "],
	"of_definite": ["du ", "de la ", "de l’", "des "],
	"of_definite_capital": ["Du ", "De la ", "De l’", "Des "],
}
## The game's French "de" before a name, whatever its gender (code 1408).
const OF := {"any": "de ", "elided": "d’"}
## The game's French items: name, gender (none for the scarf).
const ITEMS := {
	"white_herb": ["Herbe Blanche", "f'"],
	"leftovers": ["Restes", "mp"],
	"quick_claw": ["Vive Griffe", "f"],
	"silk_scarf": ["Mouchoir Soie", ""],
	"sitrus_berry": ["Baie Sitrus", "f"],
	"scizorite": ["Scizorite", "f"],
	"bracelet": ["Bracelet", "m"],
	"elixir": ["Élixir", "m"],
	"mega_glasses": ["Méga-Lunettes", "fp"],
	"leppa_berry": ["Baie Mepo", "f"],
}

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


func test_a_held_item_s_words_agree_with_the_item_its_wild_line_too() -> void:
	var lines := {
		914:
		[
			"x",
			(
				"[VAR 1401(0001)][VAR ITEM2(0001)] de [VAR PKNICK(0000)] "
				+ "restaure[VAR NUMBRNCH(0001,0200)]nt son énergie !"
			)
		],
		1016:
		[
			"[VAR PKNICK(0000)] returned its status to normal using its [VAR ITEM2(0001)]!",
			(
				"[VAR 1401(0001)][VAR ITEM2(0001)] de [VAR PKNICK(0000)] le "
				+ "f[VAR NUMBRNCH(0001,0202)]aiont revenir à la normale."
			)
		],
		1032:
		[
			"The wild [VAR PKNICK(0000)]’s [VAR ITEM2(0001)] let it move first!",
			(
				"[VAR 1401(0001)][VAR ITEM2(0001)] du [VAR PKNICK(0000)] sauvage lui "
				+ "permet[VAR NUMBRNCH(0001,0400)]tent d’agir en premier !"
			)
		],
	}
	_install(lines, 1034)
	_world.texts.language = "fr"
	var said: Array[String] = []
	for item: String in ["white_herb", "leftovers"]:
		said.append(_said("wg.battle.white_herb", {"pokemon": "Pichu", "item": item}))
	for item: String in ["quick_claw", "silk_scarf"]:
		said.append(_said("wg.battle.quick_claw.wild", {"pokemon": "Pichu", "item": item}))
	for item: String in ["sitrus_berry", "leftovers"]:
		said.append(_said("wg.battle.restored_with_item", {"pokemon": "Pichu", "item": item}))
	(
		assert_array(said)
		. is_equal(
			[
				"L’Herbe Blanche de Pichu le fait revenir à la normale.",
				"Les Restes de Pichu le font revenir à la normale.",
				"La Vive Griffe du Pichu sauvage lui permet d’agir en premier !",
				"Mouchoir Soie du Pichu sauvage lui permet d’agir en premier !",
				"La Baie Sitrus de Pichu restaure son énergie !",
				"Les Restes de Pichu restaurent son énergie !",
			]
		)
	)


func test_throat_spray_s_words_agree_with_the_item_mirror_herb_s_name_the_pokemon() -> void:
	var raised := (
		"[VAR 1401(0001)][VAR ITEM2(0001)] %s [VAR PKNICK(0000)] "
		+ "f[VAR NUMBRNCH(0001,0202)]aiont augmenter son Attaque Spéciale !"
	)
	var copied := "%s[VAR PKNICK(0000)] copie les changements de stats !"
	var lines := {
		950: ["x", raised % "de"],
		952: ["x", raised % "du ennemi"],
		1253: ["x", copied % ""],
		1254: ["x", copied % "Le sauvage "],
	}
	_install(lines, 1256)
	_world.texts.language = "fr"
	var said: Array[String] = []
	for item: String in ["white_herb", "leftovers"]:
		said.append(_said("wg.battle.throat_spray", {"pokemon": "Pichu", "item": item}))
	said.append(_said("wg.battle.throat_spray.foe", {"pokemon": "Pichu", "item": "elixir"}))
	said.append(_said("wg.battle.mirror_herb", {"pokemon": "Pichu"}))
	said.append(_said("wg.battle.mirror_herb.wild", {"pokemon": "Pichu"}))
	(
		assert_array(said)
		. is_equal(
			[
				"L’Herbe Blanche de Pichu fait augmenter son Attaque Spéciale !",
				"Les Restes de Pichu font augmenter son Attaque Spéciale !",
				"L’Élixir du ennemi Pichu fait augmenter son Attaque Spéciale !",
				"Pichu copie les changements de stats !",
				"Le sauvage Pichu copie les changements de stats !",
			]
		)
	)


func test_leppa_berry_s_words_agree_with_the_item_and_name_the_move() -> void:
	var lines := {
		917:
		[
			"[VAR PKNICK(0000)] restored PP to its [VAR MOVE(0002)] move using [VAR ITEM2(0001)]!",
			(
				"[VAR 1401(0001)][VAR ITEM2(0001)] de [VAR PKNICK(0000)] "
				+ "restaure[VAR NUMBRNCH(0001,0200)]nt les PP de sa capacité [VAR MOVE(0002)] !"
			)
		],
		918:
		[
			(
				"The wild [VAR PKNICK(0000)] restored PP to its [VAR MOVE(0002)] move "
				+ "using [VAR ITEM2(0001)]!"
			),
			"x"
		],
	}
	_install(lines, 920)
	_world.texts.language = "en"
	var values := {"pokemon": "Pichu", "item": "Leppa Berry", "move": "Growl"}
	assert_str(_world.texts.label("wg.battle.berry_pp.wild", values)).is_equal(
		"The wild Pichu restored PP to its Growl move using Leppa Berry!"
	)
	_world.texts.language = "fr"
	var said: Array[String] = []
	for item: String in ["leppa_berry", "leftovers"]:
		said.append(
			_said("wg.battle.berry_pp", {"pokemon": "Pichu", "item": item, "move": "Rugissement"})
		)
	(
		assert_array(said)
		. is_equal(
			[
				"La Baie Mepo de Pichu restaure les PP de sa capacité Rugissement !",
				"Les Restes de Pichu restaurent les PP de sa capacité Rugissement !",
			]
		)
	)


func test_a_mega_evolution_s_words_are_studio_s_the_stone_and_the_tool_with_their_articles(
) -> void:
	var lines := {
		1165:
		[
			(
				"[VAR PKNICK(0000)]’s [VAR ITEM2(0002)] is reacting to "
				+ "[VAR TRNAME(0001)]’s [VAR ITEM2(0003)]!"
			),
			(
				"[VAR 1401(0002)][VAR ITEM2(0002)] de [VAR PKNICK(0000)] "
				+ "réagi[VAR NUMBRNCH(0002,0400)]ssent [VAR 1404(0003)][VAR ITEM2(0003)] "
				+ "de [VAR TRNAME(0001)] !"
			)
		],
		1166:
		["The wild [VAR PKNICK(0000)] is reacting to [VAR TRNAME(0001)]’s [VAR ITEM2(0002)]!", "x"],
		1170:
		["The opposing [VAR PKNICK(0000)] has Mega Evolved into Mega [VAR PKNAME(0001)]!", "x"],
		1247: ["[VAR TRNAME(0001)]’s fervent wish has reached [VAR PKNICK(0000)]!", "x"],
	}
	_install(lines, 1250)
	var values := {"pokemon": "Razor", "trainer": "Red", "item": "Scizorite", "tool": "Bracelet"}
	_world.texts.language = "en"
	assert_str(_world.texts.label("wg.battle.mega.reacting", values)).is_equal(
		"Razor’s Scizorite is reacting to Red’s Bracelet!"
	)
	assert_str(_world.texts.label("wg.battle.mega.reacting.wild", values)).is_equal(
		"The wild Razor is reacting to Red’s Bracelet!"
	)
	assert_str(_world.texts.label("wg.battle.mega.wish", values)).is_equal(
		"Red’s fervent wish has reached Razor!"
	)
	(
		assert_str(
			_world.texts.label(
				"wg.battle.mega.evolved.foe", {"pokemon": "Razor", "species": "Scizor"}
			)
		)
		. is_equal("The opposing Razor has Mega Evolved into Mega Scizor!")
	)
	_world.texts.language = "fr"
	var said: Array[String] = []
	for tool: Array in [["Red", "bracelet"], ["Marie", "mega_glasses"]]:
		said.append(
			_said(
				"wg.battle.mega.reacting",
				{"pokemon": "Razor", "trainer": tool[0], "item": "scizorite", "tool": tool[1]}
			)
		)
	(
		assert_array(said)
		. is_equal(
			[
				"La Scizorite de Razor réagit au Bracelet de Red !",
				"La Scizorite de Razor réagit aux Méga-Lunettes de Marie !",
			]
		)
	)


func test_studio_s_article_codes_are_said_as_the_name_s_gender_asks() -> void:
	var codes := PackedStringArray()
	for code in range(1400, 1409):
		codes.append("[VAR %d(0001)][VAR ITEM2(0001)]" % code)
	var lines := {
		1016:
		[
			"[VAR PKNICK(0000)] returned its status to normal using its [VAR ITEM2(0001)]!",
			"|".join(codes) + "|[VAR 1401(0000)][VAR PKNICK(0000)]"
		],
	}
	_install(lines, 1017)
	_world.texts.language = "fr"
	var said: Array[String] = []
	for item: String in ["scizorite", "bracelet", "elixir", "mega_glasses", "silk_scarf"]:
		said.append(_said("wg.battle.white_herb", {"pokemon": "Pichu", "item": item}))
	(
		assert_array(said)
		. is_equal(
			[
				(
					"la Scizorite|La Scizorite|une Scizorite|Une Scizorite|à la Scizorite"
					+ "|À la Scizorite|de la Scizorite|De la Scizorite|de Scizorite|Pichu"
				),
				(
					"le Bracelet|Le Bracelet|un Bracelet|Un Bracelet|au Bracelet"
					+ "|Au Bracelet|du Bracelet|Du Bracelet|de Bracelet|Pichu"
				),
				(
					"l’Élixir|L’Élixir|un Élixir|Un Élixir|à l’Élixir"
					+ "|À l’Élixir|de l’Élixir|De l’Élixir|d’Élixir|Pichu"
				),
				(
					"les Méga-Lunettes|Les Méga-Lunettes|des Méga-Lunettes|Des Méga-Lunettes"
					+ "|aux Méga-Lunettes|Aux Méga-Lunettes|des Méga-Lunettes"
					+ "|Des Méga-Lunettes|de Méga-Lunettes|Pichu"
				),
				(
					"Mouchoir Soie|Mouchoir Soie|Mouchoir Soie|Mouchoir Soie|Mouchoir Soie"
					+ "|Mouchoir Soie|Mouchoir Soie|Mouchoir Soie|de Mouchoir Soie|Pichu"
				),
			]
		)
	)


func test_the_trainer_card_s_words_are_studio_s() -> void:
	var dialogs := {
		"9000": {115: ": quit,: quitter"},
		"100034": {2: "ID No.:,Nº ID :", 14: "Adventure started on:,Début de l’aventure :"},
		"100025": {6: "~,h"},
	}
	for file: String in dialogs:
		var lines := PackedStringArray(["en,fr"])
		for row in 116:
			lines.append("x,x")
		for row: int in dialogs[file]:
			lines[row + 1] = dialogs[file][row]
		_world.sandbox.write("Data/Text/Dialogs/%s.csv" % file, "\n".join(lines) + "\n")
	_studio = StudioProject.install(_world)
	_world.texts.language = "fr"
	var words: Array[String] = []
	for key: String in [
		"wg.card.started_word", "wg.card.id_word", "wg.card.time_separator", "wg.card.key_quit"
	]:
		words.append(_world.texts.label(key))
	assert_array(words).is_equal(["Début de l’aventure :", "Nº ID :", "h", ": quitter"])


## Studio's lines `lines` (line: [English, French]) in a dialog file of
## `count` lines, Studio installed, then the game's French articles and
## items, as a game gives them in its words.
func _install(lines: Dictionary, count: int) -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in count:
		rows.append('"%s","%s"' % lines.get(line, ["x", "x"]))
	_world.sandbox.write("Data/Text/Dialogs/100019.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var french := Translation.new()
	french.locale = "fr"
	for form: String in ARTICLES:
		for at in 4:
			french.add_message("wg.article.%s.%s" % [form, GENDERS[at]], ARTICLES[form][at])
	for word: String in OF:
		french.add_message("wg.article.of.%s" % word, OF[word])
	for item: String in ITEMS:
		french.add_message("item.%s.name" % item, ITEMS[item][0])
		if not str(ITEMS[item][1]).is_empty():
			french.add_message("item.%s.gender" % item, ITEMS[item][1])
	TranslationServer.add_translation(french)


## `label` said with `values`, each item an item's id: named, as the
## battle screen names them.
func _said(label: String, values: Dictionary) -> String:
	var keyed := values.duplicate()
	for value_name: String in ["item", "tool"]:
		if keyed.has(value_name):
			keyed[value_name] = "item.%s.name" % keyed[value_name]
	return _world.texts.label(label, _world.texts.named(keyed))
