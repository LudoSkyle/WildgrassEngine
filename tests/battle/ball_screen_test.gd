extends GdUnitTestSuite

# The ball thrown on the battle screen (feature 33, steps 4 and 9): the
# reference's throw, its timings and its way, the ball moved by its middle;
# the engine's ball rocking, sparkling, dimmed and fading.

const World := preload("res://tests/support/battle_screen_world.gd")
const ScreenBall := preload("res://addons/wildgrass/battle/battle_screen_ball.gd")

## A tick of the screen's clock.
const TICK := 0.05

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The battle screen open on a battle of a plainmon against a flamon, the
## flamon shown.
func _screen() -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.start()
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	screen._shown[1] = battle.active(1, 0)
	screen._picture(1).visible = true
	return screen


## A ball thrown at the foe with `values`, `shakes` shakes; what is seen
## at each tick, the first before any: the ball's middle and whether it is
## seen, the foe's scale and whether it is seen, the sounds of the tick.
func _throw(screen: WgBattleScreen, values: Dictionary, shakes: int, ticks: int) -> Array:
	var event := WgBattleEvent.of(&"throw", screen.battle.active(1, 0))
	event.what = &"poke_ball"
	event.values = values
	event.to = shakes
	var thrown := screen.get_node(screen.ball) as WgBattleBall
	var sprite := screen._picture(1)
	var seen := []
	var heard := 0
	ScreenBall.throw(screen, event)
	for tick in ticks + 1:
		if tick > 0:
			screen.advance(TICK)
		var played := _world.fake_audio.played
		(
			seen
			. append(
				{
					"centre": thrown.centre(),
					"ball": thrown.visible,
					"scale": sprite.scale.x,
					"foe": sprite.visible,
					"heard": played.slice(heard),
				}
			)
		)
		heard = played.size()
	return seen


## The ticks at which each sound was heard.
func _heard(seen: Array) -> Array:
	var heard := []
	for tick in seen.size():
		for sound: String in seen[tick]["heard"]:
			heard.append([tick, sound])
	return heard


func test_a_critical_capture_sounds_as_it_is_thrown_the_rest_as_any_other() -> void:
	var values := {"caught": true, "critical": true}
	(
		assert_array(_heard(_throw(_screen(), values, 1, 90)))
		. is_equal(
			[
				[0, "play send_out"],
				[0, "play critical_capture"],
				[16, "play ball_open"],
				[30, "play ball_bounce"],
				[38, "play ball_bounce"],
				[46, "play ball_bounce"],
				[56, "play ball_shake"],
				[76, "play ball_caught"],
			]
		)
	)
	assert_str(WgAudioConfig.ROLES.get("critical_capture", "")).is_equal("effect")
	# Silent until the game names it.
	assert_str(str(WgAudioConfig.new().sounds["critical_capture"]["name"])).is_empty()


func test_a_ball_caught_its_way_and_timings_are_the_reference_s() -> void:
	var screen := _screen()
	var anchor := screen._anchor(1)
	var start := Vector2(-8, screen._anchor(0).y - 40)
	var hit := anchor - Vector2(0, 40)
	var seen := _throw(screen, {"caught": true}, 3, 130)
	(
		assert_array(_heard(seen))
		. is_equal(
			[
				[0, "play send_out"],
				[16, "play ball_open"],
				[30, "play ball_bounce"],
				[38, "play ball_bounce"],
				[46, "play ball_bounce"],
				[56, "play ball_shake"],
				[76, "play ball_shake"],
				[96, "play ball_shake"],
				[116, "play ball_caught"],
			]
		)
	)
	# From the hand in an arc, 64 high at its middle.
	assert_vector(seen[0]["centre"]).is_equal(start)
	assert_vector(seen[2]["centre"]).is_equal_approx(
		start.lerp(hit, 0.25) - Vector2(0, 48), Vector2.ONE * 0.001
	)
	assert_vector(seen[4]["centre"]).is_equal_approx(
		start.lerp(hit, 0.5) - Vector2(0, 64), Vector2.ONE * 0.001
	)
	assert_vector(seen[8]["centre"]).is_equal_approx(hit, Vector2.ONE * 0.001)
	# It opens 0.2 s, the foe still whole; then the foe goes in 0.2 s.
	assert_array([seen[12]["scale"], seen[14]["scale"], seen[15]["foe"]]).is_equal([1.0, 0.5, true])
	assert_bool(seen[16]["foe"]).is_false()
	# It closes 0.5 s where it opened, then falls 1 s, each bounce lower.
	assert_vector(seen[26]["centre"]).is_equal_approx(hit, Vector2.ONE * 0.001)
	for tick: int in [30, 38, 46]:
		assert_vector(seen[tick]["centre"]).is_equal_approx(
			anchor - Vector2(0, 8), Vector2.ONE * 0.001
		)
	var first := (seen[34]["centre"] as Vector2).y
	var second := (seen[42]["centre"] as Vector2).y
	assert_float(first).is_less(anchor.y - 8)
	assert_float(second).is_less(anchor.y - 8)
	assert_float(second).is_greater(first)
	# Caught: it stays where it fell, the foe's bar gone.
	assert_array([seen[130]["ball"], screen._bar(1).visible]).is_equal([true, false])
	assert_vector(seen[130]["centre"]).is_equal_approx(anchor - Vector2(0, 8), Vector2.ONE * 0.001)


func test_a_ball_broken_free_breaks_then_the_foe_grows_back() -> void:
	var screen := _screen()
	var seen := _throw(screen, {"caught": false}, 1, 100)
	assert_array(_heard(seen).slice(-2)).is_equal(
		[[56, "play ball_shake"], [76, "play ball_break"]]
	)
	# It breaks 0.5 s, then the foe grows back 0.2 s, and it is gone.
	assert_array([seen[85]["foe"], seen[86]["foe"]]).is_equal([false, true])
	assert_float(seen[86]["scale"]).is_equal_approx(0.0, 0.0001)
	assert_array([seen[88]["scale"], seen[89]["ball"], seen[90]["ball"]]).is_equal(
		[0.5, true, false]
	)
	assert_float(seen[90]["scale"]).is_equal(1.0)


func test_at_most_three_shakes() -> void:
	var screen := _screen()
	var seen := _throw(screen, {"caught": false}, 4, 140)
	var shakes := _heard(seen).filter(
		func(heard: Array) -> bool: return heard[1] == "play ball_shake"
	)
	assert_int(shakes.size()).is_equal(3)


func test_a_ball_blocked_goes_back_where_it_came_from() -> void:
	var screen := _screen()
	var start := Vector2(-8, screen._anchor(0).y - 40)
	var hit := screen._anchor(1) - Vector2(0, 40)
	var seen := _throw(screen, {"blocked": true}, 0, 16)
	assert_array(_heard(seen)).is_equal([[0, "play send_out"], [8, "play ball_deflect"]])
	assert_vector(seen[11]["centre"]).is_equal_approx(
		hit.lerp(start, 0.5) - Vector2(0, 48), Vector2.ONE * 0.001
	)
	assert_array([seen[13]["ball"], seen[14]["ball"], seen[14]["foe"]]).is_equal(
		[true, false, true]
	)


func test_the_engine_s_ball_rocks_sparkles_dims_and_fades() -> void:
	var screen := _screen()
	var thrown := screen.get_node(screen.ball) as WgBattleBall
	thrown.hold(null)
	assert_vector(thrown.pivot_offset).is_equal(thrown.size / 2.0)
	thrown.shaking(0.25)
	assert_float(thrown.rotation).is_equal_approx(WgBattleBall.TILT, 0.0001)
	thrown.catching(1.0)
	assert_array([thrown.sparkle, thrown.modulate]).is_equal([0.0, WgBattleBall.CAUGHT_DIM])
	thrown.breaking(0.25)
	assert_float(thrown.modulate.a).is_equal(0.75)
	thrown.catching(0.5)
	assert_float(thrown.sparkle).is_equal(0.5)
	# Held again: still and whole.
	thrown.hold(null)
	assert_array([thrown.rotation, thrown.modulate, thrown.sparkle]).is_equal(
		[0.0, Color.WHITE, 0.0]
	)


func test_its_fall_starts_where_it_closed_and_ends_on_the_ground() -> void:
	(
		assert_array([ScreenBall.fall_height(0.0), snappedf(ScreenBall.fall_height(1.0), 0.0001)])
		. is_equal([1.0, 0.0])
	)
	for t: float in [0.2, 0.6]:
		assert_float(ScreenBall.fall_height(t)).is_equal_approx(0.0, 0.0001)
