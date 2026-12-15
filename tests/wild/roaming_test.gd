extends GdUnitTestSuite

# Roaming Pokémon (`Wildgrass.encounters.roaming`), as the reference's: one
# map of their own at a time, coming out instead of a wild Pokémon there,
# Repel or not, moving when the player arrives on their map once spotted,
# gone once caught or fainted, saved. Their battle itself:
# tests/battle/roaming_battle_test.gd.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _player: WgWalker
var _roaming: WgRoaming
var _started: Array[Dictionary] = []
## What the stubbed battle does to the foe, and its result.
var _hp_after := -1
var _result: StringName = &"foe_fled"


func before_test() -> void:
	_world = World.new(self)
	_started = []
	_hp_after = -1
	_result = &"foe_fled"
	for id: StringName in [&"rattata", &"latias"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
		form.female_rate = -1.0
		species.forms.append(form)
		_world.species.register(species)
	var cells := {}
	for x in range(2, 10):
		cells[Vector2i(x, 5)] = T.GRASS
	cells[Vector2i(5, 4)] = T.NORTH_GRASS
	_world.map(cells, Vector2i(12, 12))
	_world.maps.current_id = &"route_5"
	_player = _world.walker(Vector2i(1, 5), WgPlayerInput.new())
	_world.maps.traveller = _player
	var node := WgEncounters.new()
	# One step on average: every step.
	node.steps = 1
	var table := WgEncounterTable.new()
	table.id = &"route"
	table.pokemon.assign([{"species": &"rattata", "min_level": 3}])
	node.tables.append(table)
	_world.maps.current.add_child(node)
	_world.encounters.start = _fight
	_roaming = _world.encounters.roaming
	# A Pokémon able to fight: none comes out without one.
	_world.party.add(_world.pokemon.make(&"rattata", 50))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _fight(found: Dictionary) -> StringName:
	_started.append(found)
	if _hp_after >= 0 and found.get("pokemon") is WgPokemon:
		(found["pokemon"] as WgPokemon).hp = _hp_after
	return _result


func _latias(maps: Array[StringName], chance := 1) -> WgRoamer:
	return _roaming.add(_world.pokemon.make(&"latias", 40), maps, &"grass", 0, chance)


func _step(direction: Vector2i) -> void:
	_player.step(direction)
	_player.advance(0.5)
	await get_tree().process_frame


func _arrive(map: StringName) -> void:
	_world.maps.current_id = map
	_world.maps.map_changed.emit(_world.maps.current)


func test_it_is_placed_at_once_on_one_of_its_maps_the_one_on_screen_as_any() -> void:
	var placed := {}
	for seed_value in 40:
		_world.encounters.seed(seed_value)
		var roamer := _latias([&"route_5", &"route_20"])
		placed[roamer.map] = true
		assert_bool(roamer.spotted).is_false()
		_roaming.remove(roamer.pokemon)
	assert_array(placed.keys()).contains_exactly_in_any_order([&"route_5", &"route_20"])


func test_it_comes_out_instead_of_a_wild_one_itself_running_away() -> void:
	var roamer := _latias([&"route_5"])
	await _step(Vector2i.RIGHT)
	assert_int(_started.size()).is_equal(1)
	var found := _started[0]
	assert_object(found["pokemon"]).is_same(roamer.pokemon)
	assert_bool(found["foe_flees"]).is_true()
	assert_object(found["roamer"]).is_same(roamer)
	assert_str(found["species"]).is_equal("latias")
	assert_int(found["level"]).is_equal(40)
	assert_str(found["terrain"]).is_equal("grass")
	assert_bool(_world.pokedex.is_seen(&"latias")).is_true()
	assert_int(_world.encounters.count).is_equal(1)


func test_a_repel_does_not_keep_it_away() -> void:
	_latias([&"route_5"])
	_world.party.at(0).level = 90
	_world.encounters.repel_steps = 50
	await _step(Vector2i.RIGHT)
	assert_int(_started.size()).is_equal(1)
	assert_str(_started[0]["species"]).is_equal("latias")


func test_not_on_another_map_terrain_or_area_nor_fainted() -> void:
	var roamer := _latias([&"route_20"])
	await _step(Vector2i.RIGHT)
	assert_str(_started[0]["species"]).is_equal("rattata")
	roamer.map = &"route_5"
	roamer.area = 1
	await _step(Vector2i.RIGHT)
	assert_str(_started[1]["species"]).is_equal("rattata")
	roamer.area = 0
	roamer.terrain = &"cave"
	await _step(Vector2i.RIGHT)
	assert_str(_started[2]["species"]).is_equal("rattata")
	roamer.terrain = &"grass"
	roamer.pokemon.hp = 0
	await _step(Vector2i.RIGHT)
	assert_str(_started[3]["species"]).is_equal("rattata")
	roamer.pokemon.hp = 1
	await _step(Vector2i.RIGHT)
	assert_str(_started[4]["species"]).is_equal("latias")


func test_its_area_counts_where_it_comes_out() -> void:
	var roamer := _latias([&"route_5"])
	roamer.area = 1
	var north := WgEncounterTable.new()
	north.id = &"north"
	north.area = 1
	north.pokemon.assign([{"species": &"rattata", "min_level": 4}])
	_world.encounters.map_node().tables.append(north)
	_player.place_at(Vector2i(5, 5))
	await _step(Vector2i.UP)
	assert_str(_started[0]["species"]).is_equal("latias")


func test_one_chance_in_its_chance() -> void:
	_latias([&"route_5"], 4)
	_world.encounters.seed(7)
	var out := 0
	for draw in 400:
		if _roaming.appearing(&"grass", 0) != null:
			out += 1
	assert_int(out).is_between(70, 130)
	_roaming.all()[0].chance = 1
	for draw in 20:
		assert_object(_roaming.appearing(&"grass", 0)).is_not_null()


func test_arriving_on_its_map_once_spotted_sends_it_to_another() -> void:
	var roamer := _latias([&"route_5", &"route_20", &"route_7"])
	roamer.map = &"route_20"
	# Not spotted: it stays.
	_arrive(&"route_20")
	assert_str(roamer.map).is_equal("route_20")
	# Spotted, the player elsewhere: it stays.
	roamer.spotted = true
	_arrive(&"route_7")
	assert_str(roamer.map).is_equal("route_20")
	assert_bool(roamer.spotted).is_true()
	# Spotted, the player on its map: it goes to another, unspotted; never
	# the same, whatever the draw.
	for seed_value in 30:
		_world.encounters.seed(seed_value)
		roamer.map = &"route_20"
		roamer.spotted = true
		_arrive(&"route_20")
		assert_array([&"route_5", &"route_7"]).contains([roamer.map])
		assert_bool(roamer.spotted).is_false()


func test_a_roamer_of_a_single_map_stays_on_it() -> void:
	var roamer := _latias([&"route_5"])
	assert_str(roamer.map).is_equal("route_5")
	roamer.spotted = true
	_arrive(&"route_5")
	assert_str(roamer.map).is_equal("route_5")


func test_its_terrain_and_area_are_the_ones_given() -> void:
	var roamer := _roaming.add(_world.pokemon.make(&"latias", 40), [&"route_5"], &"cave", 2)
	assert_str(roamer.terrain).is_equal("cave")
	assert_int(roamer.area).is_equal(2)


func test_spot_marks_every_roamer() -> void:
	var first := _latias([&"route_20"])
	var second := _roaming.add(_world.pokemon.make(&"rattata", 9), [&"route_7"])
	_roaming.spot()
	assert_bool(first.spotted).is_true()
	assert_bool(second.spotted).is_true()


func test_spot_given_a_roamer_marks_only_it() -> void:
	var first := _latias([&"route_20"])
	var second := _roaming.add(_world.pokemon.make(&"rattata", 9), [&"route_7"])
	_roaming.spot(second)
	assert_bool(first.spotted).is_false()
	assert_bool(second.spotted).is_true()


func test_after_a_battle_it_keeps_what_was_done_to_it_and_goes_elsewhere() -> void:
	var roamer := _latias([&"route_5", &"route_20"])
	roamer.map = &"route_5"
	var told: Array = []
	_roaming.fought.connect(
		func(fought: WgRoamer, result: StringName) -> void: told.append([fought, result])
	)
	_hp_after = 12
	await _step(Vector2i.RIGHT)
	assert_array(_roaming.all()).contains_exactly([roamer])
	assert_int(roamer.pokemon.hp).is_equal(12)
	# Spotted in battle, on the player's map: gone to the other.
	assert_str(roamer.map).is_equal("route_20")
	assert_bool(roamer.spotted).is_false()
	assert_array(told).is_equal([[roamer, &"foe_fled"]])
	# Met again, with the HP it left with.
	_arrive(&"route_20")
	_hp_after = -1
	await _step(Vector2i.RIGHT)
	assert_int((_started[1]["pokemon"] as WgPokemon).hp).is_equal(12)


func test_caught_or_fainted_it_roams_no_more() -> void:
	var roamer := _latias([&"route_5"])
	_result = &"caught"
	await _step(Vector2i.RIGHT)
	assert_array(_roaming.all()).is_empty()
	assert_object(_roaming.find(roamer.pokemon)).is_null()
	var other := _latias([&"route_5"])
	_result = &"won"
	_hp_after = 0
	await _step(Vector2i.RIGHT)
	assert_array(_roaming.all()).is_empty()
	assert_object(_roaming.find(other.pokemon)).is_null()


func test_a_battle_cancelled_by_the_hook_changes_nothing() -> void:
	var roamer := _latias([&"route_5", &"route_20"])
	roamer.map = &"route_5"
	_world.hooks.add(&"wild_encounter", &"test", func(_found: Dictionary) -> Dictionary: return {})
	await _step(Vector2i.RIGHT)
	assert_array(_started).is_empty()
	assert_str(roamer.map).is_equal("route_5")
	assert_bool(roamer.spotted).is_false()


func test_a_pokemon_added_again_roams_once() -> void:
	var roamer := _latias([&"route_5"])
	var copy := WgPokemon.from_data(roamer.pokemon.to_data())
	copy.hp = 1
	var again := _roaming.add(copy, [&"route_20"], &"grass", 0, 3)
	assert_array(_roaming.all()).contains_exactly([again])
	assert_object(again.pokemon).is_same(copy)
	assert_int(again.chance).is_equal(3)
	assert_object(_roaming.find(roamer.pokemon)).is_same(again)


func test_no_map_or_no_pokemon_roams_not() -> void:
	assert_object(_roaming.add(_world.pokemon.make(&"latias", 40), [])).is_null()
	assert_object(_roaming.add(null, [&"route_5"])).is_null()
	assert_array(_roaming.all()).is_empty()
	assert_bool(_roaming.remove(_world.pokemon.make(&"latias", 40))).is_false()
	assert_object(_roaming.find(null)).is_null()


func test_the_hook_roamer_move_chooses_where_it_goes() -> void:
	var asked: Array = []
	_world.hooks.add(
		WgRoaming.MOVE_HOOK,
		&"wildgrass_roaming",
		func(map: StringName, roamer: WgRoamer, here: StringName) -> StringName:
			asked.append([map, roamer.pokemon.species, here])
			return &"lake"
	)
	var roamer := _latias([&"route_5"])
	assert_str(roamer.map).is_equal("lake")
	assert_bool(roamer.spotted).is_false()
	assert_array(asked).is_equal([[&"", &"latias", &"route_5"]])


func test_saved_and_loaded_the_first_arrival_moving_none() -> void:
	var roamer := _latias([&"route_5", &"route_20"], 2)
	roamer.map = &"route_5"
	roamer.spotted = true
	roamer.pokemon.hp = 20
	var fainted := _roaming.add(_world.pokemon.make(&"rattata", 9), [&"route_7"])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_world.encounters.state()))
	fainted.pokemon.hp = 0
	saved["roamers"][1]["pokemon"]["hp"] = 0
	_world.encounters.reset()
	assert_array(_roaming.all()).is_empty()
	_world.encounters.restore(saved)
	var loaded := _roaming.all()
	assert_int(loaded.size()).is_equal(2)
	assert_str(loaded[0].pokemon.species).is_equal("latias")
	assert_int(loaded[0].pokemon.hp).is_equal(20)
	assert_object(loaded[0].pokemon.maker).is_same(_world.pokemon)
	assert_int(loaded[0].chance).is_equal(2)
	assert_array(loaded[0].maps).is_equal([&"route_5", &"route_20"])
	assert_str(loaded[0].map).is_equal("route_5")
	assert_bool(loaded[0].spotted).is_true()
	# The loaded game's map: the fainted one gone, the other not moved.
	_arrive(&"route_5")
	assert_int(_roaming.all().size()).is_equal(1)
	assert_str(loaded[0].map).is_equal("route_5")
	# The next arrival moves it.
	_arrive(&"route_5")
	assert_str(loaded[0].map).is_equal("route_20")


func test_a_saved_roamer_without_its_pokemon_is_left_out() -> void:
	_world.encounters.restore(
		{"roamers": [{"maps": ["route_5"]}, {"pokemon": {}, "maps": ["route_5"]}, "nonsense"]}
	)
	assert_array(_roaming.all()).is_empty()
	var made := WgRoamer.from_data({"pokemon": _world.pokemon.make(&"latias", 3).to_data()})
	assert_int(made.chance).is_equal(1)
	assert_str(made.terrain).is_equal("grass")
	assert_bool(made.spotted).is_true()


# The wiki's examples (Make a Pokémon roam), as written there.
func test_the_wiki_s_examples() -> void:
	var latias := _world.pokemon.make(&"latias", 40)
	var roamer := _roaming.add(latias, [&"route_5", &"route_20"])
	assert_str(roamer.terrain).is_equal("grass")
	assert_int(roamer.area).is_equal(0)
	assert_int(roamer.chance).is_equal(1)
	_roaming.fought.connect(_on_roamer_fought)
	_result = &"caught"
	roamer.map = &"route_5"
	await _step(Vector2i.RIGHT)
	assert_bool(_world.story.has(&"latias_caught")).is_true()
	_world.hooks.add(WgRoaming.MOVE_HOOK, &"wildgrass_roaming", _wander)
	var again := _roaming.add(latias, [&"route_7"])
	assert_str(again.map).is_equal("route_7")


func _on_roamer_fought(_roamer: WgRoamer, result: StringName) -> void:
	if result == &"caught":
		_world.story.set_flag(&"latias_caught")


func _wander(_map: StringName, roamer: WgRoamer, _here: StringName) -> StringName:
	return roamer.maps.pick_random()
