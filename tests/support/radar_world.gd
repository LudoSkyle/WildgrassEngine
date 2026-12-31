## A meadow of tall grass with the player in its middle, for the Poké Radar:
## two species living there, a third chained in the tests, the battles
## answered at once by `result`.
extends RefCounted

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const T := preload("res://tests/support/tile_builder.gd")

const CENTRE := Vector2i(12, 12)

var world: World
var radar: WgPokeRadar
var player: WgWalker
var node: WgEncounters
var table: WgEncounterTable
## What each battle answers.
var result: Variant = &"won"
## The Pokémon each battle met.
var met: Array[Dictionary] = []


func _init(parent: Node, cells := {}, seen := false) -> void:
	world = World.new(parent)
	for id: StringName in [&"rattata", &"pidgey", &"pichu"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
		form.female_rate = -1.0
		form.abilities.assign([&"run_away"])
		species.forms.append(form)
		world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	world.natures.register(nature)
	var meadow := {}
	for x in 25:
		for y in 25:
			meadow[Vector2i(x, y)] = T.GRASS
	meadow.merge(cells, true)
	world.map(meadow, Vector2i(25, 25))
	player = world.walker(CENTRE, WgPlayerInput.new())
	world.maps.traveller = player
	node = WgEncounters.new()
	table = grass_table(&"meadow", [[&"rattata", 1.0], [&"pidgey", 1.0]])
	node.tables.append(table)
	world.maps.current.add_child(node)
	world.party.add(world.pokemon.make(&"rattata", 20))
	radar = world.encounters.radar
	# The rules alone, used thousands of times: what is seen has its tests.
	if not seen:
		radar.patches_changed.disconnect(world.services.radar_view.show_patches)
	world.encounters.start = _fight
	world.encounters.seed(7)


## A table of the grass: `rows`, each [species, weight].
static func grass_table(id: StringName, rows: Array, tool: StringName = &"") -> WgEncounterTable:
	var made := WgEncounterTable.new()
	made.id = id
	made.tool = tool
	for row: Array in rows:
		made.pokemon.append({"species": row[0], "min_level": 3, "max_level": 9, "weight": row[1]})
	return made


func _fight(pokemon: Dictionary) -> Variant:
	met.append(pokemon.duplicate())
	return result


## Puts the player beside the patch `at` and walks it in: its battle is fought,
## and the grass rustles again around it if the chain goes on.
func walk_into(at := 0) -> void:
	var cell := radar.patches[at].cell
	var kept := radar.patches.duplicate()
	player.place_at(cell + Vector2i.LEFT)
	assert(radar.patches == kept, "left behind")
	step(Vector2i.RIGHT)


func step(direction: Vector2i) -> void:
	player.step(direction)
	player.advance(0.5)


## The chain at `count` of `species`, no battle fought.
func chained(count: int, species: StringName = &"pichu") -> void:
	radar.chain = count
	radar.species = species


## The player in the same meadow, a map with a file: a game saved there loads.
func to_a_map_with_a_file() -> void:
	var build := MapBuilder.new(world.sandbox)
	var map := build.map(&"", Vector2i(25, 25))
	var cells := {}
	for x in 25:
		for y in 25:
			cells[Vector2i(x, y)] = T.GRASS
	T.layer(map, world.tile_set, cells, -1)
	var lives := WgEncounters.new()
	lives.tables.append(table)
	map.add_child(lives)
	build.save("meadow", map)
	await world.maps.go_to_cell(&"meadow", CENTRE)


func config(values: Dictionary) -> void:
	world.sandbox.write_json("config/encounters.json", values)
	world.config._loaded.clear()


func cleanup() -> void:
	world.root.free()
	world.cleanup()
