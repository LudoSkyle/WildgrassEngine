extends GdUnitTestSuite

# Studio's other battle animations made the engine's (feature 47, PR 4),
# from a tiny Studio project the tests write: the status and stat sheets
# as forms standing on the Pokémon's foot, the weathers' animations as
# scenes, the terrains' pictures as their veils, and the config's rows.

const Sandbox := preload("res://tests/support/sandbox.gd")
const Tables := preload("res://addons/wildgrass/studio/studio_animation_tables.gd")

var _sandbox: Sandbox
var _root := ""


func before_test() -> void:
	_sandbox = Sandbox.new()
	_root = _sandbox.root
	DirAccess.make_dir_recursive_absolute(_root + "Data")
	_picture("graphics/animations/status/poison.png", Vector2i(120, 100))
	_picture("graphics/animations/status/confusion.png", Vector2i(24, 12))
	_picture("graphics/animations/stat_up.png", Vector2i(2400, 2000))
	_picture("graphics/animations/shiny.png", Vector2i(1800, 1500))
	for picture: String in ["rain_drop", "hexagon-blurry", "sunny-ray", "sandstorm-grain", "ice"]:
		_picture("graphics/animations/weather/%s.png" % picture, Vector2i(8, 8))
	_picture("graphics/battlebacks/terrain/grassy_terrain.png", Vector2i(448, 364))
	_sandbox.write("audio/se/moves/poison.mp3", "ID3")
	_sandbox.write("audio/se/rain_battle.ogg", "OggS")
	_sandbox.write("audio/se/sunny_battle.ogg", "OggS")
	_sandbox.write("audio/se/sandstorm_battle.ogg", "OggS")


func after_test() -> void:
	_sandbox.cleanup()


func _picture(relative: String, size: Vector2i) -> void:
	DirAccess.make_dir_recursive_absolute((_root + relative).get_base_dir())
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.4, 0.8, 0.2, 0.5))
	image.save_png(_root + relative)


func _tables() -> Tables:
	var made := Tables.new(_root + "Data")
	made.animations_folder = _root + "game/graphics/animations"
	made.sounds_folder = _root + "game/audio/effects"
	return made


## The keys of the track of `path` in `animation`: `[time, value…]`.
static func _keys_of(animation: Animation, path: String) -> Array:
	var track := animation.find_track(NodePath(path), Animation.TYPE_VALUE)
	var keys := []
	for at in animation.track_get_key_count(track):
		keys.append_array(
			[animation.track_get_key_time(track, at), animation.track_get_key_value(track, at)]
		)
	return keys


## `weather`'s scene, made: its root, its animation.
func _scene(weather: String) -> Array:
	var root := _tables().scene(weather).instantiate() as WgBattleAnimationScene
	var animator := root.get_node(^"AnimationPlayer") as AnimationPlayer
	return [root, animator.get_animation(&"player")]


static func _named(root: Node, prefix: String) -> Array[Node]:
	return root.get_children().filter(
		func(each: Node) -> bool: return each.name.begins_with(prefix)
	)


func test_a_status_sheet_is_a_form_of_its_cells_on_the_foot_its_sound_first() -> void:
	var made := _tables().form("status/poison.png")
	assert_object(made.cell_size).is_equal(Vector2i(10, 10))
	assert_int(made.columns).is_equal(12)
	assert_int(made.anchor).is_equal(WgBattleAnimation.Anchor.FOOT)
	assert_int(made.reverse).is_equal(WgBattleAnimation.Reverse.NEVER)
	# Its 120 cells but the last, over 1.2 seconds, blank ones too.
	assert_int(made.frames.size()).is_equal(119)
	assert_float(made.length()).is_equal_approx(1.2, 0.0001)
	var first := WgBattleAnimation.cell_of(0, Vector2(-3, 3), WgBattleAnimation.Focus.USER)
	assert_array(Array(made.frames[0])).is_equal(Array(first))
	assert_float(made.frames[118][WgBattleAnimation.PATTERN]).is_equal(118.0)
	assert_array(made.timings).is_equal(
		[{"frame": 0, "sound": "poison.mp3", "volume": 1.0, "pitch": 1.0}]
	)


func test_confusion_and_the_stats_sheets_are_zoomed_their_cells_cut_from_their_picture() -> void:
	var confusion := _tables().form("status/confusion.png")
	assert_object(confusion.cell_size).is_equal(Vector2i(2, 1))
	assert_float(confusion.length()).is_equal_approx(2.0, 0.0001)
	assert_float(confusion.frames[0][WgBattleAnimation.ZOOM_X]).is_equal(0.5)
	assert_float(confusion.frames[0][WgBattleAnimation.Y]).is_equal(-29.0)
	var rise := _tables().form("stat_up.png")
	assert_object(rise.cell_size).is_equal(Vector2i(200, 200))
	assert_float(rise.length()).is_equal_approx(1.5, 0.0001)
	assert_float(rise.frames[5][WgBattleAnimation.ZOOM_Y]).is_equal(0.75)
	assert_object(Vector2(rise.frames[5][1], rise.frames[5][2])).is_equal(Vector2(-2, 10))
	# The stat's sound is the battle's own.
	assert_array(rise.timings).is_empty()


func test_the_shiny_sheet_s_cells_are_centred_over_the_foot_its_sound_the_battle_s() -> void:
	var made := _tables().form("shiny.png")
	assert_object(made.cell_size).is_equal(Vector2i(150, 150))
	assert_int(made.columns).is_equal(12)
	assert_int(made.frames.size()).is_equal(119)
	assert_float(made.length()).is_equal_approx(1.5, 0.0001)
	assert_int(made.reverse).is_equal(WgBattleAnimation.Reverse.NEVER)
	assert_float(made.frames[7][WgBattleAnimation.ZOOM_X]).is_equal(1.0)
	# Its bottom on the foot moved by its offset: its centre, half a cell
	# higher, at (-5, -20) from the foot.
	assert_int(made.anchor).is_equal(WgBattleAnimation.Anchor.FOOT)
	var bottom := Vector2(made.frames[7][WgBattleAnimation.X], made.frames[7][WgBattleAnimation.Y])
	assert_vector(bottom - Vector2(0, 75)).is_equal(Vector2(-5, -20))
	assert_array(made.timings).is_empty()


func test_the_rows_name_what_studio_has_toxic_poison_s_and_the_harsh_sun_the_sun_s() -> void:
	(
		assert_dict(_tables().rows())
		. is_equal(
			{
				"statuses":
				{
					"poison": "status/poison.tres",
					"toxic": "status/poison.tres",
					"confusion": "status/confusion.tres",
				},
				"stats": {"rise": "stat_up.tres"},
				"effects": {"shiny": "shiny.tres"},
				"weathers":
				{
					"rain": "weather/rain.tscn",
					"hardrain": "weather/hardrain.tscn",
					"sunny": "weather/sunny.tscn",
					"hardsun": "weather/sunny.tscn",
					"sandstorm": "weather/sandstorm.tscn",
					"hail": "weather/hail.tscn",
				},
				"terrains": {"grassy_terrain": "terrain/grassy_terrain.png"},
			}
		)
	)
	# The sun lacking a picture: none.
	DirAccess.remove_absolute(_root + "graphics/animations/weather/sunny-ray.png")
	var weathers: Dictionary = _tables().rows()["weathers"]
	assert_bool(weathers.has("sunny") or weathers.has("hardsun")).is_false()
	assert_bool(weathers.has("hail")).is_true()


func test_the_rain_falls_and_fades_over_1_5_seconds_its_sound_first() -> void:
	var made := _scene("rain")
	var root: WgBattleAnimationScene = made[0]
	var animation: Animation = made[1]
	assert_float(animation.length).is_equal(1.5)
	var drops := _named(root, "Drop")
	assert_int(drops.size()).is_equal(120)
	for drop: Sprite2D in drops.slice(0, 5):
		assert_bool(drop.centered).is_false()
		var keys := _keys_of(animation, "%s:position" % drop.name)
		var start: Vector2 = keys[1]
		assert_float(start.x).is_between(-100.0, 320.0)
		assert_float(start.y).is_between(-1200.0, -30.0)
		assert_array(keys).is_equal([0.0, start, 1.5, start + Vector2(100, 1440)])
		assert_array(_keys_of(animation, "%s:modulate" % drop.name)).is_equal(
			[0.0, Color.WHITE, 1.5, Color(1, 1, 1, 0)]
		)
	var sound := animation.find_track(^".", Animation.TYPE_METHOD)
	assert_float(animation.track_get_key_time(sound, 0)).is_equal(0.0)
	assert_dict(animation.track_get_key_value(sound, 0)).is_equal(
		{"method": &"sound", "args": [&"rain_battle.ogg", 0.8, 1.0]}
	)
	# None of its nodes put on a Pokémon.
	for part: NodePath in [^"User", ^"Target", ^"Between"]:
		assert_object(root.get_node_or_null(part)).is_null()
	root.free()
	var heavy: Node = _scene("hardrain")[0]
	assert_int(_named(heavy, "Drop").size()).is_equal(200)
	heavy.free()


func test_the_sun_opens_its_rays_its_hexagons_cross_the_screen_yellows_then_back() -> void:
	var made := _scene("sunny")
	var root: WgBattleAnimationScene = made[0]
	var animation: Animation = made[1]
	assert_float(animation.length).is_equal(2.2)
	assert_int(_named(root, "Ray").size()).is_equal(10)
	var hexagons := _named(root, "Hexagon")
	assert_int(hexagons.size()).is_equal(7)
	# The last one: after 1.3 seconds, done at 2.2.
	var last := _keys_of(animation, "Hexagon6:position")
	assert_float(last[0]).is_equal_approx(1.3, 0.0001)
	assert_float(last[2]).is_equal_approx(2.2, 0.0001)
	assert_array([last[1], last[3]]).is_equal([Vector2(-64, 30), Vector2(146, 180)])
	var scale := _keys_of(animation, "Hexagon6:scale")
	assert_object(scale[3]).is_equal(Vector2.ONE * 1.5)
	var shown := _keys_of(animation, "Hexagon0:modulate")
	var half := Color(1, 1, 1, 128 / 255.0)
	assert_array(shown.slice(4, 6)).is_equal([0.1, half])
	assert_float(shown[6]).is_equal_approx(0.7, 0.0001)
	assert_float(shown[8]).is_equal_approx(1.0, 0.0001)
	assert_object(shown[9]).is_equal(Color(1, 1, 1, 0))
	assert_array(_keys_of(animation, "Ray0:modulate")).is_equal(
		[0.0, half, 0.6, half, 0.9, Color(1, 1, 1, 0)]
	)
	var ray := _keys_of(animation, "Ray0:scale")
	assert_array(ray).is_equal([0.1, Vector2.ZERO, 0.9, Vector2.ONE * 3.0])
	assert_float((root.get_node(^"Ray0") as Sprite2D).rotation_degrees).is_between(-20.0, 30.0)
	# Its tone over everything, the pictures too.
	var tone := root.get_child(root.get_child_count() - 1) as ColorRect
	assert_str(String(tone.name)).is_equal("Tone")
	assert_object(tone.size).is_equal(Vector2(320, 240))
	var yellow := Color8(255, 255, 71)
	var full := Color(yellow, 96 / 255.0)
	assert_array(_keys_of(animation, "Tone:color")).is_equal(
		[0.0, Color(yellow, 0), 0.6, full, 1.6, full, 2.2, Color(yellow, 0)]
	)
	root.free()


func test_the_sandstorm_blows_its_grains_across_the_screen_sandy_then_back() -> void:
	var made := _scene("sandstorm")
	var root: WgBattleAnimationScene = made[0]
	var animation: Animation = made[1]
	assert_float(animation.length).is_equal(2.2)
	assert_int(_named(root, "Grain").size()).is_equal(24)
	var keys := _keys_of(animation, "Grain0:position")
	var start: Vector2 = keys[1]
	assert_float(start.x).is_between(-1500.0, -50.0)
	assert_array(keys).is_equal([0.2, start, 1.4, start + Vector2(1500, 0)])
	# Its colour over the white grain, as the reference means it; gone at 1.4.
	var tinted := Color.WHITE.lerp(Color8(151, 117, 58), 210 / 255.0)
	assert_array(_keys_of(animation, "Grain0:modulate")).is_equal(
		[0.0, tinted, 1.399, tinted, 1.4, Color(tinted, 0)]
	)
	var tone := _keys_of(animation, "Tone:color")
	assert_float((tone[3] as Color).a).is_equal_approx(164 / 255.0, 0.0001)
	root.free()


func test_the_hail_falls_turning_a_quarter_its_missing_sound_reported() -> void:
	var tables := _tables()
	var root := tables.scene("hail").instantiate()
	var animation := (root.get_node(^"AnimationPlayer") as AnimationPlayer).get_animation(&"player")
	assert_float(animation.length).is_equal(1.5)
	var stones := _named(root, "Stone")
	assert_int(stones.size()).is_equal(32)
	assert_object((stones[0] as Sprite2D).scale).is_equal(Vector2.ONE * 0.25)
	var turn := _keys_of(animation, "Stone0:rotation")
	assert_float(turn[3]).is_equal_approx(deg_to_rad(-90.0), 0.0001)
	assert_int(animation.find_track(^".", Animation.TYPE_METHOD)).is_equal(-1)
	assert_array(tables.problems).is_equal(["no sound audio/se/hail_battle"])
	root.free()


func test_a_scene_is_the_same_at_each_import() -> void:
	DirAccess.make_dir_recursive_absolute(_root + "out")
	var path := _root + "out/rain.tscn"
	ResourceSaver.save(_tables().scene("rain"), path)
	var first := FileAccess.get_file_as_string(path)
	ResourceSaver.save(_tables().scene("rain"), path)
	assert_str(FileAccess.get_file_as_string(path)).is_equal(first)


func test_its_sheets_pictures_sounds_forms_and_scenes_are_written_what_it_lacks_reported() -> void:
	var tables := _tables()
	var written := tables.write_media()
	var game := _root + "game/"
	for path: String in [
		"graphics/animations/status/poison.png",
		"graphics/animations/stat_up.png",
		"graphics/animations/weather/rain_drop.png",
		"graphics/animations/terrain/grassy_terrain.png",
		"audio/effects/poison.mp3",
		"audio/effects/rain_battle.ogg",
	]:
		assert_array(written).contains([game + path])
	(
		assert_array(tables.problems)
		. contains(
			[
				"no sheet graphics/animations/status/burn.png",
				"no picture graphics/battlebacks/terrain/misty_terrain.png",
				"no sound audio/se/hail_battle",
			]
		)
	)
	# Again: nothing new.
	assert_array(tables.write_media()).is_empty()
	# Four sheets, five scenes.
	assert_int(tables.write_animations()).is_equal(9)
	var form := load(game + "graphics/animations/status/poison.tres") as WgBattleAnimation
	assert_int(form.frames.size()).is_equal(119)
	var scene := load(game + "graphics/animations/weather/sunny.tscn") as PackedScene
	var root := scene.instantiate()
	assert_bool(root is WgBattleAnimationScene).is_true()
	root.free()
	# The ids of the files they use named after them, not left to chance.
	(
		assert_str(FileAccess.get_file_as_string(game + "graphics/animations/weather/sunny.tscn"))
		. contains('id="1_battle_animation_scene"')
	)
	(
		assert_str(FileAccess.get_file_as_string(game + "graphics/animations/status/poison.tres"))
		. contains('id="1_battle_animation"')
	)
