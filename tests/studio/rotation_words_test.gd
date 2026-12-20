extends GdUnitTestSuite

# A rotation battle's words in a Studio project (feature 46): Studio's
# lines 18:39 and 18:41, in English and in French.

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


func test_a_rotation_s_words_are_studio_s_lines_39_and_41() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 44:
		var words := ["x", "x"]
		if line in [39, 40]:
			words = [
				"[VAR TRNAME(0000)]’s Pokémon rotated to the left!",
				"[VAR TRNAME(0000)] envoie son Pokémon à gauche !"
			]
		elif line in [41, 42]:
			words = [
				"[VAR TRNAME(0000)]’s Pokémon rotated to the right!",
				"[VAR TRNAME(0000)] envoie son Pokémon à droite !"
			]
		rows.append('"%s","%s"' % words)
	_world.sandbox.write("Data/Text/Dialogs/100018.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var expected := {
		"wg.battle.rotate.left":
		["Amy’s Pokémon rotated to the left!", "Amy envoie son Pokémon à gauche !"],
		"wg.battle.rotate.right":
		["Amy’s Pokémon rotated to the right!", "Amy envoie son Pokémon à droite !"],
	}
	for language: int in 2:
		_world.texts.language = ["en", "fr"][language]
		for key: String in expected:
			assert_str(_world.texts.label(key, {"trainer": "Amy"})).is_equal(
				expected[key][language]
			)
