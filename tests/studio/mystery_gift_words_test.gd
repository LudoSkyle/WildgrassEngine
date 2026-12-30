extends GdUnitTestSuite

# Studio's words for the mystery gifts, `open_mystery_gift` and `mystery_gift`,
# and the screens' texts in a Studio project's own lines.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_words_open_the_menu_and_the_list_waits_until_it_is_left(
	word: String, _test_parameters := [["open_mystery_gift"], ["mystery_gift"]]
) -> void:
	var ended := []
	var running := func() -> void:
		await _world.run_script("await %s()" % word)
		ended.append(true)
	running.call()
	assert_object(_world.screens.top()).is_instanceof(WgMysteryGiftScreen)
	await get_tree().process_frame
	assert_array(ended).is_empty()
	_world.press("ui_cancel")
	for _frame in 3:
		await get_tree().process_frame
	assert_array(ended).is_equal([true])


func test_without_screens_the_words_are_reported_and_the_list_goes_on() -> void:
	_world.events.mystery_gifts.screens = null
	await _world.run_script("await mystery_gift()")
	assert_array(_world.logged_lines("mystery gifts (no screens)")).has_size(1)


func test_the_screens_speak_the_project_s_lines_and_the_title_takes_its_place() -> void:
	_lines(100055, {8: ["Again?", "Encore ?"], 65: ["Your gifts", " Vos cadeaux "]})
	_lines(9010, {6: ["You got [GIFT]!", "Vous avez reçu [GIFT] !"]})
	TranslationServer.clear()
	var studio := StudioProject.install(_world)
	_world.texts.language = "fr"
	var values := _world.texts.named({"gift": "Fleur"})
	var said := [
		_world.texts.label("wg.gift.again"),
		_world.texts.label("wg.gift.received"),
		_world.texts.label("wg.gift.got", values),
	]
	studio.uninstall()
	EngineWords.reset()
	TranslationServer.set_locale("en")
	assert_array(said).is_equal(["Encore ?", "Vos cadeaux", "Vous avez reçu Fleur !"])


## Writes Studio's file `file` with `lines` (`{line: [en, fr]}`).
func _lines(file: int, lines: Dictionary) -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in int(lines.keys().max()) + 1:
		rows.append('"%s","%s"' % lines.get(line, ["x", "x"]))
	_world.sandbox.write("Data/Text/Dialogs/%d.csv" % file, "\n".join(rows) + "\n")
