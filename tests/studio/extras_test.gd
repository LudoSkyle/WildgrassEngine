extends GdUnitTestSuite

# The import's extras (feature 42): a game's own zone fields and events,
# kept in its versioned file, laid over what the import writes from Studio,
# each import alike.

const World := preload("res://tests/studio/support/studio_maps_world.gd")
const Events := preload("res://tests/studio/events_test.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")
const StudioData := preload("res://addons/wildgrass/studio/studio_data.gd")
const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const StudioExtras := preload("res://addons/wildgrass/studio/studio_extras.gd")

const FLY_POINT := '{"map": &"map020", "cell": Vector2i(7, 9)}'

var _world: World
var _extras_path := ""


func before_test() -> void:
	_world = World.new(self)
	_extras_path = _world.sandbox.root + "studio/extras/extras.json"


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _write_extras(extras: Dictionary) -> void:
	_world.sandbox.write_json("studio/extras/extras.json", extras)


## An event scene numbered `number`, its one page running `source`.
func _event_scene(file: String, number: int, source: String) -> String:
	var event := WgEvent.new()
	event.name = "HoneyTree"
	event.event_id = number
	event.position = Vector2(48, 16)
	var script := WgEventScript.new()
	script.source = source
	var page := WgEventPage.new()
	page.commands.assign([script])
	event.pages.assign([page])
	var scene := PackedScene.new()
	scene.pack(event)
	event.free()
	var path := _world.sandbox.root + "studio/extras/" + file
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	ResourceSaver.save(scene, path)
	return path


func test_a_zone_s_fields_are_laid_over_studio_s_each_import_the_wrong_ones_left_out() -> void:
	_world.sandbox.write_json(
		"Data/Studio/zones/zone_2.json",
		{"id": 2, "dbSymbol": "zone_2", "klass": "Zone", "maps": [20], "panelId": 7}
	)
	_write_extras(
		{
			"version": 1,
			"zones":
			{
				"zone_2":
				{
					"weather": '&"rain"',
					"position": "Vector2i(3, 4)",
					"fly_point": FLY_POINT,
					"wings": "1",
					"shows_banner": "3"
				},
				"zone_9": {"fly_point": FLY_POINT},
			}
		}
	)
	var importer := StudioData.new(_world.sandbox.root + "Data")
	importer.texts_file = _world.sandbox.root + "locale/data.csv"
	importer.extras = StudioExtras.new(_extras_path)
	for each in 2:
		assert_int(importer.write_zones()).is_equal(1)
		var route := load(_world.sandbox.root + "zones/zone_2.tres") as WgZone
		assert_array([route.weather, route.position]).is_equal([&"rain", Vector2i(3, 4)])
		assert_str(route.banner).is_equal("panel_7")
		assert_dict(route.fly_point).is_equal({"map": &"map020", "cell": Vector2i(7, 9)})
	# Each import notes them again: the zone the project has not, the field
	# the zone has not, the value of another type.
	(
		assert_array(importer.problems)
		. contains(
			[
				"extras: no zone zone_9 in the project; left out",
				"extras: zone zone_2 has no field wings; left out",
				"extras: zone zone_2's shows_banner is no bool; left out",
			]
		)
	)
	var noted := importer.problems.filter(
		func(line: String) -> bool: return line.begins_with("extras")
	)
	assert_int(noted.size()).is_equal(6)


func test_a_map_gets_the_extras_events_as_its_own_once_each_import_a_taken_number_left_out(
) -> void:
	var tree := _event_scene("honey_tree.tscn", 1000, "await honey_tree_event(0)")
	var twin := _event_scene("twin.tscn", 1000, "pass")
	_write_extras({"version": 1, "events": {"map001": [tree, twin, "res://none.tscn"]}})
	_world.importer.extras = StudioExtras.new(_extras_path)
	_world.import_map()
	var map := _world.import_map()
	var extras := map.entities_node().get_children().filter(
		func(child: Node) -> bool: return child.has_meta(StudioExtras.META)
	)
	assert_int(extras.size()).is_equal(1)
	var event := extras[0] as WgEvent
	assert_int(event.event_id).is_equal(1000)
	assert_str(event.scene_file_path).is_empty()
	var command := event.pages[0].commands[0] as WgEventScript
	assert_str(command.source).is_equal("await honey_tree_event(0)")
	# Its page the map's own, not the extras file's.
	assert_bool(event.pages[0].resource_path.begins_with(tree)).is_false()
	var text := FileAccess.get_file_as_string(_world.sandbox.root + "maps/map001.tscn")
	assert_bool(text.contains("honey_tree.tscn")).is_false()
	(
		assert_array(_world.importer.problems)
		. contains(
			[
				"extras: %s's event 1000 is taken on map001; left out" % twin,
				"extras: res://none.tscn is no event scene; left out",
			]
		)
	)


func test_no_file_adds_nothing_another_version_or_no_object_is_left_out_noted() -> void:
	assert_array(StudioExtras.new(_extras_path).zone_ids()).is_empty()
	_write_extras({"version": 2, "zones": {"zone_2": {"fly_point": FLY_POINT}}})
	var later := StudioExtras.new(_extras_path)
	assert_array(later.zone_ids()).is_empty()
	assert_array(later.problems).is_equal(
		["%s: version 2, the import reads 1; left out" % _extras_path]
	)
	_world.sandbox.write("studio/extras/extras.json", "[1]")
	assert_array(StudioExtras.new(_extras_path).problems).is_equal(
		["%s: not a JSON object, left out" % _extras_path]
	)


func test_an_event_of_studio_s_runs_the_extras_pages_an_unknown_one_noted() -> void:
	var door := Events.event([Events.page([Events.command(123, ["A", 0])])], "Door")
	door["id"] = 27
	var file := FileAccess.open(_world.data + "Map001.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of({"class": "RPG::Map", "events": {27: door}}))
	file.close()
	var ladder := _event_scene("ladder.tscn", 7, "climb()")
	_write_extras(
		{"version": 1, "pages": {"map001": {"27": ladder, "998": ladder, "999": "res://none.tscn"}}}
	)
	_world.importer.extras = StudioExtras.new(_extras_path)
	var map := _world.import_map()
	var event := map.entities_node().get_node("Event27") as WgEvent
	assert_array([event.event_id, event.title]).is_equal([27, "Door"])
	assert_bool(event.has_meta(StudioExtras.META)).is_false()
	assert_int(event.pages.size()).is_equal(1)
	assert_str((event.pages[0].commands[0] as WgEventScript).source).is_equal("climb()")
	assert_array(_world.importer.problems).contains(
		["extras: no event 998 on map001; its pages left out"]
	)


func test_a_config_s_fields_the_extras_name_are_laid_over_studio_s_each_import() -> void:
	_write_extras(
		{"version": 1, "configs": {"movement": {"stairs_factor": 0.8}, "battle": [1], "ride": 2}}
	)
	_world.importer.config_folder = _world.sandbox.root + "config"
	_world.importer.extras = StudioExtras.new(_extras_path)
	for import in 2:
		var path := _world.importer.write_movement()
		var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		assert_array([written["stairs_factor"], written["walk_pace"]]).is_equal([0.8, 3.75])
	assert_str(_world.importer.write_battle()).is_not_empty()


func test_the_pictures_the_extras_name_stay_the_game_s_through_each_import() -> void:
	var root := _world.sandbox.root
	_write_extras({"version": 1, "pictures": [root + "game/battlebacks/back_*.png"]})
	for name: String in ["back_cave", "back_sea", "ground_cave"]:
		_world.sandbox.write("graphics/battlebacks/%s.png" % name, "Studio's")
	for name: String in ["back_cave", "ground_cave"]:
		_world.sandbox.write("game/battlebacks/%s.png" % name, "the game's")
	_world.importer.config_folder = root + "config"
	_world.importer.fonts_folder = root + "game/fonts/"
	_world.importer.skins_folder = root + "game/skins/"
	_world.importer.interface_folder = root + "game/interface/"
	_world.importer.extras = StudioExtras.new(_extras_path)
	for import in 2:
		assert_str(_world.importer.write_look()).is_not_empty()
		var found := ["back_cave", "back_sea", "ground_cave"].map(
			func(name: String) -> String:
				return FileAccess.get_file_as_string(root + "game/battlebacks/%s.png" % name)
		)
		assert_array(found).is_equal(["the game's", "Studio's", "Studio's"])


func test_an_event_s_picture_the_extras_name_stays_the_game_s() -> void:
	var root := _world.sandbox.root
	_world.sandbox.set_setting("wildgrass/paths/graphics", root + "game/graphics/")
	_write_extras({"version": 1, "pictures": [root + "game/graphics/battlers/ann.png"]})
	for name: String in ["ann", "bob"]:
		_world.sandbox.write("game/graphics/battlers/%s.png" % name, "the game's")
	# Studio's files newer than the game's: copied, but for the game's own.
	OS.delay_msec(1100)
	for name: String in ["ann", "bob"]:
		_world.sandbox.write("graphics/battlers/%s.png" % name, "Studio's")
	_world.importer.extras = StudioExtras.new(_extras_path)
	var written := _world.importer.media.write_message_pictures(["battlers/ann", "battlers/bob"])
	assert_array(written).is_equal([root + "game/graphics/battlers/bob.png"])
	assert_str(FileAccess.get_file_as_string(root + "game/graphics/battlers/ann.png")).is_equal(
		"the game's"
	)


func test_extras_of_another_type_keep_no_picture_and_add_no_credits() -> void:
	var own := _world.sandbox.write("game/own.png", "the game's")
	_write_extras({"version": 1, "pictures": own, "credits": ["Ann"]})
	var extras := StudioExtras.new(_extras_path)
	assert_bool(extras.keeps_picture(own)).is_false()
	assert_str(extras.credits_before("Studio's")).is_equal("Studio's")
	assert_array(extras.problems).is_equal(
		["extras: pictures is no Array; left out", "extras: credits is no String; left out"]
	)


func test_each_section_and_config_the_import_ignores_is_noted_once() -> void:
	_write_extras(
		{
			"version": 1,
			"species": {"pidgey": {"catch_rate": 7}},
			"zones": [1],
			"events": {},
			"configs": {"bag": {"pockets": []}, "ride": 2, "movement": {"stairs_factor": 0.8}},
		}
	)
	_world.importer.extras = StudioExtras.new(_extras_path)
	for import in 2:
		_world.import_map()
	var noted := _world.importer.problems.filter(
		func(line: String) -> bool: return line.begins_with("extras")
	)
	(
		assert_array(noted)
		. is_equal(
			[
				"extras: no section species; left out",
				"extras: zones is no Dictionary; left out",
				"extras: the import lays nothing over config bag; left out",
				"extras: config ride is no object; left out",
			]
		)
	)


# A config the import comes to merge joins the list, or its fields in the
# extras would be laid over it and noted as left out.
func test_the_configs_listed_are_those_the_import_lays_fields_over() -> void:
	var laid := RegEx.create_from_string(
		'_merge_config\\(\\s*config_folder,\\s*"(\\w+)\\.json"|extras\\.config\\("(\\w+)"\\)'
	)
	var found: Array[String] = []
	for file: String in ["studio_map_configs.gd", "import_data.gd"]:
		var source := FileAccess.get_file_as_string("res://addons/wildgrass/studio/" + file)
		for hit in laid.search_all(source):
			found.append(hit.get_string(1) + hit.get_string(2))
	found.sort()
	assert_array(found).is_equal(StudioExtras.CONFIGS)


func test_the_character_sheets_the_extras_name_stay_the_game_s() -> void:
	var root := _world.sandbox.root
	_write_extras({"version": 1, "pictures": [root + "game/characters/*"]})
	var names: Array[String] = [StudioEvents.SHADOW_SHEET, "z_b1", "z_b2"]
	for name: String in names.slice(0, 2):
		_world.sandbox.write("game/characters/%s.png" % name, "the game's")
	# Studio's files newer than the game's.
	OS.delay_msec(1100)
	for name: String in names:
		_world.sandbox.write("graphics/characters/%s.png" % name, "Studio's")
	_world.importer.extras = StudioExtras.new(_extras_path)
	var events := _world.importer.events
	events.sheets_folder = root + "game/characters/"
	assert_array(_world.importer.media.write_sheets(events, [], [])).is_empty()
	assert_str(_world.importer.configs.write_berries(events, root + "config")).is_not_empty()
	var found := names.map(
		func(name: String) -> String:
			return FileAccess.get_file_as_string(root + "game/characters/%s.png" % name)
	)
	assert_array(found).is_equal(["the game's", "the game's", "Studio's"])
