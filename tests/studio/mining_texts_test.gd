extends GdUnitTestSuite

# The mining game's words on Studio's lines (file 9005): each key its line,
# the count of items and an item's name its text variables.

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


func test_the_mining_words_are_file_9005_s_lines_their_variables_the_engine_s() -> void:
	var given := {
		0: "Dig the wall?,Creuser le mur ?",
		3: "Mined rock.,Roche minable.",
		4: "[NB_ITEM] pinged!,[Nb_ITEM] confirmés !",
		9: "Dynamite too!,La dynamite aussi !",
		14: "All dug out!,Tout est déterré !",
		15: "You obtained [NAME_ITEM]!,Vous obtenez [NAME ITEM] !",
	}
	var rows := PackedStringArray(["en,fr"])
	for line in 16:
		rows.append(given.get(line, "x,x"))
	_world.sandbox.write("Data/Text/Dialogs/9005.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var label := func(key: String, values := {}) -> String: return _world.texts.label(key, values)
	(
		assert_array(
			[
				label.call("wg.mining.ask_wall"),
				label.call("wg.mining.rock"),
				label.call("wg.mining.ping", {"count": 3}),
				label.call("wg.mining.kit_dynamite"),
				label.call("wg.mining.dug_out"),
				label.call("wg.mining.obtained", {"item": "Fire Stone"}),
			]
		)
		. is_equal(
			[
				"Dig the wall?",
				"Mined rock.",
				"3 pinged!",
				"Dynamite too!",
				"All dug out!",
				"You obtained Fire Stone!",
			]
		)
	)
	_world.texts.language = "fr"
	assert_str(label.call("wg.mining.ping", {"count": 4})).is_equal("4 confirmés !")
	assert_str(label.call("wg.mining.obtained", {"item": "Pierre Feu"})).is_equal(
		"Vous obtenez Pierre Feu !"
	)
