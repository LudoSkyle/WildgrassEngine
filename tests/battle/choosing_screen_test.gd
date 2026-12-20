extends GdUnitTestSuite

# The player choosing on the battle screen (feature 33): the Pokémon
# choosing bounces, its bar the other way, in both looks; a switch asked
# while it is held in is refused on the party screen, which stays.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Bounce := preload("res://addons/wildgrass/battle/battle_screen_bounce.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle played up to the player's first menu: its screen.
func _to_menu() -> WgBattleScreen:
	_world.add_party(
		[_world.make(&"plainmon", [&"tackle"], 50), _world.make(&"aquamon", [&"tackle"], 50)]
	)
	_world.stop_on = WgBattleScreen
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 50))
	await _world.play(battle)
	var screen := _world.battle_screen()
	_until(screen, &"menu")
	return screen


## Plays `screen` on, a message confirmed when it waits, until its phase is
## `phase`: the ticks it took.
func _until(screen: WgBattleScreen, phase: StringName) -> int:
	for tick in 2000:
		if screen.phase == phase:
			return tick
		if screen.phase == &"message" and screen.waits_confirm:
			_world.press("ui_accept")
		screen.advance(0.1)
	fail("the screen never reached %s" % phase)
	return -1


## How far the picture of slot 0 and its bar stand from `home`, their
## places.
func _off(screen: WgBattleScreen, home: Array[float]) -> Array:
	return [screen._picture(0).position.y - home[0], screen._bar(0).position.y - home[1]]


func _home(screen: WgBattleScreen) -> Array[float]:
	return [screen._picture(0).position.y, screen._bar(0).position.y]


func test_the_step_is_one_a_tenth_of_a_second_the_last_held_round_and_round() -> void:
	var steps: Array[int] = []
	for at: float in [0.0, 0.05, 0.15, 0.55, 0.65, 1.05, 1.15, 1.19, 1.25]:
		steps.append(Bounce.step_at(at))
	assert_array(steps).is_equal([0, 0, 1, 5, 6, 10, 11, 11, 0])
	assert_array(Bounce.STEPS).is_equal([0, 1, 2, 3, 4, 5, 5, 4, 3, 2, 1, 0])


func test_the_pokemon_choosing_bounces_down_its_bar_up_through_its_menu_and_moves() -> void:
	var screen: WgBattleScreen = await _to_menu()
	var home := _home(screen)
	var seen: Array = [_off(screen, home)]
	screen.advance(0.05)
	for _tick in 12:
		seen.append(_off(screen, home))
		screen.advance(0.1)
	seen.append(_off(screen, home))
	var expected: Array = [[0.0, 0.0]]
	var lifts: Array[int] = Bounce.STEPS.duplicate()
	lifts.append(0)
	for lift in lifts:
		expected.append([float(lift), float(-lift)])
	assert_array(seen).is_equal(expected)
	# FIGHT: it goes on through the moves, not started again.
	screen.advance(0.3)
	_world.press("ui_accept")
	var ticks := _until(screen, &"moves")
	screen.advance(0.1)
	var lift := float(Bounce.STEPS[Bounce.step_at(1.55 + (ticks + 1) * 0.1)])
	assert_array(_off(screen, home)).is_equal([lift, -lift])
	# Cancel: back at its place, then bouncing again from its first step.
	_world.press("ui_cancel")
	_until(screen, &"menu")
	assert_array(_off(screen, home)).is_equal([0.0, 0.0])
	screen.advance(0.15)
	assert_array(_off(screen, home)).is_equal([1.0, -1.0])
	# POKÉMON: stopped while the party screen shows.
	_world.press("ui_down")
	_world.press("ui_accept")
	for _tick in 7:
		screen.advance(0.1)
	assert_object(_world.screens.top()).is_instanceof(WgPartyScreen)
	assert_array(_off(screen, home)).is_equal([0.0, 0.0])
	screen.close()


func test_in_a_double_it_starts_again_for_the_target_and_stops_once_it_is_chosen() -> void:
	var pound := WgMove.new()
	pound.id = &"pound"
	pound.name = "Pound"
	pound.type = &"normal"
	pound.category = WgMove.Category.PHYSICAL
	pound.power = 40
	pound.pp = 10
	pound.target = &"adjacent_pokemon"
	_world.moves.register(pound)
	_world.add_party(
		[_world.make(&"plainmon", [&"pound"], 50), _world.make(&"aquamon", [&"pound"], 50)]
	)
	_world.stop_on = WgBattleScreen
	var foes := [_world.make(&"flamon", [&"pound"], 50), _world.make(&"birdmon", [&"pound"], 50)]
	var battle := _world.battle(_world.party.all(), foes)
	battle.setup.double = true
	await _world.play(battle)
	var screen := _world.battle_screen()
	_until(screen, &"menu")
	var home := _home(screen)
	_world.press("ui_accept")
	_until(screen, &"moves")
	screen.advance(0.35)
	assert_float(_off(screen, home)[0]).is_greater(0.0)
	# Pound: its target asked, from the first step again.
	_world.press("ui_accept")
	_until(screen, &"targets")
	assert_array(_off(screen, home)).is_equal([0.0, 0.0])
	screen.advance(0.15)
	assert_array(_off(screen, home)).is_equal([1.0, -1.0])
	# Cancel: the moves again, from the first step; Pound again.
	screen.advance(0.2)
	_world.press("ui_cancel")
	_until(screen, &"moves")
	assert_array(_off(screen, home)).is_equal([0.0, 0.0])
	screen.advance(0.25)
	assert_array(_off(screen, home)).is_equal([2.0, -2.0])
	_world.press("ui_accept")
	_until(screen, &"targets")
	# The target chosen: at its place, Aquamon's turn to choose.
	screen.advance(0.2)
	_world.press("ui_accept")
	_until(screen, &"menu")
	assert_object(screen._choosing).is_same(battle.sides[0][1])
	assert_array(_off(screen, home)).is_equal([0.0, 0.0])
	screen.close()


func test_a_picture_something_else_moves_is_let_go_left_where_it_is_put() -> void:
	var screen: WgBattleScreen = await _to_menu()
	screen.advance(0.25)
	# The screen playing moves it.
	screen._picture(0).position = Vector2(10, 10)
	screen.advance(0.2)
	assert_vector(screen._picture(0).position).is_equal(Vector2(10, 10))
	_world.press("ui_down")
	_world.press("ui_accept")
	for _tick in 10:
		screen.advance(0.1)
	assert_object(_world.screens.top()).is_instanceof(WgPartyScreen)
	assert_vector(screen._picture(0).position).is_equal(Vector2(10, 10))
	screen.close()


func test_studio_s_picture_bounces_down_its_bar_up() -> void:
	StudioBattleLook.prepare(_world)
	var screen: WgBattleScreen = await _to_menu()
	assert_object(screen).is_instanceof(WgStudioBattleScreen)
	# Its bar hidden on the menu, as the reference's: Y brings it in, in
	# 0.2 s. The fifth step, then the last, at its place.
	_world.press(screen.battle.config.bars_action)
	screen.advance(0.55)
	var at_five := _home(screen)
	screen.advance(0.6)
	var home := _home(screen)
	assert_array([at_five[0] - home[0], at_five[1] - home[1]]).is_equal([5.0, -5.0])
	screen.close()


func test_a_switch_while_held_in_is_refused_on_the_party_screen_which_stays() -> void:
	_world.add_party(
		[
			_world.make(&"plainmon", [&"growl", &"tackle"], 100),
			_world.make(&"aquamon", [&"tackle"], 100)
		]
	)
	# FIGHT, Growl; the foe's Mean Look. POKÉMON: Plainmon, then Aquamon:
	# Switch, refused, said, the party screen still there: Cancel; FIGHT,
	# Tackle.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_down", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_right", "ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_cancel", "ui_up", "ui_accept", "ui_right", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"mean_look"], 5))
	assert_str(await _world.play(battle)).is_equal("won")
	# The one out refused for being held in first, not for being out.
	var refused := _world.boxed.filter(func(line: String) -> bool: return line.contains("can't"))
	assert_array(refused).is_equal(
		["Plainmon can't be switched out!", "Plainmon can't be switched out!"]
	)
	assert_array(_world.heard).not_contains(["Plainmon can't escape!", "Go! Aquamon!"])
	assert_object(battle.active(0)).is_same(battle.sides[0][0])


func test_a_move_the_data_lacks_asks_no_target_and_the_choice_goes_on() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle", &"tackle"], 100)])
	# Its first move one the game's data has not.
	_world.party.at(0).moves[0].move = &"mystery"
	# FIGHT, the move the data lacks: no target asked, the turn plays, the
	# menu again.
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"splash"], 5))
	_world.stop_on = WgBattleScreen
	await _world.play(battle)
	var screen := _world.battle_screen()
	_until(screen, &"menu")
	assert_array(_world.heard).is_equal(
		[
			"A wild Flamon appeared!",
			"Go! Plainmon!",
			"The wild Flamon used Splash!",
			"But nothing happened!"
		]
	)
	screen.close()
