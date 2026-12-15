extends GdUnitTestSuite

# Tall grass (feature 36): a tuft's particle, as the migration tool makes it,
# shows its front strip over the walker in it and turns the tuft through its
# rustle, once at a time.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")
const Migrate := preload("res://tools/migrate_ground_life.gd")

const TICK := 1.0 / 60.0
const RUSTLE: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 0), Vector2i(1, 0)]

var _world: World
var _map: WgMap
var _layer: TileMapLayer


func before_test() -> void:
	_world = World.new(self)
	_world.particles._loaded["tall_grass"] = Migrate.grass(1, RUSTLE, 16)
	_map = _world.map(
		{Vector2i(3, 5): T.TUFT, Vector2i(4, 5): T.TUFT, Vector2i(5, 5): T.GROUND}, Vector2i(10, 10)
	)
	_layer = _map.get_children().filter(func(node: Node) -> bool: return node is TileMapLayer)[0]


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _walker(cell: Vector2i) -> WgWalker:
	var made := _world.walker(
		cell, null, World.frames(["walk_down", "walk_up", "walk_left", "walk_right"])
	)
	made.place_at(cell)
	return made


## Every walker and particle on by `ticks` ticks.
func _advance(ticks: int, walkers: Array[WgWalker] = []) -> void:
	for _tick in ticks:
		for walker in walkers:
			if is_instance_valid(walker):
				walker.advance(TICK)
		_world.particles.advance(TICK)


func _tuft(cell := Vector2i(3, 5)) -> Vector2i:
	return _layer.get_cell_atlas_coords(cell)


func _strips() -> Array[WgParticlesService.Shown]:
	var found: Array[WgParticlesService.Shown] = []
	for item in _world.particles.shown:
		if not item.ended and item.id == &"tall_grass":
			found.append(item)
	return found


func test_a_walker_entering_makes_the_tuft_rustle_halfway_in_then_stand_again() -> void:
	var walker := _walker(Vector2i(2, 5))
	walker.step(Vector2i.RIGHT)
	var seen: Array[Vector2i] = []
	for _tick in 26:
		seen.append(_tuft())
		_advance(1, [walker])
	# Halfway into the cell (7 ticks), then each state 4 ticks, as the 0.07 s
	# rustle did.
	var expected: Array[Vector2i] = []
	for state: Array in [
		[T.TUFT, 8], [T.TUFT_PARTING, 4], [T.TUFT_PARTED, 8], [T.TUFT_PARTING, 4], [T.TUFT, 2]
	]:
		for _tick: int in state[1]:
			expected.append(state[0])
	assert_array(seen).is_equal(expected)
	assert_that(_tuft(Vector2i(4, 5))).is_equal(T.TUFT)


func test_its_front_strip_is_the_tuft_s_own_over_the_walker_in_it() -> void:
	var walker := _walker(Vector2i(2, 5))
	walker.step(Vector2i.RIGHT)
	_advance(10, [walker])
	var strip := _strips()[0]
	var fronts := _layer.tile_set.get_source(1) as TileSetAtlasSource
	assert_that(strip.sprite.region_rect).is_equal(
		Rect2(fronts.get_tile_texture_region(T.TUFT_PARTING))
	)
	assert_object(strip.sprite.texture).is_same(fronts.texture)
	# Sorted 2 px below the cell's centre: the walker there is behind it.
	assert_that(strip.node.global_position).is_equal(Vector2(56, 90))
	assert_that(strip.sprite.global_position + strip.sprite.offset).is_equal(Vector2(48, 80))


func test_a_tile_picture_is_the_tile_its_offset_away_in_the_cell_s_own_source() -> void:
	var walker := _walker(Vector2i(4, 5))
	var made := WgParticle.new()
	made.enter = WgParticleState.new()
	made.enter.actions = [{"tile": {"offset": Vector2i(1, 0)}}]
	made.stay = WgParticleState.new()
	made.leave = WgParticleState.new()
	var shown := _world.particles.show(walker, made, {"layer": _layer})
	var tufts := _layer.tile_set.get_source(0) as TileSetAtlasSource
	assert_object(shown.sprite.texture).is_same(tufts.texture)
	assert_that(shown.sprite.region_rect).is_equal(
		Rect2(tufts.get_tile_texture_region(T.TUFT_PARTING))
	)


func test_the_front_strip_leaves_a_step_after_its_walker() -> void:
	var walker := _walker(Vector2i(3, 5))
	_advance(1, [walker])
	assert_int(_strips_on(Vector2i(3, 5)).size()).is_equal(1)
	walker.step(Vector2i.RIGHT)
	# A tick to leave, 15 over its walker, a tick to end.
	_advance(17, [walker])
	assert_int(_strips_on(Vector2i(3, 5)).size()).is_equal(1)
	_advance(1, [walker])
	assert_array(_strips_on(Vector2i(3, 5))).is_empty()


func _strips_on(cell: Vector2i) -> Array[WgParticlesService.Shown]:
	return _strips().filter(func(item: WgParticlesService.Shown) -> bool: return item.cell == cell)


func test_a_tuft_rustles_once_at_a_time() -> void:
	var walker := _walker(Vector2i(2, 5))
	walker.step(Vector2i.RIGHT)
	_advance(10, [walker])
	assert_that(_tuft()).is_equal(T.TUFT_PARTING)
	var other := _walker(Vector2i(3, 4))
	other.through = true
	other.step(Vector2i.DOWN)
	_advance(16, [walker, other])
	assert_that(_tuft()).is_equal(T.TUFT)
	_advance(16, [walker, other])
	assert_that(_tuft()).is_equal(T.TUFT)
	assert_int(_strips().size()).is_equal(2)


func test_a_cell_without_grass_never_rustles() -> void:
	var walker := _walker(Vector2i(4, 5))
	walker.step(Vector2i.RIGHT)
	_advance(30, [walker])
	assert_that(_tuft(Vector2i(5, 5))).is_equal(T.GROUND)
	assert_that(_tuft(Vector2i(4, 5))).is_equal(T.TUFT)


func test_a_rustle_whose_map_is_gone_is_dropped() -> void:
	var walker := _walker(Vector2i(2, 5))
	walker.step(Vector2i.RIGHT)
	_advance(10, [walker])
	_map.free()
	_advance(30)
	assert_array(_world.particles.shown).is_empty()
	var next := _world.map({Vector2i(1, 1): T.TUFT}, Vector2i(10, 10))
	var is_layer := func(node: Node) -> bool: return node is TileMapLayer
	var layer: TileMapLayer = next.get_children().filter(is_layer)[0]
	var other := _walker(Vector2i(0, 1))
	other.step(Vector2i.RIGHT)
	_advance(10, [other])
	assert_that(layer.get_cell_atlas_coords(Vector2i(1, 1))).is_equal(T.TUFT_PARTING)


func test_a_walker_showing_no_ground_particles_or_hidden_leaves_the_tuft_alone() -> void:
	var walker := _walker(Vector2i(2, 5))
	walker.ground_particles = false
	walker.step(Vector2i.RIGHT)
	_advance(12, [walker])
	assert_that(_tuft()).is_equal(T.TUFT)
	assert_array(_strips()).is_empty()
	_advance(30, [walker])
	walker.ground_particles = true
	walker.hide()
	walker.step(Vector2i.RIGHT)
	_advance(12, [walker])
	assert_that(_tuft(Vector2i(4, 5))).is_equal(T.TUFT)
	assert_array(_strips()).is_empty()


func test_a_rustle_cut_short_puts_the_tuft_back() -> void:
	var walker := _walker(Vector2i(2, 5))
	walker.step(Vector2i.RIGHT)
	_advance(10, [walker])
	assert_that(_tuft()).is_equal(T.TUFT_PARTING)
	_world.particles.clear()
	assert_that(_tuft()).is_equal(T.TUFT)
