extends GdUnitTestSuite

## A call or a property by name (`x.call(&"all")`, `x.get(&"maps")`) is
## not checked by Godot: the parse refuses an untyped `x.all()`, not this.
## Every one in the engine is listed here, with why it stays by name; any
## other fails, whatever the receiver is called (a service under another
## name too).

const Places := preload("res://tests/support/by_name_places.gd")
const _Modules := preload("res://addons/wildgrass/core/modules/modules.gd")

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
	[
		"maps/maps.gd",
		'var at: Variant = traveller.get(&"cell") if traveller != null else null',
		"the traveller is any Node2D: a game's own player gives its cell"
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
		"dialogue/message_tags.gd",
		'if made != null and made.get(&"bbcode") != null:',
		"a game's text effect names its tag in its own field"
	],
	[
		"dialogue/message_tags.gd",
		'names.append(str(made.get(&"bbcode")))',
		"a game's text effect names its tag in its own field"
	],
	# A dictionary keyed by StringName, not an object.
	["walking/player_look.gd", 'return sheets.get(state, sheets.get(&"walk"))', "a dictionary"],
]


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
	return Places.kept(KEPT)


## Every line of the engine calling by name, its import modules left out:
## each checks its own.
func _places() -> Array[String]:
	return Places.places(Places.ROOT, _Modules.folders())
