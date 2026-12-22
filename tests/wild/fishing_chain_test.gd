extends GdUnitTestSuite

# The reference's fishing chain (feature 31): the Pokémon met in a row with
# a rod give the next more tries at a shiny code; what ends it. Studio's
# words for it: tests/studio/wild_battle_test.gd.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _player: WgWalker
var _node: WgEncounters
## The Pokémon each battle met: its dictionary as `start` was given it.
var _met: Array[Dictionary] = []
## Each battle's Pokémon made shiny.
var _shiny := false


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_met = []
	_shiny = false
	var magikarp := WgSpecies.new()
	magikarp.id = &"magikarp"
	magikarp.name = "Magikarp"
	var form := WgSpeciesForm.new()
	form.female_rate = -1.0
	form.abilities.assign([&"swift_swim"])
	magikarp.forms.append(form)
	_world.species.register(magikarp)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var cells := {}
	for x in range(3, 9):
		for y in range(3, 9):
			cells[Vector2i(x, y)] = T.POND
	cells[Vector2i(1, 5)] = T.GRASS
	_world.map(cells, Vector2i(12, 12))
	_player = _world.walker(Vector2i(2, 5), WgPlayerInput.new())
	_world.maps.traveller = _player
	_player.turn(Vector2i.RIGHT)
	_player.advance(0.3)
	_node = WgEncounters.new()
	_node.tables.append(_table(&"rod", &"pond", &"old_rod", 1))
	_node.tables.append(_table(&"horde", &"pond", &"super_rod", 3))
	_node.tables.append(_table(&"grass", &"grass", &"", 1))
	_world.maps.current.add_child(_node)
	_world.party.add(_world.pokemon.make(&"magikarp", 10, {"nature": &"hardy"}))
	# The battle makes each Pokémon met, as the engine's.
	_world.encounters.start = func(pokemon: Dictionary) -> void:
		_met.append(pokemon.duplicate())
		_world.pokemon.make(&"magikarp", 5, {"shiny": _shiny})
	_world.encounters.seed(4)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


static func _table(
	id: StringName, terrain: StringName, tool: StringName, count: int
) -> WgEncounterTable:
	var table := WgEncounterTable.new()
	table.id = id
	table.terrain = terrain
	table.tool = tool
	table.count = count
	var row := {"species": &"magikarp", "min_level": 5}
	table.pokemon.assign([row, row.duplicate(), row.duplicate()])
	return table


func _fish(rod := &"old_rod") -> void:
	await _world.encounters.meet(_world.encounters.draw_facing(_player, rod))


func test_each_one_met_with_a_rod_gives_those_after_it_two_more_tries() -> void:
	for _cast in 3:
		await _fish()
	var tries := _met.map(func(met: Dictionary) -> int: return int(met.get("shiny_tries", 0)))
	assert_array(tries).is_equal([0, 2, 4])
	assert_int(_world.encounters.fishing_chain).is_equal(3)


func test_a_horde_counts_each_one_and_each_is_made_with_the_tries() -> void:
	await _fish()
	await _fish(&"super_rod")
	var horde: Dictionary = _met[1]
	var others: Array = horde["others"]
	(
		assert_array([horde["shiny_tries"], others[0]["shiny_tries"], others[1]["shiny_tries"]])
		. is_equal([2, 2, 2])
	)
	assert_int(_world.encounters.fishing_chain).is_equal(4)


func test_the_chain_gives_twenty_at_most() -> void:
	_world.encounters.fishing_chain = 25
	await _fish()
	assert_int(_met[0]["shiny_tries"]).is_equal(40)


func test_a_shiny_one_met_a_bite_missed_one_met_otherwise_and_a_new_map_end_it() -> void:
	await _fish()
	_shiny = true
	await _fish()
	assert_int(_world.encounters.fishing_chain).is_equal(0)
	_shiny = false
	await _fish()
	await _fish()
	# A bite missed: the player now faces a pond cell among ponds.
	_player.place_at(Vector2i(4, 4))
	_player.turn(Vector2i.RIGHT)
	_player.advance(0.3)
	while _world.encounters.fishing_bite(_player, &"old_rod"):
		pass
	assert_int(_world.encounters.fishing_chain).is_equal(0)
	_world.encounters.fishing_chain = 2
	_player.place_at(Vector2i(1, 4))
	await _world.encounters.meet(_world.encounters.draw(&"grass"))
	(
		assert_array(
			[_world.encounters.fishing_chain, (_met.back() as Dictionary).has("shiny_tries")]
		)
		. is_equal([0, false])
	)
	_world.encounters.fishing_chain = 2
	_world.maps.map_changed.emit(_world.maps.current)
	assert_int(_world.encounters.fishing_chain).is_equal(0)


func test_the_battle_makes_each_with_the_chain_s_tries() -> void:
	var maker := Recorder.new(
		_world.logger,
		_world.config,
		_world.species,
		_world.natures,
		_world.moves,
		_world.bag,
		_world.trainer,
		_world.zones
	)
	_world.battles.maker = maker
	_world.battles._wild_pokemon({"species": &"magikarp", "level": 5, "shiny_tries": 4})
	assert_int(maker.given[0].get("shiny_tries", 0)).is_equal(4)


## A maker keeping the options it was given.
class Recorder:
	extends WgPokemonService
	var given: Array[Dictionary] = []

	func make(species_id: StringName, level: int, options := {}) -> WgPokemon:
		given.append(options)
		return super(species_id, level, options)
