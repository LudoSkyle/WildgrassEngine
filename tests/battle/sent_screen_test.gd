extends GdUnitTestSuite

# A Pokémon sent out mid-battle (feature 33, step 9), the reference's for
# both looks: out of its ball as its words are said, its bar at once;
# other words after it once it is out.

const World := preload("res://tests/support/battle_screen_world.gd")

## A tick of the screen's clock.
const TICK := 0.05

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The screen open on a wild battle, past its start: the player's picture
## gone, the first turn played.
func _later() -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	battle.turn = 1
	screen._player_left = true
	return screen


## Plays the battler of `side` sent out, then the words `key`, for 30
## ticks; what is seen at each, the first before any: the line said, the
## sounds, its bar shown, the player's picture's x.
func _run(screen: WgBattleScreen, side: int, key: String, values: Dictionary) -> Array:
	var events: Array[WgBattleEvent] = [
		WgBattleEvent.of(&"send_out", screen.battle.sides[side][0]),
		WgBattleEvent.message(key, values),
	]
	var said := [""]
	screen.said.connect(func(text: String) -> void: said[0] = text)
	var own := screen.get_node(screen.player_sprite) as Sprite2D
	var playing := func() -> void: await screen._play(events)
	playing.call()
	var seen := []
	var heard := 0
	for tick in 31:
		if tick > 0:
			screen.advance(TICK)
		var played := _world.fake_audio.played
		(
			seen
			. append(
				{
					"said": said[0],
					"heard": played.slice(heard),
					"bar": screen._bar(side).visible,
					"player": own.position.x,
				}
			)
		)
		said[0] = ""
		heard = played.size()
	return seen


## The tick of each sound heard, from the first.
func _heard(seen: Array) -> Array:
	var heard := []
	for tick in seen.size():
		for sound: String in seen[tick]["heard"]:
			heard.append([tick, sound])
	return heard


func test_the_player_s_thrown_as_its_words_are_said_its_bar_at_once() -> void:
	var screen := _later()
	var at := (screen.get_node(screen.player_sprite) as Sprite2D).position.x
	var seen := _run(screen, 0, "wg.battle.go", {"pokemon": "Plainmon"})
	# Its words, its bar and its throw at once; the picture stays gone.
	assert_array([seen[0]["said"], seen[0]["bar"]]).is_equal(["Go! Plainmon!", true])
	assert_array(_heard(seen).slice(0, 3)).is_equal(
		[[0, "play send_out"], [10, "play ball_open"], [14, "cry plainmon"]]
	)
	assert_float(seen[20]["player"]).is_equal(at)


func test_a_trainer_s_out_of_its_ball_as_its_words_are_said() -> void:
	var screen := _later()
	var seen := _run(
		screen,
		1,
		"wg.battle.trainer.sent_out",
		{"title": "Youngster", "name": "Joey", "pokemon": "Flamon"}
	)
	assert_array([seen[0]["said"], seen[0]["bar"]]).is_equal(
		["Youngster Joey sent out Flamon!", true]
	)
	assert_array(_heard(seen).slice(0, 2)).is_equal([[4, "play ball_open"], [8, "cry flamon"]])


func test_other_words_after_it_once_it_is_out() -> void:
	var screen := _later()
	var seen := _run(screen, 1, "wg.battle.spikes", {})
	# Out of its ball first: its words once it cried and stood 0.3 s.
	assert_array(_heard(seen).slice(0, 2)).is_equal([[4, "play ball_open"], [8, "cry flamon"]])
	assert_str(seen[13]["said"]).is_empty()
	assert_str(seen[14]["said"]).is_not_empty()


func test_one_switched_in_then_hit_comes_at_its_hp_the_blow_from_there() -> void:
	var first := _world.make(&"plainmon", [&"tackle"], 50)
	first.hp = first.max_hp() / 3
	var second := _world.make(&"plainmon", [&"tackle"], 50)
	_world.add_party([first, second])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 50))
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	battle.start()
	var gone: WgBattler = battle.sides[0][0]
	var coming: WgBattler = battle.sides[0][1]
	screen._shown[0] = gone
	screen._bar(0).show_battler(gone)
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.switch_to(1)))
	events.append_array(battle.play_turn())
	# The logic is done with the turn: the foe's Tackle already hit it.
	var full := coming.max_hp
	assert_int(coming.hp).is_less(full)
	var playing := func() -> void: await screen._play(events)
	playing.call()
	var shown: Array[int] = []
	for _tick in 400:
		screen.advance(TICK)
		var bar := screen._bar(0)
		if bar.battler == coming and (shown.is_empty() or shown[-1] != bar.hp):
			shown.append(bar.hp)
	# Its bar comes at its HP as it came, then the blow takes it down.
	assert_int(shown[0]).is_equal(full)
	assert_int(shown[-1]).is_equal(coming.hp)
	for at in range(1, shown.size()):
		assert_int(shown[at]).is_less(shown[at - 1])


func test_a_trainer_s_first_without_a_ball_glides_in_from_the_right_once() -> void:
	var screen := _later()
	screen.battle.setup.foe_without_ball = true
	var event := WgBattleEvent.of(&"send_out", screen.battle.sides[1][0])
	var sprite := screen._picture(screen._slot_out(event))
	var anchor := screen._anchor(screen._slot_out(event))
	var done := [false]
	var playing := func() -> void:
		await screen._play([event] as Array[WgBattleEvent])
		done[0] = true
	playing.call()
	var xs: Array[float] = [sprite.position.x]
	for _tick in 4:
		screen.advance(TICK)
		xs.append(sprite.position.x)
	# From past the screen's right edge to its place in 0.1 s, no ball.
	assert_float(xs[0]).is_greater(320.0)
	assert_float(xs[1]).is_between(anchor.x + 1.0, xs[0] - 1.0)
	assert_float(xs[2]).is_equal_approx(anchor.x, 0.01)
	assert_array(_world.fake_audio.played).not_contains(["play ball_open"])
	assert_array(_world.fake_audio.played).contains(["cry flamon"])
	assert_bool(screen.battle.setup.foe_without_ball).is_false()
	for _tick in 30:
		if done[0]:
			break
		screen.advance(TICK)
	# The next comes out of its ball.
	_world.fake_audio.played.clear()
	var again := _run(screen, 1, "wg.battle.spikes", {})
	assert_array(_heard(again).slice(0, 1)).is_equal([[4, "play ball_open"]])
