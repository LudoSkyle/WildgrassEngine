extends GdUnitTestSuite

# A shiny chance drawn once more after the code (a Studio group's rate), and
# more tries at the code (a fishing chain's); each Pokémon made told.
# The code's own draws: tests/party/pokemon_test.gd.

const World := preload("res://tests/support/walking_world.gd")
const PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")


## A maker whose draws are given.
class ScriptedMaker:
	extends PokemonMaker
	var rolls: Array[int] = []

	func draw(_from: int, _to: int) -> int:
		return rolls.pop_front() if not rolls.is_empty() else 0


var _world: World
var _maker: ScriptedMaker


func before_test() -> void:
	_world = World.new(self)
	_maker = _made(
		ScriptedMaker.new(
			_world.logger,
			_world.config,
			_world.species,
			_world.natures,
			_world.moves,
			_world.bag,
			_world.trainer,
			_world.zones
		)
	)
	var species := WgSpecies.new()
	species.id = &"pichu"
	var form := WgSpeciesForm.new()
	form.female_rate = -1.0
	form.abilities.assign([&"static"])
	species.forms.append(form)
	_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _made(maker: PokemonMaker) -> PokemonMaker:
	maker.now = func() -> int: return 1700000000
	maker.reset()
	return maker


func test_a_shiny_chance_is_one_more_draw_after_the_code_s() -> void:
	_maker.random.seed = 3
	# Codes never shiny: the chance alone makes them so.
	var shiny := 0
	for _made in 2000:
		_maker.rolls = [0x9000]
		shiny += 1 if _maker.make(&"pichu", 5, {"shiny_chance": 0.25}).is_shiny() else 0
	assert_int(shiny).is_between(430, 570)
	_maker.rolls = [0x9000]
	var refused := _maker.make(&"pichu", 5, {"shiny_chance": 1.0, "shiny": false})
	assert_bool(refused.is_shiny()).is_false()
	# Not given, nothing more is drawn.
	var state := _maker.random.state
	_maker.rolls = [0x9000]
	_maker.make(&"pichu", 5)
	assert_int(_maker.random.state).is_equal(state)
	# A Studio group's 0.01 with the Shiny Charm: about 1.07 %, not 3 %.
	var maker := _made(
		PokemonMaker.new(
			_world.logger,
			_world.config,
			_world.species,
			_world.natures,
			_world.moves,
			_world.bag,
			_world.trainer,
			_world.zones
		)
	)
	maker.random.seed = 5
	_world.bag._counts[&"shiny_charm"] = 1
	shiny = 0
	for _made in 5000:
		shiny += 1 if maker.make(&"pichu", 5, {"shiny_chance": 0.01}).is_shiny() else 0
	assert_int(shiny).is_between(30, 85)


func test_more_tries_add_to_the_shiny_charm_s() -> void:
	_maker.rolls = [0x1000, 0x2000, 0x0005, 0]
	assert_int(_maker.make(&"pichu", 5, {"shiny_tries": 2}).code).is_equal(0x0005)
	_maker.rolls = [0x1000, 0x2000, 0x0005, 0]
	assert_int(_maker.make(&"pichu", 5).code).is_equal(0x1000)
	_world.bag._counts[&"shiny_charm"] = 1
	_maker.rolls = [0x1000, 0x2000, 0x3000, 0x4000, 0x0005, 0]
	assert_int(_maker.make(&"pichu", 5, {"shiny_tries": 2}).code).is_equal(0x0005)
	# Each one made is told (its code kept: the Pokémon would keep the maker).
	var told: Array[int] = []
	var tell := func(made: WgPokemon) -> void: told.append(made.code)
	_maker.pokemon_made.connect(tell)
	_maker.rolls = [0x1234, 0x1234, 0x1234]
	_maker.make(&"pichu", 5)
	_maker.pokemon_made.disconnect(tell)
	assert_array(told).is_equal([0x1234])
