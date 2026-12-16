extends GdUnitTestSuite

# Studio's look of an egg hatching (feature 26): the evolution's
# background, the egg and the Pokémon standing on the screen's centre as
# the reference places them, Studio's egg sound the engine's.

const World := preload("res://tests/support/walking_world.gd")
const StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	var species := WgSpecies.new()
	species.id = &"togepi"
	species.name = "Togepi"
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 35,
			&"attack": 20,
			&"defense": 65,
			&"speed": 20,
			&"special_attack": 40,
			&"special_defense": 65
		}
	)
	form.abilities.assign([&"hustle"])
	form.female_rate = -1.0
	form.pictures[&"front"] = ImageTexture.create_from_image(
		Image.create(40, 30, false, Image.FORMAT_RGBA8)
	)
	form.pictures[&"egg_front"] = ImageTexture.create_from_image(
		Image.create(33, 48, false, Image.FORMAT_RGBA8)
	)
	species.forms.append(form)
	_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var folder := _world.sandbox.root + "graphics/"
	_world.sandbox.write_json("config/look.json", {"interface_folder": folder + "interface/"})
	DirAccess.make_dir_recursive_absolute(folder + "battlebacks")
	Image.create(64, 32, false, Image.FORMAT_RGBA8).save_png(folder + "battlebacks/back_grass.png")
	Image.create(48, 16, false, Image.FORMAT_RGBA8).save_png(
		folder + "battlebacks/back_building.png"
	)
	_world.screens.register(
		&"hatching", "res://addons/wildgrass/studio/look/studio_hatching_screen.tscn"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _hatched() -> WgPokemon:
	var made := _world.pokemon.make(&"togepi", 1, {"nature": &"hardy"})
	made.steps_left = 1
	_world.party.add(made)
	_world.party.egg_step(true)
	return made


func test_the_egg_and_the_pokemon_stand_on_the_centre_the_egg_rocking_on_its_base() -> void:
	var screen := (
		_world.screens.open(&"hatching", {"pokemon": _hatched()}) as WgStudioHatchingScreen
	)
	assert_object(screen).is_not_null()
	var egg := screen.get_node("Egg") as TextureRect
	var shown := screen.get_node("Pokemon") as TextureRect
	assert_array([egg.get_rect(), shown.get_rect(), egg.pivot_offset]).is_equal(
		[Rect2(144, 72, 33, 48), Rect2(140, 90, 40, 30), Vector2(16.5, 48)]
	)
	# Nothing to show: it closes, nothing placed.
	var none := _world.screens.open(&"hatching", {}) as WgStudioHatchingScreen
	assert_bool(none.is_closed()).is_true()
	assert_vector((none.get_node("Egg") as Control).size).is_equal(Vector2.ZERO)


func test_its_background_is_the_evolution_s_by_where_the_player_stands_unless_given() -> void:
	var map := _world.map()
	_world.maps.traveller = _world.walker(Vector2i(2, 2))
	var sizes := []
	for outside: bool in [true, false]:
		map.outside = outside
		var screen := _world.screens.open(&"hatching", {"pokemon": _hatched()})
		sizes.append((screen.get_node("Background") as TextureRect).texture.get_size())
		screen.close()
	var given := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	var screen := _world.screens.open(&"hatching", {"pokemon": _hatched(), "background": given})
	assert_array(sizes).is_equal([Vector2(64, 32), Vector2(48, 16)])
	assert_object((screen.get_node("Background") as TextureRect).texture).is_same(given)


func test_studio_s_egg_sound_is_the_egg_move_role() -> void:
	var sounds := StudioSounds.named_sounds(
		{"soundEffects": {"eggMove": {"name": "audio/se/egg_move"}}},
		func(_kind: String, design_name: String) -> String: return design_name
	)
	assert_str(str((sounds.get("egg_move", {}) as Dictionary).get("kind", ""))).is_equal("effect")
