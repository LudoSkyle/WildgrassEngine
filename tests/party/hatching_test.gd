extends GdUnitTestSuite

# Eggs hatching (the day care's, feature 26): a step of the player counts
# each egg of the party down, faster behind a lead with a hatching ability;
# one hatched is the player's, counted by the Pokédex and the quests; its
# screen plays after the step, the Repel's words first, a wild battle
# after; what the screen says, plays and draws, its nickname asked.

const World := preload("res://tests/support/walking_world.gd")
const CatchTest := preload("res://tests/battle/catch_test.gd")
const EvolutionTest := preload("res://tests/party/evolution_screen_test.gd")

var _world: World
var _audio: EvolutionTest.FakeAudio
var _egg_front: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_egg_front = ImageTexture.create_from_image(Image.create(32, 48, false, Image.FORMAT_RGBA8))
	for id: StringName in [&"togepi", &"magby"]:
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
		form.abilities.assign([&"hustle"])
		form.female_rate = -1.0
		form.pictures[&"front"] = ImageTexture.create_from_image(
			Image.create(40, 40, false, Image.FORMAT_RGBA8)
		)
		if id == &"togepi":
			form.pictures[&"egg_front"] = _egg_front
		species.forms.append(form)
		_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.screens.register(&"hatching", "res://addons/wildgrass/party/hatching_screen.tscn")
	_audio = EvolutionTest.FakeAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = _audio


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Pokémon of the party, `steps` from hatching (0: none, not an egg).
func _member(id: StringName, steps := 0, ability: StringName = &"hustle") -> WgPokemon:
	var made := _world.pokemon.make(id, 1, {"nature": &"hardy", "trainer_id": 7})
	made.ability = ability
	made.steps_left = steps
	_world.party.add(made)
	return made


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The message under way once written.
func _written() -> String:
	for _frame in 3:
		await await_idle_frame()
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	return box.shown_text()


func _screen() -> WgHatchingScreen:
	var open := _world.screens.stack().filter(
		func(each: WgScreen) -> bool: return each is WgHatchingScreen
	)
	return open[0] if not open.is_empty() else null


func test_a_counted_step_brings_each_egg_closer_not_the_others_nor_an_uncounted_one() -> void:
	var lead := _member(&"magby")
	var first := _member(&"togepi", 3)
	var second := _member(&"togepi", 5)
	var told := [0]
	_world.party.changed.connect(func() -> void: told[0] += 1)
	_world.party.egg_step(false)
	assert_array([first.steps_left, second.steps_left, told[0]]).is_equal([3, 5, 0])
	_world.party.egg_step(true)
	assert_array([first.steps_left, second.steps_left, lead.steps_left]).is_equal([2, 4, 0])
	assert_array([told[0], _world.party.has_hatched()]).is_equal([1, false])
	# No egg: nothing told.
	_world.party.remove(2)
	_world.party.remove(1)
	told[0] = 0
	_world.party.egg_step(true)
	assert_array([told[0], lead.steps_left, lead.is_egg()]).is_equal([0, 0, false])


func test_at_none_left_it_hatches_the_player_s_counted_and_waits_for_its_screen() -> void:
	_member(&"magby")
	var quests := CatchTest.FakeQuests.new(_world.logger, _world.hooks, _world.paths)
	_world.party.quests = quests
	_world.pokemon.now = func() -> int: return 1234
	var egg := _member(&"togepi", 1)
	egg.ball = &"dive_ball"
	egg.caught_in = &"elsewhere"
	egg.trainer_name = "Someone"
	egg.nickname = "Eggy"
	egg.friendship = 5
	assert_bool(_world.pokedex.is_seen(&"togepi")).is_false()
	quests.recorded.clear()
	_world.party.egg_step(true)
	(
		assert_array(
			[
				egg.steps_left,
				egg.is_egg(),
				egg.ball,
				egg.caught_at,
				egg.caught_in,
				egg.trainer_id == _world.trainer.id,
				egg.trainer_name == _world.trainer.name,
				egg.caught_by_player,
				egg.nickname,
				egg.friendship
			]
		)
		. is_equal([0, false, &"dive_ball", 1234, &"", true, true, true, "Eggy", 120])
	)
	(
		assert_array(
			[
				_world.pokedex.is_seen(&"togepi"),
				_world.pokedex.is_caught(&"togepi"),
				_world.pokedex.defeated(&"togepi"),
				_world.pokedex.times_caught(&"togepi"),
				quests.recorded,
				_world.party.has_hatched()
			]
		)
		. is_equal([true, true, 1, 1, ["hatch_egg togepi L1"], true])
	)
	# The config's friendship; no screen known, the queue empties all the same.
	_world.party.config().hatched_friendship = 70
	var other := _member(&"togepi", 1)
	_world.party.egg_step(true)
	assert_int(other.friendship).is_equal(70)
	_world.screens.register(&"hatching", "")
	await _world.party.play_hatched()
	assert_array([_world.party.has_hatched(), _screen()]).is_equal([false, null])
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return line.contains("hatching"))
		)
		. is_empty()
	)
	# A new game, a save loaded: none waits.
	for ending: Callable in [
		_world.party.reset, func() -> void: _world.party.restore(_world.party.state())
	]:
		_member(&"togepi", 1)
		_world.party.egg_step(true)
		ending.call()
		assert_bool(_world.party.has_hatched()).is_false()


func test_an_egg_made_hatches_in_its_form_s_steps_got_here_and_now_its_own_place_kept() -> void:
	var zone := WgZone.new()
	zone.id = &"cave"
	_world.zones.register(zone)
	_world.map().zone = &"cave"
	_world.pokemon.now = func() -> int: return 1234
	(_world.species.find(&"togepi").forms[0] as WgSpeciesForm).hatch_steps = 2560
	var egg := _world.pokemon.make(&"togepi", 1, {"held_item": &"oran_berry"})
	_world.pokemon.make_egg(egg, &"found")
	var kept := _world.pokemon.make(&"magby", 1, {"egg_in": "route", "egg_at": 99})
	_world.pokemon.make_egg(kept)
	(
		assert_array(
			[
				[egg.steps_left, egg.held_item, egg.egg_how, egg.egg_in, egg.egg_at],
				[kept.steps_left, kept.egg_how, kept.egg_in, kept.egg_at]
			]
		)
		. is_equal([[2560, &"", &"found", &"cave", 1234], [1, &"received", &"route", 99]])
	)
	# Hatched, it keeps them for its memo.
	_world.party.add(egg)
	egg.steps_left = 1
	_world.party.egg_step(true)
	assert_array([egg.is_egg(), egg.egg_how, egg.egg_in, egg.egg_at]).is_equal(
		[false, &"found", &"cave", 1234]
	)


func test_a_lead_with_a_hatching_ability_counts_two_never_below_none() -> void:
	_member(&"magby", 0, &"flame_body")
	var egg := _member(&"togepi", 4)
	var last := _member(&"togepi", 1)
	_world.party.egg_step(true)
	assert_array([egg.steps_left, last.steps_left, last.is_egg()]).is_equal([2, 0, false])
	# Not first: one only; the config's abilities.
	_world.party.swap(0, 1)
	_world.party.egg_step(true)
	assert_int(egg.steps_left).is_equal(1)
	egg.steps_left = 4
	_world.party.swap(0, 1)
	_world.party.config().faster_hatching.assign(["hustle"])
	_world.party.egg_step(true)
	assert_int(egg.steps_left).is_equal(3)
	_world.party.at(0).ability = &"hustle"
	_world.party.egg_step(true)
	assert_int(egg.steps_left).is_equal(1)


func test_its_screen_says_plays_and_asks_a_nickname_given_on_yes() -> void:
	var egg := _member(&"togepi", 1)
	_world.party.egg_step(true)
	var done := [false]
	var playing := func() -> void:
		await _world.party.play_hatched()
		done[0] = true
	playing.call()
	assert_str(await _written()).is_equal("Oh?")
	var screen := _screen()
	assert_object(screen).is_not_null()
	assert_object((screen.get_node("Egg") as TextureRect).texture).is_same(_egg_front)
	assert_object((screen.get_node("Pokemon") as TextureRect).texture).is_same(
		egg.picture(&"front")
	)
	await await_idle_frame()
	assert_float(screen.clock).is_greater_equal(0.0)
	# Run again: nothing more.
	screen.run()
	assert_array(_audio.played).is_equal(["memorize", "play evolve"])
	# The egg rocks, a sound at each swing; keys do nothing, taken.
	var key := InputEventAction.new()
	key.action = "ui_cancel"
	key.pressed = true
	assert_bool(screen._on_input(key)).is_true()
	_press("ui_cancel")
	screen._process(0.6)
	assert_array(_audio.played.slice(2)).is_equal(["play egg_move"])
	screen._process(2.0)
	assert_array(_audio.played.slice(2)).is_equal(
		["play egg_move", "play egg_move", "play egg_move"]
	)
	screen._process(5.0)
	assert_str(await _written()).is_equal("Togepi hatched from the Egg!")
	assert_str(_audio.played.back()).is_equal("play evolved")
	_press("ui_accept")
	assert_str(await _written()).is_equal(
		"Would you like to give a nickname to the newly hatched Togepi?"
	)
	_press("ui_accept")
	for _frame in 3:
		await await_idle_frame()
	var naming := _world.screens.top() as WgNamingScreen
	assert_object(naming).is_not_null()
	(
		assert_array(
			[naming.result, naming.max_length, (naming.get_node("Window/Phrase") as Label).text]
		)
		. is_equal(["Togepi", 12, "What is Togepi's nickname?"])
	)
	naming.result = "Spiky"
	naming.close()
	for _frame in 3:
		await await_idle_frame()
	assert_array([egg.nickname, done[0], is_instance_valid(screen), _audio.played.back()]).is_equal(
		["Spiky", true, false, "restore"]
	)


func test_two_hatched_play_in_turn_no_nickname_on_no_nor_left_as_it_was() -> void:
	var first := _member(&"togepi", 1)
	var second := _member(&"togepi", 1)
	second.species = &"magby"
	_world.party.egg_step(true)
	var done := [false]
	var playing := func() -> void:
		await _world.party.play_hatched()
		done[0] = true
	playing.call()
	assert_str(await _written()).is_equal("Oh?")
	var screen := _screen()
	await await_idle_frame()
	screen._process(8.0)
	assert_str(await _written()).is_equal("Togepi hatched from the Egg!")
	_press("ui_accept")
	await _written()
	_press("ui_down")
	_press("ui_accept")
	assert_str(await _written()).is_equal("Oh?")
	var next := _screen()
	assert_bool(next != screen and not is_instance_valid(screen)).is_true()
	assert_object(next.pokemon).is_same(second)
	# No egg picture of its own: the game's, none here.
	assert_object((next.get_node("Egg") as TextureRect).texture).is_null()
	await await_idle_frame()
	next._process(8.0)
	assert_str(await _written()).is_equal("Magby hatched from the Egg!")
	_press("ui_accept")
	await _written()
	_press("ui_accept")
	for _frame in 3:
		await await_idle_frame()
	var naming := _world.screens.top() as WgNamingScreen
	naming.close()
	for _frame in 3:
		await await_idle_frame()
	assert_array([first.nickname, second.nickname, done[0]]).is_equal(["", "", true])


func test_its_animation_rocks_glows_warms_flashes_and_shows_it_whitened() -> void:
	var egg := _member(&"togepi", 1)
	_world.party.egg_step(true)
	var screen := _world.screens.open(&"hatching", {"pokemon": egg}) as WgHatchingScreen
	var shown := screen.get_node("Egg") as TextureRect
	var hatched := screen.get_node("Pokemon") as CanvasItem
	var warm := screen.get_node("Warmth") as CanvasItem
	var white := screen.get_node("Flash") as CanvasItem
	var shade := func(item: CanvasItem, parameter: StringName) -> float:
		return (item.material as ShaderMaterial).get_shader_parameter(parameter)
	# It rocks on its base.
	assert_vector(shown.pivot_offset).is_equal(shown.size / 2.0 + Vector2(0.0, 24.0))
	var states := []
	for seconds: float in [0.0, 0.25, 0.5, 1.5, 3.5, 5.0, 6.0, 6.02, 6.1, 7.0, 7.2]:
		screen.draw_at(seconds)
		states.append(
			[
				shown.visible,
				snappedf(shown.rotation_degrees, 0.01),
				snappedf(shade.call(shown, &"glow"), 0.01),
				snappedf(warm.modulate.a, 0.01),
				hatched.visible,
				snappedf(white.modulate.a, 0.01),
				snappedf(shade.call(hatched, &"white"), 0.01)
			]
		)
	assert_array(states).is_equal(
		[
			[true, 0.0, 0.0, 0.0, false, 0.0, 0.9],
			[true, 0.03, 0.0, 0.0, false, 0.0, 0.9],
			[true, 10.0, 0.0, 0.0, false, 0.0, 0.9],
			[true, -10.0, 0.0, 0.0, false, 0.0, 0.9],
			[true, 0.0, 0.16, 0.0, false, 0.0, 0.9],
			[true, 0.0, 0.66, 0.74, false, 0.0, 0.9],
			[true, 0.0, 0.99, 1.0, false, 0.0, 0.9],
			[true, 0.0, 1.0, 1.0, false, 0.0, 0.9],
			[false, 0.0, 1.0, 0.0, true, 0.8, 0.9],
			[false, 0.0, 1.0, 0.0, true, 0.0, 0.27],
			[false, 0.0, 1.0, 0.0, true, 0.0, 0.0]
		]
	)
	screen.close()
	# Nothing to hatch: it closes; run, nothing plays.
	var none := _world.screens.open(&"hatching", {}) as WgHatchingScreen
	assert_bool(none.is_closed()).is_true()
	await none.run()
	assert_array(_audio.played).is_empty()


func test_the_game_s_egg_picture_when_its_form_has_none() -> void:
	var path := _world.sandbox.root + "egg.png"
	Image.create(16, 20, false, Image.FORMAT_RGBA8).save_png(path)
	_world.pokemon.config().egg_pictures = {"front": path}
	var egg := _member(&"magby", 1)
	assert_vector(WgHatchingScreen.egg_of(egg).get_size()).is_equal(Vector2(16, 20))
	egg.steps_left = 0
	assert_vector(WgHatchingScreen.egg_of(egg).get_size()).is_equal(Vector2(16, 20))
	assert_object(WgHatchingScreen.egg_of(_member(&"togepi"))).is_same(_egg_front)


func test_after_a_step_the_repel_s_words_then_the_hatching_then_the_battle() -> void:
	var egg := _member(&"togepi", 2)
	_world.screens.register(&"hatching", "")
	var fake := FakeEncounters.new(
		_world.paths,
		_world.logger,
		_world.config,
		_world.maps,
		_world.story,
		_world.species,
		_world.tiles,
		_world.hooks,
		_world.pokedex,
		_world.dialogue
	)
	fake.party = _world.party
	_world.walkers.encounters = fake
	_world.map()
	var player := _world.walker(Vector2i(2, 2))
	_world.maps.traveller = player
	# A jump ends no step; a slide counts none.
	player.jump_by(Vector2i.RIGHT, 0.3)
	player.advance(1.0)
	_world.walkers.traveller_moved(player, false)
	assert_int(egg.steps_left).is_equal(2)
	player.step(Vector2i.RIGHT)
	player.advance(1.0)
	await await_idle_frame()
	assert_array([egg.steps_left, fake.order]).is_equal([1, ["battle false"]])
	fake.order.clear()
	fake.repel = true
	player.step(Vector2i.RIGHT)
	player.advance(1.0)
	await await_idle_frame()
	assert_array([egg.is_egg(), fake.order]).is_equal([false, ["repel true", "battle false"]])
	# Hatched, nothing else: it plays alone.
	egg.steps_left = 1
	fake.meeting = false
	player.step(Vector2i.RIGHT)
	player.advance(1.0)
	await await_idle_frame()
	assert_array([_world.party.has_hatched(), fake.order.size()]).is_equal([false, 2])


## The wild encounters as a step asks them: what each said, in order, and
## whether an egg hatched still waited.
class FakeEncounters:
	extends WgEncountersService
	var order: Array[String] = []
	var repel := false
	var meeting := true

	func roll(_walker: WgWalker, counted := true) -> Dictionary:
		return {"species": &"magby", "level": 3} if meeting and counted else {}

	func repel_ended() -> bool:
		var ended := repel
		repel = false
		return ended

	func end_repel() -> void:
		order.append("repel %s" % party.has_hatched())

	func meet(_pokemon: Dictionary) -> bool:
		order.append("battle %s" % party.has_hatched())
		return true
