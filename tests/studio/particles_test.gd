extends GdUnitTestSuite

# Studio's particles made the engine's (feature 22, step 6), from a tiny
# Studio project the tests write.

const World := preload("res://tests/support/walking_world.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")
const StudioParticles := preload("res://addons/wildgrass/studio/studio_particles.gd")

var _world: World
var _root := ""


func before_test() -> void:
	_world = World.new(self)
	_root = _world.sandbox.root
	var stay := {&"max_counter": 2, &"data": [{&"state": &"leave"}], &"loop": false}
	var leave := {&"max_counter": 1, &"data": [], &"loop": false}
	var exclamation := {
		&"enter":
		{
			&"max_counter": 3,
			&"loop": false,
			&"data":
			[
				{
					&"file": "emotions",
					&"rect": [0, 0, 16, 16],
					&"zoom": 1,
					&"position": &"center_pos",
					&"add_z": -1,
					&"oy_offset": 0,
					&"se_play": "audio/particles/se_exclamation"
				},
				null,
				{&"oy_offset": 2, &"add_z": 64, &"set_z": -1},
			]
		},
		&"stay": stay,
		&"leave": leave,
	}
	var music := {
		&"enter":
		{
			&"max_counter": 60,
			&"loop": false,
			&"data":
			[
				{
					&"file": "emotions",
					&"rect": [32, 16, 16, 16],
					&"position": &"character_pos",
					&"se_play": "audio/particles/music",
					&"on_chara_move_end": {&"state": &"leave"}
				}
			]
		},
		&"stay": stay,
		&"leave": leave,
	}
	var grass := {&"enter": leave, &"stay": leave, &"leave": leave}
	var file := FileAccess.open(
		_world.sandbox.write("Data/Animations/Particles.dat", ""), FileAccess.WRITE
	)
	file.store_buffer(
		Writer.bytes_of(
			[{1: grass, 3: grass, &"exclamation": exclamation, &"music": music}, {&"puddle": grass}]
		)
	)
	file.close()
	_world.sandbox.write(
		"Data/configs/display_config.json",
		JSON.stringify({"tilemapSettings": {"characterTileZoom": 0.5}})
	)
	_world.sandbox.write("audio/particles/se_exclamation.wav", "RIFF")
	DirAccess.make_dir_recursive_absolute(_root + "graphics/particles")
	Image.create(128, 48, false, Image.FORMAT_RGBA8).save_png(
		_root + "graphics/particles/emotions.png"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _importer() -> StudioParticles:
	var made := StudioParticles.new(_root + "Data")
	made.particles_folder = _root + "game/particles"
	made.pictures_folder = _root + "game/graphics/particles"
	made.sounds_folder = _root + "game/audio/effects/particles"
	return made


func test_the_particles_named_are_written_with_their_pictures_and_sounds() -> void:
	var importer := _importer()
	var written := importer.write_media()
	written.sort()
	assert_array(written).is_equal(
		[
			_root + "game/audio/effects/particles/se_exclamation.wav",
			_root + "game/graphics/particles/emotions.png"
		]
	)
	assert_int(importer.write_particles()).is_equal(4)
	var made := load(_root + "game/particles/exclamation.tres") as WgParticle
	var first: Dictionary = made.enter.actions[0]
	(
		assert_array(
			[made.enter.ticks, made.enter.loop, made.enter.actions.size(), made.enter.actions[1]]
		)
		. is_equal([3, false, 3, null])
	)
	assert_object(first["texture"]).is_not_null()
	first.erase("texture")
	# Studio's depth in its screen units, half a game pixel each at its zoom.
	assert_dict(first).is_equal(
		{
			"rect": Rect2i(0, 0, 16, 16),
			"zoom": 1,
			"place": &"center",
			"z": -0.5,
			"offset_y": 0,
			"sound": "particles/se_exclamation"
		}
	)
	# Studio's absolute depth below its ground tiles, as the reference's below its own.
	assert_dict(made.enter.actions[2]).is_equal({"offset_y": 2, "z": 32.0, "z_index": -2})
	(
		assert_array([made.stay.ticks, made.stay.actions, made.leave.ticks, made.leave.actions])
		. is_equal([2, [{"state": &"leave"}], 1, []])
	)
	var music := load(_root + "game/particles/music.tres") as WgParticle
	var shown: Dictionary = music.enter.actions[0]
	assert_array([shown.get("place"), shown.has("sound"), shown.has("on_chara_move_end")]).is_equal(
		[&"character", false, false]
	)


func test_a_terrain_s_particles_are_written_in_its_set() -> void:
	var importer := _importer()
	importer.write_particles()
	assert_object(load(_root + "game/particles/terrain_1/puddle.tres") as WgParticle).is_not_null()
	assert_bool(FileAccess.file_exists(_root + "game/particles/puddle.tres")).is_false()


func test_the_grass_s_numbered_particles_are_written_by_its_tags_names() -> void:
	_importer().write_particles()
	assert_object(load(_root + "game/particles/grass.tres") as WgParticle).is_not_null()
	assert_bool(FileAccess.file_exists(_root + "game/particles/3.tres")).is_false()


func test_what_the_engine_does_not_take_is_reported() -> void:
	var importer := _importer()
	importer.write_media()
	importer.write_particles()
	(
		assert_array(importer.problems)
		. contains_exactly_in_any_order(
			[
				"particle 3 of terrain 0 left: numbered",
				"particle music: no sound audio/particles/music",
				"particle music: its on_chara_move_end left",
			]
		)
	)


func test_a_sound_named_in_another_case_is_found_and_copied_under_its_file_name() -> void:
	var leave := {&"max_counter": 1, &"data": [], &"loop": false}
	var stepping := func(sound: String) -> Dictionary:
		return {
			&"enter": {&"max_counter": 1, &"loop": false, &"data": [{&"se_play": sound}]},
			&"stay": leave,
			&"leave": leave
		}
	var file := FileAccess.open(
		_world.sandbox.write("Data/Animations/Particles.dat", ""), FileAccess.WRITE
	)
	file.store_buffer(
		Writer.bytes_of(
			[
				{
					&"puddle": stepping.call("audio/particles/step_Puddle"),
					&"tune": stepping.call("audio/particles/tune")
				}
			]
		)
	)
	file.close()
	_world.sandbox.write("audio/particles/step_puddle.wav", "RIFF")
	# Studio plays a sound in a format the engine does not take: left.
	_world.sandbox.write("audio/particles/tune.mid", "MThd")
	var importer := _importer()
	assert_array(importer.write_media()).is_equal(
		[_root + "game/audio/effects/particles/step_puddle.wav"]
	)
	assert_int(importer.write_particles()).is_equal(2)
	var made := load(_root + "game/particles/puddle.tres") as WgParticle
	assert_dict(made.enter.actions[0]).is_equal({"sound": "particles/step_puddle"})
	assert_array(importer.problems).contains_exactly(
		["particle tune: no sound audio/particles/tune"]
	)
