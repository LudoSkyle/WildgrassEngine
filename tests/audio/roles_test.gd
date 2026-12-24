extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _paths := {}


func before_test() -> void:
	_world = World.new(self)
	var sounds := {}
	for role: String in [
		"cursor", "confirm", "cancel", "menu", "talk", "bump", "jump", "door", "bell"
	]:
		_paths[_wav("audio/effects/%s.wav" % role, 0.5)] = role
		sounds[role] = {"kind": "effect", "name": role}
	for role: String in ["save", "item", "key_item", "tm", "berry", "fanfare"]:
		_paths[_wav("audio/jingles/%s.wav" % role, 0.3)] = role
		sounds[role] = {"kind": "jingle", "name": role}
	for kind: String in ["music", "ambience"]:
		_paths[_wav("audio/%s/%s_role.wav" % [kind, kind], 0.3)] = kind
		sounds[kind + "_role"] = {"kind": kind, "name": kind + "_role"}
	sounds.erase("bell")
	sounds.erase("fanfare")
	_world.sandbox.write_json("config/audio.json", {"sounds": sounds})
	_world.audio.setup()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _wav(relative: String, seconds: float) -> String:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 8000
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	var data := PackedByteArray()
	data.resize(int(8000 * seconds))
	stream.data = data
	var path := _world.sandbox.root + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	stream.save_to_wav(path)
	return path


## The roles of the effects playing, and of the jingle.
func _played() -> Array[String]:
	var roles: Array[String] = []
	var players: Array[AudioStreamPlayer] = _world.audio.voices.duplicate()
	players.append(_world.audio.jingle_player)
	for player in players:
		if player.playing:
			for path: String in _paths:
				if _world.audio._streams.get(path) == player.stream:
					roles.append(_paths[path])
	return roles


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _stop_all() -> void:
	for player in _world.audio.voices:
		player.stop()


func test_a_screen_s_keys_and_the_menu_opening_sound() -> void:
	_world.screens.register(&"probe", _world.sandbox.scene("probe.tscn", RecordingScreen))
	_world.screens.open(&"probe")
	for spec: Array in [
		["ui_accept", "confirm"],
		["ui_cancel", "cancel"],
		["ui_down", "cursor"],
		["ui_left", "cursor"]
	]:
		_stop_all()
		_press(spec[0])
		assert_array(_played()).override_failure_message(spec[0]).is_equal([spec[1]])
	_world.screens.top().close()
	_stop_all()
	_world.menu.open()
	assert_array(_played()).is_equal(["menu"])


func test_a_key_a_screen_takes_quietly_makes_no_sound() -> void:
	_world.screens.register(&"probe", _world.sandbox.scene("probe.tscn", RecordingScreen))
	var probe := _world.screens.open(&"probe")
	probe.set(&"quiet", true)
	_stop_all()
	_press("ui_cancel")
	assert_array(_played()).is_empty()
	assert_int((probe.get(&"inputs") as Array).size()).is_equal(1)
	# The next key, taken as any other, sounds.
	probe.set(&"quiet", false)
	_press("ui_cancel")
	assert_array(_played()).is_equal(["cancel"])


func test_a_role_prepared_is_read_then_played_as_read() -> void:
	for role: StringName in [&"door", &"save", &"music_role", &"ambience_role", &"bell", &"none"]:
		_world.audio.prepare(role)
	var read: Array[String] = []
	var looping: Array[String] = []
	for path: String in _world.audio._streams:
		read.append(_paths[path])
		var stream := _world.audio._streams[path] as AudioStreamWAV
		if stream.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			looping.append(_paths[path])
	assert_array(read).contains_exactly_in_any_order(["door", "save", "music", "ambience"])
	assert_array(looping).contains_exactly_in_any_order(["music", "ambience"])
	var prepared: Array[AudioStream] = _world.audio._streams.values()
	_stop_all()
	_world.audio.play(&"door")
	assert_array(_played()).is_equal(["door"])
	assert_array(_world.audio._streams.values()).is_equal(prepared)


func test_a_door_drawn_opening_sounds_as_it_opens_and_shuts_not_as_it_is_used() -> void:
	var door := WgDoor.new()
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = SpriteFrames.new()
	sprite.sprite_frames.add_animation(&"open")
	door.add_child(sprite)
	_world.maps.door_moved.emit(door, true)
	assert_array(_played()).is_equal(["door"])
	_stop_all()
	_world.maps.door_moved.emit(door, false)
	_world.maps.door_used.emit(door)
	assert_array(_played()).is_empty()
	door.open_sound = &"bell"
	door.close_sound = &"jump"
	_world.maps.door_moved.emit(door, true)
	assert_array(_played()).is_equal(["bell"])
	_stop_all()
	_world.maps.door_moved.emit(door, false)
	assert_array(_played()).is_equal(["jump"])
	door.free()


func test_a_door_and_a_save_sound() -> void:
	var build := MapBuilder.new(_world.sandbox)
	var town := build.map(&"", Vector2i(4, 4))
	MapBuilder.spawn(town, "Spawn", Vector2(8, 8))
	build.save("town", town)
	_world.maps.traveller = Node2D.new()
	var door := WgDoor.new()
	door.target_map = &"town"
	door.target_door = &"Spawn"
	door.transition = &"none"
	await _world.maps.use(door)
	assert_array(_played()).is_equal(["door"])
	door.free()
	assert_bool(_world.save.write(1)).is_true()
	assert_array(_played()).contains(["save"])


func test_a_write_that_fails_plays_no_save_sound() -> void:
	_world.save.add_part(
		&"bad",
		func() -> Dictionary: return {"x": Vector2i.ONE},
		func(_state: Dictionary) -> void: pass,
		func() -> void: pass
	)
	assert_bool(_world.save.write(1)).is_false()
	assert_array(_played()).not_contains(["save"])


func test_an_item_given_plays_its_jingle_and_the_message_waits_for_it() -> void:
	for spec: Array in [[&"potion", &"items"], [&"bell", &"key_items"]]:
		var item := WgItem.new()
		item.id = spec[0]
		item.pocket = spec[1]
		_world.items.register(item)
	_world.dialogue.say("Here.[give=potion]")
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	assert_array(_played()).is_equal(["item"])
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_true()
	await _world.audio.jingle_finished
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	_world.audio.jingle_player.stop()
	_world.bag.receive(&"bell")
	assert_array(_played()).contains(["key_item"])
	assert_array(_played()).not_contains(["item"])


func test_a_tm_and_a_berry_given_play_their_own_jingle_else_the_item_s() -> void:
	_world.sandbox.write_json(
		"config/bag.json",
		{
			"pockets":
			[{"id": "items"}, {"id": "tms"}, {"id": "berries"}, {"id": "keys", "reveal": true}]
		}
	)
	# A pocket that reveals first; a berry is one by its data, in any pocket.
	for spec: Array in [
		[&"tm01", &"tech", &"tms", {}],
		[&"oran_berry", &"heal", &"items", {"berry": {"growth_hours": 16.0}}],
		[&"bell", &"tech", &"keys", {"berry": {}}],
		[&"tonic", &"", &"berries", {"berry": "none"}],
	]:
		var item := WgItem.new()
		item.id = spec[0]
		item.kind = spec[1]
		item.pocket = spec[2]
		item.data = spec[3]
		_world.items.register(item)
	var roles: Array[String] = []
	for id: StringName in [&"tm01", &"oran_berry", &"bell", &"tonic"]:
		_world.bag.receive(id)
		roles.append_array(_played())
		_world.audio.jingle_player.stop()
	assert_array(roles).is_equal(["tm", "berry", "key_item", "item"])
	var sounds := _world.audio.config().sounds
	sounds["tm"]["name"] = ""
	sounds.erase("berry")
	for id: StringName in [&"tm01", &"oran_berry"]:
		_world.bag.receive(id)
		assert_array(_played()).is_equal(["item"])
		_world.audio.jingle_player.stop()


func test_the_jingle_and_sound_tags_of_a_message() -> void:
	_world.dialogue.say("Ding![sound=bell] Fanfare![jingle=fanfare]")
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	assert_array(_played()).contains_exactly_in_any_order(["bell", "fanfare"])
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_true()
	await _world.audio.jingle_finished
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()


func test_bumping_sounds_again_at_its_pace_while_it_goes_on_and_a_jump_sounds() -> void:
	_world.map({Vector2i(5, 4): T.WALL, Vector2i(5, 6): T.LEDGE}, Vector2i(12, 12))
	var player := _world.walker(Vector2i(5, 5), WgPlayerInput.new())
	player.facing = Vector2i.UP
	_world.maps.traveller = player
	_world.maps.map_changed.emit(_world.maps.current)
	Input.action_press("ui_up")
	for frame in 10:
		player.advance(0.05)
		if not _played().is_empty():
			break
	assert_array(_played()).is_equal(["bump"])
	_stop_all()
	player.advance(0.05)
	_world.audio.advance(0.2)
	assert_array(_played()).is_empty()
	player.advance(0.05)
	_world.audio.advance(0.15)
	assert_array(_played()).is_equal(["bump"])
	Input.action_release("ui_up")
	_stop_all()
	player.advance(0.05)
	player.advance(0.05)
	_world.audio.advance(1.0)
	assert_array(_played()).is_empty()
	player.step(Vector2i.DOWN)
	assert_bool(player.is_jumping).is_true()
	assert_array(_played()).is_equal(["jump"])


func test_the_first_message_the_action_key_starts_sounds_not_one_after_a_bump_or_a_step() -> void:
	_world.map({}, Vector2i(12, 12))
	var player := _world.walker(Vector2i(5, 5))
	_world.maps.traveller = player
	_world.maps.map_changed.emit(_world.maps.current)
	var message := func() -> Array[String]:
		_stop_all()
		_world.dialogue.say("Hello")
		var played := _played()
		_world.dialogue.close()
		return played
	assert_array(message.call()).is_empty()
	player.interacted.emit()
	assert_array(message.call()).is_equal(["talk"])
	assert_array(message.call()).is_empty()
	player.interacted.emit()
	player.bumped.emit(Vector2i.UP)
	assert_array(message.call()).is_empty()
	player.interacted.emit()
	player.step_started.emit(Vector2i(5, 5), Vector2i(5, 6))
	assert_array(message.call()).is_empty()
