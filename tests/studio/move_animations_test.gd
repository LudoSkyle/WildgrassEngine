extends GdUnitTestSuite

# Studio's move animations made the engine's (feature 47), from a tiny
# Studio project the tests write: the RPG Maker animations the moves play,
# their cells, places, flags, hue, picture cell and timings; the two
# tables as the `battle_animations` config's rows.

const Sandbox := preload("res://tests/support/sandbox.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")
const StudioAnimations := preload("res://addons/wildgrass/studio/studio_animations.gd")

var _sandbox: Sandbox
var _root := ""


func before_test() -> void:
	_sandbox = Sandbox.new()
	_root = _sandbox.root
	var hit := _timing(1, {"name": "hit", "volume": 80, "pitch": 130}, 1)
	# Played only when the move misses: never in a battle.
	var missed := _timing(0, {"name": "miss", "volume": 100, "pitch": 100}, 2, 1, [9, 9, 9, 9], 4)
	var screen := _animation(
		"M/ÉCRAS'FACE",
		3,
		[
			_frame({0: [1, 144, -72, 100, 0, 0, 255, 0], 15: [0, 136, -72, 100, 0, 0, 255, 1]}),
			_frame({0: [1, 144, -72, 100, 0, 0, 255, 0], 15: [0, 152, -70, 100, 0, 0, 255, 1]}),
		],
		[hit, missed]
	)
	var fire := _animation(
		"R/Fire",
		0,
		[
			_frame(
				{
					0: [3, -3, 5, 150, 45, 1, 102, 1],
					1: [-1, 0, 0, 100, 0, 0, 255, 0],
					2: [4, 2, 2, 100, 0, 0, 255, 7],
					3: [-2, 0, 0, 100, 0, 0, 255, 0],
					15: [0, 10, -6, 120, 0, 0, 255, 0],
				}
			),
			_frame({0: [3, 0, 0, 100, 0, 0, 255, 0]}),
		],
		[
			_timing(0, {"name": ""}, 0, 1, [255, 0, 0, 102], 5),
			_timing(1, {"name": ""}, 0, 2, [0, 0, 255, 255], 6),
			_timing(1, {"name": ""}, 1, 3, [0, 0, 0, 0], 3),
		],
		390
	)
	var swing := _animation(
		"N/Swing", 2, [_frame({0: [0, 0, 0, 100, 0, 0, 255, 0]}, 2)], [], 0, "missing"
	)
	_write("Data/Animations.rxdata", [null, screen, fire, swing])
	_write("Data/Game_MTAT.dat", {1: 2, 2: null, 5: 0, 7: 9})
	_write("Data/Game_MTAU.dat", {3: 3, 6: 3})
	_move("tackle", 1, "physical")
	_move("growl", 2, "status")
	_move("swing", 3, "physical")
	_move("calm_mind", 4, "status")
	_move("ghost_hit", 5, "special")
	_move("shield", 6, "status")
	_move("far_hit", 7, "physical")
	_move("new_hit", 8, "special")
	DirAccess.make_dir_recursive_absolute(_root + "graphics/animations")
	Image.create(960, 192, false, Image.FORMAT_RGBA8).save_png(
		_root + "graphics/animations/Sheet.png"
	)
	_sandbox.write("audio/se/Hit.ogg", "OggS")
	_sandbox.write("audio/se/Miss.ogg", "OggS")


func after_test() -> void:
	_sandbox.cleanup()


func _importer() -> StudioAnimations:
	var made := StudioAnimations.new(_root + "Data")
	made.animations_folder = _root + "game/graphics/animations"
	made.sounds_folder = _root + "game/audio/effects"
	made.config_path = _root + "game/config/battle_animations.json"
	return made


func _write(relative: String, value: Variant) -> void:
	var file := FileAccess.open(_sandbox.write(relative, ""), FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of(value))
	file.close()


func _move(id: String, number: int, category: String) -> void:
	_sandbox.write_json(
		"Data/Studio/moves/%s.json" % id,
		{"klass": "Move", "id": number, "dbSymbol": id, "category": category}
	)


## An RPG Maker animation.
static func _animation(
	name: String, position: int, frames: Array, timings: Array, hue := 0, sheet := "sheet"
) -> Dictionary:
	return {
		"class": "RPG::Animation",
		"name": name,
		"animation_name": sheet,
		"animation_hue": hue,
		"position": position,
		"frame_max": frames.size(),
		"frames": frames,
		"timings": timings,
	}


## A frame of `cells` (cell -> its 8 fields), in a Table `across` cells wide;
## the cells not given empty.
static func _frame(cells: Dictionary, across := 16) -> Dictionary:
	var data := PackedByteArray()
	data.resize(20 + 2 * across * 8)
	var header := [2, across, 8, 1, across * 8]
	for at in header.size():
		data.encode_s32(4 * at, header[at])
	for cell in across:
		for field in 8:
			var value: int = cells[cell][field] if cells.has(cell) else (-1 if field == 0 else 0)
			data.encode_s16(20 + 2 * (cell + field * across), value)
	return {
		"class": "RPG::Animation::Frame",
		"cell_max": cells.size(),
		"cell_data": {"class": "Table", "dumped": data}
	}


## A timing at `frame`: its sound, condition, flash scope, colour and
## duration.
static func _timing(
	frame: int, sound: Dictionary, condition: int, scope := 0, colour := [0, 0, 0, 0], length := 0
) -> Dictionary:
	var bytes := PackedByteArray()
	bytes.resize(32)
	for at in 4:
		bytes.encode_double(8 * at, colour[at])
	var audio := {"class": "RPG::AudioFile", "volume": 100, "pitch": 100}
	audio.merge(sound, true)
	return {
		"class": "RPG::Animation::Timing",
		"frame": frame,
		"se": audio,
		"flash_scope": scope,
		"flash_color": {"class": "Color", "dumped": bytes},
		"flash_duration": length,
		"condition": condition,
	}


func test_each_move_plays_its_tables_animations_an_unnamed_damaging_one_the_default_hit() -> void:
	var importer := _importer()
	(
		assert_dict(importer.rows())
		. is_equal(
			{
				"tackle": {"target": "002_fire.tres"},
				# Named with nothing to play: an empty row, no default.
				"growl": {},
				"swing": {"user": "003_swing_user.tres", "target": "001_ecras_face.tres"},
				"ghost_hit": {},
				"shield": {"user": "003_swing_user.tres"},
				"far_hit": {},
			}
		)
	)
	# Those no table names (`new_hit`, `calm_mind`) play their default: the
	# generic hit for a damaging one, nothing for a status one.
	(
		assert_dict(importer.defaults())
		. is_equal(
			{
				"physical": {"target": "001_ecras_face.tres"},
				"special": {"target": "001_ecras_face.tres"},
			}
		)
	)
	assert_array(importer.problems).is_equal(
		["move ghost_hit: no animation 0", "move far_hit: no animation 9"]
	)
	(
		assert_dict(importer.uses())
		. is_equal(
			{
				"002_fire.tres": [2, false],
				"003_swing_user.tres": [3, true],
				"001_ecras_face.tres": [1, false],
			}
		)
	)


func test_without_the_target_s_table_no_move_plays_the_generic_hit() -> void:
	DirAccess.remove_absolute(_root + "Data/Game_MTAT.dat")
	var importer := _importer()
	assert_dict(importer.rows()).is_equal(
		{"swing": {"user": "003_swing_user.tres"}, "shield": {"user": "003_swing_user.tres"}}
	)
	assert_dict(importer.defaults()).is_empty()
	assert_bool(importer.uses().has("001_ecras_face.tres")).is_false()


func test_the_generic_hit_is_written_though_only_the_defaults_name_it() -> void:
	_write("Data/Game_MTAU.dat", {})
	var importer := _importer()
	assert_bool(importer.rows().has("swing")).is_false()
	assert_array(importer.uses()["001_ecras_face.tres"]).is_equal([1, false])
	_write("Data/Animations.rxdata", [null, null])
	assert_dict(_importer().defaults()).is_empty()


func test_a_screen_animation_stands_on_the_screen_its_picture_put_at_a_point() -> void:
	var made := _importer().animation(1, false)
	assert_int(made.frames.size()).is_equal(2)
	assert_int(made.columns).is_equal(5)
	assert_int(made.reverse).is_equal(WgBattleAnimation.Reverse.MIRROR)
	assert_int(made.anchor).is_equal(WgBattleAnimation.Anchor.MIDDLE)
	var cell := WgBattleAnimation.cell_of(1, Vector2(72, -36), WgBattleAnimation.Focus.SCREEN)
	cell[WgBattleAnimation.ZOOM_X] = 0.5
	cell[WgBattleAnimation.ZOOM_Y] = 0.5
	# The picture's point halved as the others', its shake kept.
	var still := WgBattleAnimation.cell_of(
		WgBattleAnimation.TARGET_PICTURE, Vector2(68, -36), WgBattleAnimation.Focus.SCREEN
	)
	var shaken := WgBattleAnimation.cell_of(
		WgBattleAnimation.TARGET_PICTURE, Vector2(76, -35), WgBattleAnimation.Focus.SCREEN
	)
	# The picture last: the other cells stand on it where it rests.
	assert_array(Array(made.frames[0])).is_equal(Array(cell + still))
	assert_array(Array(made.frames[1])).is_equal(Array(cell + shaken))
	assert_array(made.timings).is_equal(
		[{"frame": 1, "sound": "Hit.ogg", "volume": 0.8, "pitch": 1.3}]
	)


func test_a_picture_animation_s_cells_halved_zoomed_turned_blended_and_its_flashes() -> void:
	var made := _importer().animation(2, false)
	assert_int(made.anchor).is_equal(WgBattleAnimation.Anchor.TOP)
	assert_int(made.reverse).is_equal(WgBattleAnimation.Reverse.TURN_CELLS)
	assert_int(made.hue).is_equal(30)
	var target := WgBattleAnimation.Focus.TARGET
	# Halved rounding down, as the reference's: -3 is -2.
	var drawn := PackedFloat32Array([3, -2, 2, 0.75, 0.75, 45, 1, 102 / 255.0, 1, target])
	# A blending the reference does not know is the normal one.
	var plain := WgBattleAnimation.cell_of(4, Vector2(1, 1), target)
	plain[WgBattleAnimation.ZOOM_X] = 0.5
	plain[WgBattleAnimation.ZOOM_Y] = 0.5
	var picture := WgBattleAnimation.cell_of(
		WgBattleAnimation.TARGET_PICTURE, Vector2(5, -3), target
	)
	picture[WgBattleAnimation.ZOOM_X] = 1.2
	picture[WgBattleAnimation.ZOOM_Y] = 1.2
	assert_array(Array(made.frames[0])).is_equal(Array(drawn + plain + picture))
	# The picture stays where it was moved, the next frame's cells on it.
	var next := WgBattleAnimation.cell_of(3, Vector2.ZERO, target)
	next[WgBattleAnimation.ZOOM_X] = 0.5
	next[WgBattleAnimation.ZOOM_Y] = 0.5
	assert_array(Array(made.frames[1])).is_equal(Array(picture + next))
	(
		assert_array(made.timings)
		. is_equal(
			[
				{
					"frame": 0,
					"flash": "picture",
					"color": Color(1, 0, 0, 102 / 255.0),
					"seconds": 10 / 60.0
				},
				{"frame": 1, "flash": "screen", "color": Color(0, 0, 1, 1), "seconds": 12 / 60.0},
				{"frame": 1, "flash": "hide", "seconds": 6 / 60.0},
			]
		)
	)


func test_a_user_s_part_stands_on_its_user_and_a_narrow_table_moves_no_picture() -> void:
	var importer := _importer()
	var made := importer.animation(3, true)
	assert_int(made.anchor).is_equal(WgBattleAnimation.Anchor.BOTTOM)
	assert_int(made.reverse).is_equal(WgBattleAnimation.Reverse.NEVER)
	var cell := WgBattleAnimation.cell_of(0, Vector2.ZERO, WgBattleAnimation.Focus.USER)
	cell[WgBattleAnimation.ZOOM_X] = 0.5
	cell[WgBattleAnimation.ZOOM_Y] = 0.5
	assert_array(Array(made.frames[0])).is_equal(Array(cell))
	assert_object(made.sheet).is_null()


func test_a_name_s_flags_turn_it_as_the_reference_reads_them() -> void:
	var cases := {
		"M/a": WgBattleAnimation.Reverse.MIRROR,
		"RM/a": WgBattleAnimation.Reverse.MIRROR,
		"NM/a": WgBattleAnimation.Reverse.NEVER,
		"R/a": WgBattleAnimation.Reverse.TURN_CELLS,
		"F/a": WgBattleAnimation.Reverse.TURN,
		"m/a": WgBattleAnimation.Reverse.TURN,
		"M/": WgBattleAnimation.Reverse.TURN,
		"/M": WgBattleAnimation.Reverse.TURN,
		"M/a/b": WgBattleAnimation.Reverse.TURN,
		"M": WgBattleAnimation.Reverse.TURN,
	}
	for name: String in cases:
		assert_int(StudioAnimations.reverse_of(name)).override_failure_message(name).is_equal(
			cases[name]
		)


func test_its_sheets_sounds_animations_and_rows_are_written_a_row_there_kept() -> void:
	_sandbox.write_json(
		"game/config/battle_animations.json",
		{"moves": {"tackle": {"target": "mine.png"}}, "other": 1}
	)
	var importer := _importer()
	var written := importer.write_media()
	written.sort()
	(
		assert_array(written)
		. is_equal(
			[
				_root + "game/audio/effects/Hit.ogg",
				_root + "game/graphics/animations/Sheet.png",
			]
		)
	)
	assert_int(importer.write_animations()).is_equal(3)
	var made := load(_root + "game/graphics/animations/001_ecras_face.tres") as WgBattleAnimation
	assert_object(made.sheet).is_not_null()
	assert_int(made.frames.size()).is_equal(2)
	assert_str(importer.write_config()).is_equal(_root + "game/config/battle_animations.json")
	var table: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_root + "game/config/battle_animations.json")
	)
	assert_float(table["other"]).is_equal(1.0)
	(
		assert_dict(table["moves"])
		. is_equal(
			{
				"tackle": {"target": "mine.png"},
				"growl": {},
				"swing": {"user": "003_swing_user.tres", "target": "001_ecras_face.tres"},
				"ghost_hit": {},
				"shield": {"user": "003_swing_user.tres"},
				"far_hit": {},
			}
		)
	)
	assert_array((table["defaults"] as Dictionary).keys()).is_equal(["physical", "special"])
	# Again: nothing to add.
	assert_str(importer.write_config()).is_empty()


func test_the_game_s_own_rows_are_laid_over_the_import_s_each_time() -> void:
	var extras := {
		"defaults": {"special": {"target": "ray.tres"}, "fire_special": {"target": "fire.tres"}},
		"moves": {"tackle": {"target": "mine.tres"}},
		"terrains": {"misty_terrain": "mist.png"},
		"stats": 3,
	}
	for import in 2:
		var path := _importer().write_config({}, extras)
		# Written once: the second time, nothing changed.
		assert_bool(path.is_empty()).is_equal(import == 1)
		var table: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(_root + "game/config/battle_animations.json")
		)
		(
			assert_dict(table["defaults"])
			. is_equal(
				{
					"physical": {"target": "001_ecras_face.tres"},
					"special": {"target": "ray.tres"},
					"fire_special": {"target": "fire.tres"},
				}
			)
		)
		assert_dict(table["moves"]["tackle"]).is_equal({"target": "mine.tres"})
		assert_dict(table["moves"]["shield"]).is_equal({"user": "003_swing_user.tres"})
		assert_dict(table["terrains"]).is_equal({"misty_terrain": "mist.png"})
		assert_bool(table.has("stats")).is_false()


func test_a_sound_studio_has_not_is_reported() -> void:
	DirAccess.remove_absolute(_root + "audio/se/Hit.ogg")
	var importer := _importer()
	assert_array(importer.animation(1, false).timings).is_empty()
	importer.animation(1, false)
	assert_array(importer.problems).is_equal(["animation 1: no sound hit"])


func test_a_config_not_an_object_is_left_and_reported() -> void:
	_sandbox.write("game/config/battle_animations.json", "[1]")
	var importer := _importer()
	assert_str(importer.write_config()).is_empty()
	assert_array(importer.problems).contains(
		[_root + "game/config/battle_animations.json: not a JSON object, left as it is"]
	)


func test_the_effects_play_the_animations_the_reference_names_a_cell_past_its_sheet_left_out(
) -> void:
	var animations := []
	animations.resize(567)
	var cells := {0: [2, 80, -16, 100, 0, 0, 255, 0], 1: [5120, 0, 0, 100, 0, 0, 255, 0]}
	animations[476] = _animation("Flinch", 0, [_frame(cells)], [])
	animations[494] = _animation("N/Sand", 3, [_frame(cells)], [], 0, "missing")
	_write("Data/Animations.rxdata", animations)
	var importer := _importer()
	assert_dict(importer.effects()).is_equal(
		{"flinch": "476_flinch.tres", "sand_spit": "494_sand.tres"}
	)
	assert_array(importer.uses().keys()).contains(["476_flinch.tres", "494_sand.tres"])
	# Its sheet of 5 patterns: the 5120th draws nothing, as the reference's.
	importer.write_media()
	var flinch := importer.animation(476, false)
	assert_int(flinch.cells_in(0)).is_equal(1)
	assert_float(flinch.frames[0][WgBattleAnimation.PATTERN]).is_equal(2.0)
	# Without its sheet, each kept.
	assert_int(importer.animation(494, false).cells_in(0)).is_equal(2)
	importer.write_animations()
	assert_str(importer.write_config()).is_equal(_root + "game/config/battle_animations.json")
	var table: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_root + "game/config/battle_animations.json")
	)
	assert_dict(table["effects"]).is_equal(importer.effects())
	# The other tables' effect beside them.
	importer.write_config({"effects": {"shiny": "shiny.tres"}})
	table = JSON.parse_string(
		FileAccess.get_file_as_string(_root + "game/config/battle_animations.json")
	)
	assert_dict(table["effects"]).is_equal(
		{"flinch": "476_flinch.tres", "sand_spit": "494_sand.tres", "shiny": "shiny.tres"}
	)


func test_the_other_tables_rows_are_added_a_row_there_kept() -> void:
	_sandbox.write_json(
		"game/config/battle_animations.json",
		{"moves": {"tackle": {"target": "mine.png"}}, "statuses": {"burn": "mine.png"}}
	)
	var importer := _importer()
	var rows := {"statuses": {"burn": "status/burn.tres", "poison": "status/poison.tres"}}
	assert_str(importer.write_config(rows)).is_equal(_root + "game/config/battle_animations.json")
	var table: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_root + "game/config/battle_animations.json")
	)
	assert_dict(table["statuses"]).is_equal({"burn": "mine.png", "poison": "status/poison.tres"})
	assert_bool(table.has("effects")).is_false()
	# A table not an object: left, the others added.
	_sandbox.write_json("game/config/battle_animations.json", {"moves": [], "stats": {}})
	assert_str(importer.write_config({"stats": {"rise": "up.tres"}})).is_not_empty()
	table = JSON.parse_string(
		FileAccess.get_file_as_string(_root + "game/config/battle_animations.json")
	)
	assert_array(table["moves"]).is_empty()
	assert_dict(table["stats"]).is_equal({"rise": "up.tres"})
	assert_array(importer.problems).contains(
		[_root + "game/config/battle_animations.json: its moves not an object, left as they are"]
	)
