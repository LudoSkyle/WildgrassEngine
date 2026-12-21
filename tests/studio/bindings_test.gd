extends GdUnitTestSuite

# Studio's switches and variables the engine's state keeps, bound alike in
# a Studio project and in a game made of one: the player's id (variable 1),
# the species seen and caught (2 and 3), Strength off at a warp (switch
# 24), the gender switch, the clock (dating the Pokémon made), diving, the
# paths' costs and the party screen's Move Reminder under switch 47; all
# given back by `release()`.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _StudioBindings := preload("res://addons/wildgrass/studio/studio_bindings.gd")
const _StudioDive := preload("res://addons/wildgrass/studio/studio_dive.gd")

var _world: World
var _bindings: _StudioBindings


func before_test() -> void:
	_world = World.new(self)
	for index in 4:
		var species := WgSpecies.new()
		species.id = StringName("mon%d" % index)
		species.number = 1 + index
		species.forms.append(WgSpeciesForm.new())
		_world.species.register(species)
	_bindings = _StudioBindings.new(_world.services)


func after_test() -> void:
	if _bindings != null:
		_bindings.release()
	_bindings = null
	_world.root.free()
	_world.cleanup()


func _gv(n: int) -> int:
	return int(_world.story.value(StringName("variable_%d" % n)))


func test_variables_2_and_3_count_the_species_seen_and_caught_at_each_mark() -> void:
	assert_array([_gv(2), _gv(3)]).is_equal([0, 0])
	_world.pokedex.see(&"mon0")
	_world.pokedex.see(&"mon0", 1)
	assert_array([_gv(2), _gv(3)]).is_equal([1, 0])
	_world.pokedex.catch(&"mon1")
	_world.pokedex.catch(&"mon2")
	assert_array([_gv(2), _gv(3)]).is_equal([3, 2])


func test_variables_1_to_3_are_written_at_a_new_game_and_on_a_load() -> void:
	_world.story.set_value(&"variable_2", 40)
	_world.story.set_value(&"variable_1", 7)
	_world.save.new_game()
	assert_array([_gv(1), _gv(2), _gv(3)]).is_equal([_world.trainer.id, 0, 0])
	# A save made before the binding: its counts are 0 until read again.
	_world.pokedex.restore({"seen": {"mon0": [0], "mon3": [0]}, "caught": {"mon3": [0]}})
	_world.story.set_value(&"variable_2", 0)
	_world.save.loaded.emit(1)
	assert_array([_gv(2), _gv(3)]).is_equal([2, 1])


func test_variable_1_is_the_id_of_the_one_played_as_the_gender_changes() -> void:
	_world.save.new_game()
	_world.trainer.boy_id = 12345
	_world.story.set_flag(&"switch_1")
	assert_bool(_world.trainer.girl).is_true()
	assert_int(_gv(1)).is_equal(12345 ^ WgTrainerService.GIRL_ID_MASK)
	_world.story.clear_flag(&"switch_1")
	assert_int(_gv(1)).is_equal(12345)


func test_strength_is_off_after_a_warp() -> void:
	_world.story.set_flag(&"switch_24")
	_world.maps.traveller_arrived.emit(Vector2i.DOWN, null)
	assert_bool(_world.story.has(&"switch_24")).is_false()


func test_the_clock_the_dive_and_the_paths_costs_are_bound() -> void:
	_world.story.clear_flag(&"switch_7")
	_world.story.set_value(&"variable_10", 7)
	_world.story.set_value(&"variable_11", 30)
	assert_int(_world.daytime.clock_minute).is_equal(7 * 60 + 30)
	assert_bool(_world.hooks.has(&"interact", _StudioDive.HOOK)).is_true()
	assert_bool(_world.hooks.has(&"path_cost", _StudioBindings.HOOK)).is_true()
	# The game's calendar dates the Pokémon made (Deerling's season).
	_world.story.set_value(&"variable_15", 7)
	_world.story.set_value(&"variable_16", 2)
	assert_dict(_world.pokemon.date.call()).is_equal({"month": 7, "day": 2})


func test_under_switch_47_the_party_screen_offers_the_move_reminder_before_follow_and_give(
) -> void:
	var ids := func(pokemon: WgPokemon) -> Array:
		return _world.party.choices(pokemon).map(
			func(choice: Dictionary) -> Array:
				return [choice["id"], choice["text"], choice["before"]]
		)
	var reminded := _world.pokemon.make(&"mon0", 5)
	reminded.learnt_moves.append(&"growl")
	var nothing := _world.pokemon.make(&"mon1", 5)
	var egg := _world.pokemon.make(&"mon2", 5)
	egg.learnt_moves.append(&"growl")
	egg.steps_left = 5
	assert_array(ids.call(reminded)).is_empty()
	_world.story.set_flag(&"switch_47")
	var reminder := [_StudioBindings.REMINDER, "{text:9009:0}", &"give"]
	assert_array([ids.call(reminded), ids.call(nothing), ids.call(egg)]).is_equal(
		[[reminder], [], []]
	)
	# Before the followers' Follow, as the reference lists them.
	_world.story.set_flag(&"switch_29")
	var shown: Array = ids.call(reminded)
	(
		assert_array(shown.map(func(each: Array) -> StringName: return each[0]))
		. is_equal([_StudioBindings.REMINDER, &"studio_follow"])
	)
	# Taken: the move reminder opens on it.
	_world.screens.register(
		&"move_reminder", "res://addons/wildgrass/party/move_reminder_screen.tscn"
	)
	var take: Callable = _world.party.choices(reminded)[0]["callable"]
	take.call(reminded)
	await await_idle_frame()
	var top := _world.screens.top() as WgMoveReminderScreen
	assert_object(top).is_not_null()
	assert_array([top.pokemon, top.moves]).is_equal([reminded, [&"growl"]])
	top.close()


func test_released_everything_is_given_back() -> void:
	# Kept alive: what it listens to is let go by `release()`, not freed.
	var kept := _bindings
	# The clock too, kept alive: it lets go of what it listens to itself.
	var clock: RefCounted = kept._clock
	_bindings = null
	kept.release()
	assert_bool(_world.hooks.has(&"interact", _StudioDive.HOOK)).is_false()
	assert_bool(_world.hooks.has(&"path_cost", _StudioBindings.HOOK)).is_false()
	assert_bool(_world.daytime.moon_day_source.is_valid()).is_false()
	var today := Time.get_date_dict_from_system()
	var dated: Dictionary = _world.pokemon.date.call()
	assert_array([dated["month"], dated["day"]]).is_equal([today["month"], today["day"]])
	_world.story.set_flag(&"switch_47")
	var reminded := _world.pokemon.make(&"mon0", 5)
	reminded.learnt_moves.append(&"growl")
	assert_array(_world.party.choices(reminded)).is_empty()
	# Switch 1 the story's own again: the trainer no longer follows it.
	_world.story.set_flag(&"switch_1")
	assert_bool(_world.trainer.girl).is_false()
	_world.pokedex.see(&"mon0")
	_world.story.set_flag(&"switch_24")
	_world.maps.traveller_arrived.emit(Vector2i.DOWN, null)
	assert_array([_gv(2), _world.story.has(&"switch_24")]).is_equal([0, true])
	for signal_held: Signal in [
		_world.save.loaded,
		_world.save.new_game_started,
		_world.story.changed,
		_world.daytime.clock_minute_changed,
		_world.pokedex.seen,
		_world.pokedex.caught,
	]:
		assert_array(_studio_connections(signal_held)).is_empty()
	assert_object(clock).is_not_null()


func test_released_a_date_the_game_gave_since_is_kept() -> void:
	var kept := _bindings
	_bindings = null
	var own := func() -> Dictionary: return {"month": 4, "day": 1}
	_world.pokemon.date = own
	kept.release()
	assert_dict(_world.pokemon.date.call()).is_equal({"month": 4, "day": 1})


## The connections of `signal_held` to the Studio layer's objects.
func _studio_connections(signal_held: Signal) -> Array:
	var found: Array = []
	for connection: Dictionary in signal_held.get_connections():
		var target: Object = (connection["callable"] as Callable).get_object()
		var script: Script = target.get_script() if target != null else null
		if script != null and script.resource_path.contains("/studio/"):
			found.append(connection)
	return found
