extends GdUnitTestSuite

# The animations Studio's import writes for the other tables (feature 47,
# PR 4), played on the battle screen: a stat's sheet holding the battle
# its 1.5 seconds, the sun's scene sounding as it starts, its tone under
# the bars, a terrain's picture veiling the background.

const World := preload("res://tests/support/battle_screen_world.gd")
const Tables := preload("res://addons/wildgrass/studio/studio_animation_tables.gd")

var _world: World
## Each tick: `{"seconds", "scene": whether a scene plays, "sounded":
## whether the sun's sound was asked, "under": whether the animations are
## drawn under the bars, "veil": whether the terrain's veil shows}`.
var _seen: Array[Dictionary] = []


func before_test() -> void:
	_seen.clear()
	_world = _made()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A world whose screen is watched, Studio's import written into its game.
func _made() -> World:
	var world := World.new(self)
	var root := world.sandbox.root
	world.sandbox.set_setting("wildgrass/paths/graphics", root + "graphics/")
	world.opened = func(screen: WgBattleScreen) -> void:
		screen.ticked.connect(func(seconds: float) -> void: _see(world, screen, seconds))
	return world


func _see(world: World, screen: WgBattleScreen, seconds: float) -> void:
	var layer := screen.get_node_or_null(^"Animations")
	var scene := false
	if layer != null:
		for child in layer.get_children():
			scene = scene or child is WgBattleAnimationScene
	var bar := screen._bar(0)
	var veil := screen.get_node_or_null(^"TerrainVeil") as CanvasItem
	(
		_seen
		. append(
			{
				"seconds": seconds,
				"scene": scene,
				"sounded": "effect sunny_battle.ogg 0.8 1.0" in world.fake_audio.played,
				"under": layer == null or bar.get_index() > layer.get_index(),
				"veil": veil != null and veil.visible,
			}
		)
	)


## Studio's project in the sandbox, imported into the game: its stat
## sheets, its sun's pictures and sound, Electric Terrain's picture.
func _import() -> void:
	var sandbox := _world.sandbox
	for picture: String in ["stat_down.png", "weather/hexagon-blurry.png", "weather/sunny-ray.png"]:
		var path := sandbox.root + "studio/graphics/animations/" + picture
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var image := Image.create(240, 200, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		image.save_png(path)
	var terrain := sandbox.root + "studio/graphics/battlebacks/terrain/electric_terrain.png"
	DirAccess.make_dir_recursive_absolute(terrain.get_base_dir())
	Image.create(448, 364, false, Image.FORMAT_RGBA8).save_png(terrain)
	sandbox.write("studio/audio/se/sunny_battle.ogg", "OggS")
	DirAccess.make_dir_recursive_absolute(sandbox.root + "studio/Data")
	var tables := Tables.new(sandbox.root + "studio/Data")
	tables.animations_folder = sandbox.root + "graphics/animations"
	tables.sounds_folder = sandbox.root + "audio/effects"
	tables.write_media()
	tables.write_animations()
	sandbox.write_json("config/battle_animations.json", tables.rows())


## The wild Flamon's `move` first, then the player's Tackle downing it.
func _foe_first(move: StringName) -> StringName:
	var used := _world.moves.find(move)
	used.priority = 1
	used.accuracy = 0
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	return await _world.play(_world.wild(_world.make(&"flamon", [move], 5)))


static func _seconds(seen: Array[Dictionary]) -> float:
	var all := 0.0
	for tick in seen:
		all += tick["seconds"]
	return all


## How much longer the battle of `played` ran with the import than without.
func _longer(played: Callable) -> float:
	_import()
	assert_str(await played.call()).is_equal("won")
	var imported := _seconds(_seen)
	_world.root.free()
	_world.cleanup()
	_seen.clear()
	_world = _made()
	assert_str(await played.call()).is_equal("won")
	return imported - _seconds(_seen)


func test_a_stat_s_sheet_holds_the_battle_its_1_5_seconds() -> void:
	var longer := await _longer(func() -> StringName: return await _foe_first(&"growl"))
	assert_float(longer).is_equal_approx(1.5, 0.001)


func test_the_sun_s_scene_sounds_as_it_starts_its_tone_under_the_bars() -> void:
	var longer := await _longer(func() -> StringName: return await _foe_first(&"sunny_day"))
	_world.root.free()
	_world.cleanup()
	_seen.clear()
	_world = _made()
	_import()
	assert_str(await _foe_first(&"sunny_day")).is_equal("won")
	var first := _seen.find_custom(func(tick: Dictionary) -> bool: return tick["scene"])
	assert_int(first).is_greater(0)
	assert_bool(_seen[first]["sounded"]).is_true()
	assert_bool(_seen[first - 1]["sounded"]).is_false()
	for tick in _seen:
		assert_bool(tick["under"]).is_true()
	# Its 2.2 seconds as it starts; the battle won before the turn's end.
	assert_float(longer).is_equal_approx(2.2, 0.001)


func test_a_terrain_s_picture_veils_the_background_the_battle_not_waiting() -> void:
	var played := func() -> StringName:
		_world.add_party([_world.make(&"plainmon", [&"electric_terrain", &"tackle"], 100)])
		_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"])
		return await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	var longer := await _longer(played)
	assert_float(longer).is_equal_approx(0.0, 0.001)
	_world.root.free()
	_world.cleanup()
	_seen.clear()
	_world = _made()
	_import()
	assert_str(await played.call()).is_equal("won")
	assert_bool(_seen[-1]["veil"]).is_true()
