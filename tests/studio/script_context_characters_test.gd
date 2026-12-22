extends GdUnitTestSuite

# Studio's words for events' scripts (feature 22), on characters: where they
# stand, what they see, how they are drawn, follow, animate, wait and move,
# the view, the trainer and the player's look.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const Moves := preload("res://tests/events/moves_test.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const StudioScene := preload("res://addons/wildgrass/studio/studio_scene.gd")
const StudioBattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")

var _world: World
var _player: WgWalker
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_player = _world.player
	_sheet = _world.sheet


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_characters_as_studio_sees_them_from_their_map_s_origin() -> void:
	var event := _world.event_at(Vector2i(2, 3), 3)
	assert_bool(_world.holds("gp.x == 5 and gp.y == 6 and gp.direction == 8", event)).is_true()
	(
		assert_bool(
			_world.holds(
				(
					"ge().x == 2 and get_character(3).y == 3 and ge(3).direction "
					+ "== 2 and get_character(-1) != null"
				),
				event
			)
		)
		. is_true()
	)
	assert_bool(_world.holds("ge(9) == null", event)).is_true()
	await _world.run_script("gp.moveto(1, 1)\ngp.direction = 6\nge().moveto(4, 4)", event)
	assert_that(_player.cell).is_equal(Vector2i(1, 1))
	assert_that(_player.facing).is_equal(Vector2i.RIGHT)
	assert_that(event.cell).is_equal(Vector2i(4, 4))


func test_characters_are_counted_from_their_map_s_origin_not_the_world_s() -> void:
	_world.maps.current.position = Vector2(32, 16)
	_player.place_at(Vector2i(7, 7))
	var event := _world.event_at(Vector2i(2, 3), 3)
	(
		assert_bool(_world.holds("gp.x == 5 and gp.y == 6 and ge().x == 2 and ge().y == 3", event))
		. is_true()
	)
	await _world.run_script("gp.moveto(1, 1)", event)
	assert_that(_player.cell).is_equal(Vector2i(3, 2))


func test_seeing_the_player_as_studio_s_words_say() -> void:
	var watcher := _world.event_at(Vector2i(5, 2), 1)
	# A Pokémon able to fight: a trainer sees the player (feature 33).
	var able := WgPokemon.new()
	able.hp = 10
	_world.party.add(able)
	(
		assert_bool(
			_world.holds(
				"player_spotted(4) and trainer_spotted(4) and not player_spotted(3)", watcher
			)
		)
		. is_true()
	)
	assert_bool(_world.holds("player_spotted_directional({up = 1, down = 4})", watcher)).is_true()
	assert_bool(_world.holds("player_spotted_directional({up = 4, down = 2})", watcher)).is_false()
	(
		assert_bool(
			_world.holds(
				'detect_player(4, &"down") and detect_player(4, 2) and not detect_player(4, &"up")',
				watcher
			)
		)
		. is_true()
	)
	(
		assert_bool(
			_world.holds(
				(
					"detect_player_rect(0, 4) and detect_player_circle(16) and "
					+ "not detect_player_circle(15)"
				),
				watcher
			)
		)
		. is_true()
	)
	_player.place_at(Vector2i(6, 4))
	assert_bool(_world.holds("player_spotted_rect(4, 1)", watcher)).is_true()
	assert_int(_world.events.commons.wanted).is_equal(2)


func test_no_one_sees_the_player_while_switch_75_is_on() -> void:
	var watcher := _world.event_at(Vector2i(5, 2), 1)
	var able := WgPokemon.new()
	able.hp = 10
	_world.party.add(able)
	_world.story.set_flag(&"switch_75")
	for words: String in [
		"player_spotted(4)",
		"trainer_spotted(4)",
		"player_spotted_directional({up = 4, down = 4})",
		'detect_player(4, &"down")',
		"detect_player_rect(0, 4)",
		"detect_player_circle(16)",
	]:
		assert_bool(_world.holds(words, watcher)).override_failure_message(words).is_false()
	_player.place_at(Vector2i(6, 4))
	assert_bool(_world.holds("player_spotted_rect(4, 1)", watcher)).is_false()
	assert_bool(_world.holds("trainer_spotted_rect(4, 1)", watcher)).is_false()
	assert_int(_world.events.commons.wanted).is_equal(0)
	_world.story.clear_flag(&"switch_75")
	assert_bool(_world.holds("player_spotted_rect(4, 1)", watcher)).is_true()


func test_in_the_safari_no_sight_spots_the_player_and_a_player_spotted_stops_running() -> void:
	var watcher := _world.event_at(Vector2i(5, 2), 1)
	var able := WgPokemon.new()
	able.hp = 10
	_world.party.add(able)
	_world.story.set_value(&"variable_50", 5)
	for words: String in [
		"player_spotted(4)",
		"trainer_spotted(4)",
		"player_spotted_directional({up = 4, down = 4})",
	]:
		assert_bool(_world.holds(words, watcher)).override_failure_message(words).is_false()
	# The lines, rectangles and circles see it still, as the reference's.
	assert_bool(_world.holds('detect_player(4, &"down")', watcher)).is_true()
	_player.place_at(Vector2i(6, 4))
	assert_bool(_world.holds("player_spotted_rect(4, 1)", watcher)).is_false()
	assert_bool(_world.holds("trainer_spotted_rect(4, 1)", watcher)).is_false()
	assert_int(_world.events.commons.wanted).is_equal(0)
	# Out of the Safari: spotted, switch 52 (running) turns off.
	_world.story.set_value(&"variable_50", 0)
	for words: String in [
		"player_spotted_rect(4, 1)",
		"trainer_spotted_rect(4, 1)",
	]:
		_world.story.set_flag(&"switch_52")
		assert_bool(_world.holds(words, watcher)).override_failure_message(words).is_true()
		assert_bool(_world.story.has(&"switch_52")).override_failure_message(words).is_false()
	_player.place_at(Vector2i(5, 5))
	for words: String in [
		"player_spotted(4)",
		"trainer_spotted(4)",
		"player_spotted_directional({up = 4, down = 4})",
	]:
		_world.story.set_flag(&"switch_52")
		assert_bool(_world.holds(words, watcher)).override_failure_message(words).is_true()
		assert_bool(_world.story.has(&"switch_52")).override_failure_message(words).is_false()
	# Not spotted, it runs on.
	_world.story.set_flag(&"switch_52")
	assert_bool(_world.holds("player_spotted(2)", watcher)).is_false()
	assert_bool(_world.story.has(&"switch_52")).is_true()


func test_a_trainer_does_not_see_a_player_with_no_pokemon_able_to_fight() -> void:
	var watcher := _world.event_at(Vector2i(5, 2), 1)
	var fainted := WgPokemon.new()
	_world.party.add(fainted)
	# Any watcher sees it: an event may stop a player that has none.
	assert_bool(_world.holds("player_spotted(4)", watcher)).is_true()
	assert_bool(_world.holds("trainer_spotted(4)", watcher)).is_false()
	_player.place_at(Vector2i(6, 4))
	assert_bool(_world.holds("trainer_spotted_rect(4, 1)", watcher)).is_false()
	assert_int(_world.events.commons.wanted).is_equal(0)
	assert_bool(_world.holds("player_spotted_rect(4, 1)", watcher)).is_true()
	_world.events.commons.wanted = 0
	fainted.hp = 10
	assert_bool(_world.holds("trainer_spotted_rect(4, 1)", watcher)).is_true()
	_player.place_at(Vector2i(5, 6))
	assert_bool(_world.holds("trainer_spotted(4)", watcher)).is_true()


func test_a_character_lifted_and_its_shadow_in_studio_s_screen_units() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	_player.add_child(_shadow_of())
	await _world.run_script(
		(
			"gp.offset_screen_y -= 16\ngp.offset_shadow_screen_y = "
			+ "gp.offset_screen_y\nget_character(4).offset_screen_x = "
			+ "6\ngp.shadow_disabled = true"
		),
		event
	)
	(
		assert_array(
			[_player.look_offset, _player.shadow_offset, _player.shadow_shown, event.look_offset]
		)
		. is_equal([Vector2(0, -8), Vector2(0, -8), false, Vector2(3, 0)])
	)
	(
		assert_bool(
			_world.holds(
				(
					"gp.offset_screen_y == -16 and gp.offset_shadow_screen_y == "
					+ "-16 and ge(4).offset_screen_x == 6 and gp.shadow_disabled"
				),
				event
			)
		)
		. is_true()
	)
	(
		assert_bool(
			_world.holds(
				(
					"ge(4).offset_screen_y == 0 and ge(4).offset_shadow_screen_x "
					+ "== 0 and not ge(4).shadow_disabled"
				),
				event
			)
		)
		. is_true()
	)
	await _world.run_script(
		"gp.offset_screen_y = null\ngp.offset_shadow_screen_x = 3\ngp.leave_cycling_state()", event
	)
	assert_array([_player.look_offset, _player.shadow_offset]).is_equal(
		[Vector2.ZERO, Vector2(1.5, -8)]
	)


func test_a_character_s_opacity_as_studio_s_scripts_set_it_its_page_set_again_gives_it_back(
) -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	var sprite := event.get_node(event.sprite) as CanvasItem
	await _world.run_script("get_character(4).opacity = 0", event)
	assert_float(sprite.modulate.a).is_equal(0.0)
	assert_bool(_world.holds("ge(4).opacity == 0 and gp.opacity == 255", event)).is_true()
	event.apply_page(event.page)
	assert_float(sprite.modulate.a).is_equal(1.0)


func test_a_character_looks_to_an_event_by_its_number_or_itself_along_the_longer_gap() -> void:
	var near := _world.event_at(Vector2i(2, 3), 4)
	_world.event_at(Vector2i(9, 5), 5)
	_world.event_at(Vector2i(1, 7), 6)
	await _world.run_script("gp.look_to(5)", near)
	assert_that(_player.facing).is_equal(Vector2i.RIGHT)
	await _world.run_script("gp.look_to(6)", near)
	assert_that(_player.facing).is_equal(Vector2i.LEFT)
	# As far across as down: up.
	await _world.run_script("gp.look_to(get_character(4))", near)
	assert_that(_player.facing).is_equal(Vector2i.UP)
	await _world.run_script("gp.look_to(9)\ngp.look_to(null)", near)
	assert_that(_player.facing).is_equal(Vector2i.UP)


func test_a_character_s_z_under_1_draws_it_below_from_2_up_raises_it_1_puts_it_down() -> void:
	var event := _world.event_at(Vector2i(2, 3), 7)
	await _world.run_script("ge(7).z = 0", event)
	assert_array([event.below, event.z_index]).is_equal([true, -1])
	assert_bool(_world.holds("ge(7).z == 0 and gp.z == 1", event)).is_true()
	await _world.run_script("ge(7).z = -1\ngp.z = 5", event)
	assert_array([event.below, _player.below, _player.height, _player.level]).is_equal(
		[true, false, 5, 0]
	)
	assert_bool(_world.holds("ge(7).z == 0 and gp.z == 5", event)).is_true()
	_player.place_at(_player.cell, 1)
	await _world.run_script("ge(7).z = 1\ngp.z = 1", event)
	assert_array([event.below, event.z_index, _player.height, _player.level]).is_equal(
		[false, 0, 0, 0]
	)
	assert_bool(_world.holds("gp.z == 1", event)).is_true()


func test_reset_follower_puts_the_player_s_line_back() -> void:
	var vulpix := WgSpecies.new()
	vulpix.id = &"vulpix"
	vulpix.forms.append(WgSpeciesForm.new())
	vulpix.forms[0].pictures[&"character"] = _sheet
	_world.species.register(vulpix)
	var pokemon := _world.followers.follow_pokemon(&"vulpix")
	pokemon.place_at(Vector2i(9, 9))
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script("ge(4).reset_follower()", event)
	assert_that(pokemon.cell).is_equal(Vector2i(9, 9))
	await _world.run_script("gp.reset_follower()", event)
	assert_that(pokemon.cell).is_equal(_player.cell)
	_world.followers.reset()


func test_gm_nudges_the_view_in_studio_s_map_units() -> void:
	await _world.run_script(
		"gm.scroll_up(16)\ngm.scroll_left(256)\ngm.scroll_right(64)\ngm.scroll_down(8)"
	)
	assert_that(_world.screen.scroll_offset).is_equal(Vector2(-24, -1))


func test_a_picture_s_sprite_waits_for_its_gif_holds_its_loop_and_moves_it_on() -> void:
	var frames: Array[Image] = []
	for index in 2:
		frames.append(Image.create(2, 2, false, Image.FORMAT_RGBA8))
	frames[1].fill(Color.RED)
	var picture := "scene.spriteset.sprite_picture(2)"
	assert_bool(_world.holds(picture + ".gif_done()", null)).is_true()
	_world.screen.show_picture(2, WgAnimatedPicture.from_frames(frames, PackedFloat64Array([0, 1])))
	assert_bool(_world.holds(picture + ".gif_done()", null)).is_false()
	await _world.run_script(picture + ".gif_loop_disabled = true\n" + picture + ".update()")
	assert_bool(_world.screen.is_picture_looping(2)).is_false()
	assert_bool(_world.holds(picture + ".gif_loop_disabled", null)).is_true()
	assert_int(_world.screen.picture(2)["frame"]).is_equal(0)
	await _world.run_script(picture + ".update()")
	assert_bool(_world.holds(picture + ".gif_done()", null)).is_true()
	await _world.run_script(picture + ".gif_loop_disabled = false")
	assert_bool(_world.screen.is_picture_looping(2)).is_true()
	assert_bool(_world.holds(picture + ".gif_loop_disabled", null)).is_false()
	# With no screen, as the reference with no GIF: done, nothing held.
	var alone := StudioScene.PictureSprite.new(null, 2)
	alone.gif_loop_disabled = true
	alone.update()
	assert_array([alone.gif_done(), alone.gif_loop_disabled]).is_equal([true, false])


func test_follow_me_turns_the_line_off_and_back_as_it_was() -> void:
	await _world.run_script("follow_me.smart_disable()")
	assert_bool(_world.followers.enabled).is_false()
	await _world.run_script("follow_me.smart_enable()")
	assert_bool(_world.followers.enabled).is_true()
	# As the reference's, what was remembered stays: the line comes back on.
	_world.followers.enabled = false
	await _world.run_script("follow_me.smart_disable()\nfollow_me.smart_enable()")
	assert_bool(_world.followers.enabled).is_true()
	_world.story.clear_flag(&"switch_98")
	_world.followers.enabled = false
	await _world.run_script("follow_me.smart_disable()\nfollow_me.smart_enable()")
	assert_bool(_world.followers.enabled).is_false()
	_world.followers.enabled = true
	await _world.run_script("follow_me.smart_disable()")
	assert_bool(_world.story.has(&"switch_98")).is_true()
	_world.followers.enabled = false
	await _world.run_script(
		"follow_me.update()\nfollow_me.reset_position()\nfollow_me.smart_enable()"
	)
	assert_bool(_world.followers.enabled).is_true()


func test_a_sheet_animated_as_studio_shares_its_duration_out() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script(
		"get_character(4).animate_from_charset([0, 1], 20, {reverse = true})", event
	)
	# Eight cells, 20 frames: 3 ticks each, from the last backwards.
	var sprite := event.get_node("Sprite") as AnimatedSprite2D
	assert_array([sprite.animation, sprite.frame, event.facing]).is_equal(
		[&"walk_left", 3, Vector2i.LEFT]
	)
	for _tick in 2:
		event.advance(1.0 / 60.0)
	assert_int(sprite.frame).is_equal(3)
	event.advance(1.0 / 60.0)
	assert_int(sprite.frame).is_equal(2)
	await _world.run_script(
		"animate_from_charset([2], 8, {repeat = 3, last_frame_delay = true, reset_at_end = true})",
		event
	)
	assert_bool(event.is_sheet_animation_ending()).is_true()
	assert_array([sprite.animation, sprite.frame]).is_equal([&"walk_right", 0])
	await _world.run_script("ge(4).cancel_charset_animation()", event)
	assert_bool(event.is_sheet_animating()).is_false()


func test_the_player_hands_its_pokemon_over_and_takes_them_back_on_its_pokecenter_sheet() -> void:
	var walk := ImageTexture.create_from_image(Image.create(128, 128, false, Image.FORMAT_RGBA8))
	var pose := ImageTexture.create_from_image(Image.create(128, 128, false, Image.FORMAT_RGBA8))
	var player := WgWalker.new()
	player.walkers = _world.walkers
	player.position = _world.tiles.center_of(Vector2i(3, 3))
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	sprite.sheet = walk
	player.add_child(sprite)
	_world.maps.current.entities_node().add_child(player)
	player.set_process(false)
	player.facing = Vector2i.UP
	_world.maps.traveller = player
	_world.trainer.reset()
	var look := WgPlayerLook.new()
	look.boy.assign({&"walk": walk, &"pokecenter": pose})
	_world.player_look.set_look(look)
	# A drawing each 12 ticks; the look keeps off the pose meanwhile.
	var seen := func(ticks: Array) -> Array:
		var found := []
		for tick in 61:
			if tick in ticks:
				found.append([sprite.sheet == pose, sprite.frame, player.facing])
			player.advance(1.0 / 60.0)
			_world.player_look.apply()
		return found
	await _world.run_script("gp.enter_in_giving_pokemon_state()")
	assert_array(await seen.call([0, 12, 36, 48, 60])).is_equal(
		[
			[true, 0, Vector2i.DOWN],
			[true, 1, Vector2i.DOWN],
			[true, 3, Vector2i.DOWN],
			[true, 3, Vector2i.LEFT],
			[false, 0, Vector2i.UP]
		]
	)
	assert_bool(player.is_posing()).is_false()
	await _world.run_script("gp.enter_in_taking_pokemon_state()")
	assert_array(await seen.call([0, 36, 48, 60])).is_equal(
		[
			[true, 3, Vector2i.LEFT],
			[true, 0, Vector2i.LEFT],
			[true, 0, Vector2i.DOWN],
			[false, 0, Vector2i.UP]
		]
	)
	# Stopped, it stands as before at once.
	await _world.run_script("gp.enter_in_giving_pokemon_state()")
	player.stop_sheet_animation()
	assert_array([sprite.sheet == walk, player.facing, player.is_posing()]).is_equal(
		[true, Vector2i.UP, false]
	)
	# Another character, though the look has the pose; a look without it:
	# nothing.
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script("ge(4).enter_in_taking_pokemon_state()", event)
	assert_array([event.is_sheet_animating(), event.is_posing()]).is_equal([false, false])
	look.boy.erase(&"pokecenter")
	await _world.run_script("gp.enter_in_giving_pokemon_state()")
	assert_bool(player.is_sheet_animating()).is_false()
	assert_array(_world.logged).contains(
		["WARN not handled yet: the player's Pokémon centre pose (no pokecenter sheet)"]
	)


func test_waiting_for_a_character_by_studio_s_numbers() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	await run.run_script("wait_event(0)\nwait_event()\nwait_charset_animation(4)")
	assert_int(run.holds.size()).is_equal(3)
	(
		assert_array(run.holds.map(func(until: Callable) -> bool: return until.call()))
		. is_equal([false, false, false])
	)
	_world.events.routes.force_route(_player, Moves.route([WgMoveStep.Kind.MOVE_LEFT]))
	event.animate_sheet([Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i], 5)
	(
		assert_array(run.holds.map(func(until: Callable) -> bool: return until.call()))
		. is_equal([true, false, true])
	)


func test_paths_as_studio_asks_for_them() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script(
		(
			"get_character(4).find_path({to = [7, 3], radius = 1, tries "
			+ '= &"infinity", running = true})'
		),
		event
	)
	var path := _world.events.routes._movers[event].path
	assert_array([path.target_cell, path.radius, path.tries, path.running]).is_equal(
		[Vector2i(7, 3), 1, -1, true]
	)
	# From the map's origin, not the world's.
	_world.maps.current.position = Vector2(32, 16)
	await _world.run_script("get_character(4).find_path({to = [7, 3]})", event)
	assert_that(_world.events.routes._movers[event].path.target_cell).is_equal(Vector2i(9, 4))
	_world.maps.current.position = Vector2.ZERO
	await _world.run_script("find_path({to = gp})", event)
	assert_object(_world.events.routes._movers[event].path.target).is_same(_player)
	await _world.run_script("stop_path()", event)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	await _world.run_script("gp.find_path({to = [5, 1]})\ngp.stop_path()", event)
	assert_bool(_world.events.routes.is_forced(_player)).is_false()


func test_a_character_set_to_follow_and_the_line_let_go() -> void:
	var first := _world.event_at(Vector2i(2, 3), 4)
	var second := _world.event_at(Vector2i(2, 4), 5)
	await _world.run_script("get_character(4).set_follower(gp)\nge(5).set_follower(ge(4))", first)
	assert_array([_world.walkers.led_by(first), _world.walkers.led_by(second)]).is_equal(
		[_player, first]
	)
	await _world.run_script("ge(5).reset_follower()", first)
	assert_array([_world.walkers.led_by(first), _world.walkers.led_by(second)]).is_equal(
		[null, null]
	)
	await _world.run_script(
		"get_character(4).set_follower(gp)\nget_character(4).set_follower(null)", first
	)
	assert_object(_world.walkers.led_by(first)).is_null()


func test_a_route_s_step_animates_and_waits_for_the_character_moving() -> void:
	_world.events.routes.run_step_script(
		_player, "animate_from_charset([3], 8)\nwait_charset_animation()"
	)
	assert_bool(_player.is_sheet_animating()).is_true()
	assert_bool(_player.wait_for_sheet).is_true()


func test_emotions_as_studio_shows_them_and_waits() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	_player.add_child(_shadow_of())
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	_player.add_child(sprite)
	var feeling := WgParticle.new()
	feeling.enter = WgParticleState.new()
	feeling.enter.actions = [{"texture": _sheet, "offset_y": 10}]
	_world.particles._loaded[&"joy"] = feeling
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	await run.run_script('emotion(&"joy", -1, 20, {oy_offset = 6})')
	var shown := _world.particles.shown[0]
	assert_array([shown.walker, shown.offset.y, run.wait_left]).is_equal(
		[_player, 16.0, 20.0 / 60.0]
	)
	# Ruby's `emotion(:joy, wait=70, oy_offset: 4)`: 70 is the character; none.
	run.wait_left = 0.0
	await run.run_script('emotion(&"joy", 70, {oy_offset = 4})')
	assert_array([_world.particles.shown.size(), run.wait_left]).is_equal([1, 0.0])
	# Its keyword arguments in place of the wait: the wait is Studio's 34.
	await run.run_script('emotion(&"joy", -1, {oy_offset = 4})')
	assert_array([_world.particles.shown[1].offset.y, run.wait_left]).is_equal([14.0, 34.0 / 60.0])
	_world.particles.shown.pop_back()
	await run.run_script('emotion(&"joy")\nemotion_on_multiple_npc(&"joy", [-1, 4], 50)')
	(
		assert_array(
			_world.particles.shown.map(
				func(item: WgParticlesService.Shown) -> WgWalker: return item.walker
			)
		)
		. is_equal([_player, event, _player, event])
	)
	assert_float(run.wait_left).is_equal_approx(50.0 / 60.0, 0.0001)
	# A character's: its route waits.
	_world.events.routes.force_route(event, Moves.route([WgMoveStep.Kind.WAIT]))
	await _world.run_script('ge(4).emotion(&"joy", 12, {oy_offset = 2})', event)
	(
		assert_array(
			[_world.particles.shown.size(), _world.events.routes._movers[event]._wait_ticks]
		)
		. is_equal([5, 12])
	)
	# A route's step imposed on the event, as Ruby's `emotion(:joy, wait=70,
	# oy_offset: 4)` is written: `ge()` is the event moving, 70 its wait.
	_world.events.routes.force_route(event, Moves.route([WgMoveStep.Kind.WAIT]))
	_world.events.routes.run_step_script(event, 'ge().emotion(&"joy", 70, {oy_offset = 4})')
	(
		assert_array(
			[
				_world.particles.shown.size(),
				_world.particles.shown[5].walker,
				_world.particles.shown[5].offset.y,
				_world.events.routes._movers[event]._wait_ticks
			]
		)
		. is_equal([6, event, 14.0, 70])
	)


func test_the_trainer_and_the_player_s_look_as_studio_s_scripts_set_them() -> void:
	_world.trainer.reset()
	await _world.run_script('game_trainer.define_gender(true)\ngame_trainer.name = "Lyra"')
	(
		assert_array([_world.trainer.girl, _world.trainer.girl_name, _world.story.has(&"switch_1")])
		. is_equal([true, "Lyra", true])
	)
	assert_bool(_world.holds('game_trainer.name == "Lyra"', null)).is_true()
	await _world.run_script("game_trainer.set_gender(false)")
	assert_array([_world.trainer.girl, _world.story.has(&"switch_1")]).is_equal([false, false])
	var folder := _world.sandbox.root + "graphics/characters/"
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in ["player_m_walk", "player_f_walk", "player_f_run"]:
		Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(folder + name + ".png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script('ge(4).set_appearance_set("player")', event)
	assert_object(_world.player_look.look).is_null()
	assert_bool(_world.story.has_value(StudioBattlePlayer.APPEARANCE_SET)).is_false()
	await _world.run_script('gp.set_appearance_set("player")', event)
	var look := _world.player_look.look
	# Kept for the player's picture in battle.
	assert_str(str(_world.story.value(StudioBattlePlayer.APPEARANCE_SET))).is_equal("player")
	assert_array([look.boy.keys(), look.girl.keys()]).is_equal([[&"walk"], [&"walk", &"run"]])


func test_the_look_set_gives_the_trainer_card_s_picture_a_boy_s_a_girl_s_or_one_for_both() -> void:
	var graphics := _world.sandbox.root + "graphics/"
	DirAccess.make_dir_recursive_absolute(graphics + "characters")
	DirAccess.make_dir_recursive_absolute(graphics + "interface/tcard")
	Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(
		graphics + "characters/player_m_walk.png"
	)
	for picture: Array in [["player_m", 80], ["player_f", 96], ["hero", 72]]:
		Image.create(picture[1], picture[1], false, Image.FORMAT_RGBA8).save_png(
			graphics + "interface/tcard/%s.png" % picture[0]
		)
	_world.sandbox.set_setting("wildgrass/paths/graphics", graphics)
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script('gp.set_appearance_set("player")', event)
	var look := _world.player_look.look
	assert_array([look.boy.keys(), look.girl.keys()]).is_equal([[&"walk", &"card"], [&"card"]])
	assert_array([look.boy[&"card"].get_size(), look.girl[&"card"].get_size()]).is_equal(
		[Vector2(80, 80), Vector2(96, 96)]
	)
	# The card's is not a sheet: a look without its walk keeps none.
	assert_object(look.sheet(true, &"walk")).is_null()
	await _world.run_script('gp.set_appearance_set("hero")', event)
	look = _world.player_look.look
	assert_array([look.boy[&"card"].get_size(), look.girl[&"card"].get_size()]).is_equal(
		[Vector2(72, 72), Vector2(72, 72)]
	)
	await _world.run_script('gp.set_appearance_set("nobody")', event)
	assert_bool(_world.player_look.look.boy.has(&"card")).is_false()


func _shadow_of() -> Sprite2D:
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	return shadow


func test_a_route_s_step_wanders_and_is_put_as_studio_s_words_say() -> void:
	var event := _world.event_at(Vector2i(5, 9), 3)
	# The zone's ends either way round: columns 4 to 6, row 2; its centre
	# (5, 2) is up.
	_world.events.routes.run_step_script(event, "move_random_within_zone(6, 4, 2, 2)")
	assert_bool(event.is_moving).is_true()
	assert_that(event.facing).is_equal(Vector2i.UP)
	# On the zone's right end: only a step left keeps it in.
	var inside := _world.event_at(Vector2i(6, 2), 5)
	for draw in 40:
		if not inside.is_moving:
			_world.events.routes.run_step_script(inside, "move_random_within_zone(6, 4, 2, 2)")
	assert_bool(inside.is_moving).is_true()
	assert_that(inside.facing).is_equal(Vector2i.LEFT)
	var put := _world.event_at(Vector2i(2, 2), 4)
	_world.events.routes.run_step_script(put, "moveto(7, 1)")
	assert_that(put.cell).is_equal(Vector2i(7, 1))


func test_a_route_s_step_wanders_on_its_system_tag_as_studio_s_words_say() -> void:
	var tiles: TileSet = _world.tile_set
	tiles.add_custom_data_layer()
	tiles.set_custom_data_layer_name(tiles.get_custom_data_layers_count() - 1, "system_tag")
	tiles.set_custom_data_layer_type(tiles.get_custom_data_layers_count() - 1, TYPE_STRING)
	var source := tiles.get_source(0) as TileSetAtlasSource
	source.get_tile_data(Moves.T.GRASS, 0).set_custom_data("system_tag", "grass")
	Moves.T.layer(
		_world.maps.current, tiles, {Vector2i(2, 4): Moves.T.GRASS, Vector2i(3, 4): Moves.T.GRASS}
	)
	var grazing := _world.event_at(Vector2i(2, 4), 3)
	var off := _world.event_at(Vector2i(2, 7), 4)
	var wander := "move_random_within_systemtag(SystemTags.TGrass)"
	for draw in 40:
		_world.events.routes.run_step_script(off, wander)
		if not grazing.is_moving:
			_world.events.routes.run_step_script(grazing, wander)
	assert_bool(grazing.is_moving).is_true()
	assert_that(grazing.facing).is_equal(Vector2i.RIGHT)
	assert_bool(off.is_moving).is_false()
	(
		assert_bool(_world.holds("SystemTags.TGrass == 389 and SystemTags.Puddle == 403", off))
		. is_true()
	)


func test_a_page_route_s_step_wandering_stands_its_frequency_between_steps() -> void:
	var event := _world.event_at(Vector2i(2, 2), 3)
	var page := World.EventTests.page()
	page.sheet = _sheet
	page.move_type = WgEventPage.MoveType.ROUTE
	page.move_frequency = 3
	page.move_route = WgMoveRoute.new()
	page.move_route.repeat = true
	var step := WgMoveStep.new()
	step.kind = WgMoveStep.Kind.CALL
	step.call = "move_random_within_zone(1, 3, 1, 3)"
	page.move_route.steps.append(step)
	event.pages = [page]
	_world.events.refresh(event)
	var moves := 0
	var last := event.cell
	# Frequency 3: 102 ticks standing, a step at speed 3 taking 16: two in 5 s.
	for frame in 300:
		_world.events.advance(1.0 / 60.0)
		for walker in _world.walkers.all():
			walker.advance(1.0 / 60.0)
		if event.cell != last:
			moves += 1
			last = event.cell
	assert_int(moves).is_equal(2)


func test_a_character_is_named_by_the_alias_in_its_event_s_name() -> void:
	var first := _world.event_at(Vector2i(2, 2), 4)
	first.title = "[alias=rival-1] Blue"
	var other := _world.event_at(Vector2i(3, 2), 5)
	other.title = "[alias=guard]"
	assert_bool(_world.holds("get_character(&'rival-1').walker == ge(4).walker", null)).is_true()
	assert_bool(_world.holds("ge('guard').walker == ge(5).walker", null)).is_true()
	assert_bool(_world.holds("get_character(&'player').walker == gp.walker", null)).is_true()
	assert_bool(_world.holds("get_character(&'nobody') == null", null)).is_true()
	assert_bool(_world.holds("ge().walker == ge(5).walker", other)).is_true()
	# Twice on a map: the last, as the reference's.
	other.title = "[alias=rival-1]"
	assert_bool(_world.holds("ge(&'rival-1').walker == ge(5).walker", null)).is_true()
