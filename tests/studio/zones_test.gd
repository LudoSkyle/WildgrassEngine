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
