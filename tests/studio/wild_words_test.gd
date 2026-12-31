extends GdUnitTestSuite

# Studio's words of the wild (feature 31): "A wild {name} appeared!" and
# the Repel's three lines are the project's own lines.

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


## A dialog file of `count` lines, `lines` (line: text) said, "x" else.
func _dialog(file: int, count: int, lines: Dictionary) -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in count:
		rows.append('"%s","x"' % lines.get(line, "x"))
	_world.sandbox.write("Data/Text/Dialogs/%d.csv" % file, "\n".join(rows) + "\n")


func test_the_wild_one_s_and_the_repel_s_words_are_studio_s_lines() -> void:
	_dialog(100018, 2, {1: "A wild [VAR PKNAME(0000)] appeared!!"})
	_dialog(100022, 48, {47: "The repellent still lingers."})
	_dialog(100039, 2, {0: "The repellent faded.", 1: "The repellent faded. Another?"})
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	(
		assert_array(
			[
				_world.texts.label("wg.wild.appeared", {"name": "Pichu"}),
				_world.texts.label("wg.repel.linger"),
				_world.texts.label("wg.repel.off"),
				_world.texts.label("wg.repel.again"),
			]
		)
		. is_equal(
			[
				"A wild Pichu appeared!!",
				"The repellent still lingers.",
				"The repellent faded.",
				"The repellent faded. Another?",
			]
		)
	)


func test_the_poke_radar_s_words_are_studio_s_lines() -> void:
	_dialog(100039, 8, {6: "Energy: [VAR NUM2(0000)] Walk!", 7: "Nothing around."})
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var said := [
		_world.texts.label("wg.radar.charging", {"steps": "12"}),
		_world.texts.label("wg.field_moves.nothing_here"),
	]
	assert_array(said).is_equal(["Energy: 12 Walk!", "Nothing around."])
