extends GdUnitTestSuite

# A held item's battle words in Studio's French (feature 33, step 6g): its
# plural branch said for one item, its `.wild` and `.foe` lines too; the
# trainer card's words (feature 35).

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


func test_a_held_item_s_words_take_studio_s_singular_its_wild_line_too() -> void:
	var lines := {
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
	var rows := PackedStringArray(["en,fr"])
	for line in 1034:
		rows.append('"%s","%s"' % lines.get(line, ["x", "x"]))
	_world.sandbox.write("Data/Text/Dialogs/100019.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {"pokemon": "Pichu", "item": "Herbe Blanche"}
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.battle.white_herb", values)).is_equal(
		"Herbe Blanche de Pichu le fait revenir à la normale."
	)
	values["item"] = "Vive Griffe"
	assert_str(_world.texts.label("wg.battle.quick_claw.wild", values)).is_equal(
		"Vive Griffe du Pichu sauvage lui permet d’agir en premier !"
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
