extends GdUnitTestSuite

# Studio's `$env` words on the ground, the moment and the zones: the system
# tag under the player and before it, switches 11 to 14 and 20, the zones
# and world maps visited, by Studio's numbers.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")
const _StudioEnv := preload("res://addons/wildgrass/studio/studio_env.gd")

var _world: World
var _tiles: FakeTiles


func before_test() -> void:
	_world = World.new(self)
	_tiles = FakeTiles.new(_world.logger, _world.config, _world.hooks, _world.maps)
	_world.events.tiles = _tiles
	for spec: Array in [[&"town", 4], [&"cave", 9]]:
		var zone := WgZone.new()
		zone.id = spec[0]
		zone.world_maps.assign([&"isle"])
		zone.set_meta(StudioZones.NUMBER, spec[1])
		_world.zones.register(zone)
	var world_map := WgWorldMap.new()
	world_map.id = &"isle"
	world_map.set_meta(StudioZones.NUMBER, 2)
	_world.zones.register_world_map(world_map)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Studio's system tag `named` (`studio_maps.gd`'s name) under the player.
func _stand_on(named: String) -> void:
	_tiles.tags[_world.player.cell] = named


## Each of `asked`'s scripts, what it holds to.
func _answers(asked: Dictionary) -> Dictionary:
	var found := {}
	for script: String in asked:
		found[script] = _world.holds(script, null)
	return found


func test_inside_or_outside_by_switch_20_with_no_tag_under_the_player() -> void:
	assert_dict(_answers({"env.building()": true, "env.grass()": false})).is_equal(
		{"env.building()": true, "env.grass()": false}
	)
	_world.story.set_flag(&"switch_20")
	assert_dict(_answers({"env.building()": false, "env.grass()": true})).is_equal(
		{"env.building()": false, "env.grass()": true}
	)
	_stand_on("grass")
	assert_dict(_answers({"env.building()": false, "env.grass()": false})).is_equal(
		{"env.building()": false, "env.grass()": false}
	)
	# Inside, on a tag: not a building either.
	_world.story.clear_flag(&"switch_20")
	assert_bool(_world.holds("env.building()", null)).is_false()


func test_the_ground_under_the_player_by_its_system_tag_and_its_number() -> void:
	# Each tag: the words that hold on it, its zone type, with ice first.
	var grounds := {
		"grass": [["tall_grass"], 1, 1],
		"tall_grass": [["very_tall_grass"], 2, 2],
		"cave": [["cave"], 3, 3],
		"mountain": [["mount"], 4, 4],
		"sand": [["sand"], 5, 5],
		"wet_sand": [["sand"], 5, 5],
		"pond": [["pond"], 6, 6],
		"sea": [["sea"], 7, 7],
		"under_water": [["under_water"], 8, 8],
		"snow": [["snow"], 9, 9],
		"ice": [["ice", "snow"], 9, 10],
		"headbutt": [[], 0, 0],
	}
	var words := [
		"tall_grass",
		"very_tall_grass",
		"cave",
		"mount",
		"sand",
		"pond",
		"sea",
		"under_water",
		"ice",
		"snow",
	]
	for named: String in grounds:
		_stand_on(named)
		var held := []
		for word: String in words:
			if _world.holds("env.%s()" % word, null):
				held.append(word)
		var types := [
			_world.holds("env.get_zone_type() == %d" % grounds[named][1], null),
			_world.holds("env.get_zone_type(true) == %d" % grounds[named][2], null),
		]
		assert_array([named, held, types]).is_equal([named, grounds[named][0], [true, true]])


func test_a_system_tag_as_its_zone_type_wet_sand_none() -> void:
	var asked := {
		"env.convert_zone_type(SystemTags.TGrass) == 1": true,
		"env.convert_zone_type(SystemTags.TIce) == 10": true,
		"env.convert_zone_type(SystemTags.TSnow) == 9": true,
		"env.convert_zone_type(SystemTags.TWetSand) == 0": true,
		"env.convert_zone_type(0) == 0": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)


func test_fishing_on_the_pond_or_the_sea_faced() -> void:
	var faced := _world.player.cell + _world.player.facing
	assert_bool(_world.holds("env.can_fish()", null)).is_false()
	for named: String in ["pond", "sea"]:
		_tiles.tags[faced] = named
		assert_bool(_world.holds("env.can_fish()", null)).override_failure_message(named).is_true()
	# Standing on it, not facing it: no.
	_tiles.tags[faced] = "grass"
	_stand_on("sea")
	assert_bool(_world.holds("env.can_fish()", null)).is_false()


func test_the_moment_of_the_day_by_switches_11_to_14() -> void:
	var moments := {"day": 11, "night": 12, "morning": 13, "sunset": 14}
	for moment: String in moments:
		for flag in range(11, 15):
			if flag == moments[moment]:
				_world.story.set_flag(StringName("switch_%d" % flag))
			else:
				_world.story.clear_flag(StringName("switch_%d" % flag))
		var held := []
		for word: String in moments:
			if _world.holds("env.%s()" % word, null):
				held.append(word)
		assert_array(held).is_equal([moment])


func test_the_zone_and_the_world_maps_visited_by_studio_s_numbers() -> void:
	var asked := {
		"env.current_zone() == -1": true,
		"env.visited_zone(4)": false,
		"env.visited_worldmap(2)": false,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	_world.maps.current.zone = &"town"
	_world.zones.restore({"visited_zones": ["town"], "visited_world_maps": ["isle"]})
	asked = {
		"env.current_zone() == 4 and env.get_current_zone() == 4": true,
		"env.visited_zone(4)": true,
		"env.visited_zone(9) or env.visited_zone(77)": false,
		"env.visited_worldmap(2)": true,
		"env.visited_worldmap(3)": false,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	# A zone given: itself.
	var env := _StudioEnv.new(_world.zones, _world.events)
	assert_bool(env.visited_zone(_world.zones.find(&"town"))).is_true()


func test_the_words_answer_nothing_without_the_events() -> void:
	var env := _StudioEnv.new(_world.zones)
	(
		assert_array(
			[
				env.building(),
				env.grass(),
				env.cave(),
				env.can_fish(),
				env.night(),
				env.get_zone_type()
			]
		)
		. is_equal([true, false, false, false, false, 0])
	)


class FakeTiles:
	extends WgTilesService
	var tags := {}

	func data(cell: Vector2i, _data_name: StringName) -> Variant:
		return tags.get(cell)
