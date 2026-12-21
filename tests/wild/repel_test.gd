extends GdUnitTestSuite

# The Repel (feature 31): used from the bag, steps counted down, wild
# Pokémon below the lead kept away, worn off with its words, another used
# on Yes; kept by the save.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _player: WgWalker
var _node: WgEncounters
var _met: Array[int] = []


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_met = []
	var rattata := WgSpecies.new()
	rattata.id = &"rattata"
	rattata.name = "Rattata"
	var form := WgSpeciesForm.new()
	form.female_rate = -1.0
	form.base_stats.assign(
		{
			&"hp": 40,
			&"attack": 40,
			&"defense": 40,
			&"speed": 40,
			&"special_attack": 40,
			&"special_defense": 40
		}
	)
	form.abilities.assign([&"run_away"])
	rattata.forms.append(form)
	_world.species.register(rattata)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var cells := {}
	for x in range(2, 10):
		cells[Vector2i(x, 5)] = T.GRASS
	_world.map(cells, Vector2i(12, 12))
	_player = _world.walker(Vector2i(1, 5), WgPlayerInput.new())
	_world.maps.traveller = _player
	_node = WgEncounters.new()
	_node.steps = 1
	var table := WgEncounterTable.new()
	table.id = &"route"
	table.pokemon.assign(
		[{"species": &"rattata", "min_level": 5}, {"species": &"rattata", "min_level": 15}]
	)
	_node.tables.append(table)
	_world.maps.current.add_child(_node)
	var repel := WgItem.new()
	repel.id = &"repel"
	repel.name = "Repel"
	repel.kind = &"repel"
	repel.usable = true
	repel.data = {"steps": 3}
	_world.items.register(repel)
	_world.party.add(_world.pokemon.make(&"rattata", 10, {"nature": &"hardy"}))
	_world.encounters.start = func(pokemon: Dictionary) -> void: _met.append(pokemon["level"])
	_world.encounters.seed(2)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _step() -> void:
	_player.place_at(Vector2i(3, 5))
	_player.step(Vector2i.RIGHT)
	_player.advance(0.5)
	await get_tree().process_frame


## The message under way, written; `answer`: accept (Yes, or go on), or
## down then accept (No).
func _read(no := false) -> String:
	await get_tree().process_frame
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	var said := box.shown_text()
	for action: String in ["ui_down", "ui_accept"] if no else ["ui_accept"]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		_world.screens.handle_input(event)
	await get_tree().process_frame
	return said


func test_used_from_the_bag_said_and_not_again_while_it_lasts() -> void:
	_world.trainer.name = "Red"
	_world.bag.add(&"repel", 2)
	var used := [null]
	var use := func() -> void: used[0] = await _world.bag.use(&"repel")
	use.call()
	# Said once it works, as the reference and the main games.
	assert_int(_world.encounters.repel_steps).is_equal(3)
	assert_str(await _read()).is_equal("Red used the Repel.")
	await get_tree().process_frame
	assert_bool(used[0]).is_true()
	(
		assert_array(
			[
				_world.encounters.repel_steps,
				_world.encounters.repel_item,
				_world.bag.count(&"repel")
			]
		)
		. is_equal([3, &"repel", 1])
	)
	var again := [null]
	var using := func() -> void: again[0] = await _world.bag.use(&"repel")
	using.call()
	assert_str(await _read()).is_equal(
		"Since a repellent's effects still linger, you can't use this now."
	)
	await get_tree().process_frame
	assert_array([again[0], _world.bag.count(&"repel")]).is_equal([false, 1])


func test_while_it_lasts_none_below_the_lead_comes_out() -> void:
	_world.encounters.repel_steps = 50
	for _turn in 20:
		await _step()
	assert_bool(_met.is_empty()).is_false()
	assert_bool(_met.all(func(level: int) -> bool: return level == 15)).is_true()
	# None as strong as the lead: none at all.
	_node.tables[0].pokemon[1]["min_level"] = 9
	_met.clear()
	for _turn in 10:
		await _step()
	assert_array(_met).is_empty()
	# A rod brings them out still.
	assert_int(_world.encounters.draw(&"grass", &"", 0).size()).is_equal(0)
	var rod := WgEncounterTable.new()
	rod.id = &"rod"
	rod.terrain = &"water"
	rod.tool = &"old_rod"
	rod.pokemon.assign([{"species": &"rattata", "min_level": 2}])
	_node.tables.append(rod)
	assert_int(_world.encounters.draw(&"water", &"old_rod", 0)["level"]).is_equal(2)


func test_it_wears_off_said_and_another_used_on_yes() -> void:
	_node.steps = 0
	_world.encounters.repel_steps = 2
	_world.encounters.repel_item = &"repel"
	await _step()
	assert_int(_world.encounters.repel_steps).is_equal(1)
	await _step()
	assert_str(await _read()).is_equal("The repellent's effect wore off!")
	# Another in the bag: asked; No ends it, Yes uses one.
	_world.bag.add(&"repel", 2)
	_world.encounters.repel_steps = 1
	await _step()
	assert_str(await _read(true)).is_equal("The repellent's effect wore off! Use another?")
	await get_tree().process_frame
	assert_array([_world.encounters.repel_steps, _world.bag.count(&"repel")]).is_equal([0, 2])
	_world.encounters.repel_steps = 1
	await _step()
	await _read()
	await get_tree().process_frame
	assert_array([_world.encounters.repel_steps, _world.bag.count(&"repel")]).is_equal([3, 1])


func test_no_to_another_loses_no_encounter_after_even_fishing() -> void:
	_world.bag.add(&"repel", 2)
	_world.encounters.repel_item = &"repel"
	_world.encounters.repel_steps = 1
	_world.encounters.forced = 1
	await _step()
	await _read(true)
	await get_tree().process_frame
	# The step's own comes out after the words, the Repel over.
	assert_array([_world.encounters.repel_steps, _met.size()]).is_equal([0, 1])
	_world.dialogue.close()
	await _step()
	assert_int(_met.size()).is_equal(2)
	# A fish after No bites and is met.
	_world.encounters.repel_steps = 1
	await _step()
	await _read(true)
	await get_tree().process_frame
	var rod := WgEncounterTable.new()
	rod.id = &"rod"
	rod.terrain = &"water"
	rod.tool = &"old_rod"
	rod.pokemon.assign([{"species": &"rattata", "min_level": 2}])
	_node.tables.append(rod)
	var fished := _world.encounters.draw(&"water", &"old_rod", 0)
	assert_bool(await _world.encounters.meet(fished)).is_true()
	assert_int(_met.back()).is_equal(2)


func test_kept_by_the_save() -> void:
	_world.encounters.repel_steps = 42
	_world.encounters.repel_item = &"repel"
	var saved := _world.encounters.state()
	_world.encounters.reset()
	assert_array([_world.encounters.repel_steps, _world.encounters.repel_item]).is_equal([0, &""])
	_world.encounters.restore(saved)
	assert_array([_world.encounters.repel_steps, _world.encounters.repel_item]).is_equal(
		[42, &"repel"]
	)


func test_a_double_under_it_brings_two_or_no_one_when_too_few_can() -> void:
	var table: WgEncounterTable = _node.tables[0]
	table.count = 2
	table.pokemon.assign(
		[
			{"species": &"rattata", "min_level": 5},
			{"species": &"rattata", "min_level": 8, "max_level": 12}
		]
	)
	_world.encounters.repel_steps = 50
	# Each copy of the second kept at 10 or more (3 in 5): both, 36 %; one
	# alone cannot make a double, as the reference never ends its draw.
	var none := 0
	for _draw in 500:
		var pokemon := _world.encounters.draw(&"grass")
		if pokemon.is_empty():
			none += 1
			continue
		assert_int(pokemon["level"]).is_greater_equal(10)
		assert_int(pokemon["others"][0]["level"]).is_greater_equal(10)
	assert_int(none).is_between(280, 360)
