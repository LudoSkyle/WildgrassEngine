extends GdUnitTestSuite

# Studio's word for the ruins' picture puzzle, `puzzle_alpha(id, switch)`:
# the switch off, the puzzle opened on the look's `puzzle_ruines <id>`,
# the switch on once won, two frames' wait after; the import copying the
# puzzles' pictures and their sounds.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World
var _folder: String


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	_folder = _world.sandbox.root + "interface/"
	DirAccess.make_dir_recursive_absolute(_folder)
	for row: Array in [[1, 48], [2, 96]]:
		Image.create(row[1], row[1], false, Image.FORMAT_RGBA8).save_png(
			_folder + "puzzle_ruines %d.png" % row[0]
		)
	_world.sandbox.write_json("config/look.json", {"interface_folder": _folder})


func after_test() -> void:
	StudioWords.remove()
	_world.root.free()
	_world.cleanup()


## Runs `source` as a list of an event would, without waiting; its run,
## `[ended]` once done.
func _start(source: String, ended: Array) -> _Run:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], _world.event_at(Vector2i(5, 5), 3))
	var running := func() -> void:
		await run.run_script(source)
		ended.append(true)
	running.call()
	return run


func _frames(count := 2) -> void:
	for each in count:
		await get_tree().process_frame


func test_the_puzzle_opens_on_its_picture_its_switch_off_then_on_once_won() -> void:
	_world.story.set_flag(&"switch_97")
	var ended := []
	var run := _start("await puzzle_alpha(2)", ended)
	await _frames()
	var screen := _world.screens.top() as WgPicturePuzzleScreen
	assert_object(screen).is_not_null()
	assert_int(screen.picture.get_width()).is_equal(96)
	assert_bool(_world.story.has(&"switch_97")).is_false()
	assert_array(ended).is_empty()
	screen.won = true
	screen.close()
	await _frames()
	assert_array(ended).is_equal([true])
	assert_bool(_world.story.has(&"switch_97")).is_true()
	assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)


func test_the_puzzle_given_up_leaves_its_switch_off_its_first_picture_by_default() -> void:
	_world.story.set_flag(&"switch_12")
	_world.story.set_flag(&"switch_97")
	var ended := []
	var run := _start("await puzzle_alpha(1, 12)", ended)
	await _frames()
	var screen := _world.screens.top() as WgPicturePuzzleScreen
	assert_int(screen.picture.get_width()).is_equal(48)
	screen.close()
	await _frames()
	assert_array(ended).is_equal([true])
	assert_bool(_world.story.has(&"switch_12")).is_false()
	assert_bool(_world.story.has(&"switch_97")).is_true()
	assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)
	_start("await puzzle_alpha()", [])
	await _frames()
	assert_int((_world.screens.top() as WgPicturePuzzleScreen).picture.get_width()).is_equal(48)
	assert_bool(_world.story.has(&"switch_97")).is_false()


func test_the_puzzle_s_sounds_are_the_reference_s_files_at_its_volumes() -> void:
	var files := {
		"effect audio/se/psn": "psn.wav",
		"effect audio/se/hitlow": "hitlow.wav",
		"jingle audio/me/rosa_yourpokemonevolved": "rosa_yourpokemonevolved.ogg",
	}
	var played := func(kind: String, file: String) -> String:
		return files.get(kind + " " + file, "")
	var sounds := StudioSounds.named_sounds({}, played)
	assert_dict(sounds.get("puzzle_step", {})).is_equal(
		{"kind": "effect", "name": "psn.wav", "volume": 80.0, "pitch": 100.0}
	)
	assert_dict(sounds.get("puzzle_carry", {})).is_equal(
		{"kind": "effect", "name": "hitlow.wav", "volume": 80.0, "pitch": 100.0}
	)
	assert_dict(sounds.get("puzzle_lay", {})).is_equal(
		{"kind": "effect", "name": "hitlow.wav", "volume": 100.0, "pitch": 100.0}
	)
	assert_dict(sounds.get("puzzle_won", {})).is_equal(
		{"kind": "jingle", "name": "rosa_yourpokemonevolved.ogg", "volume": 100.0, "pitch": 100.0}
	)
	assert_bool(sounds.has("puzzle_take")).is_false()


func test_the_look_s_import_copies_every_picture_puzzle_s_picture_only() -> void:
	var source := _world.sandbox.root + "graphics/interface/"
	DirAccess.make_dir_recursive_absolute(source)
	for name: String in ["puzzle_ruines 1", "Puzzle_Ruines fond2", "puzzle_ruinesx", "other"]:
		Image.create(8, 8, false, Image.FORMAT_RGBA8).save_png(source + name + ".png")
	FileAccess.open(source + "puzzle_ruines notes.txt", FileAccess.WRITE).store_string("x")
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	(
		assert_array(Array(DirAccess.get_files_at(_world.sandbox.root + "game/interface/")))
		. contains_exactly_in_any_order(["puzzle_ruines 1.png", "Puzzle_Ruines fond2.png"])
	)
