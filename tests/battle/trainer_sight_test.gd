extends GdUnitTestSuite

# A trainer that spotted the player walks up to it (feature 33, step 7d):
# `WgEventTrainerSight`, its surprise, its eye music, its walk, its words.

const World := preload("res://tests/support/battle_screen_world.gd")
const EventRun := preload("res://addons/wildgrass/events/event_run.gd")
const Events := preload("res://tests/events/events_test.gd")
const T := preload("res://tests/support/tile_builder.gd")

const FRAME := 1.0 / 60.0

var _world: World
var _player: WgWalker
## The frame of each step the trainer started, counted from the run's start.
var _steps: Array[int] = []
var _frame := 0


func before_test() -> void:
	_world = World.new(self)
	_steps.clear()
	_world.events.battles = _world.battles
	_world.events.audio = _world.fake_audio
	_world.particles._loaded[&"exclamation"] = WgParticle.new()
	var joey := WgTrainer.new()
	joey.id = &"joey"
	joey.eye_music = &"joey_eye"
	_world.battles.trainers.register(joey)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A map with `walls`, the player on `cell` facing `facing`.
func _map(walls: Array[Vector2i], cell: Vector2i, facing := Vector2i.UP) -> void:
	var cells := {}
	for wall in walls:
		cells[wall] = T.WALL
	_world.map(cells, Vector2i(12, 12))
	_player = _world.walker(cell, WgPlayerInput.new())
	_player.turn(facing)
	_world.maps.traveller = _player


## The trainer's event on `cell`, facing `facing`.
func _trainer(cell: Vector2i, facing := Vector2i.DOWN) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	var page := Events.page()
	page.sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	page.direction = facing
	event.pages = [page]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	event.step_started.connect(func(_from: Vector2i, _to: Vector2i) -> void: _steps.append(_frame))
	return event


## The trainer's event on `cell` as the wiki gives it: it watches (seen,
## with a Pokémon able to fight: `A`); `A`, it walks up and fights; `B`,
## beaten, it talks.
func _trainer_event(cell: Vector2i) -> WgEvent:
	var seen := WgEventIf.new()
	seen.kind = WgEventIf.Kind.PLAYER_SEEN
	seen.number = 0
	seen.reach = 4
	seen.able_to_fight = true
	var spotted := WgEventSetLocalSwitch.new()
	spotted.indent = 1
	var battle := WgEventTrainerBattle.new()
	battle.trainer = &"joey"
	var talk := WgEventSay.new()
	talk.text = "You're strong!"
	var watcher := _trainer(cell)
	# Not event 1: `PLAYER_SEEN` watches this event (0), not the first one.
	watcher.event_id = 7
	watcher.pages = [
		Events.page([seen, spotted], {"trigger": WgEventPage.Trigger.PARALLEL}),
		Events.page(
			[_sight(), battle], {"condition": "local:A", "trigger": WgEventPage.Trigger.AUTORUN}
		),
		Events.page([talk], {"condition": "local:B"})
	]
	_world.events.refresh(watcher)
	return watcher


func _sight(music := &"", text := "Hey!") -> WgEventTrainerSight:
	var command := WgEventTrainerSight.new()
	command.trainer = &"joey"
	command.music = music
	command.text = text
	return command


## Runs `command` for `watcher` a frame at a time, reading its words, until
## the list ends; what was said.
func _run(command: WgEventCommand, watcher: WgEvent) -> Array[String]:
	var running := EventRun.new(_world.events)
	running.setup([command] as Array[WgEventCommand], watcher)
	var said: Array[String] = []
	_frame = 0
	for _step in 1200:
		running.advance(FRAME)
		if watcher != null:
			watcher.advance(FRAME)
		_player.advance(FRAME)
		var box := _world.dialogue.box
		if box != null and box.visible and _world.screens.top() == box:
			box.set_process(false)
			box.advance(10.0)
			said.append(box.shown_text())
			_world.press("ui_accept")
		if not running.is_running():
			break
		_frame += 1
		await get_tree().process_frame
	assert_bool(running.is_running()).override_failure_message("the list never ended").is_false()
	return said


func test_from_afar_it_is_surprised_plays_its_eye_music_walks_up_and_speaks() -> void:
	# A music and a sound of the `audio` config.
	(
		assert_array(
			[
				_world.audio.config().sounds["trainer_eye"]["kind"],
				_world.audio.config().sounds["exclamation"]["kind"]
			]
		)
		. is_equal(["music", "effect"])
	)
	_map([], Vector2i(5, 7), Vector2i.LEFT)
	var watcher := _trainer(Vector2i(5, 2))
	var said := await _run(_sight(), watcher)
	assert_array(said).is_equal(["Hey!"])
	assert_array([watcher.cell, watcher.facing, _player.facing]).is_equal(
		[Vector2i(5, 6), Vector2i.DOWN, Vector2i.UP]
	)
	var played := _world.fake_audio.played
	assert_array(played).is_equal(["play exclamation", "over trainer_eye joey_eye"])
	assert_int(_world.particles.shown.size()).is_equal(1)
	# The emotion's 54 frames, then a step at a time.
	assert_int(_steps.size()).is_equal(4)
	assert_bool(_steps[0] >= 54 and _steps[0] <= 56).override_failure_message(str(_steps)).is_true()


func test_its_own_sound_and_music_at_their_volume_and_pitch() -> void:
	_map([], Vector2i(5, 7), Vector2i.LEFT)
	var watcher := _trainer(Vector2i(5, 2))
	var command := _sight(&"rival_eye")
	command.music_volume = 0.8
	command.music_pitch = 1.1
	command.sound = &"surprised"
	command.sound_volume = 0.5
	command.sound_pitch = 1.5
	await _run(command, watcher)
	assert_array(_world.fake_audio.played).is_equal(
		["effect surprised 0.5 1.5", "over trainer_eye rival_eye 0.8 1.1"]
	)


func test_seen_right_before_it_it_is_surprised_all_the_same() -> void:
	_map([], Vector2i(5, 7), Vector2i.LEFT)
	var watcher := _trainer(Vector2i(5, 6))
	var said := await _run(_sight(), watcher)
	assert_array(said).is_equal(["Hey!"])
	assert_array(_world.fake_audio.played).is_equal(
		["play exclamation", "over trainer_eye joey_eye"]
	)
	assert_int(_world.particles.shown.size()).is_equal(1)
	assert_array(_steps).is_empty()


func test_a_page_the_action_key_starts_has_no_surprise() -> void:
	_map([], Vector2i(5, 7), Vector2i.UP)
	var watcher := _trainer(Vector2i(5, 6), Vector2i.LEFT)
	watcher.lock(_player)
	await _run(_sight(), watcher)
	assert_array(_world.fake_audio.played).is_equal(["over trainer_eye joey_eye"])
	assert_array(_world.particles.shown).is_empty()


func test_seen_the_player_is_held_from_that_frame() -> void:
	_map([], Vector2i(4, 5), Vector2i.RIGHT)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var watcher := _trainer_event(Vector2i(5, 2))
	_world.events.advance(FRAME)
	assert_bool(_world.walkers.is_busy(_player)).is_false()
	_player.step(Vector2i.RIGHT, true)
	_world.events.advance(FRAME)
	assert_object(watcher.page).is_same(watcher.pages[1])
	assert_bool(_world.walkers.is_busy(_player)).is_true()
	# Its "!" only once the player's step has ended.
	assert_array(_world.fake_audio.played).is_empty()
	_player.advance(_player.step_seconds)
	_world.events.advance(FRAME)
	assert_array(_world.fake_audio.played).contains(["play exclamation"])


func test_spoken_to_next_to_it_it_turns_with_no_surprise_its_own_music() -> void:
	_map([], Vector2i(5, 7), Vector2i.UP)
	var watcher := _trainer(Vector2i(5, 6), Vector2i.LEFT)
	Input.action_press("ui_accept")
	assert_bool(_world.events.sight.sees_player(watcher, 4)).is_true()
	Input.action_release("ui_accept")
	var said := await _run(_sight(&"duel_eye"), watcher)
	assert_array(said).is_equal(["Hey!"])
	assert_array([watcher.cell, watcher.facing, _player.facing]).is_equal(
		[Vector2i(5, 6), Vector2i.DOWN, Vector2i.UP]
	)
	assert_array(_world.fake_audio.played).is_equal(["over trainer_eye duel_eye"])
	assert_array(_world.particles.shown).is_empty()
	assert_array(_steps).is_empty()


func test_spoken_to_as_the_player_arrives_both_face_each_other_once_it_has() -> void:
	_map([], Vector2i(6, 7))
	_player.step(Vector2i.LEFT)
	var watcher := _trainer(Vector2i(5, 6), Vector2i.LEFT)
	await _run(_sight(), watcher)
	assert_array([_player.cell, watcher.facing, _player.facing]).is_equal(
		[Vector2i(5, 7), Vector2i.DOWN, Vector2i.UP]
	)


func test_next_to_a_player_it_could_walk_over_it_stays() -> void:
	_map([], Vector2i(5, 7))
	_player.through = true
	_player.passes_walls = true
	var watcher := _trainer(Vector2i(5, 6))
	await _run(_sight(), watcher)
	assert_array(_steps).is_empty()


func test_an_unknown_trainer_s_eye_music_is_the_sound_s() -> void:
	_map([], Vector2i(5, 7))
	var command := _sight()
	command.trainer = &"nobody"
	await _run(command, _trainer(Vector2i(5, 6)))
	assert_array(_world.fake_audio.played).contains(["over trainer_eye "])


func test_it_walks_the_longer_way_first_the_other_once_level() -> void:
	_map([], Vector2i(7, 3))
	var watcher := _trainer(Vector2i(3, 2), Vector2i.RIGHT)
	await _run(_sight(&"", ""), watcher)
	assert_array([watcher.cell, watcher.facing]).is_equal([Vector2i(7, 2), Vector2i.DOWN])


func test_it_walks_the_longer_way_first_round_a_wall_the_other_way() -> void:
	_map([Vector2i(5, 2)], Vector2i(7, 3))
	var watcher := _trainer(Vector2i(3, 2), Vector2i.RIGHT)
	var said := await _run(_sight(&"", ""), watcher)
	assert_array(said).is_empty()
	# Right to (4, 2), the wall: down to (4, 3), then right next to the player.
	assert_array([watcher.cell, watcher.facing, _player.facing]).is_equal(
		[Vector2i(6, 3), Vector2i.RIGHT, Vector2i.LEFT]
	)
	assert_int(_steps.size()).is_equal(4)


func test_blocked_both_ways_it_stops_where_it_is_and_speaks_there() -> void:
	_map([Vector2i(5, 4)], Vector2i(5, 7))
	var watcher := _trainer(Vector2i(5, 2))
	var said := await _run(_sight(), watcher)
	assert_array(said).is_equal(["Hey!"])
	assert_array([watcher.cell, watcher.facing]).is_equal([Vector2i(5, 3), Vector2i.DOWN])


func test_with_no_trainer_event_nothing_happens() -> void:
	_map([], Vector2i(5, 7))
	assert_array(await _run(_sight(), null)).is_empty()
	assert_array(_world.fake_audio.played).is_empty()


func test_a_trainer_s_event_sees_walks_up_fights_and_once_beaten_only_talks() -> void:
	_map([], Vector2i(5, 6), Vector2i.LEFT)
	var joey := _world.battles.trainers.find(&"joey")
	joey.title = "Youngster"
	joey.name = "Joey"
	joey.party.assign([{"species": &"flamon", "level": 5, "moves": [&"tackle"]}])
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var watcher := _trainer_event(Vector2i(5, 2))
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var said: Array[String] = []
	for _step in 6000:
		_world.events.advance(FRAME)
		watcher.advance(FRAME)
		_player.advance(FRAME)
		var top := _world.screens.top()
		var box := _world.dialogue.box
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves"]
			and not _world.inputs.is_empty()
		):
			_world.press(_world.inputs.pop_front())
		elif box != null and box.visible and top == box:
			box.set_process(false)
			box.advance(10.0)
			said.append(box.shown_text())
			_world.press("ui_accept")
		elif top != null and top.has_method(&"advance"):
			top.call(&"advance", FRAME * 6)
		elif watcher.page == watcher.pages[2]:
			break
		await get_tree().process_frame
	assert_array(said).is_equal(["Hey!"])
	assert_array(_world.inputs).is_empty()
	assert_object(watcher.page).is_same(watcher.pages[2])
	assert_array([watcher.cell, _player.facing]).is_equal([Vector2i(5, 5), Vector2i.UP])
	assert_bool(_world.story.has(_world.story.local(watcher, &"A"))).is_false()


func test_a_trainer_sees_a_player_only_once_it_has_a_pokemon_able_to_fight() -> void:
	_map([], Vector2i(5, 6), Vector2i.LEFT)
	var fainted := _world.make(&"plainmon", [&"tackle"], 100)
	fainted.hp = 0
	_world.add_party([fainted])
	var watcher := _trainer_event(Vector2i(5, 2))
	var spotted := _world.story.local(watcher, &"A")
	for _step in 30:
		_world.events.advance(FRAME)
		await get_tree().process_frame
	# Never on: no autorun page, the player free to move.
	assert_bool(_world.story.has(spotted)).is_false()
	assert_object(watcher.page).is_same(watcher.pages[0])
	assert_array(_world.fake_audio.played).is_empty()
	# The player receives a Pokémon able to fight: seen.
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	for _step in 3:
		_world.events.advance(FRAME)
		await get_tree().process_frame
	assert_bool(_world.story.has(spotted)).is_true()
