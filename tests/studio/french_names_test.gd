extends GdUnitTestSuite

# Studio's words by their French names: the same words as the English ones.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_local_switches_and_waits_by_their_short_and_french_names() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script('set_ss(true, "B")\nset_gs(3, get_ss("B"))', event)
	assert_bool(_world.story.has(_world.story.local(event, &"B"))).is_true()
	assert_bool(_world.story.has(&"switch_3")).is_true()
	await _world.run_script('set_ss(false, "B", 4)\nset_gs(4, not get_ss("B", 4))', event)
	assert_bool(_world.story.has(&"switch_4")).is_true()
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	await run.run_script("attendre_event(0)\nattendre_fin_deplacement_cet_event()")
	assert_int(run.holds.size()).is_equal(2)
	var player := _Run.new(_world.events)
	player.setup([] as Array[WgEventCommand], event)
	await player.run_script("wait_for_player()\nattendre_joueur()")
	_world.events.routes.force_route(_world.player, _route_left())
	(
		assert_array(run.holds.map(func(until: Callable) -> bool: return until.call()))
		. is_equal([true, false])
	)
	(
		assert_array(player.holds.map(func(until: Callable) -> bool: return until.call()))
		. is_equal([true, true])
	)


func test_emotions_over_several_characters_by_the_french_name() -> void:
	var event := _world.event_at(Vector2i(2, 3), 4)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	_world.player.add_child(sprite)
	var feeling := WgParticle.new()
	feeling.enter = WgParticleState.new()
	feeling.enter.loop = true
	_world.particles._loaded[&"joy"] = feeling
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	await run.run_script('emotion_on_multiple_pnj(&"joy", [-1, 4], 50)')
	(
		assert_array(
			_world.particles.shown.map(
				func(shown: WgParticlesService.Shown) -> WgWalker: return shown.walker
			)
		)
		. is_equal([_world.player, event])
	)
	assert_float(run.wait_left).is_equal(50.0 / 60.0)


func test_the_pc_and_the_party_menu_by_their_french_names() -> void:
	var species := WgSpecies.new()
	species.id = &"pikachu"
	species.number = 25
	species.forms.append(WgSpeciesForm.new())
	_world.species.register(species)
	_world.pokemon.reset()
	_world.party.add(_world.pokemon.make(&"pikachu", 5))
	for script: String in ["await demarrer_pc()", "await appel_menu_equipe(45)"]:
		var ended := []
		var run := _Run.new(_world.events)
		run.setup([] as Array[WgEventCommand], null)
		var running := func() -> void:
			await run.run_script(script)
			ended.append(true)
		running.call()
		await get_tree().process_frame
		var screen := _world.screens.top()
		assert_object(screen).is_instanceof(
			WgBoxesScreen if script.contains("pc") else WgPartyScreen
		)
		assert_array(ended).is_empty()
		screen.close()
		for _frame in 3:
			await get_tree().process_frame
		assert_array(ended).is_equal([true])


func _route_left() -> WgMoveRoute:
	var route := WgMoveRoute.new()
	var step := WgMoveStep.new()
	step.kind = WgMoveStep.Kind.MOVE_LEFT
	route.steps.append(step)
	return route
