extends GdUnitTestSuite

# Diving in a Studio project, as the reference's player: the action key,
# no event answering, runs common event 29 on a cell of terrain tag 6 that
# is the sea or under water, or surfing over under water off a bridge; and
# the words reading a cell's tags, all through one reader.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _studio: StudioProject.Studio


## Row 2: under water at x 2, deep (terrain tag 6) at 3; the sea at 4, deep
## at 5; ground, deep, at 6.
func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting(
		"wildgrass/paths/common_events", _world.sandbox.root + "common_events/"
	)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "common_events")
	var cells := {
		Vector2i(2, 2): T.UNDER_WATER,
		Vector2i(3, 2): T.UNDER_WATER,
		Vector2i(4, 2): T.OPEN_SEA,
		Vector2i(5, 2): T.OPEN_SEA,
	}
	T.layer(_world.maps.current, _world.tile_set, cells, 0)
	var deep := {Vector2i(3, 2): T.TERRAIN_6, Vector2i(5, 2): T.TERRAIN_6}
	deep[Vector2i(6, 2)] = T.TERRAIN_6
	T.layer(_world.maps.current, _world.tile_set, deep, 1)
	_world.tiles.forget_layers()


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func _with_dive() -> void:
	ResourceSaver.save(WgCommonEvent.new(), _world.sandbox.root + "common_events/29.tres")
	_studio = StudioProject.install(_world)


## The common event the action key on `cell` asks for; 0: none.
func _confirm_on(cell: Vector2i, surfing := false, level := 0) -> int:
	_world.services.ride.restore({"mode": "surf"} if surfing else {})
	_world.player.place_at(cell, level, Vector2i.DOWN)
	_world.events.commons.wanted = 0
	await _world.walkers.interact(_world.player)
	return _world.events.commons.wanted


func test_surfing_over_under_water_the_action_key_runs_common_event_29() -> void:
	_with_dive()
	assert_int(await _confirm_on(Vector2i(2, 2), true)).is_equal(29)
	# Not surfing, on a bridge, or over the sea: no dive.
	assert_int(await _confirm_on(Vector2i(2, 2))).is_equal(0)
	assert_int(await _confirm_on(Vector2i(2, 2), true, 1)).is_equal(0)
	assert_int(await _confirm_on(Vector2i(4, 2), true)).is_equal(0)


func test_on_terrain_tag_6_the_sea_or_under_water_the_player_dives_surfing_or_not() -> void:
	_with_dive()
	assert_int(await _confirm_on(Vector2i(5, 2))).is_equal(29)
	assert_int(await _confirm_on(Vector2i(5, 2), true)).is_equal(29)
	assert_int(await _confirm_on(Vector2i(3, 2))).is_equal(29)
	# Terrain tag 6 on the ground: no dive.
	assert_int(await _confirm_on(Vector2i(6, 2))).is_equal(0)
	# Another character there: no dive.
	var other := _world.walker(Vector2i(3, 2))
	_world.player.place_at(Vector2i(8, 8), 0, Vector2i.DOWN)
	await _world.walkers.interact(other)
	assert_int(_world.events.commons.wanted).is_equal(0)


func test_an_event_answering_the_key_wins() -> void:
	_with_dive()
	_world.event_at(Vector2i(5, 3), 4)
	assert_int(await _confirm_on(Vector2i(5, 2))).is_equal(0)


func test_it_runs_before_the_ride_s_surf_and_without_common_event_29_never() -> void:
	_studio = StudioProject.install(_world)
	var after: Array[bool] = []
	_world.hooks.add(
		&"interact",
		&"test_after",
		func(handled: bool, _cell: Vector2i, _walker: WgWalker) -> bool:
			after.append(handled)
			return handled
	)
	assert_int(await _confirm_on(Vector2i(5, 2))).is_equal(0)
	ResourceSaver.save(WgCommonEvent.new(), _world.sandbox.root + "common_events/29.tres")
	assert_int(await _confirm_on(Vector2i(5, 2))).is_equal(29)
	# The filters of priority 0, the ride's among them, see it answered.
	assert_array(after).is_equal([false, true])


func test_facing_a_headbutt_tree_the_action_key_runs_common_event_20_after_the_dive() -> void:
	T.layer(_world.maps.current, _world.tile_set, {Vector2i(8, 6): T.HEADBUTT_TREE}, 2)
	T.layer(_world.maps.current, _world.tile_set, {Vector2i(5, 3): T.HEADBUTT_TREE}, 3)
	_world.tiles.forget_layers()
	_studio = StudioProject.install(_world)
	# Without common event 20, nothing.
	assert_int(await _confirm_on(Vector2i(8, 5))).is_equal(0)
	ResourceSaver.save(WgCommonEvent.new(), _world.sandbox.root + "common_events/20.tres")
	var after: Array[bool] = []
	_world.hooks.add(
		&"interact",
		&"test_after",
		func(handled: bool, _cell: Vector2i, _walker: WgWalker) -> bool:
			after.append(handled)
			return handled
	)
	assert_int(await _confirm_on(Vector2i(8, 5))).is_equal(20)
	# The filters of priority 0, the ride's surf among them, see it answered.
	assert_array(after).is_equal([true])
	_world.hooks.remove(&"interact", &"test_after")
	# Not facing it: nothing; standing on it: nothing.
	_world.player.place_at(Vector2i(8, 5), 0, Vector2i.UP)
	_world.events.commons.wanted = 0
	await _world.walkers.interact(_world.player)
	assert_int(_world.events.commons.wanted).is_equal(0)
	assert_int(await _confirm_on(Vector2i(8, 6))).is_equal(0)
	# The dive first: deep under the player, a tree before it.
	ResourceSaver.save(WgCommonEvent.new(), _world.sandbox.root + "common_events/29.tres")
	assert_int(await _confirm_on(Vector2i(5, 2))).is_equal(29)
	# Another character facing it: nothing.
	var other := _world.walker(Vector2i(8, 5))
	other.facing = Vector2i.DOWN
	_world.player.place_at(Vector2i(1, 8), 0, Vector2i.DOWN)
	_world.events.commons.wanted = 0
	await _world.walkers.interact(other)
	assert_int(_world.events.commons.wanted).is_equal(0)


func test_a_cell_s_tags_read_by_every_word_alike() -> void:
	_world.player.place_at(Vector2i(3, 2), 0, Vector2i.RIGHT)
	var checks := [
		"gp.system_tag == SystemTags.TUnderWater",
		"gp.terrain_tag == 6",
		"gp.front_system_tag == SystemTags.TSea",
		"gm.system_tag_here(3, 2, SystemTags.TUnderWater)",
		"gm.system_tag_here(4, 2, SystemTags.TSea)",
	]
	for check: String in checks:
		assert_bool(_world.holds(check, null)).override_failure_message(check).is_true()
	_world.player.place_at(Vector2i(8, 8), 0, Vector2i.RIGHT)
	assert_bool(_world.holds("gp.system_tag == 0 and gp.terrain_tag == 0", null)).is_true()
