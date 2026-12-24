extends GdUnitTestSuite

# A trainer's battle opening as the reference's first games (feature 33,
# step 9) when its transition id is not 0, for both looks: no VS; the
# screen from black in 15 frames; each trainer's picture sliding in from
# the left as the player's from the right; going right as it sends its
# first out; back from the right at the end.

const World := preload("res://tests/support/battle_screen_world.gd")
const ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")
const ScreenIntro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")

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


func _trainer(name: String, picture: Texture2D) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.title = "Youngster"
	trainer.name = name
	trainer.picture = picture
	return trainer


## A battle of a plainmon against `trainers`, each one Flamon, its
## transition `id`; the player's picture of two frames.
func _battle(trainers: Array[WgTrainer], id := 2) -> WgBattle:
	var foes := []
	for _trainer_shown in trainers:
		foes.append(_world.make(&"flamon"))
	var battle := _world.battle([_world.make(&"plainmon", [&"tackle"], 50)], foes, 1, &"trainer")
	battle.setup.trainers.assign(trainers)
	battle.setup.transition = id
	battle.setup.player_picture = _picture(32, 64)
	return battle


## The screen open on `_battle(trainers)`.
func _screen(trainers: Array[WgTrainer]) -> WgBattleScreen:
	var battle := _battle(trainers)
	return _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen


## Runs `screen` from its start `ticks` ticks; at each, the first before
## any: the black's alpha, the trainer's x, the player's x, the line said,
## the sounds.
func _run(screen: WgBattleScreen, ticks: int) -> Array:
	var said := [""]
	screen.said.connect(func(text: String) -> void: said[0] = text)
	var black := screen.get_node(screen.fade) as ColorRect
	var shown := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	var own := screen.get_node(screen.player_sprite) as Sprite2D
	screen.run()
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
					"trainer": shown.position.x,
					"own": own.position.x,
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


func test_only_a_trainer_s_battle_of_id_0_opens_on_the_vs() -> void:
	var cases := []
	for id: int in [0, 2, 11, 99]:
		cases.append(ScreenIntro.on_vs(_battle([_trainer("Joey", null)], id)))
	_world.add_party([_world.make(&"plainmon")])
	cases.append(ScreenIntro.on_vs(_world.wild(_world.make(&"flamon"))))
	assert_array(cases).is_equal([true, false, false, false, false])


func test_its_picture_slides_in_from_the_left_as_the_player_s_from_the_right() -> void:
	var screen := _screen([_trainer("Joey", _picture(64, 80))])
	var vs := screen.get_node(screen.vs) as CanvasItem
	var shown := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	var own := screen.get_node(screen.player_sprite) as Sprite2D
	# No VS; its picture whole and seen, its feet 360 left of (242, 108);
	# the player's 360 right of its place.
	assert_bool(vs.visible).is_false()
	assert_array([shown.visible, shown.offset, shown.modulate.a, shown.position]).is_equal(
		[true, Vector2(-32, -80), 1.0, Vector2(242 - 360, 108)]
	)
	assert_vector(own.position).is_equal(Vector2(78 + 360, 188))
	var seen := _run(screen, 30)
	# From black in 15 frames.
	assert_float(seen[3]["black"]).is_equal_approx(1.0 - 0.15 / 0.25, 0.001)
	assert_float(seen[3]["trainer"]).is_equal(242.0 - 360.0)
	# Then both slide in 0.8 s.
	assert_float(seen[5 + 8]["trainer"]).is_equal_approx(242.0 - 180.0, 0.001)
	assert_float(seen[5 + 8]["own"]).is_equal_approx(78.0 + 180.0, 0.001)
	assert_array([seen[5 + 16]["trainer"], seen[5 + 16]["own"]]).is_equal([242.0, 78.0])
	assert_int(_said_at(seen, "You are challenged by Youngster Joey!")).is_equal(5 + 16)


func test_it_goes_right_as_it_sends_its_first_out_then_its_ball() -> void:
	var screen := _screen([_trainer("Joey", _picture(64, 80))])
	var seen := _run(screen, 140)
	var sent := _said_at(seen, "Youngster Joey sent out Flamon!")
	assert_int(sent).is_greater(21)
	# Its width off the screen in 0.8 s, then its Pokémon's ball, 0.2 s
	# lying there.
	assert_float(seen[sent]["trainer"]).is_equal(242.0)
	assert_float(seen[sent + 8]["trainer"]).is_equal_approx((242.0 + 384.0) / 2.0, 0.001)
	assert_float(seen[sent + 16]["trainer"]).is_equal_approx(384.0, 0.001)
	var opened := -1
	for tick in range(sent, seen.size()):
		if (seen[tick]["heard"] as Array).has("play ball_open"):
			opened = tick
			break
	assert_int(opened - sent).is_equal(16 + 4)


func test_it_comes_back_from_the_right_at_the_end_a_pixel_at_a_time() -> void:
	var screen := _screen([_trainer("Joey", _picture(64, 80))])
	var shown := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	var done := [false]
	var coming := func() -> void:
		await ScreenTrainer.move(screen, &"back")
		done[0] = true
	coming.call()
	assert_float(shown.position.x).is_equal(242.0 + 160.0)
	# 160 right of its place to it in 0.5 s, its x whole.
	screen.advance(0.033)
	assert_float(shown.position.x).is_equal(floorf(242.0 + 160.0 * (1.0 - 0.033 / 0.5)))
	assert_float(shown.position.x - floorf(shown.position.x)).is_equal(0.0)
	for _tick in 10:
		screen.advance(TICK)
	assert_array([shown.position.x, done[0]]).is_equal([242.0, true])


func test_the_config_s_trainer_return_is_where_it_comes_back() -> void:
	var screen := _screen([_trainer("Joey", _picture(64, 80))])
	screen.battle.config.trainer_return = Vector2(200, 90)
	var shown := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	ScreenTrainer.move(screen, &"back")
	assert_vector(shown.position).is_equal(Vector2(360, 90))
	for _tick in 11:
		screen.advance(TICK)
	assert_vector(shown.position).is_equal(Vector2(200, 90))


func test_two_trainers_side_by_side() -> void:
	var screen := _screen([_trainer("Amy", _picture(64, 64)), _trainer("May", _picture(48, 64))])
	var places: Array[Vector2] = []
	for path: NodePath in screen.trainer_pictures.slice(0, 2):
		places.append((screen.get_node(path) as Sprite2D).position)
	assert_array(places).is_equal([Vector2(202 - 360, 103), Vector2(262 - 360, 113)])
	assert_array(ScreenTrainer.first_places(1)).is_equal([Vector2(242, 108)])


func test_three_trainers_side_by_side_from_the_left() -> void:
	var screen := _screen(
		[
			_trainer("Amy", _picture(64, 64)),
			_trainer("May", _picture(48, 64)),
			_trainer("Kim", _picture(48, 64))
		]
	)
	var places: Array[Vector2] = []
	for path: NodePath in screen.trainer_pictures:
		places.append((screen.get_node(path) as Sprite2D).position)
	assert_array(places).is_equal(
		[Vector2(160 - 360, 103), Vector2(220 - 360, 113), Vector2(280 - 360, 123)]
	)


func test_a_trainer_with_no_picture_shows_none_and_the_battle_opens_the_same() -> void:
	var screen := _screen([_trainer("Joey", null)])
	var shown := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	assert_bool(shown.visible).is_false()
	assert_object(shown.texture).is_null()
	screen.run()
	for _tick in 200:
		screen.advance(TICK)
	assert_str(screen.phase).is_equal(&"menu")


func test_a_screen_of_its_own_with_no_trainer_picture_nor_vs_opens_the_same() -> void:
	var screen := _screen([_trainer("Joey", _picture(64, 80))])
	screen.trainer_pictures = [^"Nobody"]
	screen.vs = ^"Nobody"
	ScreenTrainer.setup(screen)
	screen.run()
	for _tick in 200:
		screen.advance(TICK)
	assert_str(screen.phase).is_equal(&"menu")


func test_a_screen_whose_vs_shows_and_pictures_differ_is_set_the_same() -> void:
	var screen := _screen([_trainer("Joey", _picture(64, 80))])
	var vs := screen.get_node(screen.vs) as CanvasItem
	var shown := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	vs.visible = true
	shown.centered = true
	shown.modulate.a = 0.0
	ScreenTrainer.setup(screen)
	assert_array([vs.visible, shown.centered, shown.modulate.a]).is_equal([false, false, 1.0])
