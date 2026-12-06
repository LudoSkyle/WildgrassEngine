extends GdUnitTestSuite

## A call or a property by name (`x.call(&"all")`, `x.get(&"maps")`) is
## not checked by Godot: the parse refuses an untyped `x.all()`, not this.
## Every one in the engine is listed here, with why it stays by name; any
## other fails, whatever the receiver is called (a service under another
## name too).

const FOLDER := "res://addons/wildgrass/"

## Each kept place: its file, then its line as written (trimmed), then why.
const KEPT: Array[Array] = [
	# A game's script or node, whose methods the engine does not know.
	["events/event_routes.gd", 'made.call(&"run")', "a route step's script, written by the game"],
	["events/event_run.gd", 'await made.call(&"run")', "an event's script, written by the game"],
	[
		"events/event_run.gd",
		'var answer: Variant = made.call(&"check")',
		"a condition's script, written by the game"
	],
	[
		"story/story.gd",
		'var place := String(node.call(&"local_place")) if node.has_method(&"local_place") else ""',
		"an optional method of a game's node"
	],
	[
		"battle/battle.gd",
		'battler.status_effect.call(&"reset")',
		"only some effects reset (toxic's counter); has_method first"
	],
	[
		"core/screens/screen_registry.gd",
		'script.call(&"_prepare", services)',
		"a screen's optional static method"
	],
	[
		"core/services/services.gd",
		'return script.callv(&"new", args)',
		"a game's service script, built with its links"
	],
	[
		"maps/maps.gd",
		'facing = traveller.get(&"facing")',
		"the traveller is any Node2D: a game's own player gives its facing"
	],
	# The items service and a catalog read alike, with no class in common.
	[
		"core/data/data_loader.gd",
		'for entry: Array in catalog.call(&"pending_loads"):',
		"the items service or a catalog"
	],
	[
		"core/data/data_loader.gd",
		'for id: StringName in catalog.call(&"source_ids"):',
		"the items service or a catalog"
	],
	[
		"core/data/data_loader.gd",
		'catalog.call(&"adopt", entry[1], ResourceLoader.load_threaded_get(entry[2]))',
		"the items service or a catalog"
	],
	[
		"core/data/data_loader.gd",
		'catalog.call(&"find", entry[1], false)',
		"the items service or a catalog"
	],
	# Any resource of a catalog: each data class has its own `id`.
	[
		"pokemon/catalog.gd",
		'if StringName(found.get(&"id")).is_empty():',
		"any data resource, each class with its id"
	],
	["pokemon/catalog.gd", 'found.set(&"id", id)', "any data resource, each class with its id"],
	[
		"pokemon/catalog.gd",
		'if StringName(resource.get(&"id")).is_empty():',
		"any data resource, each class with its id"
	],
	["pokemon/catalog.gd", 'resource.set(&"id", id)', "any data resource, each class with its id"],
	# Godot's classes that share a property without a class in common.
	[
		"life/reflections.gd",
		'var local: Vector2 = sprite.get(&"offset")',
		"a Sprite2D or an AnimatedSprite2D"
	],
	["life/reflections.gd", 'if not sprite.get(&"centered"):', "a Sprite2D or an AnimatedSprite2D"],
	[
		"audio/audio.gd",
		'stream.set(&"loop", true)',
		'any stream with a loop (Ogg, MP3), after `"loop" in stream`'
	],
	[
		"dialogue/message_box.gd",
		'if made != null and made.get(&"bbcode") != null:',
		"a game's text effect names its tag in its own field"
	],
	[
		"dialogue/message_box.gd",
		'names.append(str(made.get(&"bbcode")))',
		"a game's text effect names its tag in its own field"
	],
	# The Studio layer: a view a Studio project's script is given.
	[
		"studio/studio_character.gd",
		'if character is RefCounted and (character as RefCounted).get(&"walker") is WgWalker:',
		"a Studio character view, or anything"
	],
	[
		"studio/studio_character.gd",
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
	# A dictionary keyed by StringName, not an object.
	["studio/studio_particles.gd", 'if action.get(&"file") != null:', "a dictionary"],
	["walking/player_look.gd", 'return sheets.get(state, sheets.get(&"walk"))', "a dictionary"],
]

## A call or a property by a written name: `call`, `callv`,
## `call_deferred`, `set`, and `get` with one argument (with two, it is a
## dictionary's).
var _pattern := RegEx.create_from_string(
	'\\.(call|callv|call_deferred|set)\\(&"|\\.get\\(&"[^"]*"\\)'
)


func test_nothing_in_the_engine_is_called_by_name_but_the_kept_places() -> void:
	var kept := _kept()
	var found: Array[String] = []
	for place in _places():
		if not kept.has(place):
			found.append(place)
	assert_array(found).is_empty()


func test_every_kept_place_is_still_in_the_engine() -> void:
	var places := _places()
	var gone: Array[String] = []
	for place: String in _kept():
		if not place in places:
			gone.append(place)
	assert_array(gone).is_empty()


func test_each_kept_place_says_why() -> void:
	for entry in KEPT:
		assert_int(entry.size()).is_equal(3)
		assert_str(str(entry[2])).is_not_empty()


func _kept() -> Dictionary[String, String]:
	var kept: Dictionary[String, String] = {}
	for entry in KEPT:
		kept["%s: %s" % [entry[0], entry[1]]] = str(entry[2])
	return kept


## Every line of the engine calling by name, as `file: line`.
func _places() -> Array[String]:
	var places: Array[String] = []
	for path: String in _scripts(FOLDER):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if _pattern.search(line) != null:
				places.append("%s: %s" % [path.trim_prefix(FOLDER), line.strip_edges()])
	return places


static func _scripts(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder + file)
	for sub in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder + sub + "/"))
	return found
