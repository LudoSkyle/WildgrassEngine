extends GdUnitTestSuite

## The Studio layer's calls and properties by name, as the engine's check
## (tests/core/by_name_test.gd) lists the engine's: every one kept says
## why, any other fails.

const Places := preload("res://tests/support/by_name_places.gd")
const FOLDER := "res://addons/wildgrass/studio/"

## Each kept place: its file, then its line as written (trimmed), then why.
const KEPT: Array[Array] = [
	# A view a Studio project's script is given.
	[
		"studio/studio_character_moves.gd",
		'if character is RefCounted and (character as RefCounted).get(&"walker") is WgWalker:',
		"a Studio character view, or anything"
	],
	[
		"studio/studio_character_moves.gd",
		'return (character as RefCounted).get(&"walker")',
		"a Studio character view, or anything"
	],
	[
		"studio/studio_pokemon.gd",
		'if given is RefCounted and (given as RefCounted).get(&"pokemon") is WgPokemon:',
		"a Studio Pokémon view, or anything"
	],
	[
		"studio/studio_pokemon.gd",
		'return (given as RefCounted).get(&"pokemon")',
		"a Studio Pokémon view, or anything"
	],
	# A packed scene's node ids: no other way to set them.
	[
		"studio/studio_save.gd",
		'var bundled: Dictionary = scene.get(&"_bundled")',
		"a scene's node ids, set nowhere else"
	],
	[
		"studio/studio_save.gd",
		'scene.set(&"_bundled", bundled)',
		"a scene's node ids, set nowhere else"
	],
	# The engine's node, as a `-s` script finds it: compiled before it is made.
	[
		"studio/import_data.gd",
		'var reading: Variant = engine.get(&"data") if engine != null else null',
		"the engine's node, unknown when the import script is compiled"
	],
	# A dictionary keyed by StringName, not an object.
	["studio/studio_particles.gd", 'if action.get(&"file") != null:', "a dictionary"],
]


func test_nothing_in_the_layer_is_called_by_name_but_the_kept_places() -> void:
	var kept := Places.kept(KEPT)
	var found: Array[String] = []
	for place in Places.places(FOLDER):
		if not kept.has(place):
			found.append(place)
	assert_array(found).is_empty()


func test_every_kept_place_is_still_in_the_layer() -> void:
	var places := Places.places(FOLDER)
	var gone: Array[String] = []
	for place: String in Places.kept(KEPT):
		if not place in places:
			gone.append(place)
	assert_array(gone).is_empty()
