extends GdUnitTestSuite

# Studio's followers (feature 22): its switches and variables on the line,
# the party screen's Follow and Unfollow, variable 21 sending the player's
# routes to a follower, and the words map 015's scripts read.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioFollowers := preload("res://addons/wildgrass/studio/studio_followers.gd")
const LinePeople := preload("res://addons/wildgrass/studio/studio_line_people.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")
const StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")

var _world: World
var _binding: StudioFollowers
var _first: WgPokemon
var _second: WgPokemon
var _run: World._Run


func before_test() -> void:
	_world = World.new(self)
	var vulpix := WgSpecies.new()
	vulpix.id = &"vulpix"
	vulpix.forms.append(WgSpeciesForm.new())
	vulpix.forms[0].pictures[&"character"] = _world.sheet
	_world.species.register(vulpix)
	_first = _member()
	_second = _member()
	_world.party.add(_first)
	_world.party.add(_second)
	_binding = StudioFollowers.new(_world.services)


func after_test() -> void:
	_binding.release()
	_world.followers.reset()
	_world.root.free()
	_world.cleanup()


func _member() -> WgPokemon:
	var made := WgPokemon.new()
	made.species = &"vulpix"
	made.level = 5
	made.hp = 10
	return made


func _shown() -> Array:
	return _world.followers.line.map(func(shown: WgFollower) -> Variant: return shown.party_pokemon)


func _frames(count: int) -> void:
	for _frame in count:
		await get_tree().process_frame


func test_switches_19_and_29_are_the_line_and_let_s_go_variable_19_its_count() -> void:
	assert_bool(_world.followers.follow_party).is_true()
	assert_array(_shown()).is_empty()
	_world.story.set_value(&"variable_19", 2)
	assert_array(_shown()).is_equal([_first, _second])
	_world.story.clear_flag(&"switch_19")
	assert_bool(_world.followers.enabled).is_false()
	_world.followers.enabled = true
	assert_bool(_world.story.has(&"switch_19")).is_true()
	_world.story.set_flag(&"switch_29")
	assert_bool(_world.followers.follow_chosen).is_true()
	assert_array(_shown()).is_empty()
	_world.followers.follow_chosen = false
	assert_bool(_world.story.has(&"switch_29")).is_false()
	# A new game: the line off, as switch 19 starts; variable 19 read again.
	_world.followers.reset()
	_world.story.set_value(&"variable_19", 1)
	_world.save.new_game_started.emit(1)
	assert_array([_world.followers.enabled, _world.followers.follow_party]).is_equal([false, true])
	assert_int(_world.followers.pokemon_count).is_equal(1)
	_world.followers.reset()
	_world.save.loaded.emit(1)
	assert_array([_world.followers.enabled, _world.followers.pokemon_count]).is_equal([true, 1])
	# Released, the switches are the story's again.
	_binding.release()
	_world.story.clear_flag(&"switch_19")
	assert_bool(_world.followers.enabled).is_true()
	assert_bool(_world.story.has(&"switch_29")).is_false()
	_binding = StudioFollowers.new(_world.services)


func test_after_a_warp_switch_22_keeps_the_line_s_places_once_else_switch_18_keeps_it_waiting(
) -> void:
	var placed := func() -> StringName:
		return StringName(_world.hooks.filter(&"followers_placed", &"behind", [null, &"arrived"]))
	assert_that(placed.call()).is_equal(&"behind")
	_world.story.set_flag(&"switch_22")
	_world.story.set_flag(&"switch_18")
	assert_that(placed.call()).is_equal(&"kept")
	assert_array([_world.story.has(&"switch_22"), _world.story.has(&"switch_18")]).is_equal(
		[false, true]
	)
	assert_that(placed.call()).is_equal(&"waiting")
	assert_bool(_world.story.has(&"switch_18")).is_false()
	assert_that(placed.call()).is_equal(&"behind")
	# Released, the switches say nothing.
	_binding.release()
	_world.story.set_flag(&"switch_22")
	assert_that(placed.call()).is_equal(&"behind")
	assert_bool(_world.story.has(&"switch_22")).is_true()
	_binding = StudioFollowers.new(_world.services)


func test_the_line_turned_on_with_switch_18_on_goes_behind_the_player_inside_too() -> void:
	var shown := func() -> StringName:
		return StringName(_world.hooks.filter(&"followers_placed", &"waiting", [null, &"shown"]))
	assert_that(shown.call()).is_equal(&"waiting")
	_world.story.set_flag(&"switch_18")
	_world.story.set_flag(&"switch_22")
	assert_that(shown.call()).is_equal(&"behind")
	assert_array([_world.story.has(&"switch_18"), _world.story.has(&"switch_22")]).is_equal(
		[true, true]
	)


func test_in_let_s_go_mode_the_party_screen_offers_follow_or_unfollow_before_give() -> void:
	var ids := func(pokemon: WgPokemon) -> Array:
		return _world.party.choices(pokemon).map(
			func(choice: Dictionary) -> Array:
				return [choice["id"], choice["text"], choice["before"]]
		)
	assert_array(ids.call(_first)).is_empty()
	_world.story.set_flag(&"switch_29")
	assert_array(ids.call(_first)).is_equal([[&"studio_follow", "{text:100023:164}", &"give"]])
	var follow: Callable = _world.party.choices(_first)[0]["callable"]
	follow.call(_first)
	assert_object(_world.followers.chosen).is_same(_first)
	assert_array(_shown()).is_equal([_first])
	assert_array(ids.call(_first)).is_equal([[&"studio_unfollow", "{text:100023:165}", &"give"]])
	assert_array(ids.call(_second)).is_equal([[&"studio_follow", "{text:100023:164}", &"give"]])
	var unfollow: Callable = _world.party.choices(_first)[0]["callable"]
	unfollow.call(_first)
	assert_object(_world.followers.chosen).is_null()
	_second.steps_left = 5
	assert_array(ids.call(_second)).is_empty()
	_world.followers.chosen = _second
	assert_array(ids.call(_second)).is_empty()
	_binding.release()
	_world.story.set_flag(&"switch_29")
	assert_array(ids.call(_first)).is_empty()
	_binding = StudioFollowers.new(_world.services)


func test_with_variable_21_the_player_s_route_moves_that_follower_instead() -> void:
	_world.story.set_value(&"variable_19", 2)
	_world.story.set_flag(&"switch_19")
	assert_object(_world.events.character(-1, null)).is_same(_world.player)
	_world.story.set_value(&"variable_21", 3)
	assert_object(_world.events.character(-1, null)).is_same(_world.player)
	_world.story.set_value(&"variable_21", 2)
	var second := _world.followers.at(1)
	assert_object(_world.events.character(-1, null)).is_same(second)
	assert_bool(_world.holds("get_character(-1).walker != gp.walker", null)).is_true()
	var down := WgMoveStep.new()
	down.kind = WgMoveStep.Kind.MOVE_DOWN
	var route := WgMoveRoute.new()
	route.steps.append(down)
	var command := WgEventMoveRoute.new()
	command.character = -1
	command.route = route
	var run := World._Run.new(_world.events)
	run.setup([command] as Array[WgEventCommand], null)
	var from := second.cell
	command.run(run)
	await _frames(40)
	# The follower stepped, the player stood; the follower stays there.
	assert_that(second.cell).is_equal(from + Vector2i.DOWN)
	assert_that(_world.player.cell).is_equal(Vector2i(5, 6))
	assert_bool(second.visible).is_true()
	_world.story.set_value(&"variable_21", 0)
	assert_object(_world.events.character(-1, null)).is_same(_world.player)
	_world.story.set_value(&"variable_21", 2)
	_binding.release()
	assert_object(_world.events.character(-1, null)).is_same(_world.player)
	_binding = StudioFollowers.new(_world.services)


func test_the_follow_me_words_read_who_follows_as_studio_s_pokemon() -> void:
	_world.story.set_value(&"variable_19", 1)
	assert_bool(_world.holds("follow_me.player_pokemon_entities().size() == 1", null)).is_true()
	_world.story.set_value(&"variable_19", 2)
	assert_bool(_world.holds("follow_me.in_lets_go_mode()", null)).is_false()
	# One list's scripts share their memory, as map 015's do.
	_run = World._Run.new(_world.events)
	_run.setup([] as Array[WgEventCommand], null)
	var read := "var fm = follow_me\nmemory['follower'] = fm.player_pokemon_entities()[0]\n"
	await _run.run_script(read + "memory['followers'] = fm.follower_entities()")
	(
		assert_bool(
			_run.check_script("memory['follower'].pokemon == memory['followers'][0].pokemon")
		)
		. is_true()
	)
	assert_bool(_run.check_script("memory['followers'].size() == 2")).is_true()
	assert_bool(_run.check_script("memory['follower'].db_symbol == &'vulpix'")).is_true()
	(
		assert_bool(_world.holds("follow_me.player_pokemon_lets_go_entity().is_empty()", null))
		. is_true()
	)
	# Let's Go mode: the one chosen alone, from `$storage`.
	_world.story.set_flag(&"switch_29")
	assert_bool(_world.holds("follow_me.in_lets_go_mode()", null)).is_true()
	assert_bool(_world.holds("storage.lets_go_follower == null", null)).is_true()
	assert_bool(_world.holds("follow_me.follower_entities().is_empty()", null)).is_true()
	await _world.run_script("storage.lets_go_follower = follow_me.player_pokemon_entities()[1]")
	assert_object(_world.followers.chosen).is_same(_second)
	var chosen := "follow_me.player_pokemon_lets_go_entity()[0].pokemon"
	assert_bool(_world.holds(chosen + " == storage.lets_go_follower.pokemon", null)).is_true()
	assert_bool(_world.holds("follow_me.follower_entities().size() == 1", null)).is_true()
	assert_array(_shown()).is_equal([_second])
	_second.set_hp(0)
	(
		assert_bool(_world.holds("follow_me.player_pokemon_lets_go_entity().is_empty()", null))
		. is_true()
	)
	assert_bool(_world.holds("follow_me.player_pokemon_entities().size() == 1", null)).is_true()
	_second.set_hp(10)
	_world.party.remove(1)
	(
		assert_bool(_world.holds("follow_me.player_pokemon_lets_go_entity().is_empty()", null))
		. is_true()
	)
	await _world.run_script("storage.lets_go_follower = null")
	assert_object(_world.followers.chosen).is_null()
	await _run.run_script("storage.lets_go_follower = memory['follower'].pokemon")
	assert_object(_world.followers.chosen).is_same(_first)


func test_gp_follower_is_who_the_player_leads_else_the_line_s_first() -> void:
	_world.story.set_value(&"variable_19", 0)
	assert_bool(_world.holds("gp.follower == null", null)).is_true()
	_world.story.set_value(&"variable_19", 1)
	assert_object(_follower_of(_world.player)).is_same(_world.followers.at(0))
	var event := _world.event_at(Vector2i(5, 8), 16)
	await _world.run_script("gp.set_follower(get_character(0))", event)
	assert_bool(_world.holds("gp.follower.walker is WgEvent", null)).is_true()
	assert_bool(_world.holds("gp.follower.walker == ge(16).walker", null)).is_true()
	# The line goes on behind the one the player leads.
	assert_object(_world.followers.at(0).leader).is_same(event)
	assert_object(_follower_of(event)).is_same(_world.followers.at(0))
	assert_object(_follower_of(_world.followers.at(0))).is_null()
	await _world.run_script("gp.reset_follower()\ngp.return_to_previous_state()")
	assert_bool(_world.holds("gp.follower.walker == ge(16).walker", null)).is_false()
	assert_object(_follower_of(_world.player)).is_same(_world.followers.at(0))
	assert_object(_world.followers.at(0).leader).is_same(_world.player)
	# The line turned off for a scene: the player leads no one either.
	await _world.run_script("gp.set_follower(get_character(0))", event)
	await _world.run_script("follow_me.smart_disable()")
	assert_object(_world.walkers.led_by(_world.player)).is_null()


## The walker following `leader`, as Studio's `follower` sees it.
func _follower_of(leader: WgWalker) -> WgWalker:
	var view: Variant = StudioCharacter.new(leader, _world.events).follower
	return view.walker if view != null else null


func test_move_toward_player_takes_a_step_closer_along_the_longer_way() -> void:
	var event := _world.event_at(Vector2i(5, 9), 7)
	event.set_process(true)
	await _world.run_script("ge(7).move_toward_player()", event)
	await _frames(40)
	assert_that(event.cell).is_equal(Vector2i(5, 8))
	var near := _world.event_at(Vector2i(2, 5), 8)
	near.set_process(true)
	await _world.run_script("ge(8).move_toward_player()", near)
	await _frames(40)
	assert_that(near.cell).is_equal(Vector2i(3, 5))


## `Data/Actors.rxdata` in the sandbox, actors 1 to 3, and their sheets.
func _actors() -> void:
	var root := _world.sandbox.root
	_world.sandbox.set_setting("wildgrass/paths/data", root + "Data/")
	_world.sandbox.set_setting("wildgrass/paths/graphics", root + "graphics/")
	DirAccess.make_dir_recursive_absolute(root + "Data")
	DirAccess.make_dir_recursive_absolute(root + "graphics/characters")
	var listed: Array = [null]
	for index in 3:
		listed.append(
			{
				"class": "RPG::Actor",
				"id": index + 1,
				"name": "Actor",
				"character_name": ["", "rival", "friend"][index]
			}
		)
	var file := FileAccess.open(root + "Data/Actors.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of(listed))
	file.close()
	# Each sheet as wide as its name is long, to tell them apart.
	for sheet_name: String in ["rival", "friend", "disguise"]:
		Image.create(sheet_name.length() * 4, 64, false, Image.FORMAT_RGBA8).save_png(
			root + "graphics/characters/%s.png" % sheet_name
		)


func _people() -> Array:
	var names := []
	for follower: WgFollower in _world.followers.line:
		var person := follower as LinePeople.Person
		if person != null:
			var sheet := (person.get_node(^"Sprite") as WgCharacterSprite).sheet
			names.append([person.actor, floori(sheet.get_width() / 4.0) if sheet != null else 0])
	return names


func test_variable_18_has_the_project_s_actors_from_the_second_follow_before_the_pokemon() -> void:
	_actors()
	_world.story.set_value(&"variable_19", 1)
	_world.story.set_value(&"variable_18", 2)
	assert_array(_people()).is_equal([[2, 5], [3, 6]])
	assert_object(_world.followers.at(2).party_pokemon).is_same(_first)
	var rival := _world.followers.at(0)
	# One the project has not is passed over.
	_world.story.set_value(&"variable_18", 9)
	assert_array(_people()).is_equal([[2, 5], [3, 6]])
	_world.story.set_value(&"variable_18", 1)
	assert_array(_people()).is_equal([[2, 5]])
	assert_object(_world.followers.at(0)).is_same(rival)
	# An event gives the actor another sheet.
	await _world.run_script("set_value(&'studio_actor_2_sheet', 'disguise')")
	assert_array(_people()).is_equal([[2, 8]])
	var words := "follow_me.human_entities()[0].character_name == 'disguise'"
	assert_bool(_world.holds(words, null)).is_true()
	# Not saved but by the variable: back on a load, gone with a new game's.
	assert_array(_world.followers.state()["people"]).is_empty()
	assert_array(_world.logged_lines("made in code")).is_empty()
	_world.followers.restore(_world.followers.state())
	assert_array(_people()).is_empty()
	_world.save.loaded.emit(1)
	assert_array(_people()).is_equal([[2, 8]])
	_binding.release()
	assert_array(_people()).is_empty()
	_binding = StudioFollowers.new(_world.services)
	_world.story.set_value(&"variable_18", 0)
	assert_array(_people()).is_empty()


func test_a_game_made_of_the_project_reads_its_actors_from_the_import() -> void:
	_actors()
	var root := _world.sandbox.root
	var kept := root + "studio/actors.json"
	assert_str(LinePeople.write(root + "Data", kept)).is_equal(kept)
	assert_str(LinePeople.write(root + "none", root + "none.json")).is_empty()
	DirAccess.remove_absolute(root + "Data/Actors.rxdata")
	_binding.people.file = kept
	_world.story.set_value(&"variable_18", 1)
	assert_array(_people()).is_equal([[2, 5]])


func test_variable_20_has_the_other_party_s_follow_after_the_player_s() -> void:
	_world.party.add(_member())
	_world.story.set_value(&"variable_19", 1)
	_world.story.set_value(&"variable_20", 1)
	assert_array(_shown()).is_equal([_first])
	await _world.run_script("steal_pokemon([1, 2])")
	assert_int(_world.followers.line.size()).is_equal(2)
	assert_array(_world.followers.guests).has_size(1)
	assert_bool(_world.holds("follow_me.other_pokemon_entities().size() == 1", null)).is_true()
	assert_bool(_world.holds("follow_me.follower_entities().size() == 2", null)).is_true()
	_world.story.set_value(&"variable_20", 5)
	assert_int(_world.followers.line.size()).is_equal(3)
	_world.followers.restore(_world.followers.state())
	_world.save.loaded.emit(1)
	assert_int(_world.followers.line.size()).is_equal(3)
	await _world.run_script("retrieve_stolen_pokemon()")
	assert_array(_shown()).is_equal([_first])


func test_while_variable_21_is_set_the_line_does_not_follow_the_player() -> void:
	_world.story.set_value(&"variable_19", 1)
	_world.followers.enabled = true
	_world.story.set_value(&"variable_21", 1)
	assert_bool(_world.followers.held).is_true()
	_world.followers.held = false
	_world.save.loaded.emit(1)
	assert_bool(_world.followers.held).is_true()
	_world.story.set_value(&"variable_21", 0)
	assert_bool(_world.followers.held).is_false()
	_world.story.set_value(&"variable_21", 1)
	_binding.release()
	assert_bool(_world.followers.held).is_false()
	_binding = StudioFollowers.new(_world.services)


func test_the_follow_me_words_set_the_line_and_reach_each_follower() -> void:
	_actors()
	await _world.run_script(
		(
			"follow_me.enabled = true\nfollow_me.human_count = 1\n"
			+ "follow_me.pokemon_count = 2\nfollow_me.other_pokemon_count = 3"
		)
	)
	assert_int(_world.followers.line.size()).is_equal(3)
	assert_bool(_world.followers.enabled).is_true()
	assert_bool(_world.holds("follow_me.enabled and follow_me.human_count == 1", null)).is_true()
	assert_bool(_world.holds("follow_me.pokemon_count == 2", null)).is_true()
	assert_bool(_world.holds("follow_me.other_pokemon_count == 3", null)).is_true()
	# At most the line's last, at least none.
	await _world.run_script("follow_me.selected_follower = 9")
	assert_bool(_world.holds("follow_me.selected_follower == 3", null)).is_true()
	await _world.run_script("follow_me.selected_follower = -1")
	assert_bool(_world.holds("follow_me.selected_follower == 0", null)).is_true()
	assert_bool(_world.holds("follow_me.get_follower(9).walker == gp.walker", null)).is_true()
	assert_bool(_world.holds("follow_me.is_player_follower(gp)", null)).is_false()
	(
		assert_bool(_world.holds("follow_me.is_player_follower(follow_me.get_follower(1))", null))
		. is_true()
	)
	await _world.run_script("follow_me.set_positions([[2, 3, 6], [4, 4, 8]])")
	var first := _world.followers.at(0)
	var second := _world.followers.at(1)
	await _frames(3)
	assert_array([first.cell, first.facing, first.visible]).is_equal(
		[Vector2i(2, 3), Vector2i.RIGHT, true]
	)
	assert_array([second.cell, second.facing]).is_equal([Vector2i(4, 4), Vector2i.UP])
	await _world.run_script("follow_me.set_positions([1, 1, 2])")
	assert_that(first.cell).is_equal(Vector2i(1, 1))
	await _world.run_script("follow_me.each_follower(func(c): c.direction = 4)")
	assert_array([first.facing, second.facing]).is_equal([Vector2i.LEFT, Vector2i.LEFT])
	await _world.run_script("follow_me.set_player_follower_particles(false)")
	assert_array([first.ground_particles, second.ground_particles]).is_equal([false, false])
	await _world.run_script("follow_me.lets_go_mode = true")
	assert_bool(_world.followers.follow_chosen).is_true()
	assert_bool(_world.holds("follow_me.lets_go_mode", null)).is_true()
