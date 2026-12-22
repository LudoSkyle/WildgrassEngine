extends GdUnitTestSuite

# Studio's paths fleeing a character or to the map's border, `fast_travel`,
# and particles shown by a name.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const Path := preload("res://addons/wildgrass/events/path.gd")
const ParticleWords := preload("res://addons/wildgrass/studio/studio_particle_words.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	ParticleWords._named.clear()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _path(walker: WgWalker) -> Path:
	return _world.events.routes._movers[walker].path


func test_a_path_to_each_border_of_the_map_within_its_radius() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	var asked := {
		"north": [Vector2i.UP, Vector2i(2, 1)],
		"south": [Vector2i.DOWN, Vector2i(2, 10)],
		"east": [Vector2i.RIGHT, Vector2i(10, 3)],
		"west": [Vector2i.LEFT, Vector2i(1, 3)],
	}
	for side: String in asked:
		await _world.run_script(
			'find_path({to = &"%s", type = &"Border", radius = 1})' % side, event
		)
		assert_array([_path(event).edge, _path(event).target_cell]).is_equal(asked[side])
	# From the map's origin, the world's cells.
	_world.maps.current.position = Vector2(32, 16)
	await _world.run_script('find_path({to = &"south", type = &"Border"})', event)
	assert_int(_path(event).target_cell.y).is_equal(12)


func test_a_path_fleeing_a_character() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script('find_path({to = gp, type = &"Character_Reject", radius = 4})', event)
	assert_array([_path(event).away, _path(event).target, _path(event).radius]).is_equal(
		[true, _world.player, 4]
	)
	await _world.run_script('find_path({to = gp, type = &"Character"})', event)
	assert_bool(_path(event).away).is_false()
	await _world.run_script('find_path({to = [7, 3], type = "Coords"})', event)
	assert_that(_path(event).target_cell).is_equal(Vector2i(7, 3))


func test_what_a_path_cannot_go_to_is_told_and_nothing_walked() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script('find_path({to = [7, 3], type = &"Character_Reject"})', event)
	await _world.run_script('find_path({to = &"up", type = &"Border"})', event)
	await _world.run_script('find_path({to = gp, type = &"Spiral"})', event)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_array(_world.logged_lines("find_path to [7, 3]")).has_size(1)
	assert_array(_world.logged_lines("find_path to up")).has_size(1)
	assert_array(_world.logged_lines("find_path of type Spiral")).has_size(1)
	# A map of no size has no border.
	_world.maps.current.size = Vector2i.ZERO
	await _world.run_script('find_path({to = &"north", type = &"Border"})', event)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_array(_world.logged_lines("find_path to north")).has_size(1)


func test_fast_travel_runs_the_player_to_a_cell_or_a_border() -> void:
	await _world.run_script("fast_travel(3, 4)")
	var path := _path(_world.player)
	assert_array([path.target_cell, path.running, path.edge]).is_equal(
		[Vector2i(3, 4), true, Vector2i.ZERO]
	)
	await _world.run_script('fast_travel(&"west", null, 4)')
	path = _path(_world.player)
	assert_array([path.target_cell, path.running, path.edge]).is_equal(
		[Vector2i(0, 6), true, Vector2i.LEFT]
	)


func test_a_named_particle_shows_once_at_a_time() -> void:
	# On until it ends: its entering state loops.
	var made := WgParticle.new()
	made.enter = WgParticleState.new()
	made.enter.loop = true
	made.enter.ticks = 10
	_world.particles._loaded[&"exclamation"] = made
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	_world.player.add_child(sprite)
	var shown := _world.particles.shown
	await _world.run_script('particles.add_named_particle(&"seen", gp, &"exclamation")')
	await _world.run_script('particles.add_named_particle(&"seen", gp, &"exclamation", {})')
	assert_int(shown.size()).is_equal(1)
	await _world.run_script('particles.add_named_particle(&"other", gp, &"exclamation")')
	assert_int(shown.size()).is_equal(2)
	# Ended, the name shows again.
	shown[0].ended = true
	await _world.run_script('particles.add_named_particle(&"seen", gp, &"exclamation")')
	assert_int(shown.size()).is_equal(3)
	# Not a character: nothing, the name kept for the one on.
	await _world.run_script('particles.add_named_particle(&"other", 4, &"exclamation")')
	await _world.run_script('particles.add_named_particle(&"other", gp, &"exclamation")')
	assert_int(shown.size()).is_equal(3)
	await _world.run_script('particles.add_particle(gp, &"exclamation", {})')
	assert_int(shown.size()).is_equal(4)
