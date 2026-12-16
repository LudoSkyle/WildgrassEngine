extends GdUnitTestSuite

# Voltorb Flip in a Studio project: its lines, their numbers written as
# printf does, and its sounds, the reference's own files.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")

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


func test_voltorb_flip_s_lines_take_the_number_studio_writes_with_printf() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 147:
		rows.append("x,x")
	rows[125] = "Welcome to the Voltorb Flip !,Bienvenue au Voltorbataille !"
	rows[126] = "Play Voltorb Flip level %d ?,Jouer au Voltorbataille niveau %d ?"
	rows[138] = "Quit now earns %d coin.,Quitter : %d jetons. %d"
	rows[146] = "L%d,N%02d"
	# A line given no number keeps its percent signs.
	rows[141] = "Win 100%d !,Gagné !"
	_world.sandbox.write("Data/Text/Dialogs/9000.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	assert_str(_world.texts.label("wg.voltorb.welcome")).is_equal("Welcome to the Voltorb Flip !")
	assert_str(_world.texts.label("wg.voltorb.invite", {"level": 3})).is_equal(
		"Play Voltorb Flip level 3 ?"
	)
	assert_str(_world.texts.label("wg.voltorb.quit_question", {"coins": 24})).is_equal(
		"Quit now earns 24 coin."
	)
	assert_str(_world.texts.label("wg.voltorb.level_label", {"level": 2})).is_equal("L2")
	assert_str(_world.texts.label("wg.voltorb.won")).is_equal("Win 100%d !")
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.voltorb.invite", {"level": 4})).is_equal(
		"Jouer au Voltorbataille niveau 4 ?"
	)
	# Every number of the line is the value.
	assert_str(_world.texts.label("wg.voltorb.quit_question", {"coins": 6})).is_equal(
		"Quitter : 6 jetons. 6"
	)
	assert_str(_world.texts.label("wg.voltorb.level_label", {"level": 5})).is_equal("N5")


func test_every_voltorb_flip_line_holding_a_number_takes_its_value() -> void:
	var rows := PackedStringArray(["en"])
	for line in range(1, 148):
		rows.append("line %d" % line)
	var valued := {
		126: ["wg.voltorb.invite", "level"],
		138: ["wg.voltorb.quit_question", "coins"],
		139: ["wg.voltorb.pocketed", "coins"],
		140: ["wg.voltorb.level_down", "level"],
		143: ["wg.voltorb.won_coins", "coins"],
		144: ["wg.voltorb.level_up", "level"],
		146: ["wg.voltorb.level_label", "level"],
	}
	for row: int in valued:
		rows[row] = "line %d: %%d" % row
	_world.sandbox.write("Data/Text/Dialogs/9000.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	for row: int in valued:
		var label: Array = valued[row]
		assert_str(_world.texts.label(label[0], {label[1]: 7})).is_equal("line %d: 7" % row)
	var lines := {
		"wg.voltorb.title": 124,
		"wg.voltorb.welcome": 125,
		"wg.voltorb.rules_said": 135,
		"wg.voltorb.yes": 96,
		"wg.voltorb.no": 97,
		"wg.voltorb.won": 141,
		"wg.voltorb.lost": 145,
	}
	for key: String in lines:
		assert_str(_world.texts.label(key)).is_equal("line %d" % lines[key])


func test_voltorb_flip_s_sounds_are_the_reference_s_files_at_its_volumes() -> void:
	var played := func(kind: String, file: String) -> String:
		return file.get_file() + ".ogg" if kind == "effect" else ""
	var sounds := StudioSounds.named_sounds({}, played)
	var expected := {
		"voltorb_points": ["volt_card_play.ogg", 120.0],
		"voltorb_blast": ["volt_boom.ogg", 120.0],
		"voltorb_lost": ["volt_fail.ogg", 120.0],
		"voltorb_suspense": ["volt_suspense.ogg", 100.0],
		"voltorb_won": ["volt_extra_pay.ogg", 100.0],
	}
	for role: String in expected:
		var named: Dictionary = sounds.get(role, {})
		var file: Array = expected[role]
		assert_dict(named).is_equal(
			{"kind": "effect", "name": file[0], "volume": file[1], "pitch": 100.0}
		)
	var folders := {}
	for role: String in expected:
		folders[str(StudioSounds.FILE_SOUNDS[role]["name"]).get_base_dir()] = true
	assert_array(folders.keys()).is_equal(["audio/se/voltorbflip"])
