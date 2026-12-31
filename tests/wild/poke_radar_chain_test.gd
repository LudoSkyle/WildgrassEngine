extends GdUnitTestSuite

# The Poké Radar's chain: a patch walked into, the patches after its battle,
# what keeps it, how likely, what shines, what ends it.

const Meadow := preload("res://tests/support/radar_world.gd")
const Generation := preload("res://tests/support/generation.gd")

var _meadow: Meadow
var _radar: WgPokeRadar


func before_test() -> void:
	_meadow = Meadow.new(self)
	_radar = _meadow.radar


func after_test() -> void:
	_meadow.cleanup()


## Only one species lives there: a chain goes on for sure.
func _alone() -> void:
	_meadow.table.pokemon.resize(1)


## Over `times` uses in a chain of `count` Pichu, who does not live there:
## by ring, the patches that keep it.
func _kept(times: int, after_catch := false) -> Array[int]:
	var kept: Array[int] = [0, 0, 0, 0]
	for _time in times:
		_radar._rustle(after_catch)
		for patch in _radar.patches:
			kept[patch.ring - 1] += 1 if patch.pokemon["species"] == &"pichu" else 0
	return kept


func test_a_patch_walked_into_brings_its_pokemon_out_and_the_others_go_still() -> void:
	_radar.use()
	var species: StringName = _radar.patches[1].pokemon["species"]
	_meadow.result = &"fled"
	# No table's countdown: the patch alone.
	_meadow.node.steps = 0
	_meadow.walk_into(1)
	assert_int(_meadow.met.size()).is_equal(1)
	assert_str(String(_meadow.met[0]["species"])).is_equal(String(species))
	assert_array(_radar.patches).is_empty()


func test_a_patch_comes_before_a_roaming_pokemon_and_the_countdowns() -> void:
	var encounters := _meadow.world.encounters
	var pichu := _meadow.world.pokemon.make(&"pichu", 30)
	encounters.roaming.add(pichu, [_meadow.world.maps.current_id])
	encounters.forced = 1
	_radar.use()
	_meadow.node.steps = 40
	var left := encounters.countdown(&"grass")
	var patch := _radar.patches[0]
	_meadow.player.place_at(patch.cell)
	var found := encounters.roll(_meadow.player)
	assert_bool(is_same(found, patch.pokemon)).is_true()
	assert_int(encounters.countdown(&"grass")).is_equal(left)


func test_a_step_forbidden_or_not_counted_leaves_the_patch() -> void:
	var encounters := _meadow.world.encounters
	_radar.use()
	_meadow.player.place_at(_radar.patches[0].cell)
	assert_dict(encounters.roll(_meadow.player, false)).is_empty()
	encounters.disabled = true
	assert_dict(encounters.roll(_meadow.player)).is_empty()
	encounters.disabled = false
	assert_int(_radar.patches.size()).is_equal(4)


func test_someone_come_onto_a_patch_since_leaves_it_rustling() -> void:
	_radar.use()
	var patch := _radar.patches[0]
	var walker := _meadow.world.walker(patch.cell)
	assert_object(_radar.patch_at(patch.cell)).is_same(patch)
	assert_bool(_meadow.met.is_empty()).is_true()
	# In the way, the player cannot walk in; once gone, it can.
	assert_object(_meadow.world.walkers.at(patch.cell)).is_same(walker)
	walker.free()
	_meadow.walk_into()
	assert_int(_radar.chain).is_equal(1)


func test_won_or_caught_the_chain_grows_and_the_grass_rustles_again_the_battery_as_it_was() -> void:
	_alone()
	var counts: Array[int] = []
	_radar.chain_changed.connect(func(count: int) -> void: counts.append(count))
	_radar.use()
	for result: StringName in [&"won", &"caught", &"won"]:
		_meadow.result = result
		_meadow.walk_into()
		assert_bool(_radar.patches.is_empty()).is_false()
		_meadow.player.place_at(Meadow.CENTRE)
	assert_array(counts).is_equal([1, 2, 3])
	assert_str(String(_radar.species)).is_equal("rattata")
	# The three steps into them, no more.
	assert_int(_radar.charge()).is_equal(3)


func test_any_other_result_ends_it() -> void:
	for result: Variant in [&"fled", &"foe_fled", &"blown_away", &"lost", &"", null]:
		_radar.steps_left = 0
		_radar.use()
		_meadow.chained(4, _radar.patches[0].pokemon["species"])
		_meadow.result = result
		_meadow.walk_into()
		assert_array([_radar.chain, _radar.patches.size()]).is_equal([0, 0])
		_meadow.player.place_at(Meadow.CENTRE)


func test_won_with_no_patch_to_rustle_after_it_the_chain_ends() -> void:
	_alone()
	_radar.use()
	_meadow.chained(4, &"rattata")
	_meadow.config({"radar_rates": []})
	_meadow.walk_into()
	assert_array([_meadow.met.size(), _radar.chain, _radar.species]).is_equal([1, 0, &""])


func test_another_species_ends_it_another_form_does_not() -> void:
	_radar.use()
	_meadow.chained(4, &"pichu")
	_meadow.walk_into()
	assert_array([_radar.chain, _radar.patches.size()]).is_equal([0, 0])
	_meadow.player.place_at(Meadow.CENTRE)
	_radar.steps_left = 0
	_radar.use()
	_meadow.chained(4, _radar.patches[0].pokemon["species"])
	_radar.patches[0].pokemon["form"] = 2
	_meadow.walk_into()
	assert_array([_radar.chain, _radar.form]).is_equal([5, 2])


func test_a_battle_out_of_the_patches_ends_it_the_same_species_too() -> void:
	_radar.use()
	_meadow.chained(4, &"rattata")
	var encounters := _meadow.world.encounters
	_meadow.table.pokemon.resize(1)
	await encounters.meet(encounters.draw(&"grass"))
	assert_array([_radar.chain, _radar.patches.size()]).is_equal([0, 0])


func test_a_bike_surfing_a_map_change_and_the_title_end_it() -> void:
	var world := _meadow.world
	for ending: Callable in [
		func() -> void: world.services.ride.changed.emit(&"bike"),
		func() -> void: world.services.ride.changed.emit(&"surf"),
		func() -> void: world.maps.map_changed.emit(world.maps.current),
		func() -> void: world.maps.cleared.emit(),
	]:
		_radar.steps_left = 0
		_radar.use()
		_meadow.chained(4)
		world.services.ride.changed.emit(&"")
		assert_int(_radar.chain).is_equal(4)
		ending.call()
		assert_array([_radar.chain, _radar.patches.size()]).is_equal([0, 0])


func test_a_map_changed_during_the_battle_leaves_no_patch_after_it() -> void:
	var world := _meadow.world
	# Not `world`, which would hold itself.
	var maps: WeakRef = weakref(world.maps)
	world.encounters.start = func(_pokemon: Dictionary) -> StringName:
		var held: WgMapsService = maps.get_ref()
		held.map_changed.emit(held.current)
		return &"won"
	_radar.use()
	_meadow.walk_into()
	assert_array([_radar.chain, _radar.patches.size()]).is_equal([0, 0])


func test_every_patch_left_out_of_reach_ends_it_put_there_or_walking() -> void:
	_radar.use()
	_meadow.chained(4)
	for patch in _radar.patches:
		patch.cell = Vector2i(12, 12)
	# Ten columns and seven rows away: still there; one more: left behind.
	for near: Vector2i in [Vector2i(22, 19), Vector2i(2, 5)]:
		_meadow.player.place_at(near)
		assert_int(_radar.chain).is_equal(4)
	_meadow.step(Vector2i.LEFT)
	assert_array([_radar.chain, _radar.patches.size()]).is_equal([0, 0])
	_meadow.player.place_at(Meadow.CENTRE)
	_radar.steps_left = 0
	_radar.use()
	_meadow.chained(4)
	_meadow.player.place_at(Vector2i(12, 24))
	assert_int(_radar.chain).is_equal(0)


func test_one_patch_in_reach_keeps_them_all_another_walker_far_away_too() -> void:
	_radar.use()
	_radar.patches[0].cell = Vector2i(24, 24)
	_meadow.world.walker(Vector2i(0, 0)).place_at(Vector2i(24, 0))
	_meadow.player.place_at(Meadow.CENTRE + Vector2i.LEFT)
	assert_int(_radar.patches.size()).is_equal(4)


func test_a_patch_farther_away_keeps_the_chain_more_often_ten_in_a_hundred_more_after_a_catch(
) -> void:
	_meadow.chained(3)
	var expected: Array[int] = [28, 48, 68, 88]
	var kept := _kept(3000)
	var caught := _kept(3000, true)
	for at in 4:
		assert_float(kept[at] / 30.0).is_equal_approx(expected[at], 3.0)
		assert_float(caught[at] / 30.0).is_equal_approx(expected[at] + 10, 3.0)


func test_a_catch_helps_the_patches_after_it_until_the_radar_is_used_again() -> void:
	_meadow.config({"radar_rates": [0, 0, 0, 0], "radar_catch_bonus": 100, "radar_steps": 0})
	_radar.use()
	_meadow.chained(4, _radar.patches[0].pokemon["species"])
	_meadow.result = &"caught"
	_meadow.table.pokemon.assign([{"species": &"pichu", "min_level": 3}])
	_meadow.walk_into()
	assert_int(_radar.chain).is_equal(5)
	for patch in _radar.patches:
		assert_str(String(patch.pokemon["species"])).is_equal(String(_radar.species))
	_radar.use()
	assert_int(_radar.chain).is_equal(5)
	for patch in _radar.patches:
		assert_str(String(patch.pokemon["species"])).is_equal("pichu")


func test_without_a_chain_no_patch_is_kept_nor_shines() -> void:
	_meadow.config({"radar_shiny_from": 1, "radar_shiny_step": 0})
	assert_array(_kept(50)).is_equal([0, 0, 0, 0])
	(
		assert_bool(_radar.patches.any(func(patch: WgPokeRadar.Patch) -> bool: return patch.shiny))
		. is_false()
	)


func test_the_chance_to_shine_grows_to_a_chain_of_forty() -> void:
	var one_in := [0, 1, 20, 39, 40, 41, 400].map(
		func(count: int) -> int:
			var chance := _radar.shiny_chance(count)
			return roundi(1.0 / chance) if chance > 0.0 else 0
	)
	assert_array(one_in).is_equal([0, 7282, 4096, 400, 200, 200, 200])


func test_only_a_patch_that_keeps_the_chain_shines_at_its_chance() -> void:
	# One in 10 at a chain of 40.
	_meadow.config({"radar_shiny_from": 8010})
	_meadow.chained(40)
	var keeping := 0
	var shining := 0
	for _time in 1500:
		_radar._rustle(false)
		for patch in _radar.patches:
			var keeps: bool = patch.pokemon["species"] == &"pichu"
			keeping += 1 if keeps else 0
			shining += 1 if patch.shiny else 0
			assert_bool(patch.shiny and not keeps).is_false()
			assert_bool(patch.pokemon.get("shiny", false)).is_equal(patch.shiny)
	assert_float(100.0 * shining / keeping).is_equal_approx(10.0, 1.6)


func test_an_entry_never_shiny_does_not_shine_one_given_shiny_does() -> void:
	_meadow.config(
		{"radar_shiny_from": 1, "radar_shiny_step": 0, "radar_rates": [100, 100, 100, 100]}
	)
	_meadow.chained(1, &"rattata")
	_meadow.table.pokemon[0]["shiny_rate"] = -1
	_radar._rustle(false)
	assert_bool(_radar.patches[0].shiny).is_false()
	_meadow.table.pokemon[0]["shiny_rate"] = 0
	_radar._rustle(false)
	assert_bool(_radar.patches[0].shiny).is_true()
	_radar.stop()
	_meadow.table.pokemon.resize(1)
	_meadow.table.pokemon[0]["setup"] = {"shiny": true}
	_radar._rustle(false)
	assert_bool(_radar.patches[0].shiny).is_true()


func test_a_shining_patch_s_pokemon_is_shiny_its_other_draws_unchanged() -> void:
	var world := _meadow.world
	var made: Array[WgPokemon] = []
	for shiny: bool in [false, true]:
		world.pokemon.random.seed = 11
		var found := {"species": &"rattata", "level": 5, "shiny_rate": 4096}
		if shiny:
			found["shiny"] = true
		made.append(world.battles._wild_pokemon(found))
	assert_array([made[0].is_shiny(), made[1].is_shiny()]).is_equal([false, true])
	assert_dict(made[1].ivs).is_equal(made[0].ivs)
	assert_array([made[1].nature, made[1].ability, made[1].gender]).is_equal(
		[made[0].nature, made[0].ability, made[0].gender]
	)


func test_a_shiny_one_beaten_or_caught_keeps_the_chain() -> void:
	for result: StringName in [&"won", &"caught"]:
		_radar.steps_left = 0
		_radar.use()
		_radar.patches[0].pokemon["shiny"] = true
		_meadow.chained(4, _radar.patches[0].pokemon["species"])
		_meadow.result = result
		_meadow.walk_into()
		assert_int(_radar.chain).is_equal(5)
		_meadow.player.place_at(Meadow.CENTRE)


func test_the_chain_goes_on_with_its_species_gone_from_the_tables() -> void:
	_meadow.config({"radar_rates": [100]})
	_radar.use()
	_meadow.walk_into()
	var last := _meadow.met[0]
	_meadow.table.pokemon.assign([{"species": &"pichu", "min_level": 50}])
	_radar._rustle(false)
	var pokemon := _radar.patches[0].pokemon
	assert_array([pokemon["species"], pokemon["level"]]).is_equal([last["species"], last["level"]])


func test_a_hook_that_changes_the_species_decides_the_chain_the_patch_still_shiny() -> void:
	_radar.use()
	_meadow.chained(4, &"pichu")
	_radar.patches[0].pokemon["shiny"] = true
	var swap := func(found: Dictionary) -> Dictionary:
		return {"species": &"pichu", "level": 8, "tool": found["tool"]}
	_meadow.world.hooks.add(&"wild_encounter", &"test", swap)
	_meadow.walk_into()
	assert_int(_radar.chain).is_equal(5)
	assert_bool(_meadow.met[0].get("shiny", false)).is_true()


func test_a_hook_may_say_a_shining_one_is_not_shiny() -> void:
	_radar.use()
	_radar.patches[0].pokemon["shiny"] = true
	var dull := func(found: Dictionary) -> Dictionary:
		found["shiny"] = false
		return found
	_meadow.world.hooks.add(&"wild_encounter", &"test", dull)
	_meadow.walk_into()
	assert_bool(_meadow.met[0]["shiny"]).is_false()


func test_a_hook_that_cancels_it_leaves_the_chain_and_no_patch() -> void:
	_radar.use()
	_meadow.chained(4)
	_meadow.world.hooks.add(
		&"wild_encounter", &"test", func(_found: Dictionary) -> Dictionary: return {}
	)
	_meadow.walk_into()
	assert_array([_meadow.met.size(), _radar.chain, _radar.patches.size()]).is_equal([0, 4, 0])


func test_the_generations_give_their_chances() -> void:
	var fourth := [28.0, 48.0, 68.0, 88.0]
	var sixth := [23.0, 43.0, 63.0, 83.0]
	var eighth := [53.0, 63.0, 73.0, 83.0]
	for row: Array in [
		[4, fourth, 200], [5, fourth, 200], [6, sixth, 100], [7, sixth, 100], [8, eighth, 100]
	]:
		Generation.follow(_meadow.world, row[0])
		var rates := _meadow.world.encounters.config().radar_rates
		assert_array(rates).is_equal(row[1])
		assert_int(roundi(1.0 / _radar.shiny_chance(40))).is_equal(row[2])


func test_numbers_that_make_no_chance_are_told_and_put_back() -> void:
	_meadow.config({"radar_steps": -1, "radar_shiny_from": 100})
	var rules := _meadow.world.encounters.config()
	assert_array([rules.radar_steps, rules.radar_shiny_from, rules.radar_chain_max]).is_equal(
		[50, 8200, 40]
	)


func test_a_whole_outing_a_chain_broken_recharged_saved_and_loaded() -> void:
	_alone()
	await _meadow.to_a_map_with_a_file()
	_radar.use()
	for _battle in 5:
		_meadow.walk_into()
		_meadow.player.place_at(Meadow.CENTRE)
	assert_int(_radar.chain).is_equal(5)
	_meadow.result = &"fled"
	_meadow.walk_into()
	assert_int(_radar.chain).is_equal(0)
	_meadow.player.place_at(Meadow.CENTRE)
	assert_str(_radar.use()).is_equal("charging")
	_meadow.world.save.write(1)
	var charge := _radar.charge()
	assert_int(charge).is_equal(6)
	_radar.steps_left = 0
	assert_bool(await _meadow.world.save.load_game(1)).is_true()
	assert_int(_radar.charge()).is_equal(charge)
	for _step in 44:
		_meadow.world.walkers.traveller_stepped.emit(true)
	assert_str(_radar.use()).is_equal("used")
