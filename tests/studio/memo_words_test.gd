extends GdUnitTestSuite

# The summary's memo of an egg and of a Pokémon hatched from one, in
# Studio's words (feature 26): Studio's lines, their codes the memo's
# placeholders, broken before `Provenance :` as Studio breaks them.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

## Studio's lines 31, 79 and 80 of its memo file, in English and French.
const LINES: Dictionary[int, Array] = {
	31:
	[
		(
			"I received the Egg on [VAR NUM2(0006)]/[VAR NUM2(0007)]/[VAR NUM2(0005)] from "
			+ "[VAR COLOR(0002)][VAR 0105(0008)][VAR COLOR(0000)]. It hatched on [VAR "
			+ "NUM2(0001)]/[VAR NUM2(0002)]/[VAR NUM2(0000)] when I was [VAR COLOR(0002)][VAR "
			+ "0105(0004)][VAR COLOR(0000)]!"
		),
		(
			"Œuf reçu le [VAR NUM2(0007)]/[VAR NUM2(0006)]/[VAR NUM2(0005)]. Provenance : [VAR "
			+ "COLOR(0002)][VAR 0105(0008)][VAR COLOR(0000)] Éclos le [VAR NUM2(0002)]/[VAR "
			+ "NUM2(0001)]/[VAR NUM2(0000)]. Lieu : [VAR COLOR(0002)][VAR 0105(0004)][VAR "
			+ "COLOR(0000)]"
		)
	],
	79:
	[
		(
			"A mysterious Pokémon Egg that I was given by [VAR COLOR(0002)][VAR "
			+ "1300(0008,0000)][VAR 0105(0008)][VAR COLOR(0000)] on [VAR NUM2(0006)]/[VAR "
			+ "NUM2(0007)]/[VAR NUM2(0005)]."
		),
		(
			"Œuf de Pokémon mystérieux reçu le [VAR NUM2(0007)]/[VAR NUM2(0006)]/[VAR "
			+ "NUM2(0005)]. Provenance : [VAR COLOR(0002)][VAR 0105(0008)][VAR COLOR(0000)]"
		)
	],
	80:
	[
		(
			"A mysterious Pokémon Egg that I received from [VAR COLOR(0002)][VAR "
			+ "0105(0004)][VAR COLOR(0000)]. That was on [VAR NUM2(0001)]/[VAR NUM2(0002)]/[VAR "
			+ "NUM2(0000)]!"
		),
		(
			"Œuf de Pokémon mystérieux trouvé le [VAR NUM2(0002)]/[VAR NUM2(0001)]/[VAR "
			+ "NUM2(0000)]. Provenance : [VAR COLOR(0002)][VAR 0105(0004)][VAR COLOR(0000)]"
		)
	],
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


func test_an_egg_s_and_a_hatched_one_s_memo_say_studio_s_lines_with_their_values() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 81:
		var said: Array = LINES.get(line, ["x", "x"])
		rows.append('"%s","%s"' % said)
	_world.sandbox.write("Data/Text/Dialogs/100028.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {
		"day": "14",
		"month": "11",
		"year": "2023",
		"zone": "Route 1",
		"egg_day": "02",
		"egg_month": "10",
		"egg_year": "2023",
		"egg_zone": "Day Care",
	}
	var said := []
	for language: String in ["en", "fr"]:
		_world.texts.language = language
		for key: String in ["hatched_received", "egg_received", "egg_found"]:
			said.append(_world.texts.label("wg.summary." + key, values))
	(
		assert_array(said)
		. is_equal(
			[
				(
					"I received the Egg on 10/02/2023 from Day Care. It hatched on 11/14/2023 "
					+ "when I was Route 1!"
				),
				"A mysterious Pokémon Egg that I was given by Day Care on 10/02/2023.",
				"A mysterious Pokémon Egg that I received from Route 1. That was on 11/14/2023!",
				(
					"Œuf reçu le 02/10/2023.\nProvenance : Day Care Éclos le 14/11/2023."
					+ "\nLieu : Route 1"
				),
				"Œuf de Pokémon mystérieux reçu le 02/10/2023.\nProvenance : Day Care",
				"Œuf de Pokémon mystérieux trouvé le 14/11/2023.\nProvenance : Route 1",
			]
		)
	)
