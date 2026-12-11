extends GdUnitTestSuite

# Talking to the line's Pokémon in a Studio project (feature 19): it turns
# toward the player and the follower's speech, common event 5, runs.

const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

var _world: World
var _studio: StudioProject.Studio
var _player: WgWalker


func before_test() -> void:
	_world = World.new(self)
	var vulpix := WgSpecies.new()
	vulpix.id = &"vulpix"
	vulpix.forms.append(WgSpeciesForm.new())
	vulpix.forms[0].pictures[&"character"] = ImageTexture.create_from_image(
		Image.create(128, 128, false, Image.FORMAT_RGBA8)
	)
	_world.species.register(vulpix)
	_world.sandbox.set_setting(
		"wildgrass/paths/common_events", _world.sandbox.root + "common_events/"
	)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "common_events")
	_world.map({}, Vector2i(20, 20))
	_player = _world.walker(Vector2i(5, 5))
	_world.maps.traveller = _player


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.followers.reset()
	_world.root.free()
	_world.cleanup()


## The line's Pokémon shown on (5, 5), facing down, the player beside it
## facing it.
func _pokemon_beside() -> WgFollower:
	var pokemon := _world.followers.follow_pokemon(&"vulpix")
	pokemon.set_process(false)
	assert_bool(_player.step(Vector2i.RIGHT)).is_true()
	_player.advance(0.3)
	pokemon.advance(0.3)
	assert_array([_player.cell, pokemon.cell]).is_equal([Vector2i(6, 5), Vector2i(5, 5)])
	pokemon.facing = Vector2i.DOWN
	_player.facing = Vector2i.LEFT
	return pokemon


func test_talked_to_it_turns_toward_the_player_and_common_event_5_runs() -> void:
	ResourceSaver.save(WgCommonEvent.new(), _world.sandbox.root + "common_events/5.tres")
	_studio = StudioProject.install(_world)
	var pokemon := _pokemon_beside()
	assert_bool(pokemon.visible).is_true()
	# Facing away from it: nothing.
	_player.facing = Vector2i.UP
	await _world.walkers.interact(_player)
	assert_int(_world.events.commons.wanted).is_equal(0)
	_player.facing = Vector2i.LEFT
	await _world.walkers.interact(_player)
	assert_that(pokemon.facing).is_equal(Vector2i.RIGHT)
	assert_int(_world.events.commons.wanted).is_equal(5)


func test_without_common_event_5_it_says_nothing_and_without_the_layer_too() -> void:
	_studio = StudioProject.install(_world)
	var pokemon := _pokemon_beside()
	await _world.walkers.interact(_player)
	assert_that(pokemon.facing).is_equal(Vector2i.DOWN)
	assert_int(_world.events.commons.wanted).is_equal(0)
	# The engine's own Pokémon, with no layer: silent, common event 5 or not.
	_studio.uninstall()
	_studio = null
	_world.hooks.remove(&"interact", &"wildgrass_studio")
	ResourceSaver.save(WgCommonEvent.new(), _world.sandbox.root + "common_events/5.tres")
	await _world.walkers.interact(_player)
	assert_int(_world.events.commons.wanted).is_equal(0)
