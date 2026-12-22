extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const WaitingTrigger := preload("res://tests/support/waiting_trigger.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _player: WgWalker
var _node: WgEncounters
var _met: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_met = []
	var rattata := WgSpecies.new()
	rattata.id = &"rattata"
	rattata.name = "Rattata"
	var form := WgSpeciesForm.new()
	form.female_rate = -1.0
	rattata.forms.append(form)
	_world.species.register(rattata)
	var cells := {}
	for x in range(2, 10):
		cells[Vector2i(x, 5)] = T.GRASS
	cells[Vector2i(5, 4)] = T.NORTH_GRASS
	cells[Vector2i(8, 6)] = T.LEDGE
	cells[Vector2i(2, 7)] = T.GROUND
	for x in range(3, 6):
		cells[Vector2i(x, 7)] = T.ICE
	_world.map(cells, Vector2i(12, 12))
	_player = _world.walker(Vector2i(1, 5), WgPlayerInput.new())
	_world.maps.traveller = _player
	_node = WgEncounters.new()
	# One step on average: every step.
	_node.steps = 1
	var table := WgEncounterTable.new()
	table.id = &"route"
	table.pokemon.assign([{"species": &"rattata", "min_level": 3}])
	_node.tables.append(table)
	_world.maps.current.add_child(_node)
	_world.encounters.encountered.connect(
		func(pokemon: Dictionary) -> void:
			_met.append("%s %d" % [pokemon["species"], pokemon["level"]])
	)
	# A Pokémon able to fight: none comes out without one.
	_world.party.add(_world.pokemon.make(&"rattata", 5))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _step(direction: Vector2i, run := false) -> void:
	_player.step(direction, run)
	_player.advance(0.5)


func _close_box() -> void:
	if _world.dialogue.box != null:
		_world.dialogue.box.set_process(false)
		_world.dialogue.box.advance(10.0)
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	_world.screens.handle_input(event)


func test_a_step_in_grass_brings_one_out_says_so_and_holds_the_player() -> void:
	_step(Vector2i.RIGHT)
	assert_array(_met).is_equal(["rattata 3"])
	assert_int(_world.encounters.count).is_equal(1)
	assert_that(_world.encounters.last).is_equal(
		{
			"species": &"rattata",
			"form": 0,
			"level": 3,
			"shiny_rate": 4096,
			"gender": WgPokemon.Gender.NONE,
			"table": &"route",
			"terrain": &"grass",
			"tool": &""
		}
	)
	assert_bool(_world.pokedex.is_seen(&"rattata")).is_true()
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	assert_str(_world.dialogue.box.shown_text()).is_equal("A wild Rattata appeared!")
	assert_bool(_world.walkers.is_busy(_player)).is_true()
	Input.action_press("ui_right")
	_player.advance(0.5)
	Input.action_release("ui_right")
	assert_that(_player.cell).is_equal(Vector2i(2, 5))
	_close_box()
	await get_tree().process_frame
	assert_bool(_world.walkers.is_busy(_player)).is_false()


func test_a_double_comes_out_whole_its_second_unseen_until_a_battle_shows_it() -> void:
	var pidgey := WgSpecies.new()
	pidgey.id = &"pidgey"
	var form := WgSpeciesForm.new()
	form.female_rate = -1.0
	pidgey.forms.append(form)
	_world.species.register(pidgey)
	var table: WgEncounterTable = _node.tables[0]
	table.count = 2
	table.pokemon.assign(
		[{"species": &"pidgey", "min_level": 3}, {"species": &"rattata", "min_level": 4}]
	)
	var started: Array[Dictionary] = []
	_world.encounters.start = func(pokemon: Dictionary) -> void: started.append(pokemon)
	# A seed that brings a Rattata first and a Pidgey second.
	for seed_value in 50:
		_world.pokedex.reset()
		_world.encounters.seed(seed_value)
		var drawn := _world.encounters.draw(&"grass")
		if drawn["species"] == &"rattata" and drawn["others"][0]["species"] == &"pidgey":
			_world.encounters.seed(seed_value)
			break
	_step(Vector2i.RIGHT)
	assert_int(started.size()).is_equal(1)
	assert_that(started[0]["others"]).is_equal(
		[
			{
				"species": &"pidgey",
				"form": 0,
				"level": 3,
				"shiny_rate": 4096,
				"gender": WgPokemon.Gender.NONE,
				"table": &"route"
			}
		]
	)
	assert_that(_world.encounters.last).is_equal(started[0])
	assert_array([_world.pokedex.is_seen(&"rattata"), _world.pokedex.is_seen(&"pidgey")]).is_equal(
		[true, false]
	)


func test_off_the_grass_turning_or_another_walker_bring_no_one() -> void:
	_player.place_at(Vector2i(1, 7))
	_step(Vector2i.RIGHT)
	_player.place_at(Vector2i(3, 5))
	_player.turn(Vector2i.UP)
	_player.advance(0.3)
	var other := _world.walker(Vector2i(6, 6))
	other.step(Vector2i.UP)
	other.advance(0.5)
	_world.encounters.forced = 1
	_world.walkers.encounter_at(other)
	assert_array(_met).is_empty()


func test_forced_always_or_never_and_a_jump_counts_no_step() -> void:
	_node.steps = 0
	_step(Vector2i.RIGHT)
	assert_array(_met).is_empty()
	_world.encounters.forced = 1
	_step(Vector2i.RIGHT)
	assert_array(_met).is_equal(["rattata 3"])
	_close_box()
	await get_tree().process_frame
	_node.steps = 1
	_world.encounters.redraw()
	_world.encounters.forced = 0
	_step(Vector2i.RIGHT)
	assert_int(_met.size()).is_equal(1)
	# A jump, a slide: no step counted, none out.
	_world.encounters.forced = -1
	_world.walkers.encounter_at(_player, false)
	assert_int(_met.size()).is_equal(1)
	_node.steps = 30
	# A drawn count above 1: the steps after count down without reaching 0.
	_world.encounters.seed(7)
	_world.encounters.redraw()
	var left := _world.encounters.countdown(&"grass")
	assert_int(left).is_greater(1)
	_player.place_at(Vector2i(8, 5))
	_step(Vector2i.DOWN)
	assert_array([_player.cell, _world.encounters.countdown(&"grass")]).is_equal(
		[Vector2i(8, 7), left]
	)
	_step(Vector2i.RIGHT)
	assert_int(_world.encounters.countdown(&"grass")).is_equal(left - 1)


func test_a_step_a_script_makes_the_player_take_counts_nothing_and_brings_no_one() -> void:
	_node.steps = 30
	_world.encounters.redraw()
	var left := _world.encounters.countdown(&"grass")
	_world.encounters.forced = 1
	_world.walkers.walk(_player, [Vector2i.RIGHT])
	_player.advance(0.5)
	assert_array([_player.cell, _met, _world.encounters.countdown(&"grass")]).is_equal(
		[Vector2i(2, 5), [], left]
	)
	# Its own step after: one comes out.
	await get_tree().process_frame
	_step(Vector2i.RIGHT)
	assert_array(_met).is_equal(["rattata 3"])


func test_none_comes_out_while_the_map_changes() -> void:
	_node.steps = 30
	_world.encounters.redraw()
	var left := _world.encounters.countdown(&"grass")
	_player.place_at(Vector2i(3, 5))
	_world.encounters.forced = 1
	_world.maps.is_changing = true
	_world.walkers.encounter_at(_player)
	assert_array([_met, _world.encounters.countdown(&"grass")]).is_equal([[], left])
	_world.maps.is_changing = false
	_world.walkers.encounter_at(_player)
	assert_array(_met).is_equal(["rattata 3"])


func test_a_slide_on_ice_counts_no_step() -> void:
	_node.steps = 30
	# A drawn count above 1: the step after the slide does not reach 0.
	_world.encounters.seed(7)
	_world.encounters.redraw()
	var left := _world.encounters.countdown(&"grass")
	assert_int(left).is_greater(1)
	_player.place_at(Vector2i(2, 7))
	_player.step(Vector2i.RIGHT)
	_player.advance(3.0)
	assert_array([_player.cell, _world.encounters.countdown(&"grass")]).is_equal(
		[Vector2i(6, 7), left]
	)
	_step(Vector2i.RIGHT)
	assert_int(_world.encounters.countdown(&"grass")).is_equal(left - 1)


func test_the_countdown_is_drawn_as_the_reference_s_and_counts_every_step_down() -> void:
	_node.steps = 30
	_world.encounters.start = func(_pokemon: Dictionary) -> void: pass
	var drawn: Array[int] = []
	for seed_value in 400:
		_world.encounters.seed(seed_value)
		_world.encounters.redraw()
		drawn.append(_world.encounters.countdown(&"grass"))
	# 1 to 59, most often near 30.
	(
		assert_array(
			[
				drawn.min() >= 1,
				drawn.max() <= 59,
				drawn.filter(func(n: int) -> bool: return n >= 20 and n <= 40).size() > 200
			]
		)
		. is_equal([true, true, true])
	)
	assert_int(_world.encounters.countdown(&"water")).is_equal(-1)
	# Off the grass, it counts down too; on the grass at zero, one comes out.
	_world.encounters.seed(7)
	_world.encounters.redraw()
	var left := _world.encounters.countdown(&"grass")
	_player.place_at(Vector2i(1, 7))
	for _step_off in left - 1:
		_player.place_at(Vector2i(1, 7))
		_step(Vector2i.RIGHT)
	assert_int(_world.encounters.countdown(&"grass")).is_equal(1)
	_player.place_at(Vector2i(1, 5))
	_step(Vector2i.RIGHT)
	assert_array(_met).is_equal(["rattata 3"])
	# Drawn again after an encounter.
	assert_int(_world.encounters.countdown(&"grass")).is_between(1, 59)


func test_its_chance_lost_off_the_grass_and_drawn_again() -> void:
	_node.steps = 30
	_world.encounters.seed(11)
	_world.encounters.redraw()
	var left := _world.encounters.countdown(&"grass")
	for _step_off in left:
		_player.place_at(Vector2i(1, 7))
		_step(Vector2i.RIGHT)
	assert_array(_met).is_empty()
	assert_int(_world.encounters.countdown(&"grass")).is_between(1, 59)
	# A new map: drawn again.
	_world.maps.map_changed.emit(_world.maps.current)
	_world.encounters.seed(12)
	var fresh := _world.encounters.countdown(&"grass")
	_world.encounters.seed(12)
	_world.encounters.redraw()
	assert_int(_world.encounters.countdown(&"grass")).is_equal(fresh)


func test_tables_of_one_terrain_share_the_first_s_steps_else_the_map_s() -> void:
	_node.steps = 0
	var second := WgEncounterTable.new()
	second.id = &"second"
	second.steps = 1
	second.pokemon.assign([{"species": &"rattata", "min_level": 7}])
	_node.tables.append(second)
	# The first gives none: the map's, 0, none out.
	_step(Vector2i.RIGHT)
	assert_array(_met).is_empty()
	_node.tables[0].steps = 1
	_world.encounters.redraw()
	_world.encounters.seed(1)
	_step(Vector2i.RIGHT)
	assert_int(_met.size()).is_equal(1)
	assert_array(["rattata 3", "rattata 7"]).contains([_met[0]])


func test_a_trigger_or_a_screen_comes_first() -> void:
	var trigger := WaitingTrigger.new()
	trigger.position = _world.tiles.center_of(Vector2i(2, 5))
	_world.maps.current.entities_node().add_child(trigger)
	_step(Vector2i.RIGHT)
	assert_int(trigger.runs).is_equal(1)
	assert_array(_met).is_empty()
	trigger.release.emit()
	_world.screens.register(&"bag", "res://addons/wildgrass/bag/bag_screen.tscn")
	_world.screens.open(&"bag")
	_world.encounters.forced = 1
	_world.walkers.encounter_at(_player)
	assert_array(_met).is_empty()


func test_the_hook_may_change_or_cancel_and_start_may_be_replaced() -> void:
	var started: Array[String] = []
	_world.encounters.start = func(pokemon: Dictionary) -> void:
		started.append("battle %d" % pokemon["level"])
	_world.hooks.add(
		&"wild_encounter",
		&"test",
		func(pokemon: Dictionary) -> Dictionary:
			pokemon["level"] = 50
			return pokemon
	)
	_step(Vector2i.RIGHT)
	assert_array(started).is_equal(["battle 50"])
	await get_tree().process_frame
	_world.hooks.add(
		&"wild_encounter", &"repel", func(_pokemon: Dictionary) -> Dictionary: return {}, 10
	)
	_step(Vector2i.RIGHT)
	assert_array(started).is_equal(["battle 50"])
	assert_int(_world.encounters.count).is_equal(1)


func test_none_comes_out_while_the_party_has_none_able_to_fight() -> void:
	var started: Array[String] = []
	_world.encounters.start = func(pokemon: Dictionary) -> void:
		started.append(str(pokemon["species"]))
	_world.party.at(0).hp = 0
	_step(Vector2i.RIGHT)
	assert_array(started).is_empty()
	assert_int(_world.encounters.count).is_equal(0)
	_world.party.at(0).hp = 1
	_step(Vector2i.RIGHT)
	assert_array(started).is_equal(["rattata"])


func test_the_area_of_the_tile_chooses_its_tables() -> void:
	_player.place_at(Vector2i(5, 3))
	_step(Vector2i.DOWN)
	assert_array(_met).is_empty()
	var north := WgEncounterTable.new()
	north.area = 1
	north.pokemon.assign([{"species": &"rattata", "min_level": 9}])
	_node.tables.append(north)
	_player.place_at(Vector2i(5, 3))
	_step(Vector2i.DOWN)
	assert_array(_met).is_equal(["rattata 9"])


func test_a_countdown_reaching_zero_elsewhere_brings_no_one_here_and_each_is_drawn_again_after_one(
) -> void:
	_node.steps = 1000
	var north := WgEncounterTable.new()
	north.id = &"north"
	north.area = 1
	north.steps = 1
	north.pokemon.assign([{"species": &"rattata", "min_level": 9}])
	_node.tables.append(north)
	# A rod's table has no countdown.
	var rod := WgEncounterTable.new()
	rod.id = &"rod"
	rod.terrain = &"water"
	rod.tool = &"old_rod"
	_node.tables.append(rod)
	_world.encounters.seed(5)
	_world.encounters.redraw()
	assert_int(_world.encounters.countdown(&"water")).is_equal(-1)
	# The north grass's at zero, the player in the other grass: none.
	_step(Vector2i.RIGHT)
	assert_array(_met).is_empty()
	# One out on the north grass: every countdown drawn again.
	var grass := _world.encounters.countdown(&"grass")
	_player.place_at(Vector2i(5, 3))
	_step(Vector2i.DOWN)
	assert_array(_met).is_equal(["rattata 9"])
	assert_int(_world.encounters.countdown(&"grass")).is_not_equal(grass - 1)


func test_a_regular_ground_table_brings_one_out_where_no_tile_names_a_terrain() -> void:
	_node.tables[0].terrain = WgEncounterTable.GROUND
	_world.encounters.start = func(_pokemon: Dictionary) -> void: pass
	# Into the grass: not its terrain.
	_step(Vector2i.RIGHT)
	assert_array(_met).is_empty()
	# Off the grass, on a tile naming none, then where no tile is.
	_player.place_at(Vector2i(1, 7))
	_step(Vector2i.RIGHT)
	assert_array(_met).is_equal(["rattata 3"])
	_player.place_at(Vector2i(1, 9))
	_step(Vector2i.RIGHT)
	assert_array(_met).is_equal(["rattata 3", "rattata 3"])
	assert_int(_world.encounters.countdown(WgEncounterTable.GROUND)).is_between(1, 1)
	assert_str(_world.encounters.last["terrain"]).is_equal("regular_ground")


func test_two_of_the_party_swapped_draw_the_countdowns_again_the_new_lead_counting() -> void:
	_node.steps = 30
	var stench := _world.pokemon.make(&"rattata", 5)
	stench.ability = &"stench"
	_world.party.add(stench)
	_world.encounters.seed(7)
	_world.encounters.redraw()
	var plain := _world.encounters.countdown(&"grass")
	# One more, or the same in the same order: not drawn again.
	_world.encounters.seed(8)
	_world.party.add(_world.pokemon.make(&"rattata", 5))
	_world.party.changed.emit()
	assert_int(_world.encounters.countdown(&"grass")).is_equal(plain)
	# Swapped: drawn again, Stench's twice as long.
	_world.encounters.seed(7)
	_world.party.swap(0, 1)
	assert_int(_world.encounters.countdown(&"grass")).is_equal(plain * 2)


func test_forbidden_none_comes_out_the_countdowns_still_the_repel_counting_drawn_again_once_allowed(
) -> void:
	var encounters := _world.encounters
	_node.steps = 30
	# What seed 8 draws, to see the countdowns drawn again.
	encounters.seed(8)
	encounters.redraw()
	var anew := encounters.countdown(&"grass")
	encounters.seed(7)
	encounters.redraw()
	var left := encounters.countdown(&"grass")
	assert_int(left).is_not_equal(anew)
	encounters.repel_steps = 5
	encounters.disabled = true
	encounters.forced = 1
	_step(Vector2i.RIGHT)
	_step(Vector2i.RIGHT)
	assert_array(_met).is_empty()
	assert_int(encounters.repel_steps).is_equal(3)
	# No Repel: still none, not even forced.
	encounters.repel_steps = 0
	_step(Vector2i.RIGHT)
	assert_array(_met).is_empty()
	encounters.forced = -1
	_node.steps = 1
	_step(Vector2i.RIGHT)
	assert_array(_met).is_empty()
	# Allowed again: drawn again, not where they stood.
	_node.steps = 30
	encounters.seed(8)
	encounters.disabled = false
	assert_int(encounters.countdown(&"grass")).is_equal(anew)
	_step(Vector2i.RIGHT)
	assert_int(encounters.countdown(&"grass")).is_equal(anew - 1)
	# Set to what it is: nothing drawn again.
	encounters.disabled = false
	assert_int(encounters.countdown(&"grass")).is_equal(anew - 1)


func test_forbidden_encounters_are_saved_and_a_new_game_allows_them() -> void:
	var encounters := _world.encounters
	encounters.disabled = true
	var saved: Variant = JSON.parse_string(JSON.stringify(encounters.state()))
	encounters.reset()
	assert_bool(encounters.disabled).is_false()
	encounters.restore(saved)
	assert_bool(encounters.disabled).is_true()
