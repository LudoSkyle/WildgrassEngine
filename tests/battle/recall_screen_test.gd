extends GdUnitTestSuite

# A Pokémon called back and the ally's picture on the battle screen
# (feature 33, step 9), the reference's for both looks: the Pokémon goes
# back into its ball as its words are said, its bar gone; the ally's
# picture stands beside the player's and leaves with it.

const World := preload("res://tests/support/battle_screen_world.gd")
const Intro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")

## A tick of the screen's clock.
const TICK := 0.05


## A ball telling what it was asked to draw.
class SpyBall:
	extends WgBattleBall

	var held: Array[WgItem] = []
	var opened: Array[float] = []

	func hold(item: WgItem) -> void:
		super.hold(item)
		held.append(item)

	func opening(t: float) -> void:
		opened.append(t)


var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A picture of two frames, 32 × 32 each, one under the other.
func _two_frames() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(32, 64, false, Image.FORMAT_RGBA8))


## A picture of three frames, 48 × 48 each.
func _three_frames() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(48, 144, false, Image.FORMAT_RGBA8))


## The screen open on a wild battle, the player's Plainmon shown, its bar
## too; the screen's ball a spy.
func _shown() -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var spy := SpyBall.new()
	spy.size = Vector2(16, 16)
	spy.visible = false
	screen.add_child(spy)
	screen.ball = screen.get_path_to(spy)
	screen._shown[0] = battle.sides[0][0]
	screen._picture(0).visible = true
	screen._bar(0).visible = true
	return screen


## Plays `events` on `screen` for `ticks` ticks; at each, the first before
## any: the bar shown, the ball shown and its centre, the picture shown and
## its scale, the line said, the sounds.
func _run(screen: WgBattleScreen, events: Array[WgBattleEvent], ticks: int) -> Array:
	var said := [""]
	screen.said.connect(func(text: String) -> void: said[0] = text)
	var ball := screen.get_node(screen.ball) as WgBattleBall
	var playing := func() -> void: await screen._play(events)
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
					"bar": screen._bar(0).visible,
					"ball": [ball.visible, ball.centre()],
					"picture": [screen._picture(0).visible, screen._picture(0).scale.x],
					"said": said[0],
					"heard": played.slice(heard),
				}
			)
		)
		said[0] = ""
		heard = played.size()
	return seen


func test_called_back_as_its_words_are_said_its_ball_opening_at_its_place() -> void:
	var screen := _shown()
	var own: WgBattler = screen.battle.sides[0][0]
	var great := WgItem.new()
	great.id = &"great_ball"
	great.name = "Great Ball"
	_world.items.register(great)
	own.pokemon.ball = &"great_ball"
	var lying := screen._anchor(0) - Vector2(0, 8)
	var events: Array[WgBattleEvent] = [
		WgBattleEvent.message("wg.battle.come_back", {"pokemon": "Plainmon"}),
		WgBattleEvent.of(&"recall", own),
	]
	var seen := _run(screen, events, 10)
	# Its words and its bar gone at once.
	assert_str(seen[0]["said"]).starts_with("Plainmon")
	assert_bool(seen[0]["bar"]).is_false()
	assert_array([seen[3]["ball"][0], seen[3]["heard"]]).is_equal([false, []])
	# 0.2 s still, then its own ball opens at its place in 0.1 s.
	assert_array([seen[4]["ball"], seen[4]["heard"]]).is_equal([[true, lying], ["play recall"]])
	var spy := screen.get_node(screen.ball) as SpyBall
	assert_int(spy.held.size()).is_equal(1)
	assert_object(spy.held[0]).is_same(great)
	assert_array(spy.opened.slice(0, 2)).is_equal([0.0, 0.5])
	# Then the Pokémon shrinks into it in 0.1 s, the ball gone.
	assert_array([seen[6]["ball"][0], seen[6]["picture"]]).is_equal([false, [true, 1.0]])
	assert_array(seen[7]["picture"]).is_equal([true, 0.5])
	assert_bool(seen[8]["picture"][0]).is_false()
	assert_float(seen[8]["picture"][1]).is_equal_approx(0.0, 0.001)
	# All while its words are still in the box.
	assert_str(screen.phase).is_equal(&"message")
	assert_object(screen._shown[0]).is_null()
	# Called back once, its words done.
	for _tick in 200:
		screen.advance(TICK)
	(
		assert_array(
			_world.fake_audio.played.filter(
				func(heard: String) -> bool: return heard == "play recall"
			)
		)
		. has_size(1)
	)


func test_only_the_words_calling_it_back_go_with_it() -> void:
	var own := WgBattleEvent.of(&"recall", null)
	var cases := []
	for key: String in [
		"wg.battle.come_back",
		"wg.battle.come_back.enough",
		"wg.battle.trainer.withdrew",
		"wg.battle.used_move",
	]:
		var events: Array[WgBattleEvent] = [WgBattleEvent.message(key, {}), own]
		cases.append(Intro.called_back_with_words(events[0], events, 1))
	assert_array(cases).is_equal([true, true, true, false])
	# Nothing after its words, or no recall: alone.
	var said: Array[WgBattleEvent] = [WgBattleEvent.message("wg.battle.come_back", {})]
	assert_bool(Intro.called_back_with_words(said[0], said, 1)).is_false()
	said.append(WgBattleEvent.of(&"send_out", null))
	assert_bool(Intro.called_back_with_words(said[0], said, 1)).is_false()


func test_called_back_with_no_words_the_same_way() -> void:
	var screen := _shown()
	var events: Array[WgBattleEvent] = [WgBattleEvent.of(&"recall", screen.battle.sides[0][0])]
	var seen := _run(screen, events, 10)
	assert_array([seen[0]["bar"], seen[4]["ball"][0], seen[8]["picture"][0]]).is_equal(
		[false, true, false]
	)


## The screen open on a double against Amy, beside Lou (picture
## `picture`), the player's picture of two frames.
func _beside_lou(picture: Texture2D, kind := &"trainer") -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50), _world.make(&"plainmon")])
	var battle := _world.battle(
		_world.party.all(), [_world.make(&"flamon"), _world.make(&"flamon")], 1, kind
	)
	battle.setup.double = true
	battle.setup.player_picture = _two_frames()
	if kind == &"trainer":
		var amy := WgTrainer.new()
		amy.title = "Twins"
		amy.name = "Amy"
		battle.setup.trainers.append(amy)
	var ally := WgTrainer.new()
	ally.picture = picture
	battle.setup.allies.assign([ally])
	return _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen


func test_the_ally_s_picture_stands_a_step_right_of_the_player_s_and_leaves_with_it() -> void:
	var screen := _beside_lou(_three_frames())
	var own := screen.get_node(screen.player_sprite) as Sprite2D
	var ally := screen.get_node(screen.ally_sprite) as Sprite2D
	assert_array([own.position, ally.position]).is_equal([Vector2(58, 188), Vector2(118, 188)])
	assert_array([ally.visible, ally.vframes, ally.frame, ally.offset]).is_equal(
		[true, 3, 0, Vector2(-24, -48)]
	)
	var said := [-1]
	var ticks := [0]
	screen.said.connect(
		func(text: String) -> void:
			# Said during the tick after `ticks[0]`: its row in `seen`.
			if text.ends_with("sent out Plainmon!") and said[0] < 0:
				said[0] = ticks[0]
	)
	var seen := []
	screen.run()
	for tick in 200:
		screen.advance(TICK)
		ticks[0] = tick + 1
		seen.append([ally.visible, ally.position.x, ally.frame, own.position.x])
	# The tick its words are said.
	var go: int = said[0]
	assert_int(go).is_greater(0)
	# Both leave to the left in 1 s, each its width off the screen, a
	# frame of their throw each 0.1 s from 0.2 s.
	assert_array(seen[go]).is_equal([true, 118.0, 0, 58.0])
	assert_int(seen[go + 5][2]).is_equal(1)
	assert_float(seen[go + 10][1]).is_equal_approx(35.0, 0.001)
	assert_float(seen[go + 10][3]).is_equal_approx(13.0, 0.001)
	assert_array(seen[go + 20]).is_equal([false, -48.0, 2, -32.0])


func test_in_a_wild_battle_the_ally_s_picture_slides_in_with_the_player_s() -> void:
	var screen := _beside_lou(_two_frames(), &"wild")
	var ally := screen.get_node(screen.ally_sprite) as Sprite2D
	assert_vector(ally.position).is_equal(Vector2(118 + 360, 188))
	screen.run()
	for _tick in 21:
		screen.advance(TICK)
	assert_vector(ally.position).is_equal_approx(Vector2(118, 188), Vector2.ONE * 0.001)


func test_no_ally_or_one_with_no_picture_none_shows() -> void:
	var screen := _beside_lou(null)
	var ally := screen.get_node(screen.ally_sprite) as Sprite2D
	assert_bool(ally.visible).is_false()
	assert_object(ally.texture).is_null()
	_world.add_party([_world.make(&"plainmon")])
	var alone := (
		_world.screens.open(&"battle", {"battle": _world.wild(_world.make(&"flamon"))})
		as WgBattleScreen
	)
	assert_bool((alone.get_node(alone.ally_sprite) as Sprite2D).visible).is_false()


func test_a_screen_of_its_own_with_neither_picture_opens_and_leaves_the_same() -> void:
	var screen := _beside_lou(_two_frames())
	screen.player_sprite = ^"Nobody"
	screen.ally_sprite = ^"Nobody"
	Intro.setup(screen)
	screen.run()
	for _tick in 200:
		screen.advance(TICK)
	assert_str(screen.phase).is_equal(&"menu")
