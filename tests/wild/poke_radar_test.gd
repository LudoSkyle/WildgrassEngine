extends GdUnitTestSuite

# The Poké Radar used: the answers, the cells that rustle, who is in them,
# the battery and its save. The chain: poke_radar_chain_test.gd.

const Meadow := preload("res://tests/support/radar_world.gd")
const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _meadow: Meadow
var _radar: WgPokeRadar


func before_test() -> void:
	_new_meadow()


func after_test() -> void:
	_meadow.cleanup()


func _new_meadow(cells := {}) -> void:
	if _meadow != null and _meadow.world.root != null and is_instance_valid(_meadow.world.root):
		_meadow.cleanup()
	_meadow = Meadow.new(self, cells)
	_radar = _meadow.radar


## Over `times` uses, the cells that rustled -> how many times.
func _rustled(times: int) -> Dictionary[Vector2i, int]:
	var cells: Dictionary[Vector2i, int] = {}
	for _time in times:
		_radar._rustle(false)
		for patch in _radar.patches:
			cells[patch.cell] = cells.get(patch.cell, 0) + 1
	return cells


func test_used_in_the_grass_one_patch_rustles_in_each_ring_and_the_battery_empties() -> void:
	var told := [0]
	_radar.patches_changed.connect(func() -> void: told[0] += 1)
	assert_int(_radar.charge()).is_equal(50)
	assert_str(_radar.use()).is_equal("used")
	var rings: Array[int] = []
	for patch in _radar.patches:
		var away := (patch.cell - Meadow.CENTRE).abs()
		rings.append(maxi(away.x, away.y))
		assert_int(patch.ring).is_equal(maxi(away.x, away.y))
	assert_array(rings).is_equal([1, 2, 3, 4])
	assert_array([_radar.charge(), _radar.steps_left, told[0]]).is_equal([0, 50, 1])


func test_every_cell_of_the_four_rings_may_rustle_the_player_s_never() -> void:
	# 8, 16, 24 and 32 cells.
	var cells := _rustled(600)
	assert_int(cells.size()).is_equal(80)
	assert_bool(cells.has(Meadow.CENTRE)).is_false()


func test_a_ring_whose_cell_is_not_fit_has_no_patch() -> void:
	# Grass on the player's right only: a patch in half the tries or so.
	var bare := {}
	for x in range(0, 12):
		for y in 25:
			bare[Vector2i(x, y)] = T.GROUND
	_new_meadow(bare)
	var few := 0
	for _time in 100:
		_radar._rustle(false)
		few += 1 if _radar.patches.size() < 4 else 0
		for patch in _radar.patches:
			assert_int(patch.cell.x).is_greater_equal(12)
	assert_int(few).is_greater(80)


func test_nothing_solid_no_one_no_door_and_no_trigger_where_it_rustles() -> void:
	var around: Array[Vector2i] = []
	for x in range(-1, 2):
		for y in range(-1, 2):
			if x != 0 or y != 0:
				around.append(Meadow.CENTRE + Vector2i(x, y))
	_new_meadow({around[1]: T.GROUND})
	# A wall over the grass, which still names its terrain.
	T.layer(_meadow.world.maps.current, _meadow.world.tile_set, {around[0]: T.WALL}, -1)
	assert_str(String(_meadow.world.encounters.terrain_at(around[0])[0])).is_equal("grass")
	_meadow.config({"radar_rates": [28]})
	var entities := _meadow.world.maps.current.entities_node()
	_meadow.world.walker(around[2])
	for thing: Array in [
		[WgInteractable.new(), around[3]],
		[WgTrigger.new(), around[4]],
		[WgDoor.new(), around[5]],
	]:
		var node: Node2D = thing[0]
		node.position = _meadow.world.tiles.center_of(thing[1])
		entities.add_child(node)
	var cells := _rustled(200).keys()
	cells.sort()
	assert_array(cells).is_equal([around[6], around[7]])


func test_past_the_map_s_side_nothing_rustles_on_a_neighbour() -> void:
	var world := _meadow.world
	var beside := WgMap.new()
	beside.size = Vector2i(25, 25)
	beside.position = Vector2(25 * 16, 0)
	var cells := {}
	for x in 25:
		for y in 25:
			cells[Vector2i(x, y)] = T.GRASS
	T.layer(beside, world.tile_set, cells, -1)
	world.maps.host.add_child(beside)
	world.maps.neighbours.append(beside)
	_meadow.player.place_at(Vector2i(23, 12))
	assert_str(String(world.encounters.terrain_at(Vector2i(26, 12))[0])).is_equal("grass")
	for cell: Vector2i in _rustled(200):
		assert_int(cell.x).is_less(25)


func test_the_battery_not_full_it_says_so_and_the_patches_stay() -> void:
	_radar.use()
	var patches := _radar.patches.duplicate()
	assert_str(_radar.use()).is_equal("charging")
	assert_array(_radar.patches).is_equal(patches)


func test_off_the_grass_with_no_table_or_forbidden_nothing_rustles_the_battery_kept() -> void:
	var encounters := _meadow.world.encounters
	encounters.disabled = true
	assert_str(_radar.use()).is_equal("nothing")
	encounters.disabled = false
	encounters.forced = 0
	assert_str(_radar.use()).is_equal("nothing")
	encounters.forced = -1
	_meadow.chained(3)
	_meadow.config({"radar_terrains": ["cave"]})
	assert_str(_radar.use()).is_equal("nothing")
	_meadow.config({})
	_meadow.node.tables.clear()
	assert_str(_radar.use()).is_equal("nothing")
	assert_array([_radar.steps_left, _radar.chain]).is_equal([0, 3])


func test_only_the_terrains_of_the_config_rustle() -> void:
	var ground := {}
	for x in 25:
		for y in 25:
			ground[Vector2i(x, y)] = T.GROUND
	_new_meadow(ground)
	_meadow.table.terrain = WgEncounterTable.GROUND
	assert_str(_radar.use()).is_equal("nothing")
	_meadow.config({"radar_terrains": ["regular_ground"]})
	assert_str(_radar.use()).is_equal("used")


func test_in_the_grass_with_no_patch_the_battery_is_kept_and_the_chain_ends() -> void:
	var bare := {}
	for x in 25:
		for y in 25:
			if Vector2i(x, y) != Meadow.CENTRE:
				bare[Vector2i(x, y)] = T.GROUND
	_new_meadow(bare)
	_meadow.chained(3)
	assert_str(_radar.use()).is_equal("nothing")
	assert_array([_radar.steps_left, _radar.chain]).is_equal([0, 0])


func test_on_a_bike_walked_by_a_script_or_the_map_changing_is_not_the_moment() -> void:
	var world := _meadow.world
	world.maps.is_changing = true
	assert_str(_radar.use()).is_equal("not_now")
	world.maps.is_changing = false
	world.walkers.walk(_meadow.player, [Vector2i.LEFT])
	assert_str(_radar.use()).is_equal("not_now")
	_meadow.player.advance(0.5)
	_meadow.player.advance(0.1)
	world.services.ride._mode = &"bike"
	assert_str(_radar.use()).is_equal("not_now")
	world.services.ride._mode = &""
	assert_str(_radar.use()).is_equal("used")


func test_fifty_steps_of_the_player_fill_the_battery_a_slide_none() -> void:
	_radar.use()
	_meadow.world.walkers.traveller_stepped.emit(false)
	assert_int(_radar.charge()).is_equal(0)
	_meadow.step(Vector2i.LEFT)
	assert_int(_radar.charge()).is_equal(1)
	for _step in 48:
		_meadow.world.walkers.traveller_stepped.emit(true)
	assert_str(_radar.check()).is_equal("charging")
	_meadow.world.walkers.traveller_stepped.emit(true)
	assert_str(_radar.check()).is_equal("used")
	_meadow.world.walkers.traveller_stepped.emit(true)
	assert_int(_radar.charge()).is_equal(50)


func test_the_radar_s_own_tables_join_the_grass_s_each_entry_at_its_weight() -> void:
	_meadow.node.tables.append(Meadow.grass_table(&"radar_only", [[&"pichu", 2.0]], &"poke_radar"))
	var seen := {&"rattata": 0, &"pidgey": 0, &"pichu": 0}
	for _time in 500:
		_radar._rustle(false)
		for patch in _radar.patches:
			seen[patch.pokemon["species"]] += 1
	assert_int(seen[&"pichu"]).is_between(900, 1100)
	assert_int(seen[&"rattata"]).is_between(430, 570)
	# A step never brings it.
	for _time in 100:
		assert_str(String(_meadow.world.encounters.draw(&"grass")["species"])).is_not_equal("pichu")


func test_who_is_in_a_patch_is_drawn_as_it_rustles() -> void:
	_radar.use()
	var patch := _radar.patches[0]
	var expected := patch.pokemon.duplicate()
	_meadow.node.tables.clear()
	_meadow.walk_into()
	for key: String in expected:
		assert_that(_meadow.met[0][key]).is_equal(expected[key])
	assert_array([expected["terrain"], expected["tool"]]).is_equal([&"grass", &"poke_radar"])


func test_a_repel_keeps_none_away_and_keen_eye_scares_none_off() -> void:
	var lead := _meadow.world.party.at(0)
	lead.ability = &"keen_eye"
	_meadow.world.encounters.repel_steps = 100
	for _time in 50:
		_radar._rustle(false)
		assert_int(_radar.patches.size()).is_equal(4)


func test_the_lead_s_synchronize_works_on_a_patch() -> void:
	_meadow.world.party.at(0).ability = &"synchronize"
	var with_nature := 0
	for _time in 100:
		_radar._rustle(false)
		for patch in _radar.patches:
			with_nature += 1 if patch.pokemon.has("nature") else 0
	assert_int(with_nature).is_between(150, 250)


func test_one_comes_out_of_a_horde_s_table_two_with_a_trainer_beside() -> void:
	_meadow.table.count = 5
	_radar._rustle(false)
	assert_bool(_radar.patches[0].pokemon.has("others")).is_false()
	_meadow.world.encounters.allied = func() -> Array[StringName]: return [&"cheryl"]
	_radar._rustle(false)
	assert_int((_radar.patches[0].pokemon["others"] as Array).size()).is_equal(1)


func test_a_full_battery_writes_no_part_one_emptied_is_kept() -> void:
	assert_that(_radar.saved_state()).is_null()
	_radar.use()
	_meadow.world.walkers.traveller_stepped.emit(true)
	var written: Dictionary = JSON.parse_string(JSON.stringify(_radar.saved_state()))
	_radar.reset()
	assert_int(_radar.charge()).is_equal(50)
	_radar.restore(written)
	assert_int(_radar.charge()).is_equal(1)
	for broken: Variant in ["x", null, [], -4]:
		_radar.restore({"steps_left": broken})
		assert_int(_radar.charge()).is_equal(50)
	_radar.restore({"steps_left": 900})
	assert_int(_radar.charge()).is_equal(0)


func test_a_game_loaded_or_begun_has_its_own_battery_no_chain_and_no_patch() -> void:
	await _meadow.to_a_map_with_a_file()
	var save := _meadow.world.save
	# Written with a full battery: no part.
	save.write(1)
	_radar.use()
	save.write(2)
	for slot: int in [1, 2]:
		_radar.reset()
		_radar.use()
		_meadow.world.walkers.traveller_stepped.emit(true)
		_meadow.chained(5)
		assert_bool(await save.load_game(slot)).is_true()
		assert_array([_radar.charge(), _radar.chain, _radar.patches.size()]).is_equal(
			[50 if slot == 1 else 0, 0, 0]
		)
	_radar.steps_left = 0
	_radar.use()
	_meadow.chained(5)
	save.reset()
	assert_array([_radar.charge(), _radar.chain, _radar.patches.size()]).is_equal([50, 0, 0])


func test_a_game_without_it_draws_as_before() -> void:
	# The same steps' draws, whether the Radar was used or not.
	var encounters := _meadow.world.encounters
	encounters.seed(3)
	var plain: Array[Dictionary] = []
	for _time in 20:
		plain.append(encounters.draw(&"grass"))
	encounters.seed(3)
	_radar.use()
	for each in plain:
		assert_dict(encounters.draw(&"grass")).is_equal(each)
