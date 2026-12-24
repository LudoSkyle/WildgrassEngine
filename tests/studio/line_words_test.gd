extends GdUnitTestSuite

# What a Studio line keeps once its codes and its kanji's readings are said:
# in the engine's words, a text read by its line and the import of events.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const DialogFiles := preload("res://addons/wildgrass/studio/studio_dialog_files.gd")
const StudioCodes := preload("res://addons/wildgrass/studio/studio_codes.gd")
const StudioMessages := preload("res://addons/wildgrass/studio/studio_messages.gd")

## Studio's own lines of an item used to flee: English, German, Korean, kana.
const FLED := [
	"You used [VAR 1302(0001,0000)][VAR 0109(0001)].",
	"Du setzt [VAR 1606(0001,0000)] [VAR 0110(0001)] ein.",
	"[VAR TRNAME(0000)][VAR 1900(0001)] [VAR 0109(0001)][VAR 1900(0002)] 썼다!",
	"[VAR TRNAME(0000)]は [VAR 0109(0001)]を\u3000つかった！",
]
const HURT := "{相手|あいて}の\u3000[VAR PKNICK(0000)]は ダメージを\u3000{受|う}けた！"

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	var rows := PackedStringArray(["en,de,ko,kana"])
	for line in 110:
		rows.append("x,x,x,x")
	rows.append('"%s","%s","%s","%s"' % FLED)
	_world.sandbox.write("Data/Text/Dialogs/100053.csv", "\n".join(rows) + "\n")
	_world.sandbox.write(
		"Data/Text/Dialogs/100066.csv", 'en,kana\n"Hurt!","%s"\n"{a|b}","{ガ|が|ぎ}"\n' % HURT
	)
	_world.sandbox.write_json("config/studio.json", {"columns": {"ja": "kana"}})
	TranslationServer.clear()
	_studio = StudioProject.install(_world)


func after_test() -> void:
	_studio.uninstall()
	EngineWords.reset()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _said(language: String, label: String, values := {}) -> String:
	_world.texts.language = language
	return _world.texts.label(label, values)


func test_an_item_used_to_flee_names_the_player_where_the_line_does_one_space_kept() -> void:
	var said: Array[String] = []
	for language: String in ["en", "de", "ko", "ja"]:
		said.append(_said(language, "wg.battle.item.fled", {"player": "Red", "item": "Orb"}))
	assert_array(said).is_equal(
		["You used Orb.", "Du setzt Orb ein.", "Red Orb 썼다!", "Redは Orbを\u3000つかった！"]
	)


func test_a_kanji_is_said_by_its_reading_in_a_text_and_in_an_event() -> void:
	var expected := "あいての\u3000{pknick_0}は ダメージを\u3000うけた！"
	_world.texts.set_value(&"pknick_0", "Pichu")
	var line := _said("ja", "{text:100066:0}")
	assert_str(_world.texts.format(line)).is_equal(expected.format({"pknick_0": "Pichu"}))
	var messages := StudioMessages.new(_world.sandbox.root + "Data")
	assert_str(messages.convert_text(messages.line(100066, 0, "ja"), "ja")).is_equal(expected)


func test_only_a_kana_reading_is_said_other_braces_stay() -> void:
	for braces: String in ["{a|b}", "{ガ|が|ぎ}", "{flag:switch_1?え|お}", "{|え}", "え|お"]:
		assert_str(DialogFiles.plain(braces)).is_equal(braces)


func test_a_code_said_nothing_leaves_one_space_the_line_s_own_stay() -> void:
	var expected := {
		"Con [VAR 1700(0001)] [VAR ITEM2(0001)].": "Con {item2_1}.",
		# Several, one after the other or apart.
		"Con [VAR 1002][VAR 1700(0001)] ya.": "Con ya.",
		"Con [VAR 1002] [VAR 1700(0001)] ya.": "Con ya.",
		"An [VAR ICOLOR2(0001)] item [VAR ITEMPLUR1] here": "An item here",
		# A line's start.
		"[VAR 1701(0001)] [VAR ITEM2(0001)]": "{item2_1}",
		"One\n[VAR 1701(0001)] two": "One\ntwo",
		# Before French's marks, their own space.
		"Le type [VAR 1402(0001)]\u00a0!": "Le type\u00a0!",
		# Nothing to take: a word on one side, or a value said.
		"l[VAR 1700(0001)] item": "l item",
		"A [VAR 1700(0001)]item": "A item",
		"A [VAR ITEM2(0001)] item": "A {item2_1} item",
		"Le type [VAR ITEM2(0001)]\u00a0!": "Le type {item2_1}\u00a0!",
		# The spaces the line writes.
		"One  two [VAR 1700(0001)] three  [VAR ITEM2(0001)]": "One  two three  {item2_1}",
		"One  [VAR 1700(0001)] two": "One  two",
	}
	for line: String in expected:
		assert_str(StudioCodes.values(line)).is_equal(expected[line])
	# A value ending in a space is no code said nothing.
	var sign := RegEx.create_from_string("#")
	var said := StudioCodes.say(sign, "A # b", func(_found: RegExMatch) -> String: return "x ")
	assert_str(said).is_equal("A x  b")
