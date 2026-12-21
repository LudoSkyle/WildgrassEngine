extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

## What `_with_setup()` gives, as the maker's options.
const SETUP := {"nickname": "Carny", "friendship": 70, "moves": [&"bite", null, null, null]}

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func _encounter(
	species: String, low: int, high: int, chance: float, shiny := {"kind": "automatic", "rate": -1}
) -> Dictionary:
	return {
		"specie": species,
		"form": 0,
		"shinySetup": shiny,
		"levelSetup": {"kind": "minmax", "level": {"minimumLevel": low, "maximumLevel": high}},
		"randomEncounterChance": chance,
		"expandPokemonSetup": []
	}


## A Pokémon's extra settings as Studio writes them: its nickname, its
## friendship, its first move, the others unset, contest conditions and
## rareness left out.
static func _with_setup(encounter: Dictionary) -> Dictionary:
	encounter["expandPokemonSetup"] = [
		{"type": "givenName", "value": "Carny"},
		{"type": "loyalty", "value": 70},
		{"type": "moves", "value": ["bite", "__undef__", "__undef__", "__undef__"]},
		{"type": "rareness", "value": 3},
		{
			"type": "conditions",
			"value":
			{"coolness": 0, "beauty": 0, "cuteness": 0, "cleverness": 0, "toughness": 0, "sheen": 0}
		},
	]
	return encounter


func test_studio_s_groups_become_tables_found_by_id() -> void:
	_world.sandbox.write_json(
		"Data/Studio/groups/group_16.json",
		{
			"klass": "Group",
			"id": 16,
			"dbSymbol": "group_16",
			"systemTag": "TallGrass",
			"terrainTag": 1,
			"tool": null,
			"customConditions":
			[
				{"type": "mapId", "value": 8, "relationWithPreviousCondition": "AND"},
				{"type": "enabledSwitch", "value": 13, "relationWithPreviousCondition": "AND"},
				{"type": "enabledSwitch", "value": 2, "relationWithPreviousCondition": "AND"}
			],
			"encounters":
			[
				_with_setup(_encounter("carnivine", 24, 28, 2)),
				_encounter("yanmega", 30, 30, 1, {"kind": "rate", "rate": 0.01}),
				{
					"specie": "ditto",
					"form": 0,
					"shinySetup": {"kind": "rate", "rate": 0},
					"levelSetup": {"kind": "fixed", "level": 12},
					"randomEncounterChance": 1
				}
			],
			"stepsAverage": 20,
			"vsType": "double"
		}
	)
	_world.sandbox.write_json(
		"Data/Studio/groups/group_0.json",
		{
			"klass": "Group",
			"id": 0,
			"dbSymbol": "group_0",
			"systemTag": "Pond",
			"terrainTag": 0,
			"tool": "OldRod",
			"customConditions": [],
			"encounters": [],
			"stepsAverage": 0,
			"vsType": "simple"
		}
	)
	_studio = StudioProject.install(_world)
	var table := _world.encounters.find(&"group_16")
	assert_str(table.terrain).is_equal("tall_grass")
	assert_int(table.area).is_equal(1)
	assert_str(table.tool).is_empty()
	assert_int(table.steps).is_equal(20)
	assert_int(table.count).is_equal(2)
	assert_str(table.condition).is_equal("switch_13, switch_2")
	(
		assert_that(table.pokemon)
		. is_equal(
			[
				{
					"species": &"carnivine",
					"form": 0,
					"min_level": 24,
					"max_level": 28,
					"weight": 2.0,
					"shiny_rate": 0,
					"setup": SETUP,
				},
				{
					"species": &"yanmega",
					"form": 0,
					"min_level": 30,
					"max_level": 30,
					"weight": 1.0,
					"shiny_rate": 0,
					"shiny_chance": 0.01,
				},
				{
					"species": &"ditto",
					"form": 0,
					"min_level": 12,
					"max_level": 12,
					"weight": 1.0,
					"shiny_rate": -1
				},
			]
		)
	)
	var rod := _world.encounters.find(&"group_0")
	assert_array([rod.terrain, rod.tool, rod.steps, rod.count]).is_equal(
		[&"pond", &"old_rod", 0, 1]
	)
	assert_array(_world.encounters.ids()).contains_exactly_in_any_order([&"group_0", &"group_16"])
	assert_array(_world.logged).is_empty()


func test_an_unknown_condition_is_logged_once_and_ignored_and_a_broken_file_too() -> void:
	_world.sandbox.write_json(
		"Data/Studio/groups/group_3.json",
		{
			"klass": "Group",
			"dbSymbol": "group_3",
			"systemTag": "Grass",
			"terrainTag": 0,
			"tool": null,
			"customConditions":
			[{"type": "dayTime", "value": 1, "relationWithPreviousCondition": "OR"}],
			"encounters": [],
			"stepsAverage": 0,
			"vsType": "simple"
		}
	)
	_world.sandbox.write("Data/Studio/groups/group_4.json", "[]")
	_studio = StudioProject.install(_world)
	assert_str(_world.encounters.find(&"group_3").condition).is_empty()
	assert_object(_world.encounters.find(&"group_4")).is_null()
	assert_object(_world.encounters.find(&"group_4")).is_null()
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"WARN group group_3: its condition 'dayTime' is not read yet; ignored",
				"ERROR group_4.json: not a Studio group",
				"ERROR unknown encounter table 'group_4'",
			]
		)
	)


func test_a_map_names_a_studio_group_and_never_shiny_holds() -> void:
	_world.sandbox.write_json(
		"Data/Studio/groups/group_1.json",
		{
			"klass": "Group",
			"dbSymbol": "group_1",
			"systemTag": "Grass",
			"terrainTag": 0,
			"tool": null,
			"customConditions": [],
			"encounters":
			[
				{
					"specie": "ditto",
					"form": 0,
					"shinySetup": {"kind": "rate", "rate": 0},
					"levelSetup": {"kind": "fixed", "level": 12},
					"randomEncounterChance": 1
				}
			],
			"stepsAverage": 0,
			"vsType": "simple"
		}
	)
	var ditto := WgSpecies.new()
	ditto.id = &"ditto"
	ditto.forms.append(WgSpeciesForm.new())
	_world.species.register(ditto)
	_studio = StudioProject.install(_world)
	var node := WgEncounters.new()
	node.table_ids.assign([&"group_1"])
	_world.map().add_child(node)
	_world.config.get_config(&"encounters").load_data({"shiny_rate": 1}, "test")
	var pokemon := _world.encounters.draw(&"grass")
	assert_array([pokemon["species"], pokemon["level"], pokemon["shiny_rate"]]).is_equal(
		[&"ditto", 12, -1]
	)


func test_a_group_s_extra_settings_reach_the_pokemon_met() -> void:
	_world.sandbox.write_json(
		"Data/Studio/groups/group_1.json",
		{
			"klass": "Group",
			"dbSymbol": "group_1",
			"systemTag": "Grass",
			"terrainTag": 0,
			"tool": null,
			"customConditions": [],
			"encounters": [_with_setup(_encounter("carnivine", 12, 12, 1))],
			"stepsAverage": 0,
			"vsType": "simple"
		}
	)
	var carnivine := WgSpecies.new()
	carnivine.id = &"carnivine"
	carnivine.forms.append(WgSpeciesForm.new())
	_world.species.register(carnivine)
	var bite := WgMove.new()
	bite.id = &"bite"
	bite.pp = 25
	_world.moves.register(bite)
	_studio = StudioProject.install(_world)
	var node := WgEncounters.new()
	node.table_ids.assign([&"group_1"])
	_world.map().add_child(node)
	var made := _world.battles._wild_pokemon(_world.encounters.draw(&"grass"))
	assert_array([made.nickname, made.friendship, made.moves[0].move]).is_equal(
		["Carny", 70, &"bite"]
	)


func _group(id: int, system_tag: String, tool: Variant = null) -> void:
	_world.sandbox.write_json(
		"Data/Studio/groups/group_%d.json" % id,
		{
			"klass": "Group",
			"id": id,
			"dbSymbol": "group_%d" % id,
			"systemTag": system_tag,
			"terrainTag": 0,
			"tool": tool,
			"customConditions": [],
			"encounters": [],
			"stepsAverage": 0,
			"vsType": "simple"
		}
	)


func test_a_group_s_system_tag_is_its_terrain_as_the_reference_names_it() -> void:
	var tags := ["RegularGround", "TallGrass", "UnderWater", "Ocean", "HeadButt", "Custom_LavaPit"]
	for at in tags.size():
		_group(at, tags[at])
	_group(6, "Cave", "RockSmash")
	_studio = StudioProject.install(_world)
	var read := []
	for at in 7:
		var table := _world.encounters.find(StringName("group_%d" % at))
		read.append([table.terrain, table.tool])
	# Headbutt is a terrain and the tool that reaches it.
	(
		assert_array(read)
		. is_equal(
			[
				[&"regular_ground", &""],
				[&"tall_grass", &""],
				[&"under_water", &""],
				[&"ocean", &""],
				[&"headbutt", &"headbutt"],
				[&"custom_lavapit", &""],
				[&"cave", &"rock_smash"],
			]
		)
	)
	assert_str(WgEncounterTable.GROUND).is_equal("regular_ground")


func _conditions(id: int, written: Array) -> void:
	var conditions := []
	for condition: Array in written:
		conditions.append(
			{
				"type": condition[0],
				"value": condition[1],
				"relationWithPreviousCondition": condition[2]
			}
		)
	_world.sandbox.write_json(
		"Data/Studio/groups/group_%d.json" % id,
		{
			"klass": "Group",
			"id": id,
			"dbSymbol": "group_%d" % id,
			"systemTag": "Grass",
			"terrainTag": 0,
			"tool": null,
			"customConditions": conditions,
			"encounters": [_encounter("ditto", 5, 5, 1)],
			"stepsAverage": 0,
			"vsType": "simple"
		}
	)


## The reference's reading: from true, left to right, no precedence; but
## the first condition counts whatever its relation.
static func _folded(written: Array, flags: Array) -> bool:
	var held := true
	for at in written.size():
		var condition: Array = written[at]
		var value: bool = condition[1] in flags
		if at == 0:
			held = value
		elif condition[2] == "OR":
			held = held or value
		else:
			held = held and value
	return held


func test_conditions_joined_by_or_hold_as_the_reference_reads_them_left_to_right() -> void:
	var mixed := [
		["enabledSwitch", 1, "AND"],
		["enabledSwitch", 2, "AND"],
		["enabledSwitch", 3, "OR"],
		["enabledSwitch", 4, "AND"]
	]
	_conditions(0, mixed)
	_conditions(1, [["enabledSwitch", 5, "OR"]])
	_conditions(2, [["enabledSwitch", 1, "OR"], ["enabledSwitch", 2, "OR"]])
	_conditions(3, [["dayTime", 1, "AND"], ["enabledSwitch", 2, "OR"], ["enabledSwitch", 3, "OR"]])
	_studio = StudioProject.install(_world)
	var read := []
	for at in 4:
		read.append(_world.encounters.find(StringName("group_%d" % at)).condition)
	(
		assert_array(read)
		. is_equal(
			[
				"switch_1|switch_3, switch_2|switch_3, switch_4",
				# The first counts, whatever its relation: the reference's
				# never reads a first OR.
				"switch_5",
				"switch_1|switch_2",
				"switch_2|switch_3",
			]
		)
	)
	# Every switch on or off: as the reference's reading.
	var wrong := []
	for bits in 16:
		var flags := []
		for number in range(1, 5):
			if bits & (1 << (number - 1)):
				flags.append(number)
				_world.story.set_flag(StringName("switch_%d" % number))
			else:
				_world.story.clear_flag(StringName("switch_%d" % number))
		if _world.story.check(read[0]) != _folded(mixed, flags):
			wrong.append(flags)
	assert_array(wrong).is_empty()


func test_a_map_joined_by_or_is_read_at_each_step_on_the_map_s_id() -> void:
	_world.sandbox.write_json(
		"Data/Studio/maps/map001.json", {"klass": "Map", "id": 1, "dbSymbol": "map001"}
	)
	_conditions(0, [["mapId", 1, "AND"], ["enabledSwitch", 7, "OR"]])
	_conditions(1, [["mapId", 9, "AND"], ["enabledSwitch", 7, "OR"]])
	var ditto := WgSpecies.new()
	ditto.id = &"ditto"
	ditto.forms.append(WgSpeciesForm.new())
	_world.species.register(ditto)
	_studio = StudioProject.install(_world)
	var table := _world.encounters.find(&"group_0")
	assert_str(table.condition).is_equal("map:map001|switch_7")
	assert_str(_world.encounters.find(&"group_1").condition).is_equal("map:9|switch_7")
	assert_array(_world.logged).is_equal(["WARN group group_1: no map has the number 9"])
	var node := WgEncounters.new()
	node.table_ids.assign([&"group_0"])
	_world.map().add_child(node)
	_world.maps.current_id = &"map002"
	assert_dict(_world.encounters.draw(&"grass")).is_empty()
	_world.story.set_flag(&"switch_7")
	assert_dict(_world.encounters.draw(&"grass")).is_not_empty()
	_world.story.clear_flag(&"switch_7")
	_world.maps.current_id = &"map001"
	assert_dict(_world.encounters.draw(&"grass")).is_not_empty()
