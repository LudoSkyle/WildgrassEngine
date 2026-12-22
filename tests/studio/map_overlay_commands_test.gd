extends GdUnitTestSuite

# RPG Maker's commands of the map's panorama, fog and animations in a Studio
# project (feature 48): Change Map Settings' panorama and fog (204 kinds 0
# and 1), Change Fog Color Tone (205), Change Fog Opacity (206) and Show
# Animation (207) as the engine's commands; the pictures they show copied
# beside the tilesets', the animations they play written as the moves'.

const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const Events := preload("res://tests/studio/events_test.gd")
const MoveAnimations := preload("res://tests/studio/move_animations_test.gd")
const World := preload("res://tests/studio/support/studio_maps_world.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")

var _events := StudioEvents.new("")


func before_test() -> void:
	_events = StudioEvents.new("")


func _built(code: int, parameters: Array) -> WgEventCommand:
	return _events.build_commands([Events.command(code, parameters)])[0]


## A tone as Studio keeps it: four doubles.
static func _tone(values: Array) -> Dictionary:
	var data := PackedByteArray()
	data.resize(32)
	for at in 4:
		data.encode_double(8 * at, values[at])
	return {"class": "Tone", "data": data}


func test_change_map_settings_panorama_is_the_engine_s_none_for_no_name() -> void:
	var picture := ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
	var asked: Array[String] = []
	_events.texture_of = func(path: String) -> Texture2D:
		asked.append(path)
		return picture if path == "res://maps/panoramas/night_sky.png" else null

	# Its name in lower case, as the tilesets' panoramas.
	assert_object((_built(204, [0, "Night_Sky", 0]) as WgEventPanorama).picture).is_same(picture)
	assert_object((_built(204, [0, "", 0]) as WgEventPanorama).picture).is_null()
	assert_array(_events.problems).is_empty()
	assert_object((_built(204, [0, "gone", 0]) as WgEventPanorama).picture).is_null()
	assert_array(_events.problems).is_equal(["no picture res://maps/panoramas/gone.png"])
	assert_array(asked).is_equal(
		["res://maps/panoramas/night_sky.png", "res://maps/panoramas/gone.png"]
	)
	assert_int(_events.raw_counts.size()).is_equal(0)


func test_change_map_settings_fog_is_the_engine_s_in_rpg_maker_s_units() -> void:
	var picture := ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
	_events.texture_of = func(path: String) -> Texture2D:
		return picture if path == "res://maps/fogs/mist.png" else null

	# Its name, hue (ignored), opacity, blend, zoom and drift.
	var fog := (_built(204, [1, "Mist", 120, 51, 2, 200, 4, -2]) as WgEventMapFog).fog
	assert_object(fog.picture).is_same(picture)
	assert_float(fog.opacity).is_equal_approx(0.2, 0.0001)
	assert_int(fog.blend).is_equal(WgOverlay.Blend.SUBTRACT)
	assert_float(fog.zoom).is_equal(2.0)
	assert_vector(fog.drift).is_equal(Vector2(15, -7.5))
	assert_float(fog.map_speed).is_equal(0.5)
	assert_object((_built(204, [1, "", 0, 64, 0, 100, 0, 0]) as WgEventMapFog).fog).is_null()
	assert_array(_events.problems).is_empty()
	# A picture the game lacks: none, reported.
	assert_object((_built(204, [1, "gone", 0, 64, 0, 100, 0, 0]) as WgEventMapFog).fog).is_null()
	assert_array(_events.problems).is_equal(["no picture res://maps/fogs/gone.png"])
	# Its numbers missing: kept raw.
	assert_object(_built(204, [1, "Mist", 0]) as WgEventRaw).is_not_null()


func test_the_fog_s_tone_and_opacity_go_over_rpg_maker_s_duration() -> void:
	var toned := _built(205, [_tone([-68.0, 34.0, 255.0, 17.0]), 15]) as WgEventFogTone
	assert_vector(toned.tone).is_equal(Vector4(-68, 34, 255, 17))
	assert_float(toned.seconds).is_equal(0.5)
	var faded := _built(206, [51, 30]) as WgEventFogOpacity
	assert_float(faded.opacity).is_equal_approx(0.2, 0.0001)
	assert_float(faded.seconds).is_equal(1.0)
	assert_float((_built(206, [300, 0]) as WgEventFogOpacity).opacity).is_equal(1.0)
	assert_float((_built(206, [-5, 0]) as WgEventFogOpacity).opacity).is_equal(0.0)
	assert_int(_events.raw_counts.size()).is_equal(0)


func test_show_animation_plays_the_animation_of_its_number_on_its_character() -> void:
	var flame := WgBattleAnimation.new()
	var asked: Array[int] = []
	_events.battle_animation_of = func(number: int) -> WgBattleAnimation:
		asked.append(number)
		return flame if number == 4 else null

	var shown := _built(207, [-1, 4]) as WgEventCharacterAnimation
	assert_int(shown.character).is_equal(-1)
	assert_object(shown.animation).is_same(flame)
	assert_int((_built(207, [3, 4]) as WgEventCharacterAnimation).character).is_equal(3)
	# None (0): nothing played, nothing asked.
	assert_object((_built(207, [0, 0]) as WgEventCharacterAnimation).animation).is_null()
	assert_array(_events.problems).is_empty()
	assert_object((_built(207, [0, 9]) as WgEventCharacterAnimation).animation).is_null()
	assert_array(_events.problems).is_equal(["no animation 9"])
	assert_array(asked).is_equal([4, 4, 9])
	assert_int(_events.raw_counts.size()).is_equal(0)


func test_the_panoramas_fogs_and_animations_events_show_are_listed_once() -> void:
	var lists := [
		[
			Events.command(204, [0, "sky", 0]),
			Events.command(204, [1, "mist", 0, 64, 0, 100, 0, 0]),
			Events.command(204, [1, "", 0, 64, 0, 100, 0, 0]),
			Events.command(204, [2, "back_forest"]),
			Events.command(204, [0, "sky", 0]),
			Events.command(204, [3, "odd"]),
			Events.command(207, [0, 4]),
			Events.command(207, [-1, 0]),
		],
		[Events.command(207, [2, 4]), Events.command(207, [1, 7])],
	]
	assert_array(StudioEvents.pictures_of(lists)).is_equal(
		[["panoramas", "sky"], ["fogs", "mist"], ["battlebacks", "back_forest"]]
	)
	assert_array(StudioEvents.animations_of(lists)).is_equal([4, 7])
	assert_str(_events.picture_path("fogs", "Mist", "png")).is_equal("res://maps/fogs/mist.png")
	assert_str(_events.picture_path("pictures", "Intro")).is_equal(
		"res://graphics/pictures/Intro.png"
	)


func test_an_event_s_panorama_and_fog_are_copied_beside_the_tilesets() -> void:
	var world := World.new(self)
	for file: String in ["graphics/panoramas/Sky.png", "graphics/fogs/MIST.png"]:
		world.sandbox.write(file, "x")
	var shows := (
		Events
		. event(
			[
				(
					Events
					. page(
						[
							Events.command(204, [0, "sky", 0]),
							Events.command(204, [1, "Mist", 0, 64, 0, 100, 0, 0]),
							Events.command(204, [1, "fog_lost", 0, 64, 0, 100, 0, 0]),
						]
					)
				)
			]
		)
	)
	var file := FileAccess.open(world.data + "Map001.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of({"class": "RPG::Map", "events": {1: shows}}))
	file.close()

	var written := world.importer.write_media(["map001"])
	written.sort()
	assert_array(written).is_equal(
		[world.sandbox.root + "maps/fogs/mist.png", world.sandbox.root + "maps/panoramas/sky.png"]
	)
	assert_bool(world.importer.problems.has("no picture graphics/fogs/fog_lost.png")).is_true()
	assert_array(world.importer.write_media(["map001"])).is_empty()
	world.root.free()
	world.cleanup()


func test_the_animations_events_show_are_copied_written_once_and_found() -> void:
	var world := World.new(self)
	var flame := MoveAnimations._animation(
		"R/Flame",
		0,
		[MoveAnimations._frame({0: [0, 0, 0, 100, 0, 0, 255, 0]})],
		[
			MoveAnimations._timing(0, {"name": "hit"}, 0),
			MoveAnimations._timing(1, {"name": "gone"}, 0)
		],
		0,
		"Fire"
	)
	var file := FileAccess.open(world.data + "Animations.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of([null, null, flame]))
	file.close()
	var shows := Events.event(
		[Events.page([Events.command(207, [-1, 2]), Events.command(207, [0, 5])])]
	)
	file = FileAccess.open(world.data + "Map001.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of({"class": "RPG::Map", "events": {1: shows}}))
	file.close()
	Image.create(192, 192, false, Image.FORMAT_RGBA8).save_png(
		world.sandbox.write("graphics/animations/fire.png", "")
	)
	world.sandbox.write("audio/se/Hit.ogg", "OggS")
	var folder := world.sandbox.root + "game/graphics/animations"
	var reader := world.importer.events
	reader.animations_folder = folder
	world.importer.audio_folder = world.sandbox.root + "game/audio"

	# Copied with the events' pictures and sounds; animation 5 Studio lacks.
	var written := world.importer.write_media(["map001"])
	written.sort()
	(
		assert_array(written)
		. is_equal(
			[
				world.sandbox.root + "game/audio/effects/Hit.ogg",
				folder + "/fire.png",
			]
		)
	)
	assert_array(world.importer.problems).is_empty()
	# A reader that writes none (the report's) finds none written.
	var path := folder + "/002_flame.tres"
	var other := StudioEvents.new(world.data)
	other.animations_folder = folder
	assert_object(other.battle_animation(2)).is_null()
	assert_bool(FileAccess.file_exists(path)).is_false()
	var built := reader.build_commands([Events.command(207, [-1, 2])])
	var played := (built[0] as WgEventCharacterAnimation).animation
	assert_str(played.resource_path).is_equal(path)
	assert_int(played.frames.size()).is_equal(1)
	# Played on its target, as a move's on its target.
	var on_target := reader.studio_animations().animation(2, false)
	assert_array(Array(played.frames[0])).is_equal(Array(on_target.frames[0]))
	assert_object(played.sheet).is_not_null()
	assert_str(other.battle_animation(2).resource_path).is_equal(path)
	# Written once: gone, it is not written again.
	DirAccess.remove_absolute(path)
	reader.battle_animation(2)
	assert_bool(FileAccess.file_exists(path)).is_false()
	reader.build_commands([Events.command(207, [0, 5])])
	assert_array(world.importer.problems).is_equal(["animation 2: no sound gone", "no animation 5"])
	world.root.free()
	world.cleanup()
