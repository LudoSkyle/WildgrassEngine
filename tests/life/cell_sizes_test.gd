extends GdUnitTestSuite

## What is drawn about a walker's feet and a flyer's shadow follows the map's
## cell unless the game set it: exactly as ever for cells of 16, scaled to
## whole pixels for cells of 24 or 32.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World


func after_test() -> void:
	if _world != null:
		_world.root.free()
		_world.cleanup()


## A world of `cell` pixels' cells, its map 20 by 20 with water on row 2.
func _cells(cell: int) -> void:
	_world = World.new(self, {"tile_size": cell})
	_world.tile_set = T.tile_set(cell)
	var water := {}
	for x in 20:
		water[Vector2i(x, 2)] = T.WATER
	_world.map(water, Vector2i(20, 20))
	var wingull := WgSpecies.new()
	wingull.id = &"wingull"
	wingull.forms.append(WgSpeciesForm.new())
	wingull.forms[0].pictures[&"character"] = ImageTexture.create_from_image(
		Image.create(128, 128, false, Image.FORMAT_RGBA8)
	)
	_world.species.register(wingull)


## A silent wingull at the centre of `cell`.
func _flyer(cell: Vector2i, settings := {}) -> WgFlyer:
	var flyer := WgFlyer.new()
	flyer.name = "Wingull"
	flyer.services = _world.services
	flyer.species = &"wingull"
	flyer.cry_every = Vector2.ZERO
	flyer.seed = 7
	for key: String in settings:
		flyer.set(key, settings[key])
	flyer.position = _world.tiles.center_of(cell)
	_world.maps.current.entities_node().add_child(flyer)
	flyer.set_process(false)
	return flyer


## The widest its picture strays from its lift over a few seconds.
func _bob(flyer: WgFlyer, lift: float) -> float:
	var widest := 0.0
	for tick in 300:
		flyer.advance(0.01)
		widest = maxf(widest, absf(flyer.sprite.position.y + lift))
	return widest


func _outline(flyer: WgFlyer) -> Array:
	return Array(flyer.shadow.polygon)


func _drifting(cell: Vector2i) -> WgFlyer:
	return _flyer(cell, {"zone": Rect2i(0, 0, 20, 20), "drift": 1})


func test_for_cells_of_16_nothing_moves_by_a_pixel() -> void:
	_cells(16)
	var walker := _world.walker(Vector2i(2, 5))
	assert_float(walker.ground_offset).is_equal(-1.0)
	assert_float(walker.ground_line()).is_equal(8.0)
	var flyer := _drifting(Vector2i(2, 5))
	assert_that(flyer.sprite.position).is_equal(Vector2(0, -14))
	assert_that(flyer.shadow.position).is_equal(Vector2(0, 6))
	var before: Array = [
		Vector2(-7, 0),
		Vector2(-5, -2),
		Vector2(0, -3),
		Vector2(5, -2),
		Vector2(7, 0),
		Vector2(5, 2),
		Vector2(0, 3),
		Vector2(-5, 2),
	]
	assert_array(_outline(flyer)).is_equal(before)
	assert_float(_bob(flyer, 14.0)).is_between(1.99, 2.0)


func test_for_cells_of_32_they_double() -> void:
	_cells(32)
	assert_float(_world.walker(Vector2i(2, 5)).ground_line()).is_equal(16.0)
	var flyer := _drifting(Vector2i(2, 5))
	assert_that(flyer.sprite.position).is_equal(Vector2(0, -28))
	assert_that(flyer.shadow.position).is_equal(Vector2(0, 12))
	assert_that(_outline(flyer)[0]).is_equal(Vector2(-14, 0))
	assert_that(_outline(flyer)[2]).is_equal(Vector2(0, -6))
	assert_float(_bob(flyer, 28.0)).is_between(3.99, 4.0)


func test_for_cells_of_24_they_round_to_whole_pixels() -> void:
	_cells(24)
	assert_float(_world.walker(Vector2i(2, 5)).ground_line()).is_equal(12.0)
	var flyer := _drifting(Vector2i(2, 5))
	assert_that(flyer.sprite.position).is_equal(Vector2(0, -21))
	assert_that(flyer.shadow.position).is_equal(Vector2(0, 9))
	# 7, 5, 3 and 2 times one and a half: 10.5, 7.5, 4.5 and 3, rounded away.
	var scaled: Array = [
		Vector2(-11, 0),
		Vector2(-8, -3),
		Vector2(0, -5),
		Vector2(8, -3),
		Vector2(11, 0),
		Vector2(8, 3),
		Vector2(0, 5),
		Vector2(-8, 3),
	]
	assert_array(_outline(flyer)).is_equal(scaled)
	assert_float(_bob(flyer, 21.0)).is_between(2.99, 3.0)


func test_for_cells_of_20_the_halves_round_away() -> void:
	_cells(20)
	assert_float(_world.walker(Vector2i(2, 5)).ground_line()).is_equal(10.0)
	var flyer := _drifting(Vector2i(2, 5))
	# 17.5 and 7.5 rounded away from 0; its outline 8.75, 6.25, 3.75 and 2.5.
	assert_that(flyer.sprite.position).is_equal(Vector2(0, -18))
	assert_that(flyer.shadow.position).is_equal(Vector2(0, 8))
	assert_that(_outline(flyer)[0]).is_equal(Vector2(-9, 0))
	assert_that(_outline(flyer)[1]).is_equal(Vector2(-6, -3))
	assert_that(_outline(flyer)[2]).is_equal(Vector2(0, -4))
	assert_float(_bob(flyer, 18.0)).is_between(2.99, 3.0)


func test_a_length_the_game_set_stays_0_included() -> void:
	_cells(32)
	var walker := _world.walker(Vector2i(2, 5))
	walker.ground_offset = 5.0
	assert_float(walker.ground_line()).is_equal(5.0)
	walker.ground_offset = 0.0
	assert_float(walker.ground_line()).is_equal(0.0)
	var low := _flyer(Vector2i(2, 5), {"lift": 0.0, "shadow_offset": 9.0})
	assert_that(low.sprite.position).is_equal(Vector2(0, 0))
	assert_that(low.shadow.position).is_equal(Vector2(0, 9))
	var high := _flyer(Vector2i(4, 5), {"lift": 9.0, "shadow_offset": 0.0})
	assert_that(high.sprite.position).is_equal(Vector2(0, -9))
	assert_that(high.shadow.position).is_equal(Vector2(0, 0))
	assert_array(_world.logged).is_empty()


func test_another_negative_is_refused_logged_once_and_follows_the_cell() -> void:
	_cells(32)
	var walker := _world.walker(Vector2i(2, 5))
	walker.name = "Hiker"
	walker.ground_offset = -3.0
	assert_float(walker.ground_line()).is_equal(16.0)
	assert_float(walker.ground_line()).is_equal(16.0)
	var flyer := _flyer(Vector2i(2, 5), {"lift": -2.0})
	assert_that(flyer.sprite.position).is_equal(Vector2(0, -28))
	var rule := "must be -1 or at least 0, got %s; it follows the cell"
	var expected: Array[String] = [
		"WARN Hiker's ground_offset " + rule % "-3.0",
		"WARN Wingull's lift " + rule % "-2.0",
	]
	assert_array(_world.logged).is_equal(expected)


func test_its_shadow_s_colour_is_the_ground_s_under_the_shadow_itself() -> void:
	_cells(32)
	# Water from y 64: its origin above it at 54, its shadow 12 lower, in it.
	var flyer := _flyer(Vector2i(2, 1))
	flyer.position.y = 54.0
	flyer.advance(0.01)
	assert_that(flyer.shadow.color).is_equal(flyer.shadow_water)
