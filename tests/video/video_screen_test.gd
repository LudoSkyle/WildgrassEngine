extends GdUnitTestSuite

# Videos (feature 51): the `video` screen plays a stream to its end, the
# music paused meanwhile; skipped by a key only after its delay; a video
# missing or that cannot play logged and closed; the event command holds
# its list until the screen closes.

const World := preload("res://tests/support/walking_world.gd")
const FakeVideo := preload("res://tests/support/fake_video.gd")
const Events := preload("res://tests/events/events_test.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# A music plays: Godot keeps a pause only on a player that plays.
	_music("town")
	_world.audio.play_music(&"town")


## A silent music `sound_name` of 5 seconds.
func _music(sound_name: String) -> void:
	var music := AudioStreamWAV.new()
	music.mix_rate = 8000
	music.format = AudioStreamWAV.FORMAT_8_BITS
	var data := PackedByteArray()
	data.resize(8000 * 5)
	music.data = data
	var path := _world.sandbox.root + "audio/music/%s.wav" % sound_name
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	music.save_to_wav(path)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _video(length := 0.5) -> FakeVideo:
	var video := FakeVideo.new()
	video.length = length
	return video


func _open(args: Dictionary) -> WgVideoScreen:
	return _world.screens.open(&"video", args) as WgVideoScreen


## Whether `screen` closed: freed once closed.
func _closed(screen: Variant) -> bool:
	return not is_instance_valid(screen) or (screen as WgVideoScreen).is_closed()


## Frames go by until `screen` closes, at most `frames`.
func _until_closed(screen: WgVideoScreen, frames := 120) -> void:
	for frame in frames:
		if _closed(screen):
			return
		await get_tree().process_frame


func _key(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _click(button := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return event


func test_a_video_plays_to_its_end_the_music_paused_meanwhile_then_going_on() -> void:
	var screen := _open({"video": _video(0.2)})
	assert_bool(_world.audio.music.current.stream_paused).is_true()
	assert_bool(_world.audio.ambience.current.stream_paused).is_false()
	assert_bool(screen.stills_map).is_true()
	await get_tree().process_frame
	assert_bool(_closed(screen)).is_false()
	await _until_closed(screen)
	assert_bool(_closed(screen)).is_true()
	assert_bool(_world.audio.music.current.stream_paused).is_false()
	assert_str(String(_world.audio.music_name())).is_equal("town")
	assert_array(_world.logged).is_empty()


func test_a_music_leaving_is_cut_as_under_a_jingle() -> void:
	_music("route")
	_world.audio.play_music(&"route")
	assert_str(String(_world.audio.music.leaving_name)).is_equal("town")
	_open({"video": _video()})
	assert_str(String(_world.audio.music.leaving_name)).is_empty()
	assert_bool(_world.audio.music.leaving.playing).is_false()


func test_drawn_with_its_proportions_and_pixelated_when_asked() -> void:
	var screen := _open({"video": _video(), "pixelated": true})
	await get_tree().process_frame
	var frame := screen.get_node("Frame") as AspectRatioContainer
	assert_float(frame.ratio).is_equal(2.0)
	var player := screen.get_node("Frame/Player") as VideoStreamPlayer
	assert_int(player.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	var smooth := _open({"video": _video()}).get_node("Frame/Player") as CanvasItem
	assert_int(smooth.texture_filter).is_not_equal(CanvasItem.TEXTURE_FILTER_NEAREST)


func test_a_key_stops_it_only_after_its_delay() -> void:
	var screen := _open({"video": _video(5.0), "skip_after": 0.05})
	_world.screens.handle_input(_key("ui_accept"))
	assert_bool(_closed(screen)).is_false()
	while screen.played < 0.05:
		await get_tree().process_frame
	assert_bool(screen.can_skip()).is_true()
	_world.screens.handle_input(_click(MOUSE_BUTTON_RIGHT))
	assert_bool(_closed(screen)).is_false()
	_world.screens.handle_input(_key("ui_accept"))
	assert_bool(_closed(screen)).is_true()
	assert_bool(_world.audio.music.current.stream_paused).is_false()


func test_cancel_and_a_left_click_stop_it_too() -> void:
	var cancelled := _open({"video": _video(5.0), "skip_after": 0.0})
	_world.screens.handle_input(_key("ui_cancel"))
	assert_bool(_closed(cancelled)).is_true()
	var clicked := _open({"video": _video(5.0), "skip_after": 0.0})
	_world.screens.handle_input(_click())
	assert_bool(_closed(clicked)).is_true()


func test_by_default_no_key_stops_it() -> void:
	var screen := _open({"video": _video(5.0)})
	for frame in 5:
		await get_tree().process_frame
	_world.screens.handle_input(_key("ui_accept"))
	_world.screens.handle_input(_click())
	assert_bool(screen.can_skip()).is_false()
	assert_bool(_closed(screen)).is_false()


func test_a_video_missing_or_not_a_video_is_logged_and_closes_at_once() -> void:
	var missing := _open({"video": "intro.ogv"})
	await get_tree().process_frame
	assert_bool(_closed(missing)).is_true()
	var not_video := _open({"video": "res://addons/wildgrass/video/video_screen.tscn"})
	await get_tree().process_frame
	assert_bool(_closed(not_video)).is_true()
	assert_array(_world.logged).is_equal(
		[
			"ERROR no video at '%s'" % _world.paths.resolve(&"videos", "intro.ogv"),
			"ERROR 'res://addons/wildgrass/video/video_screen.tscn' is not a video"
		]
	)
	assert_bool(_world.audio.music.current.stream_paused).is_false()


func test_a_video_that_cannot_play_is_logged_and_closes() -> void:
	var video := _video()
	video.playable = false
	var screen := _open({"video": video})
	await _until_closed(screen, 5)
	assert_bool(_closed(screen)).is_true()
	assert_array(_world.logged).is_equal(
		["ERROR the video stopped before its end: it could not be played"]
	)
	assert_bool(_world.audio.music.current.stream_paused).is_false()


func test_a_path_is_read_in_the_folder_asked() -> void:
	_open({"video": "Movies/intro.ogv", "folder": &"graphics"})
	assert_array(_world.logged).is_equal(
		["ERROR no video at '%s'" % _world.paths.resolve(&"graphics", "Movies/intro.ogv")]
	)


func test_an_event_s_video_holds_its_list_until_the_screen_closes() -> void:
	_world.map({}, Vector2i(8, 8))
	var command := WgEventVideo.new()
	command.video = _video(5.0)
	command.skip_after = 0.0
	command.pixelated = true
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.pages = [
		Events.page(
			[command, Events.switch_on(9)] as Array[WgEventCommand],
			{"trigger": WgEventPage.Trigger.AUTORUN}
		)
	]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(1.0 / 60.0)
	var screen := _world.screens.top() as WgVideoScreen
	assert_object(screen).is_not_null()
	assert_float(screen.skip_after).is_equal(0.0)
	var player := screen.get_node("Frame/Player") as VideoStreamPlayer
	assert_int(player.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_world.screens.handle_input(_key("ui_accept"))
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_true()
