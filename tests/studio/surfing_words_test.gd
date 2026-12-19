extends GdUnitTestSuite

# Studio's words for events' scripts of surfing (feature 36), as its common
# events 9 and 10 call them: the player's surfing, a step forward, the party
# member knowing Surf, its name in messages, the field move bar, the map's
# sounds again, and the look's surf and bike sheets.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const SHORE := Vector2i(4, 5)

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Land on columns 0 to 4, the lake from column 5; the player on the shore
## facing it.
func _lake() -> WgWalker:
	var cells := {}
	for x in range(5, 10):
		for y in 10:
			cells[Vector2i(x, y)] = T.LAKE
	_world.map(cells)
	var player := _world.walker(SHORE)
	player.facing = Vector2i.RIGHT
	_world.maps.traveller = player
	_world.maps.traveller_arrived.emit(Vector2i.RIGHT, null)
	return player


## Lapras and Seel; `surfer`, from 0, knows Surf. `egg`: first, an egg
## knowing Surf.
func _party(surfer: int, egg := false) -> void:
	var front := ImageTexture.create_from_image(Image.create(40, 40, false, Image.FORMAT_RGBA8))
	for id: StringName in [&"lapras", &"seel"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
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
		form.abilities.assign([&"shell_armor"])
		form.female_rate = -1.0
		form.pictures[&"front"] = front
		species.forms.append(form)
		_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var move := WgMove.new()
	move.id = &"surf"
	move.pp = 15
	_world.moves.register(move)
	_world.pokemon.reset()
	if egg:
		var made := _world.pokemon.make(&"lapras", 1, {"nature": &"hardy"})
		made.steps_left = 100
		made.learn(&"surf")
		_world.party.add(made)
	for id: StringName in [&"lapras", &"seel"]:
		_world.party.add(_world.pokemon.make(id, 20, {"nature": &"hardy"}))
	_world.party.at(surfer + int(egg)).learn(&"surf")


func test_the_player_enters_surfing_onto_the_water_ahead_another_character_swims() -> void:
	var player := _lake()
	var event := _world.event_at(Vector2i(2, 2), 4)
	assert_bool(_world.holds("gp.surfing()", event)).is_false()
	# Entering the state is the player's alone.
	await _world.run_script("ge(4).enter_in_surfing_state()", event)
	assert_bool(_world.services.ride.surfing()).is_false()
	# The player's surfing is the ride's: set_surfing alone changes nothing.
	await _world.run_script("gp.set_surfing()", event)
	assert_bool(player.swims).is_false()
	await _world.run_script("gp.enter_in_surfing_state()\ngp.move_forward()", event)
	assert_bool(_world.services.ride.surfing()).is_true()
	assert_bool(_world.holds("gp.surfing()", event)).is_true()
	# One step, the surf's: the step forward waits for none.
	assert_that(player.destination).is_equal(SHORE + Vector2i.RIGHT)
	player.advance(1.0)
	assert_array([player.cell, player.step_count]).is_equal([SHORE + Vector2i.RIGHT, 1])
	await _world.run_script("gp.leave_surfing_state()", event)
	assert_bool(_world.services.ride.surfing()).is_true()
	# Another character swims.
	await _world.run_script("ge(4).set_surfing()", event)
	assert_bool(_world.holds("ge(4).surfing()", event)).is_true()


func test_a_step_forward_goes_the_way_the_character_faces() -> void:
	var player := _lake()
	player.facing = Vector2i.UP
	await _world.run_script("gp.move_forward()")
	assert_that(player.destination).is_equal(SHORE + Vector2i.UP)


func test_the_party_knowing_a_move_its_first_one_and_the_pokemon_chosen_knowing_it() -> void:
	assert_bool(_world.holds('pokemon_party.has_skill("surf")', null)).is_false()
	_party(1)
	assert_bool(_world.holds('pokemon_party.has_skill("surf")', null)).is_true()
	assert_bool(_world.holds('pokemon_party.has_skill(&"surf", true) == 1', null)).is_true()
	assert_bool(_world.holds('pokemon_party.has_skill("fly", true) is bool', null)).is_true()
	# The Pokémon chosen in the party menu if it knows the move, else the
	# first knowing it.
	_world.story.set_value(&"variable_43", -1)
	await _world.run_script('set_gv(50, pokemon_index(&"has_skill", &"surf", true))')
	_world.story.set_value(&"variable_43", 0)
	await _world.run_script(
		(
			'set_gv(51, pokemon_index(&"has_skill", &"surf", true))\n'
			+ 'set_gv(43, -1)\nset_gv(52, pokemon_index(&"has_skill", &"fly"))'
		)
	)
	await _world.run_script('set_gv(53, pokemon_index(&"has_pokemon", &"seel"))')
	assert_array([_value(50), _value(51), _value(52), _value(53)]).is_equal([1, 1, -1, -1])
	assert_array(_world.logged_lines("pokemon_index with has_pokemon")).is_not_empty()
	# The first one taught it: chosen and knowing it, it surfs; chosen past
	# the party's end, the first knowing it.
	_world.party.at(0).learn(&"surf")
	await _world.run_script('set_gv(43, 1)\nset_gv(54, pokemon_index(&"has_skill", &"surf"))')
	await _world.run_script('set_gv(43, 6)\nset_gv(55, pokemon_index(&"has_skill", &"surf"))')
	assert_array([_value(54), _value(55)]).is_equal([1, 0])


func test_an_egg_knowing_the_move_is_left_out_and_no_pokemon_is_chosen_before_the_menu() -> void:
	_party(1, true)
	assert_bool(_world.party.at(0).is_egg()).is_true()
	assert_bool(_world.holds('pokemon_party.has_skill(&"surf", true) == 2', null)).is_true()
	# Variable 43 never set: none chosen; set to 0, the egg, never it.
	await _world.run_script('set_gv(50, pokemon_index(&"has_skill", &"surf", true))')
	assert_int(_value(50)).is_equal(2)
	_world.story.set_value(&"variable_43", 0)
	await _world.run_script('set_gv(50, pokemon_index(&"has_skill", &"surf", true))')
	assert_int(_value(50)).is_equal(2)


func test_studio_s_landing_event_brings_the_player_ashore_on_foot() -> void:
	var player := _lake()
	var ride := _world.services.ride
	ride.config().land_event = 10
	await _world.run_script("gp.enter_in_surfing_state()")
	player.advance(1.0)
	player.facing = Vector2i.LEFT
	# Walking into the shore opens the way and asks for event 10, which says:
	assert_bool(player.step(Vector2i.LEFT)).is_false()
	await _world.run_script("gp.leave_surfing_state()\ngm.autoplay()\ngp.move_forward()")
	assert_bool(ride.surfing()).is_true()
	player.advance(1.0)
	assert_array([player.cell, ride.mode, player.swims]).is_equal([SHORE, &"", false])
	assert_str(_world.audio.map_role).is_empty()


func test_the_pokemon_s_name_said_in_messages_by_its_index() -> void:
	_party(0)
	_world.party.at(1).nickname = "Splash"
	await _world.run_script("text.set_pknick(actors.at(0))\ntext.set_pknick(actors.at(1), 1)")
	assert_str(_world.texts.format("{pknick_0} {pknick_1}")).is_equal("Lapras Splash")
	await _world.run_script('text.set_pknick("Nessie", 0)')
	assert_str(_world.texts.format("{pknick_0}")).is_equal("Nessie")
	await _world.run_script("text.reset_variables()")
	assert_str(_world.texts.format("{pknick_0}")).is_equal("{pknick_0}")


func test_the_field_move_bar_shows_the_pokemon_and_the_script_waits() -> void:
	_party(1)
	var ended := [false]
	var run := func() -> void:
		await _world.run_script("await hm_bar_animation_on_map(actors.at(1))\nset_gs(9, true)")
		ended[0] = true
	run.call()
	var screen := _world.screens.top() as WgFieldMoveScreen
	assert_object(screen).is_not_null()
	screen.set_process(false)
	assert_str(screen.pokemon.species).is_equal("seel")
	assert_bool(ended[0]).is_false()
	screen.advance(screen.length())
	await get_tree().process_frame
	assert_bool(ended[0]).is_true()
	assert_bool(_world.story.has(&"switch_9")).is_true()
	# No Pokémon: no bar, no wait.
	await _world.run_script("await hm_bar_animation_on_map(null)\nset_gs(10, true)")
	assert_bool(_world.story.has(&"switch_10")).is_true()


func test_the_map_plays_its_sounds_again() -> void:
	var played := [0]
	var audio := RecordingAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	audio.played = played
	_world.events.audio = audio
	await _world.run_script("gm.autoplay()")
	assert_int(played[0]).is_equal(1)


func test_the_look_takes_studio_s_surf_and_bike_sheets_for_the_rides() -> void:
	var folder := _world.sandbox.root + "graphics/characters/"
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in [
		"hero_m_walk",
		"hero_m_surf",
		"hero_m_cycle_roll",
		"hero_m_cycle_stop",
		"hero_m_cycle_roll_to_wheel",
		"hero_m_cycle_wheel"
	]:
		Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(folder + name + ".png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	await _world.run_script('gp.set_appearance_set("hero")')
	var look := _world.player_look.look
	assert_array(look.boy.keys()).is_equal(
		[
			&"walk",
			&"surf",
			&"bike",
			&"acro_bike",
			&"bike_stop",
			&"acro_bike_stop",
			&"wheelie_start",
			&"wheelie"
		]
	)
	assert_object(look.boy[&"wheelie"]).is_not_same(look.boy[&"wheelie_start"])
	assert_object(look.boy[&"bike"]).is_same(look.boy[&"acro_bike"])
	assert_object(look.boy[&"bike_stop"]).is_same(look.boy[&"acro_bike_stop"])
	assert_object(look.boy[&"bike"]).is_not_same(look.boy[&"bike_stop"])


# The reference's swamp sheets; its `_swamp_deep` is shown by no state.
func test_the_look_takes_studio_s_swamp_sheets() -> void:
	var folder := _world.sandbox.root + "graphics/characters/"
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in [
		"hero_m_walk", "hero_m_swamp", "hero_m_swamp_run", "hero_m_deep_swamp_sinking"
	]:
		Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(folder + name + ".png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	await _world.run_script('gp.set_appearance_set("hero")')
	var look := _world.player_look.look
	assert_array(look.boy.keys()).is_equal([&"walk", &"swamp", &"swamp_run", &"sinking"])
	assert_object(look.boy[&"swamp"]).is_not_same(look.boy[&"swamp_run"])


func test_the_look_takes_studio_s_climbing_and_fishing_sheets() -> void:
	var folder := _world.sandbox.root + "graphics/characters/"
	DirAccess.make_dir_recursive_absolute(folder)
	for suffix: String in ["walk", "rockclimb_up", "rockclimb_down", "fish", "surf_fish"]:
		Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(
			folder + "hero_m_" + suffix + ".png"
		)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	await _world.run_script('gp.set_appearance_set("hero")')
	var look := _world.player_look.look
	assert_array(look.boy.keys()).is_equal(
		[&"walk", &"climb_up", &"climb_down", &"fish", &"surf_fish"]
	)
	assert_object(look.boy[&"climb_up"]).is_not_same(look.boy[&"climb_down"])
	assert_object(look.boy[&"fish"]).is_not_same(look.boy[&"surf_fish"])


func _value(number: int) -> int:
	return int(_world.story.value(StringName("variable_%d" % number)))


## Counts the map's sounds played again.
class RecordingAudio:
	extends WgAudioService
	var played: Array

	func play_map_sounds() -> void:
		played[0] += 1
