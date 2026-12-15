extends GdUnitTestSuite

# Particles over characters (feature 22, step 6): particles built by the
# tests, shown on walkers advanced by hand, tick by tick.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const Moves := preload("res://tests/events/moves_test.gd")

const K := WgMoveStep.Kind
const TICK := 1.0 / 60.0


## Remembers the effects played instead of playing them.
## The audio service, its sound effects recorded instead of played.
class Recorder:
	extends WgAudioService
	var played: Array = []

	func effect(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
		played.append([sound_name, volume, pitch])


var _world: World
var _player: WgWalker
var _sheet: Texture2D
var _picture: Texture2D
var _sounds: Recorder


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(
		Vector2i(5, 5),
		WgPlayerInput.new(),
		World.frames(["walk_down", "walk_up", "walk_left", "walk_right"])
	)
	_world.maps.traveller = _player
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	_picture = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	_sounds = Recorder.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.particles.audio = _sounds


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _event(
	cell: Vector2i, number := 1, commands: Array[WgEventCommand] = [], options := {}
) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.position = _world.tiles.center_of(cell)
	var page := Events.page(commands, options)
	page.sheet = _sheet
	event.pages = [page]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	event.walkers = _world.walkers
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


static func _state(ticks: int, actions: Array, loop := false) -> WgParticleState:
	var made := WgParticleState.new()
	made.ticks = ticks
	made.actions = actions
	made.loop = loop
	return made


## The reference's `!`: it rises, stays a tick, then goes.
func _exclamation() -> WgParticle:
	var made := WgParticle.new()
	made.enter = _state(
		4,
		[
			{
				"texture": _picture,
				"rect": Rect2i(0, 0, 16, 16),
				"place": &"center",
				"z": -0.5,
				"offset_y": 0,
				"sound": "particles/se_exclamation"
			},
			null,
			{"offset_y": 2, "z": 32},
			null,
		]
	)
	made.stay = _state(2, [{"state": &"leave"}])
	made.leave = _state(1, [])
	return made


func _tick(ticks := 1) -> void:
	for _tick_count in ticks:
		_world.events.advance(TICK)
		for walker in _world.walkers.all():
			walker.advance(TICK)
		_world.particles.advance(TICK)


func test_a_particle_enters_tick_by_tick_stays_then_ends() -> void:
	var event := _event(Vector2i(3, 3))
	var shown := _world.particles.show(event, _exclamation(), {"offset_y": 10})
	var sprite: Sprite2D = shown.sprite
	# Its first tick at once: its foot on its cell's, 16 by 16 of its picture.
	assert_array([sprite.region_rect, sprite.global_position, sprite.offset]).is_equal(
		[Rect2(0, 0, 16, 16), Vector2(56, 64), Vector2(-8, -26)]
	)
	assert_array(_sounds.played).is_equal([[&"particles/se_exclamation", 1.0, 1.0]])
	_tick(2)
	# Raised by its action and the options, drawn as if lower: over what stands below.
	assert_array([sprite.offset, shown.node.global_position.y]).is_equal([Vector2(-8, -28), 88.0])
	_tick(3)
	assert_bool(shown.ended).is_false()
	# Its `stay`'s first tick sends it to `leave`, its counter past `leave`'s
	# one tick: the next ends it, as the reference's.
	_tick(1)
	assert_bool(shown.ended).is_true()
	assert_array(_world.particles.shown).is_empty()


func test_a_particle_whose_character_is_gone_leaves_unless_it_followed_it() -> void:
	var on_cell := _long(&"center")
	var on_it := _long(&"character")
	var left_by := _world.walker(Vector2i(3, 3), null, World.frames(["walk_down"]))
	var followed := _world.walker(Vector2i(6, 3), null, World.frames(["walk_down"]))
	var shown := _world.particles.show(left_by, on_cell)
	var following := _world.particles.show(followed, on_it)
	left_by.free()
	followed.free()
	_world.particles.advance(TICK)
	# Mid-`enter`, it leaves at once where it was; one following its
	# character ends.
	assert_array([shown.state, shown.walker, shown.ended]).is_equal([&"leave", null, false])
	assert_bool(following.ended).is_true()
	for _tick_count in 30:
		_world.particles.advance(TICK)
	assert_bool(shown.ended).is_true()


## A particle of 30 ticks in each state, placed `place`.
func _long(place: StringName) -> WgParticle:
	var made := WgParticle.new()
	made.enter = _state(30, [{"texture": _picture, "place": place}])
	made.stay = _state(30, [], true)
	made.leave = _state(30, [])
	return made


func test_a_particle_s_z_index_replaces_its_character_s_depth() -> void:
	var event := _event(Vector2i(3, 3))
	event.z_index = 1
	var made := WgParticle.new()
	made.enter = _state(2, [{"texture": _picture}, {"z_index": -2}])
	made.stay = _state(1, [])
	made.leave = _state(1, [])
	var shown := _world.particles.show(event, made)
	assert_int(shown.node.z_index).is_equal(1)
	_tick(1)
	assert_int(shown.node.z_index).is_equal(-2)


func test_a_particle_stays_while_its_character_stays_and_leaves_once_it_moves() -> void:
	var event := _event(Vector2i(3, 3))
	var made := WgParticle.new()
	made.enter = _state(1, [{"texture": _picture, "opacity": 51}])
	made.stay = _state(1, [])
	made.leave = _state(3, [{"opacity": 255}])
	var shown := _world.particles.show(event, made)
	assert_float(shown.sprite.modulate.a).is_equal_approx(0.2, 0.001)
	_tick(120)
	assert_array([shown.ended, shown.state]).is_equal([false, &"stay"])
	_world.events.routes.force_route(event, Moves.route([K.MOVE_RIGHT]))
	_tick(1)
	assert_object(shown.state).is_equal(&"leave")
	# It stays on the cell it was shown on.
	assert_float(shown.node.global_position.x).is_equal(56.0)
	_tick(4)
	assert_bool(shown.ended).is_true()


func test_a_particle_shown_during_a_step_is_on_the_cell_it_goes_to() -> void:
	var event := _event(Vector2i(3, 3))
	_world.events.routes.force_route(event, Moves.route([K.MOVE_RIGHT]))
	var shown := _world.particles.show(event, _exclamation())
	assert_that(shown.sprite.global_position).is_equal(Vector2(72, 64))


func test_a_particle_s_wait_holds_its_ticks() -> void:
	var event := _event(Vector2i(3, 3))
	var made := WgParticle.new()
	made.enter = _state(
		3, [{"texture": _picture, "wait": 5}, {"rect": Rect2i(16, 0, 16, 16)}, null]
	)
	made.stay = _state(1, [{"state": &"leave"}])
	made.leave = _state(1, [])
	var shown := _world.particles.show(event, made)
	_tick(5)
	assert_bool(shown.sprite.region_enabled).is_false()
	_tick(1)
	assert_that(shown.sprite.region_rect).is_equal(Rect2(16, 0, 16, 16))


func test_on_its_character_it_follows_it_and_a_sound_plays_for_the_player_only() -> void:
	var event := _event(Vector2i(3, 3))
	var made := WgParticle.new()
	made.enter = _state(
		1,
		[{"texture": _picture, "place": &"character", "player_sound": ["particles/dust", 80, 150]}],
		true
	)
	made.stay = _state(1, [])
	made.leave = _state(1, [])
	var on_event := _world.particles.show(event, made)
	assert_array(_sounds.played).is_empty()
	_world.particles.show(_player, made)
	assert_array(_sounds.played).is_equal([[&"particles/dust", 0.8, 1.5]])
	event.look_offset = Vector2(0, -6)
	_world.events.routes.force_route(event, Moves.route([K.MOVE_DOWN]))
	_tick(4)
	var foot: Vector2 = event.global_position + Vector2(0, -6 + 8)
	assert_that(on_event.sprite.global_position).is_equal(foot)


func test_nothing_shows_on_a_character_showing_nothing_or_for_a_particle_missing() -> void:
	var hidden := _event(Vector2i(3, 3))
	(hidden.get_node("Sprite") as CanvasItem).visible = false
	assert_object(_world.particles.show(hidden, _exclamation())).is_null()
	assert_object(_world.particles.show(_event(Vector2i(4, 4), 2), &"nowhere")).is_null()
	(
		assert_bool(
			_world.logged.any(
				func(line: String) -> bool: return line.contains("no particle 'nowhere'")
			)
		)
		. is_true()
	)


func test_a_list_shows_a_particle_and_waits_after_its_script() -> void:
	_world.particles._loaded[&"wow"] = _exclamation()
	var script := WgEventScript.new()
	script.source = 'show_particle(-1, &"wow")\nwait_after(10 * 1.0 / 60.0)\nset_flag(&"switch_8")'
	_event(
		Vector2i(1, 1),
		1,
		[script, Events.switch_on(9)] as Array[WgEventCommand],
		{"trigger": WgEventPage.Trigger.AUTORUN}
	)
	_tick(1)
	assert_int(_world.particles.shown.size()).is_equal(1)
	assert_object(_world.particles.shown[0].walker).is_same(_player)
	assert_bool(_world.story.has(&"switch_8")).is_true()
	_tick(9)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_tick(2)
	assert_bool(_world.story.has(&"switch_9")).is_true()


func test_a_route_s_step_making_its_character_wait_takes_its_tick() -> void:
	var event := _event(Vector2i(3, 3))
	var call := WgMoveStep.new()
	call.kind = K.CALL
	call.call = '_events().routes.call(&"wait_moves", moving, 20)'
	var route := Moves.route([K.MOVE_RIGHT])
	route.steps.push_front(call)
	_world.events.routes.force_route(event, route)
	_tick(20)
	assert_bool(event.is_moving).is_false()
	_tick(1)
	assert_bool(event.is_moving).is_true()
