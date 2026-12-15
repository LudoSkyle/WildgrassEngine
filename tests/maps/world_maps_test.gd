extends GdUnitTestSuite

# The world maps (feature 38): the zones and world maps visited, the
# player's place on them, the script's cell and markers, where a species
# lives, as the reference.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for spec: Array in [
		[&"town", true, [&"north"], Vector2i(-1, -1), [&"town"], []],
		[&"hall", false, [&"north"], Vector2i(-1, -1), [&"hall"], []],
		[&"route", true, [&"north", &"south"], Vector2i(5, 1), [&"route"], [&"route_grass"]],
		[&"cave", true, [&"south"], Vector2i(-1, -1), [&"cave", &"cave_deep"], [&"cave_dark"]],
		[&"lake", true, [], Vector2i(-1, -1), [&"lake"], [&"lake_water"]],
	]:
		var zone := WgZone.new()
		zone.id = spec[0]
		zone.name = String(spec[0]).capitalize()
		zone.shows_banner = spec[1]
		zone.world_maps.assign(spec[2])
		zone.position = spec[3]
		zone.maps.assign(spec[4])
		zone.encounters.assign(spec[5])
		_world.zones.register(zone)
	_world.zones.register_world_map(
		_world_map(&"north", 4, [&"", &"town", &"town", &"route", &"", &"hall"])
	)
	_world.zones.register_world_map(_world_map(&"south", 2, [&"cave", &"lake", &"route", &"cave"]))
	for spec: Array in [
		[&"route_grass", [&"rattata", &"pidgey"]],
		[&"cave_dark", [&"rattata", &"zubat"]],
		[&"lake_water", [&"magikarp"]],
	]:
		var table := WgEncounterTable.new()
		table.id = spec[0]
		for species: StringName in spec[1]:
			table.pokemon.append({"species": species, "min_level": 3})
		_world.encounters.register(table)
	for id: StringName in [&"latias", &"rattata"]:
		var species := WgSpecies.new()
		species.id = id
		var form := WgSpeciesForm.new()
		form.female_rate = -1.0
		species.forms.append(form)
		_world.species.register(species)
	var build := MapBuilder.new(_world.sandbox)
	for spec: Array in [
		["town", &"town"],
		["hall", &"hall"],
		["route", &"route"],
		["cave", &"cave"],
		["lake", &"lake"],
		["nowhere", &""],
	]:
		var map := build.map(spec[1], Vector2i(4, 4))
		MapBuilder.spawn(map, "Spawn", Vector2(8, 8))
		build.save(spec[0], map)
	var west := build.map(&"town", Vector2i(4, 4))
	MapBuilder.spawn(west, "Spawn", Vector2(8, 8))
	MapBuilder.link(west, WgMapLink.Side.EAST, &"east")
	build.save("west", west)
	var east := build.map(&"route", Vector2i(4, 4))
	MapBuilder.link(east, WgMapLink.Side.WEST, &"west")
	build.save("east", east)
	_world.maps.traveller = Node2D.new()


func after_test() -> void:
	if _world.maps.traveller.get_parent() == null:
		_world.maps.traveller.free()
	_world.root.free()
	_world.cleanup()


func _world_map(id: StringName, width: int, grid: Array) -> WgWorldMap:
	var world_map := WgWorldMap.new()
	world_map.id = id
	world_map.width = width
	world_map.grid.assign(grid)
	return world_map


func _player_map() -> StringName:
	var shown := _world.zones.player_world_map()
	return shown.id if shown != null else &""


func test_a_world_map_s_cells_row_by_row_none_outside() -> void:
	var north := _world.zones.world_map(&"north")
	assert_int(north.height()).is_equal(2)
	assert_str(north.zone_at(Vector2i(3, 0))).is_equal("route")
	assert_str(north.zone_at(Vector2i(1, 1))).is_equal("hall")
	assert_str(north.zone_at(Vector2i(0, 0))).is_empty()
	assert_str(north.zone_at(Vector2i(2, 1))).is_empty()
	for outside: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(4, 0), Vector2i(0, 2)]:
		assert_str(north.zone_at(outside)).is_empty()
	# Past a row's end, not the next row's first cell.
	assert_str(_world.zones.world_map(&"south").zone_at(Vector2i(2, 0))).is_empty()
	assert_array(north.cells_of(&"town")).is_equal([Vector2i(1, 0), Vector2i(2, 0)])
	assert_array(north.cells_of(&"")).is_empty()
	assert_int(WgWorldMap.new().height()).is_equal(0)
	assert_array(WgWorldMap.new().cells_of(&"town")).is_empty()


func test_world_maps_registered_then_the_folder_s_then_a_source_s_in_natural_order() -> void:
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "world_maps")
	ResourceSaver.save(
		_world_map(&"worldmap_10", 1, [&""]), _world.sandbox.root + "world_maps/worldmap_10.tres"
	)
	_world.zones.add_world_map_source(
		func(id: StringName) -> WgWorldMap:
			return _world_map(id, 1, [&""]) if id == &"worldmap_2" else null,
		func() -> Array: return [&"worldmap_2"]
	)
	assert_int(_world.zones.world_map(&"worldmap_10").width).is_equal(1)
	assert_object(_world.zones.world_map(&"worldmap_2")).is_not_null()
	assert_array(_world.zones.world_map_ids()).is_equal(
		[&"north", &"south", &"worldmap_2", &"worldmap_10"]
	)
	assert_object(_world.zones.world_map(&"moon")).is_null()
	assert_object(_world.zones.world_map(&"moon")).is_null()
	assert_array(_world.logged).is_equal(["ERROR unknown world map 'moon'"])


func test_entering_a_zone_visits_it_and_makes_its_first_world_map_the_player_s() -> void:
	assert_str(_player_map()).is_equal("north")
	await _world.maps.go_to(&"cave", &"Spawn")
	assert_bool(_world.zones.is_visited(&"cave")).is_true()
	assert_bool(_world.zones.is_visited(&"town")).is_false()
	assert_bool(_world.zones.is_world_map_visited(&"south")).is_true()
	assert_bool(_world.zones.is_world_map_visited(&"north")).is_false()
	assert_str(_player_map()).is_equal("south")
	await _world.maps.go_to(&"route", &"Spawn")
	# Only its first world map.
	assert_bool(_world.zones.is_world_map_visited(&"north")).is_true()
	assert_str(_player_map()).is_equal("north")
	await _world.maps.go_to(&"cave", &"Spawn")
	# A map in no zone: the last zone stays.
	await _world.maps.go_to(&"nowhere", &"Spawn")
	assert_str(_player_map()).is_equal("south")
	# A zone on no world map: the first known.
	await _world.maps.go_to(&"lake", &"Spawn")
	assert_bool(_world.zones.is_visited(&"lake")).is_true()
	assert_str(_player_map()).is_equal("north")


func test_the_player_s_cell_its_zone_s_position_else_its_first_cell() -> void:
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i.ZERO)
	await _world.maps.go_to(&"town", &"Spawn")
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i(1, 0))
	# Not the player's world map: no cell.
	assert_object(_world.zones.player_cell(&"south")).is_equal(Vector2i(-1, -1))
	# A zone without a banner: the last with one gives the cell.
	await _world.maps.go_to(&"hall", &"Spawn")
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i(1, 0))
	await _world.maps.go_to(&"route", &"Spawn")
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i(5, 1))


func test_the_first_cell_is_looked_for_on_the_last_world_map_entered_as_the_reference() -> void:
	await _world.maps.go_to(&"cave", &"Spawn")
	await _world.maps.go_to(&"lake", &"Spawn")
	# The lake's own world map is the first known, its cell read on the cave's.
	assert_str(_player_map()).is_equal("north")
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i(1, 0))
	await _world.maps.go_to(&"town", &"Spawn")
	await _world.maps.go_to(&"lake", &"Spawn")
	# Not on the town's world map: (0, 0).
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i.ZERO)


func test_a_script_s_cell_and_world_map_hold_until_a_warp_not_a_crossing() -> void:
	await _world.maps.go_to(&"west", &"Spawn")
	_world.zones.set_world_map_position(Vector2i(7, 3))
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i(7, 3))
	_world.zones.set_world_map_position(Vector2i(2, 2), &"south")
	assert_str(_player_map()).is_equal("south")
	assert_object(_world.zones.player_cell(&"south")).is_equal(Vector2i(2, 2))
	_world.maps.traveller.global_position = Vector2(72, 8)
	assert_bool(_world.maps.cross()).is_true()
	while _world.maps.is_loading_neighbours:
		await _world.maps.neighbours_loaded
	assert_object(_world.zones.player_cell(&"south")).is_equal(Vector2i(2, 2))
	await _world.maps.go_to(&"town", &"Spawn")
	assert_str(_player_map()).is_equal("north")
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i(1, 0))
	_world.zones.set_world_map_position(Vector2i(2, 2), &"south")
	_world.zones.reset_world_map_position()
	assert_str(_player_map()).is_equal("north")


func test_a_loaded_game_keeps_the_script_s_cell_through_the_warp_into_its_map() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	_world.zones.set_world_map_position(Vector2i(7, 3))
	var kept := _world.zones.state()
	_world.zones.restore(kept)
	await _world.maps.go_to(&"town", &"Spawn")
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i(7, 3))
	await _world.maps.go_to(&"town", &"Spawn")
	assert_object(_world.zones.player_cell(&"north")).is_equal(Vector2i(1, 0))


func test_a_script_s_markers_by_world_map_taken_off_by_icon_and_cell() -> void:
	_world.zones.add_world_map_marker(&"star", &"north", Vector2i(1, 1))
	_world.zones.add_world_map_marker(&"star", &"north", Vector2i(2, 0), &"base", &"base")
	_world.zones.add_world_map_marker(&"flag", &"north", Vector2i(1, 1))
	_world.zones.add_world_map_marker(&"star", &"north", Vector2i(1, 1))
	_world.zones.remove_world_map_marker(&"star", &"north", Vector2i(1, 1))
	_world.zones.remove_world_map_marker(&"star", &"south", Vector2i(1, 1))
	(
		assert_array(_world.zones.world_map_markers(&"north"))
		. is_equal(
			[
				{"icon": &"star", "cell": Vector2i(2, 0), "origin_x": &"base", "origin_y": &"base"},
				{
					"icon": &"flag",
					"cell": Vector2i(1, 1),
					"origin_x": &"center",
					"origin_y": &"center"
				},
			]
		)
	)
	assert_array(_world.zones.world_map_markers(&"south")).is_empty()


func test_where_a_species_lives_the_zones_whose_tables_hold_it() -> void:
	assert_array(_world.zones.habitat(&"rattata", &"north")).is_equal([Vector2i(3, 0)])
	assert_array(_world.zones.habitat(&"rattata", &"south")).is_equal(
		[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	)
	assert_array(_world.zones.habitat(&"magikarp", &"south")).is_equal([Vector2i(1, 0)])
	assert_array(_world.zones.habitat(&"mew", &"south")).is_empty()
	assert_array(_world.zones.habitat(&"rattata", &"moon")).is_empty()


func test_a_roamer_s_zone_is_its_habitat_the_first_of_its_species_there_spotted() -> void:
	var roaming := _world.encounters.roaming
	var first := roaming.add(_world.pokemon.make(&"latias", 40), [&"cave_deep"])
	var second := roaming.add(_world.pokemon.make(&"latias", 41), [&"cave"])
	var other := roaming.add(_world.pokemon.make(&"rattata", 9), [&"lake"])
	var far := roaming.add(_world.pokemon.make(&"latias", 42), [&"hall"])
	assert_array(_world.zones.habitat(&"latias", &"south")).is_equal(
		[Vector2i(0, 0), Vector2i(1, 1)]
	)
	assert_bool(first.spotted).is_true()
	assert_bool(second.spotted).is_false()
	assert_bool(other.spotted).is_false()
	assert_bool(far.spotted).is_false()


func test_the_world_map_that_shows_a_species_best() -> void:
	# The route on both, the cave on the south: the south.
	assert_str(_world.zones.best_world_map(&"rattata")).is_equal("south")
	# The route only: a tie, the first seen.
	assert_str(_world.zones.best_world_map(&"pidgey")).is_equal("north")
	# The lake is on none, nor a table no one has: the player's.
	await _world.maps.go_to(&"cave", &"Spawn")
	assert_str(_world.zones.best_world_map(&"magikarp")).is_equal("south")
	assert_str(_world.zones.best_world_map(&"mew")).is_equal("south")


func test_saved_restored_and_reset() -> void:
	await _world.maps.go_to(&"cave", &"Spawn")
	await _world.maps.go_to(&"hall", &"Spawn")
	_world.zones.set_world_map_position(Vector2i(2, 1), &"north")
	_world.zones.add_world_map_marker(&"star", &"south", Vector2i(1, 0), &"base")
	var kept := _world.zones.state()
	(
		assert_dict(kept)
		. is_equal(
			{
				"visited_zones": ["cave", "hall"],
				"visited_world_maps": ["south", "north"],
				"zone": "hall",
				"master_zone": "cave",
				"world_map": "north",
				"position": [2, 1, "north"],
				"markers":
				{
					"south":
					[{"icon": "star", "x": 1, "y": 0, "origin_x": "base", "origin_y": "center"}]
				},
			}
		)
	)
	_world.zones.reset()
	assert_bool(_world.zones.is_visited(&"cave")).is_false()
	assert_bool(_world.zones.is_world_map_visited(&"south")).is_false()
	assert_array(_world.zones.world_map_markers(&"south")).is_empty()
	assert_array(_world.zones.state()["position"]).is_equal([-1, -1, ""])
	_world.zones.restore(JSON.parse_string(JSON.stringify(kept)))
	assert_dict(_world.zones.state()).is_equal(kept)
	_world.zones.restore("broken")
	(
		assert_dict(_world.zones.state())
		. is_equal(
			{
				"visited_zones": [],
				"visited_world_maps": [],
				"zone": "",
				"master_zone": "",
				"world_map": "",
				"position": [-1, -1, ""],
				"markers": {},
			}
		)
	)
