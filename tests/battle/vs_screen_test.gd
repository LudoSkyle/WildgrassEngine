extends GdUnitTestSuite

# A trainer's battle opening as the reference's sixth generation (feature
# 33, step 9), for both looks: the VS over the field from the screen's
# opening, its band growing; each trainer's small artwork sliding in, then
# its big one shown for its challenge; the big one aside then gone as the
# trainer sends its first out, the VS fading; back at the end.

const World := preload("res://tests/support/battle_screen_world.gd")
const ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")

## A tick of the screen's clock.
const TICK := 0.05

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _picture(width: int, height: int) -> Texture2D:
	return ImageTexture.create_from_image(Image.create(width, height, false, Image.FORMAT_RGBA8))


## Joey, `artworks` its big and small artworks (none: its picture).
func _joey(artworks: Array[Texture2D] = []) -> WgTrainer:
	var joey := WgTrainer.new()
	joey.title = "Youngster"
	joey.name = "Joey"
	joey.picture = _picture(64, 64)
	if not artworks.is_empty():
		joey.artwork_big = artworks[0]
		joey.artwork_small = artworks[1]
	return joey


## The screen open on a battle of a plainmon against `trainers`, each one
## Flamon.
func _screen(trainers: Array[WgTrainer]) -> WgBattleScreen:
	var foes := []
	for _trainer in trainers:
		foes.append(_world.make(&"flamon"))
	var battle := _world.battle([_world.make(&"plainmon", [&"tackle"], 50)], foes, 1, &"trainer")
	battle.setup.trainers.assign(trainers)
	return _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen


## Runs `screen` `ticks` ticks, after `playing` started; at each, the
## first before any: the VS's alpha (0 hidden), the small artwork's x and
## alpha, the big one's x and alpha, the line said, the sounds.
func _run(screen: WgBattleScreen, ticks: int, playing: Callable) -> Array:
	var said := [""]
	screen.said.connect(func(text: String) -> void: said[0] = text)
	var vs := screen.get_node(screen.vs) as WgBattleVs
	var big := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	playing.call()
	var seen := []
	var heard := 0
	for tick in ticks + 1:
		if tick > 0:
			screen.advance(TICK)
		var small := vs.smalls[0]
		var played := _world.fake_audio.played
		(
			seen
			. append(
				{
					"vs": vs.modulate.a if vs.visible else 0.0,
					"small": [small.position.x, small.modulate.a],
					"big": [big.position.x, big.modulate.a],
					"said": said[0],
					"heard": played.slice(heard),
				}
			)
		)
		said[0] = ""
		heard = played.size()
	return seen


func _said_at(seen: Array, start: String) -> int:
	for tick in seen.size():
		if str(seen[tick]["said"]).begins_with(start):
			return tick
	return -1


func _near(row: Dictionary, part: String, expected: Array) -> void:
	for index in expected.size():
		(
			assert_float(float(row[part][index]))
			. override_failure_message("%s: %s, not %s" % [part, row[part], expected])
			. is_equal_approx(float(expected[index]), 0.001)
		)


func test_its_artworks_slide_in_over_the_vs_then_its_big_one_shows_for_its_challenge() -> void:
	var screen := _screen([_joey([_picture(200, 100), _picture(120, 60)])])
	var vs := screen.get_node(screen.vs) as WgBattleVs
	var big := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	# Over the field from the opening: the small artwork a quarter of its
	# width left of the screen, the big one in the middle unseen, both
	# standing on the screen's foot.
	assert_array([vs.visible, vs.smalls.size(), vs.smalls[0].offset]).is_equal(
		[true, 1, Vector2(-60, -60)]
	)
	assert_array([big.position, big.offset, big.modulate.a]).is_equal(
		[Vector2(160, 240), Vector2(-100, -100), 0.0]
	)
	# Drawn from their offsets, not round their middles.
	assert_array([vs.smalls[0].get_rect(), big.get_rect()]).is_equal(
		[Rect2(-60, -60, 120, 60), Rect2(-100, -100, 200, 100)]
	)
	var seen := _run(screen, 40, func() -> void: screen.run())
	_near(seen[0], "small", [-30, 1])
	# From black (8 frames), then 0.6 s in, still 0.3 s, shown in 0.4 s.
	_near(seen[3], "small", [-30, 1])
	_near(seen[9], "small", [65, 1])
	_near(seen[15], "small", [160, 1])
	_near(seen[21], "small", [160, 1])
	_near(seen[25], "small", [160, 0.5])
	_near(seen[25], "big", [160, 0.5])
	_near(seen[29], "big", [160, 1])
	assert_str(seen[29]["said"]).is_equal("You are challenged by Youngster Joey!")
	# The VS drawn at the screen's clock.
	assert_float(vs.seconds).is_equal_approx(40 * TICK, 0.0001)


func test_its_big_one_leaves_as_it_sends_its_first_out_the_vs_fading_then_its_ball() -> void:
	var screen := _screen([_joey()])
	var vs := screen.get_node(screen.vs) as WgBattleVs
	var seen := _run(screen, 120, func() -> void: screen.run())
	# Hidden once faded, its clock still.
	assert_bool(vs.visible).is_false()
	var faded := vs.seconds
	screen.advance(TICK)
	assert_float(vs.seconds).is_equal(faded)
	var sent := _said_at(seen, "Youngster Joey sent out Flamon!")
	assert_int(sent).is_greater(29)
	# 40 aside in 0.6 s, still till 0.8 s, then gone in 0.4 s, fading.
	_near(seen[sent], "big", [160, 1])
	_near(seen[sent + 6], "big", [140, 1])
	_near(seen[sent + 16], "big", [120, 1])
	_near(seen[sent + 20], "big", [300, 0.5])
	_near(seen[sent + 24], "big", [480, 0])
	# Then the VS fades in 8 frames, and its ball lies there 0.2 s.
	assert_array([seen[sent + 24]["vs"], seen[sent + 27]["vs"]]).is_equal([1.0, 0.0])
	assert_float(seen[sent + 25]["vs"]).is_equal_approx(1.0 - 0.05 / (8.0 / 60.0), 0.001)
	var opened := -1
	for tick in range(sent, seen.size()):
		if (seen[tick]["heard"] as Array).has("play ball_open"):
			opened = tick
			break
	assert_int(opened - sent).is_equal(31)


func test_it_comes_back_at_the_end_from_where_it_went() -> void:
	var screen := _screen([_joey()])
	var big := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	big.position.x = ScreenTrainer.GONE
	var done := [false]
	var coming := func() -> void:
		await ScreenTrainer.move(screen, &"back")
		done[0] = true
	var seen := _run(screen, 22, coming)
	# Still 0.3 s, to 40 left of its place in 0.4 s, showing, then to it.
	_near(seen[6], "big", [480, 0])
	_near(seen[10], "big", [300, 0.5])
	_near(seen[14], "big", [120, 1])
	_near(seen[18], "big", [140, 1])
	_near(seen[22], "big", [160, 1])
	assert_bool(done[0]).is_true()


func test_the_config_s_trainer_return_is_where_it_comes_back_not_where_it_challenges() -> void:
	var screen := _screen([_joey(), _joey()])
	screen.battle.config.trainer_return = Vector2(250, 100)
	var big := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	var second := screen.get_node(screen.trainer_pictures[1]) as Sprite2D
	assert_float(big.position.x).is_equal(106.0)
	big.position.x = ScreenTrainer.GONE
	var seen := _run(screen, 22, func() -> void: ScreenTrainer.move(screen, &"back"))
	_near(seen[6], "big", [480, 0])
	_near(seen[14], "big", [170, 1])
	assert_vector(big.position).is_equal_approx(Vector2(210, 95), Vector2.ONE * 0.001)
	assert_vector(second.position).is_equal_approx(Vector2(270, 105), Vector2.ONE * 0.001)
	assert_array(ScreenTrainer.return_places(screen, 1)).is_equal([Vector2(250, 100)])


func test_two_trainers_at_the_screen_s_thirds_a_picture_for_an_artwork_on_the_band() -> void:
	assert_array([ScreenTrainer.positions(1), ScreenTrainer.positions(2)]).is_equal(
		[[160.0], [106.0, 212.0]]
	)
	var amy := _joey([_picture(200, 100), _picture(120, 60)])
	var screen := _screen([amy, _joey()])
	var vs := screen.get_node(screen.vs) as WgBattleVs
	var bigs: Array[Sprite2D] = []
	for path in screen.trainer_pictures:
		bigs.append(screen.get_node(path) as Sprite2D)
	assert_array([bigs[0].position, bigs[1].position]).is_equal(
		[Vector2(106, 240), Vector2(212, 127)]
	)
	# No artwork: its picture for both.
	assert_object(bigs[1].texture).is_same(screen.battle.setup.trainers[1].picture)
	assert_object(vs.smalls[1].texture).is_same(screen.battle.setup.trainers[1].picture)
	assert_array([vs.smalls[0].position.y, vs.smalls[1].position.y]).is_equal([240.0, 127.0])
	# Too tall for the band: its feet on the box.
	var tall := WgTrainer.new()
	tall.picture = _picture(80, 200)
	var on_box := _screen([tall])
	assert_float((on_box.get_node(on_box.trainer_pictures[0]) as Node2D).position.y).is_equal(188.0)
	# A small artwork missing: the big one.
	var big_only := _joey([_picture(200, 100), null])
	var alone := _screen([big_only])
	assert_object((alone.get_node(alone.vs) as WgBattleVs).smalls[0].texture).is_same(
		big_only.artwork_big
	)
	# Either artwork: the screen's foot.
	var small_only := _joey([null, _picture(120, 60)])
	var both := _screen([big_only, small_only])
	var feet := []
	for path: NodePath in both.trainer_pictures.slice(0, 2):
		feet.append((both.get_node(path) as Node2D).position.y)
	assert_array(feet).is_equal([240.0, 240.0])


func test_no_vs_in_a_wild_battle_and_nothing_drawn_for_a_trainer_with_no_picture() -> void:
	var battle := _world.wild(_world.make(&"flamon"))
	_world.add_party([_world.make(&"plainmon")])
	var wild := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var hidden := wild.get_node(wild.vs) as WgBattleVs
	assert_bool(hidden.visible).is_false()
	# Not drawn while hidden.
	wild.advance(TICK)
	assert_float(hidden.seconds).is_zero()
	var nobody := WgTrainer.new()
	var screen := _screen([nobody])
	var vs := screen.get_node(screen.vs) as WgBattleVs
	var big := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	assert_array([vs.visible, vs.smalls[0].visible, big.visible]).is_equal([true, false, false])
	# Its timings the same: its challenge 1.45 s in.
	var seen := _run(screen, 30, func() -> void: screen.run())
	assert_int(_said_at(seen, "You are challenged")).is_equal(29)


func test_holding_again_lets_go_of_the_ones_held_before() -> void:
	var screen := _screen([_joey()])
	var vs := screen.get_node(screen.vs) as WgBattleVs
	var count := vs.get_child_count()
	var pictures: Array[Texture2D] = [_picture(8, 8), null]
	vs.hold(pictures)
	assert_array([vs.smalls.size(), vs.get_child_count()]).is_equal([2, count + 1])
	assert_array([vs.smalls[0].visible, vs.smalls[1].visible]).is_equal([true, false])


func test_a_screen_without_a_vs_keeps_its_timings() -> void:
	var screen := _screen([_joey()])
	screen.vs = ^"Nothing"
	ScreenTrainer.setup(screen)
	var big := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	var said := []
	var shown := []
	screen.said.connect(func(text: String) -> void: said.append([shown.size(), text]))
	screen.run()
	for _tick in 160:
		screen.advance(TICK)
		shown.append([big.position.x, big.modulate.a])
	# The challenge 1.45 s in, the big one shown, then gone as it sends out.
	assert_array(said[0]).is_equal([28, "You are challenged by Youngster Joey!"])
	_near({"big": shown[28]}, "big", [160, 1])
	_near({"big": shown[-1]}, "big", [480, 0])


func test_the_band_grows_past_its_height_as_it_shows_then_settles() -> void:
	var bands := []
	for at: float in [0.0, 0.1, 0.2, 0.3, 0.5, 0.55, 0.6, 3.0]:
		bands.append(WgBattleVs.band_at(at))
	var expected: Array[Vector2] = [
		Vector2(0.1, 0.1),
		Vector2(0.1, 0.0),
		Vector2(0.3875, 0.5),
		Vector2(0.675, 1.0),
		Vector2(1.25, 1.0),
		Vector2(1.125, 1.0),
		Vector2(1.0, 1.0),
		Vector2(1.0, 1.0),
	]
	for index in expected.size():
		assert_vector(bands[index]).is_equal_approx(expected[index], Vector2.ONE * 0.0001)


## Starts the trainers' move `what`, then frees the screen: the move
## ends.
func _ends_freed(what: StringName) -> void:
	var screen := _screen([_joey()])
	var done := [false]
	var moving := func() -> void:
		await ScreenTrainer.move(screen, what)
		done[0] = true
	moving.call()
	screen.advance(TICK)
	assert_bool(done[0]).is_false()
	_world.root.free()
	assert_bool(done[0]).is_true()
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)


func test_coming_in_ends_once_the_screen_is_freed() -> void:
	_ends_freed(&"in")


func test_leaving_ends_once_the_screen_is_freed() -> void:
	_ends_freed(&"out")


func test_coming_back_ends_once_the_screen_is_freed() -> void:
	_ends_freed(&"back")
