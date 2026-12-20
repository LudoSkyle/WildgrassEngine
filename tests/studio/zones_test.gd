extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const Studio := preload("res://addons/wildgrass/studio/studio.gd")

var _world: World
var _studio: Studio


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.write(
		"Data/Text/Dialogs/100010.csv",
		"en,fr\n——,——\nExterior of The Tower,Extérieur de la Tour\nSeaside Route,Route Bordemer\n"
	)
	_world.sandbox.write_json(
		"Data/Studio/zones/zone_2.json",
		{
			"id": 2,
			"dbSymbol": "zone_2",
			"klass": "Zone",
			"maps": [20],
			"panelId": 7,
			"forcedWeather": null
		}
	)
	_world.sandbox.write_json(
		"Data/Studio/zones/zone_1.json",
		{"id": 1, "dbSymbol": "zone_1", "klass": "Zone", "maps": [19], "panelId": 1}
	)
	_world.sandbox.write_json(
		"Data/Studio/zones/zone_0.json",
		{"id": 0, "dbSymbol": "zone_0", "klass": "Zone", "maps": [2], "panelId": 0}
	)
	_world.sandbox.write("Data/Studio/zones/zone_9.json", "{ broken")
	_studio = StudioProject.install(_world)
	_world.texts.language = "en"


func after_test() -> void:
	_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func test_a_studio_zone_is_named_by_its_line_with_its_panel_as_banner() -> void:
	var zone := _world.zones.find(&"zone_2")
	assert_str(zone.id).is_equal("zone_2")
	assert_str(zone.banner).is_equal("panel_7")
	assert_str(_world.texts.label(zone.name)).is_equal("Seaside Route")
	assert_str(_world.texts.label(_world.zones.find(&"zone_1").name)).is_equal(
		"Exterior of The Tower"
	)
	assert_array(_world.zones.ids()).contains_exactly_in_any_order(
		[&"zone_0", &"zone_1", &"zone_2", &"zone_9"]
	)
	# Panel 0: no banner, its name kept.
	(
		assert_array(
			[
				zone.shows_banner,
				_world.zones.find(&"zone_0").shows_banner,
				_world.texts.label(_world.zones.find(&"zone_0").name)
			]
		)
		. is_equal([true, false, "——"])
	)


func test_a_broken_zone_file_is_logged_once() -> void:
	assert_object(_world.zones.find(&"zone_9")).is_null()
	assert_object(_world.zones.find(&"zone_9")).is_null()
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("zone_9.json: not a Studio zone")
			)
		)
		. has_size(1)
	)


func test_a_studio_zone_s_forced_weather_is_the_engine_s_by_its_number() -> void:
	var names := ["none", "rain", "sunny", "sandstorm", "snow", "fog"]
	for number in names.size() + 1:
		_world.sandbox.write_json(
			"Data/Studio/zones/zone_%d.json" % (40 + number),
			{"id": 40 + number, "dbSymbol": "zone_%d" % (40 + number), "forcedWeather": number}
		)
	var found: Array[String] = []
	for number in names.size() + 1:
		found.append(String(_world.zones.find(StringName("zone_%d" % (40 + number))).weather))
	assert_array(found).is_equal(names + [""])
	assert_array(_world.logged).contains(["ERROR zone_46.json: no weather 6"])
	# None forced: the weather on stays.
	assert_str(_world.zones.find(&"zone_2").weather).is_empty()


func test_a_studio_zone_s_maps_world_maps_cell_and_groups_by_their_ids() -> void:
	_world_maps()
	_world.sandbox.write_json(
		"Data/Studio/zones/zone_5.json",
		{
			"id": 5,
			"dbSymbol": "zone_5",
			"maps": [20, 99],
			"worldmaps": [1, 0, 5],
			"position": {"x": 3, "y": 4},
			"warp": {"x": 7, "y": 9},
			"wildGroups": ["group_3", "group_1"]
		}
	)
	var zone := _world.zones.find(&"zone_5")
	assert_array(zone.maps).is_equal([&"map020"])
	assert_array(zone.world_maps).is_equal([&"worldmap_1", &"worldmap_0"])
	assert_object(zone.position).is_equal(Vector2i(3, 4))
	assert_array(zone.encounters).is_equal([&"group_3", &"group_1"])
	# Its warp, where Fly lands, on its first map.
	assert_dict(zone.fly_point).is_equal({"map": &"map020", "cell": Vector2i(7, 9)})
	_world.sandbox.write_json(
		"Data/Studio/zones/zone_6.json",
		{"id": 6, "dbSymbol": "zone_6", "maps": [20], "position": {"x": 3}, "warp": {"x": 7}}
	)
	# Half a cell: none.
	assert_object(_world.zones.find(&"zone_6").position).is_equal(Vector2i(-1, -1))
	assert_dict(_world.zones.find(&"zone_6").fly_point).is_empty()
	var bare := _world.zones.find(&"zone_0")
	assert_array([bare.maps, bare.world_maps, bare.position, bare.encounters]).is_equal(
		[[&"map002"], [], Vector2i(-1, -1), []]
	)
	assert_dict(bare.fly_point).is_empty()


func test_a_studio_world_map_the_later_file_of_its_id_winning_its_cells_zones() -> void:
	_world_maps()
	assert_array(_world.zones.world_map_ids()).is_equal([&"worldmap_0", &"worldmap_1"])
	var first := _world.zones.world_map(&"worldmap_0")
	assert_int(first.width).is_equal(3)
	# Zone 7 is no zone; a short row is filled with none.
	assert_array(first.grid).is_equal(
		[&"zone_2", &"zone_1", &"", &"zone_0", &"zone_2", &"", &"", &"", &""]
	)
	assert_str(_world.texts.label(first.name)).is_equal("Kanto")
	assert_str(first.image_path).ends_with("graphics/interface/worldmap/worldmaps/world_map.png")
	assert_array(_world.zones.world_map(&"worldmap_1").grid).is_equal([&"zone_1"])


func _world_maps() -> void:
	_world.sandbox.write("Data/Text/Dialogs/100009.csv", "en,fr\nKanto,Kanto\nJohto,Johto\n")
	_world.sandbox.write_json("Data/Studio/maps/map020.json", {"id": 20, "dbSymbol": "map020"})
	_world.sandbox.write_json("Data/Studio/maps/map002.json", {"id": 2, "dbSymbol": "map002"})
	_world.sandbox.write_json(
		"Data/Studio/worldmaps/0.json",
		{
			"id": 0,
			"dbSymbol": "worldmap_0",
			"image": "worldmap/worldmaps/world_map_old",
			"grid": [[2, -1], [0, 7]],
			"regionName": {"csvFileId": 9, "csvTextIndex": 1}
		}
	)
	_world.sandbox.write_json(
		"Data/Studio/worldmaps/worldmap_0.json",
		{
			"id": 0,
			"dbSymbol": "worldmap_0",
			"image": "worldmap/worldmaps/world_map",
			"grid": [[2, 1, -1], [0, 2], [7, 7, 7]],
			"regionName": {"csvFileId": 9, "csvTextIndex": 0}
		}
	)
	_world.sandbox.write_json(
		"Data/Studio/worldmaps/1.json",
		{"id": 1, "dbSymbol": "worldmap_1", "grid": [[1]], "regionName": {"csvFileId": 9}}
	)
