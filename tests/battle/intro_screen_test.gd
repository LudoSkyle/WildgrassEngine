extends GdUnitTestSuite

# The battle screen's opening (feature 33, step 9), the reference's for both
# looks: the screen from black; a wild battle's foe and the player's
# picture sliding in from either side; the player's picture leaving, a
# frame of its throw at a time, as its Pokémon is thrown and its words
# said; each Pokémon out of its ball; the player's picture of the battle,
# the config, the hook.

const World := preload("res://tests/support/battle_screen_world.gd")
const Intro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")

## A tick of the screen's clock.
const TICK := 0.05
## Ticks from a trainer's words sending its first out to the player's.
const GAP := 53

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A picture of two frames, 32 × 32 each, one under the other.
func _two_frames() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(32, 64, false, Image.FORMAT_RGBA8))


## The screen open on a wild battle of a plainmon against a flamon, the
## player's picture `picture`.
func _wild(picture: Texture2D) -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.setup.player_picture = picture
	return _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen


## Runs `screen` `ticks` ticks; what is seen at each, the first before
## any: the black over all, the player's picture, the foe's, the
## player's Pokémon's, the line said and the sounds of the tick.
func _run(screen: WgBattleScreen, ticks: int) -> Array:
	var said := [""]
	screen.said.connect(func(text: String) -> void: said[0] = text)
	var black := screen.get_node(screen.fade) as ColorRect
	var own := screen.get_node(screen.player_sprite) as Sprite2D
	var playing := func() -> void: await screen.run()
	playing.call()
	var seen := []
	var heard := 0
	for tick in ticks + 1:
		if tick > 0:
			screen.advance(TICK)
		var played := _world.fake_audio.played
		(
			seen
			. append(
				{
					"black": black.color.a if black.visible else 0.0,
					"player": [own.visible, own.position, own.frame],
					"foe": [screen._picture(1).position, screen._picture(1).modulate],
					"own": [screen._picture(0).visible, screen._picture(0).scale.x],
					"said": said[0],
					"heard": played.slice(heard),
				}
			)
		)
		said[0] = ""
		heard = played.size()
	return seen


## The first tick at which a line starting with `start` was said.
func _said_at(seen: Array, start: String) -> int:
	for tick in seen.size():
		if str(seen[tick]["said"]).begins_with(start):
			return tick
	return -1


## The sounds heard from `from` on, each `[tick after it, sound]`.
func _heard_from(seen: Array, from: int) -> Array:
	var heard := []
	for tick in range(from, seen.size()):
		for sound: String in seen[tick]["heard"]:
			heard.append([tick - from, sound])
	return heard


func test_a_wild_battle_comes_from_black_the_foe_and_the_player_sliding_in() -> void:
	var screen := _wild(_two_frames())
	var anchor := screen._anchor(1)
	var player := Vector2(78, 188)
	var own := screen.get_node(screen.player_sprite) as Sprite2D
	# Its first frame, its feet at its place, 360 to the right.
	assert_array([own.vframes, own.frame, own.offset]).is_equal([2, 0, Vector2(-16, -32)])
	var seen := _run(screen, 21)
	# Black, then the screen in 15 frames.
	assert_array([seen[0]["black"], seen[0]["player"][1]]).is_equal([1.0, player + Vector2(360, 0)])
	assert_float(seen[2]["black"]).is_equal_approx(0.6, 0.001)
	assert_float(seen[5]["black"]).is_equal(0.0)
	# Both slide 360 in 0.8 s, the foe black, then the foe shown, its cry.
	assert_array(seen[5]["foe"]).is_equal([anchor - Vector2(360, 0), Color.BLACK])
	assert_vector(seen[13]["foe"][0]).is_equal_approx(anchor - Vector2(180, 0), Vector2.ONE * 0.001)
	assert_vector(seen[13]["player"][1]).is_equal_approx(
		player + Vector2(180, 0), Vector2.ONE * 0.001
	)
	assert_array(seen[21]["foe"]).is_equal([anchor, Color.WHITE])
	assert_vector(seen[21]["player"][1]).is_equal_approx(player, Vector2.ONE * 0.001)
	assert_array([seen[21]["said"], seen[21]["heard"]]).is_equal(
		["A wild Flamon appeared!", ["cry flamon"]]
	)


func test_the_battle_starts_as_the_screen_runs_its_pokemon_out_under_the_black() -> void:
	var screen := _wild(null)
	var seen := _run(screen, 0)
	assert_float(seen[0]["black"]).is_equal(1.0)
	assert_array([screen.battle.active(0), screen.battle.active(1)]).not_contains([null])


func test_the_player_s_picture_leaves_as_its_pokemon_is_thrown_its_words_said_meanwhile() -> void:
	var screen := _wild(_two_frames())
	var seen := _run(screen, 140)
	var go := _said_at(seen, "Go! Plainmon!")
	assert_int(go).is_greater(21)
	assert_array(seen[go]["player"]).is_equal([true, Vector2(78, 188), 0])
	# A frame of its throw each 0.1 s from 0.2 s; it goes left in 1 s.
	assert_int(seen[go + 3]["player"][2]).is_equal(0)
	assert_int(seen[go + 5]["player"][2]).is_equal(1)
	assert_vector(seen[go + 10]["player"][1]).is_equal_approx(Vector2(23, 188), Vector2.ONE * 0.001)
	assert_bool(seen[go + 20]["player"][0]).is_false()
	# Its Pokémon thrown 0.3 s in: 0.5 s, its ball opening 0.1 s, then it
	# grows 0.1 s and cries.
	assert_array(_heard_from(seen, go).slice(0, 3)).is_equal(
		[[6, "play send_out"], [16, "play ball_open"], [20, "cry plainmon"]]
	)
	assert_array([seen[go + 17]["own"], seen[go + 19]["own"]]).is_equal([[false, 1.0], [true, 0.5]])


func test_without_a_picture_none_shows_its_timings_the_same() -> void:
	var screen := _wild(null)
	var own := screen.get_node(screen.player_sprite) as Sprite2D
	assert_bool(own.visible).is_false()
	var seen := _run(screen, 140)
	var go := _said_at(seen, "Go! Plainmon!")
	assert_array(_heard_from(seen, go).slice(0, 3)).is_equal(
		[[6, "play send_out"], [16, "play ball_open"], [20, "cry plainmon"]]
	)
	for row: Dictionary in seen:
		assert_bool(row["player"][0]).is_false()


func test_out_of_its_ball_the_player_s_thrown_a_foe_s_at_its_place() -> void:
	var screen := _wild(null)
	# Past the start: a foe's does not slide in.
	screen.battle.turn = 1
	var thrown := screen.get_node(screen.ball) as WgBattleBall
	var sending := func(side: int) -> void:
		await screen._send_out(WgBattleEvent.of(&"send_out", screen.battle.sides[side][0]))
	for side in 2:
		var anchor := screen._anchor(side)
		var lying := anchor - Vector2(0, 8)
		var hand := Vector2(-8, anchor.y - 40)
		var done := [false]
		var watched := func() -> void:
			await sending.call(side)
			done[0] = true
		_world.fake_audio.played.clear()
		# As left by a Pokémon fainted there: it shows again.
		screen._picture(side).modulate.a = 0.0
		watched.call()
		var centres: Array[Vector2] = [thrown.centre()]
		var shown: Array[bool] = [thrown.visible]
		var heard := []
		var ends := -1
		for tick in range(1, 30):
			var before := _world.fake_audio.played.size()
			screen.advance(TICK)
			centres.append(thrown.centre())
			shown.append(thrown.visible)
			for sound: String in _world.fake_audio.played.slice(before):
				heard.append([tick, sound])
			if done[0] and ends < 0:
				ends = tick
		if side == 0:
			# From the hand, 0.5 s in an arc 64 high, to 8 above its feet.
			assert_vector(centres[0]).is_equal(hand)
			assert_vector(centres[5]).is_equal_approx(
				hand.lerp(lying, 0.5) - Vector2(0, 64), Vector2.ONE * 0.001
			)
			# Its sound as it leaves the hand, before the first tick.
			assert_array(_world.fake_audio.played.slice(0, 1)).is_equal(["play send_out"])
			assert_array(heard).is_equal([[10, "play ball_open"], [14, "cry plainmon"]])
			assert_int(ends).is_equal(20)
		else:
			# At its place 0.2 s, then it opens.
			assert_vector(centres[0]).is_equal(lying)
			assert_array(heard).is_equal([[4, "play ball_open"], [8, "cry flamon"]])
			assert_int(ends).is_equal(14)
		# Seen until open, then gone; the Pokémon shown whole.
		assert_array([shown[0], shown[3], shown[29]]).is_equal([true, true, false])
		assert_object(screen._picture(side).modulate).is_equal(Color.WHITE)


func test_a_frame_of_the_throw_each_tenth_of_a_second_from_the_second() -> void:
	var frames := []
	for seconds: float in [0.0, 0.15, 0.2, 0.3, 0.5, 1.0]:
		frames.append(Intro.frame_at(seconds, 2))
	assert_array(frames).is_equal([0, 0, 1, 1, 1, 1])
	assert_array([Intro.frame_at(0.3, 3), Intro.frame_at(0.4, 4)]).is_equal([2, 3])
	# None, an empty one, one wider than high: one frame.
	var wide := ImageTexture.create_from_image(Image.create(64, 32, false, Image.FORMAT_RGBA8))
	(
		assert_array([Intro.frames(null), Intro.frames(ImageTexture.new()), Intro.frames(wide)])
		. is_equal([1, 1, 1])
	)
	assert_int(Intro.frames(_two_frames())).is_equal(2)


func test_in_a_double_the_player_s_picture_stands_beside_its_two() -> void:
	_world.add_party([_world.make(&"plainmon"), _world.make(&"plainmon")])
	var battle := _world.battle(
		_world.party.all(), [_world.make(&"flamon"), _world.make(&"flamon")]
	)
	battle.setup.double = true
	battle.setup.player_picture = _two_frames()
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var own := screen.get_node(screen.player_sprite) as Sprite2D
	assert_vector(own.position).is_equal(Vector2(58 + 360, 188))


func test_a_trainer_s_comes_from_black_in_8_frames_its_first_sent_as_its_words_are_said() -> void:
	var joey := WgTrainer.new()
	joey.title = "Youngster"
	joey.name = "Joey"
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"tackle"], 50)], [_world.make(&"flamon")], 1, &"trainer"
	)
	battle.setup.trainers.append(joey)
	battle.setup.player_picture = _two_frames()
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var seen := _run(screen, 200)
	# At its place from the start; from black in 8 frames.
	assert_vector(seen[0]["player"][1]).is_equal(Vector2(78, 188))
	assert_float(seen[2]["black"]).is_equal_approx(0.25, 0.001)
	assert_float(seen[3]["black"]).is_equal(0.0)
	# Its first out of its ball as its words are said, once the trainer
	# left and the VS faded (1.33 s), lying 0.2 s; the player's picture
	# still there.
	var sent := _said_at(seen, "Youngster Joey sent out Flamon!")
	assert_int(sent).is_greater(2)
	assert_array(_heard_from(seen, sent).slice(0, 2)).is_equal(
		[[31, "play ball_open"], [35, "cry flamon"]]
	)
	assert_array(seen[sent + 35]["player"]).is_equal([true, Vector2(78, 188), 0])
	# No stillness after a trainer's: the player's next once its words end.
	assert_int(_said_at(seen, "Go! Plainmon!") - sent).is_equal(GAP)


## A picture of two frames in the sandbox; its path.
func _picture_file() -> String:
	var path := _world.sandbox.root + "player.png"
	Image.create(32, 64, false, Image.FORMAT_RGBA8).save_png(path)
	return path


func test_the_player_s_picture_is_the_battle_s_else_the_config_s_through_the_hook() -> void:
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	assert_object(_world.battles.player_picture(battle)).is_null()
	_world.battles.config().player_picture = _picture_file()
	var read := _world.battles.player_picture(battle)
	assert_vector(read.get_size()).is_equal(Vector2(32, 64))
	var given := _two_frames()
	var asked := []
	_world.hooks.add(
		&"battle_player_picture",
		&"test",
		func(picture: Texture2D, for_battle: WgBattle) -> Texture2D:
			asked.append(for_battle)
			return given if picture != null else null
	)
	assert_object(_world.battles.player_picture(battle)).is_same(given)
	assert_bool(asked == [battle]).is_true()
	# The battle's own comes first; none, `play()` reads it.
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var own := ImageTexture.create_from_image(Image.create(16, 32, false, Image.FORMAT_RGBA8))
	var pictures := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		pictures.append(screen.battle.setup.player_picture)
	for picture: Texture2D in [own, null]:
		var played := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
		played.setup.player_picture = picture
		_world.inputs.assign(["ui_down", "ui_right", "ui_accept"])
		await _world.play(played)
	(
		assert_bool(
			pictures.size() == 2 and is_same(pictures[0], own) and is_same(pictures[1], given)
		)
		. is_true()
	)
	# The handler holds the battle: let go, else it leaks at exit.
	_world.hooks.remove(&"battle_player_picture", &"test")


func test_sent_out_with_the_words_sending_it_at_the_start_or_later() -> void:
	var screen := _wild(null)
	var own := WgBattleEvent.of(&"send_out", screen.battle.sides[0][0])
	var cases := []
	for key: String in [
		"wg.battle.go",
		"wg.battle.go.two",
		"wg.battle.trainer.sent_out",
		"wg.battle.player.sent_out",
		"wg.battle.dragged_out",
		"wg.battle.spikes",
		"wg.wild.appeared",
	]:
		var events: Array[WgBattleEvent] = [own, own, WgBattleEvent.message(key, {})]
		cases.append(Intro.sent_with_words(events, 0))
	assert_array(cases).is_equal([true, true, true, true, true, false, false])
	var alone: Array[WgBattleEvent] = [own, WgBattleEvent.of(&"recall", own.battler)]
	var last: Array[WgBattleEvent] = [own]
	# Words alone, not sent: none.
	var go := WgBattleEvent.message("wg.battle.go", {})
	var words: Array[WgBattleEvent] = [go, go]
	(
		assert_array(
			[
				Intro.sent_with_words(alone, 0),
				Intro.sent_with_words(last, 0),
				Intro.sent_with_words(words, 0)
			]
		)
		. is_equal([false, false, false])
	)


func test_the_pokemon_going_out_together_end_once_the_screen_is_freed() -> void:
	var screen := _wild(null)
	var never := Timer.new()
	var jobs: Array[Callable] = [func() -> void: await never.timeout]
	var done := [false]
	var waiting := func() -> void:
		await Intro.together(screen, jobs)
		done[0] = true
	waiting.call()
	screen.advance(TICK)
	assert_bool(done[0]).is_false()
	_world.root.free()
	assert_bool(done[0]).is_true()
	# The job let end, else it is left at exit.
	never.timeout.emit()
	never.free()
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)
