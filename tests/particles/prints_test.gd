extends GdUnitTestSuite

# Prints in sand (feature 36): the engine's own eight prints, a pair a cell,
# shown by the ground's particles as a walker leaves the cell.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const TICK := 1.0 / 60.0

var _world: World
var _map: WgMap
var _ground: TileMapLayer


func before_test() -> void:
	_world = World.new(self)
	var cells := {}
	for x in range(1, 7):
		cells[Vector2i(x, 5)] = T.SAND
	cells[Vector2i(7, 5)] = T.GROUND
	_map = _world.map(cells, Vector2i(10, 10))
	_ground = _map.get_children().filter(func(node: Node) -> bool: return node is TileMapLayer)[0]


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _walker(cell: Vector2i) -> WgWalker:
	var made := _world.walker(cell, null, World.frames(["walk_down", "walk_left", "walk_right"]))
	made.place_at(cell)
	return made


func _walk(walker: WgWalker, direction: Vector2i) -> void:
	walker.step(direction)
	_advance(walker, 0.5)


func _advance(walker: WgWalker, seconds: float) -> void:
	for _tick in roundi(seconds / TICK):
		if is_instance_valid(walker):
			walker.advance(TICK)
		_world.particles.advance(TICK)


## The prints showing: those leaving, a picture shown.
func _prints() -> Array[WgParticlesService.Shown]:
	var found: Array[WgParticlesService.Shown] = []
	for item in _world.particles.shown:
		if not item.ended and item.state == &"leave" and item.sprite.texture != null:
			found.append(item)
	return found


func _ids() -> Array:
	return _prints().map(func(item: WgParticlesService.Shown) -> StringName: return item.id)


func test_leaving_sand_leaves_a_pair_each_side_of_the_way_above_the_ground() -> void:
	var above := T.layer(_map, _ground.tile_set, {Vector2i(8, 8): T.FLOWER}, 0)
	# Off the sand, it has none; a step onto it shows the pair there, left
	# once it goes on.
	var walker := _walker(Vector2i(0, 5))
	_walk(walker, Vector2i.RIGHT)
	assert_array(_prints()).is_empty()
	walker.step(Vector2i.RIGHT)
	_advance(walker, TICK * 3)
	assert_array(_ids()).is_equal([&"footprint_right_0"])
	var shown := _prints()[0]
	var holder := shown.node.get_parent() as Node2D
	assert_int(holder.get_index()).is_equal(_ground.get_index() + 1)
	assert_int(above.get_index()).is_greater(holder.get_index())
	assert_int(holder.z_index).is_equal(_ground.z_index)
	assert_that(shown.sprite.self_modulate).is_equal(Color(0, 0, 0, 0.26))
	assert_float(shown.sprite.modulate.a).is_equal(1.0)
	# Its middle on the cell's centre (24, 88): the feet 4 px lower, 3 px
	# each side, the right foot 2 px behind, at (22, 95) and (26, 89).
	assert_that(shown.node.global_position).is_equal(Vector2(24, 88))
	# Twice a cell, its corner at (8, 72): the ovals at (20, 93) and (24, 87).
	assert_that(shown.sprite.offset).is_equal(Vector2(-16, -16))
	var picture := shown.sprite.texture.get_image()
	var dark := 0
	for y in 32:
		for x in 32:
			dark += 1 if picture.get_pixel(x, y).a > 0.0 else 0
	assert_int(dark).is_equal(16)
	assert_float(picture.get_pixel(13, 22).a).is_equal(1.0)
	assert_float(picture.get_pixel(17, 16).a).is_equal(1.0)
	assert_float(picture.get_pixel(12, 21).a).is_equal(0.0)


func test_the_leading_foot_changes_each_step_for_each_walker() -> void:
	# Each put on the sand: its foot changes once there.
	var walker := _walker(Vector2i(1, 5))
	var other := _walker(Vector2i(6, 5))
	var left := [
		_arrived_by(walker, Vector2i.RIGHT),
		_arrived_by(walker, Vector2i.RIGHT),
		_arrived_by(other, Vector2i.LEFT),
		_arrived_by(walker, Vector2i.RIGHT),
	]
	assert_array(left).is_equal(
		[&"footprint_right_1", &"footprint_right_0", &"footprint_left_1", &"footprint_right_1"]
	)


## The print `walker` comes onto with a step in `direction`, left there once
## it goes on.
func _arrived_by(walker: WgWalker, direction: Vector2i) -> StringName:
	walker.step(direction)
	var arrived: StringName = _world.particles.shown.back().id
	_advance(walker, 0.5)
	return arrived


func test_a_print_holds_for_half_its_life_then_fades_even_without_its_walker() -> void:
	var walker := _walker(Vector2i(2, 5))
	walker.step(Vector2i.RIGHT)
	_advance(walker, TICK * 3)
	var first := _prints()[0]
	walker.free()
	_advance(null, 0.45)
	assert_float(first.sprite.modulate.a).is_equal(1.0)
	_advance(null, 0.3)
	assert_float(first.sprite.modulate.a).is_equal_approx(0.5, 0.06)
	_advance(null, 0.3)
	assert_bool(first.ended).is_true()
	assert_array(_world.particles.shown).is_empty()


func test_no_prints_off_sand_under_a_jetty_or_without_the_data() -> void:
	var walker := _walker(Vector2i(7, 5))
	_walk(walker, Vector2i.LEFT)
	assert_array(_prints()).is_empty()
	T.layer(_map, _ground.tile_set, {Vector2i(3, 5): T.JETTY}, 0)
	_world.tiles.forget_layers()
	var jetty := _walker(Vector2i(3, 5))
	_walk(jetty, Vector2i.RIGHT)
	assert_array(_prints()).is_empty()


func test_prints_gone_with_their_map_leave_at_the_next_advance() -> void:
	var walker := _walker(Vector2i(2, 5))
	walker.step(Vector2i.RIGHT)
	_advance(walker, TICK * 3)
	_map.free()
	_world.particles.advance(TICK)
	assert_array(_world.particles.shown).is_empty()
	var next := _world.map({Vector2i(1, 1): T.SAND, Vector2i(2, 1): T.SAND})
	var there := _walker(Vector2i(1, 1))
	_walk(there, Vector2i.RIGHT)
	assert_int(_prints().size()).is_equal(1)
	assert_object(_prints()[0].node.get_parent().get_parent()).is_same(next)


func test_no_prints_from_a_walker_that_leaves_none_is_hidden_or_cycles() -> void:
	var walker := _walker(Vector2i(1, 5))
	walker.prints = false
	_world.particles.clear()
	_walk(walker, Vector2i.RIGHT)
	_walk(walker, Vector2i.RIGHT)
	assert_array(_prints()).is_empty()
	walker.prints = true
	walker.cycles = true
	_walk(walker, Vector2i.RIGHT)
	_walk(walker, Vector2i.RIGHT)
	assert_array(_prints()).is_empty()
	walker.cycles = false
	walker.hide()
	_walk(walker, Vector2i.RIGHT)
	_walk(walker, Vector2i.RIGHT)
	assert_array(_prints()).is_empty()


func test_the_engine_s_own_prints_are_read_when_the_game_has_none() -> void:
	# The game has its own down print, none of the others.
	var game_s := WgParticle.new()
	_world.particles._loaded["footprint_down_0"] = game_s
	var made := _world.particles.particle(&"footprint_up_1")
	assert_object(made).is_not_null()
	# Drawn in code, twice the map's cells, a second as it leaves.
	assert_str(made.resource_path).is_empty()
	assert_int(made.leave.ticks).is_equal(60)
	var picture := made.leave.actions[0]["texture"] as Texture2D
	assert_that(picture.get_size()).is_equal(Vector2(32, 32))
	assert_object(_world.particles.particle(&"footprint_down_0")).is_same(game_s)
	assert_array(_world.logged).is_empty()
