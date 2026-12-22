extends GdUnitTestSuite

# Linked maps sharing cells (the `map` config's `link_overlap`): a
# neighbour's events starting on them are not there until their map is the
# current one.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

var _world: World
var _build: MapBuilder


func after_test() -> void:
	await _wait_for_neighbours()
	_world.root.free()
	_world.cleanup()


func _wait_for_neighbours() -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while _world.maps.is_loading_neighbours and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


## A 6 by 6 map linked by its sides `links` (`{side: map}`), an event on each
## of `cells`, numbered from 1.
func _map(id: String, links: Dictionary[int, StringName], cells: Array[Vector2i]) -> void:
	var map := _build.map(StringName(id), Vector2i(6, 6))
	MapBuilder.spawn(map, "Spawn", Vector2(56, 56))
	for side: int in links:
		MapBuilder.link(map, side as WgMapLink.Side, links[side])
	for index in cells.size():
		var event := WgEvent.new()
		event.name = "Event%d" % (index + 1)
		event.event_id = index + 1
		event.position = Vector2(cells[index] * 16) + Vector2(8, 8)
		var page := WgEventPage.new()
		page.sheet = PlaceholderTexture2D.new()
		event.pages = [page] as Array[WgEventPage]
		map.get_node("Entities").add_child(event)
	_build.save(id, map)


## The town, the north above it, the peak above the north, sharing `overlap`
## rows: at 3, rows 3 to 5 of the north are rows 0 to 2 of the town.
func _town(overlap: int) -> void:
	_world = World.new(self, {"link_overlap": overlap})
	_build = MapBuilder.new(_world.sandbox)
	var north := WgMapLink.Side.NORTH
	var south := WgMapLink.Side.SOUTH
	_map("town", {north: &"north"}, [Vector2i(1, 1), Vector2i(1, 4)])
	_map(
		"north", {south: &"town", north: &"peak"}, [Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 5)]
	)
	_map("peak", {south: &"north"}, [Vector2i(1, 2), Vector2i(1, 4)])
	_world.maps.traveller = Node2D.new()
	_world.root.add_child(_world.maps.traveller)
	await _world.maps.go_to(&"town", &"Spawn")
	await _wait_for_neighbours()


## Whether each event of the map `zone` has a page.
func _there(zone: StringName) -> Array[bool]:
	var there: Array[bool] = []
	for map: WgMap in [_world.maps.current] + _world.maps.neighbours:
		if map.zone == zone:
			for event in _world.events.events_of(map):
				there.append(event.page != null)
	return there


func test_a_neighbour_s_events_starting_on_shared_cells_come_once_its_map_is_the_current_one(
) -> void:
	await _town(3)
	assert_array(_there(&"town")).is_equal([true, true])
	assert_array(_there(&"north")).is_equal([true, false, false])
	# Not back as the story changes.
	_world.story.set_flag(&"switch_1")
	assert_array(_there(&"north")).is_equal([true, false, false])
	_world.maps.traveller.global_position = Vector2(56, 24)
	assert_bool(_world.maps.cross()).is_true()
	assert_array(_there(&"north")).is_equal([true, true, true])
	assert_array(_there(&"town")).is_equal([false, true])
	# Those of a map shown since.
	await _wait_for_neighbours()
	assert_array(_there(&"peak")).is_equal([true, false])


func test_a_neighbour_s_event_walking_onto_shared_cells_stays() -> void:
	await _town(3)
	for map: WgMap in _world.maps.neighbours:
		_world.events.events_of(map)[0].position.y += 32
	_world.story.set_flag(&"switch_1")
	_world.maps.map_changed.emit(_world.maps.current)
	assert_array(_there(&"north")).is_equal([true, false, false])


func test_with_no_shared_cells_every_neighbour_s_event_is_there() -> void:
	await _town(0)
	assert_array(_there(&"north")).is_equal([true, true, true])
