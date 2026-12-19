extends GdUnitTestSuite

# A triple battle on the battle screen (feature 33): its six places where
# the reference puts them, its compact bars, the targets in three columns
# and the cursor going round them, the X key's Shift, a Shift's calls back
# and sendings out, Ally Switch's mosaic. The logic: triple_battle_test.gd,
# triple_shift_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")
const ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")
const ScreenSwap := preload("res://addons/wildgrass/battle/battle_screen_swap.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")

var _world: World
## Each place as all six were out: `[picture shown, its feet, bar at, bar
## width, HP in figures shown, each part within the bar, the name ending
## before the gender]`.
var _places := {}
## The targets' labels when one was chosen: `[text, dimmed, x]`.
var _grid: Array = []
## What the screen said.
var _said: Array[String] = []


func before_test() -> void:
	_places.clear()
	_grid.clear()
	_said.clear()
	_world = World.new(self)
	var pound := WgMove.new()
	pound.id = &"pound"
	pound.name = "Pound"
	pound.type = &"normal"
	pound.category = WgMove.Category.PHYSICAL
	pound.power = 40
	pound.accuracy = 0
	pound.pp = 10
	pound.target = &"adjacent_pokemon"
	_world.moves.register(pound)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _triple(foes: Array) -> WgBattle:
	var battle := _world.battle(_world.party.all(), foes)
	battle.setup.triple = true
	battle.config.critical_rates.assign([0])
	return battle


func _party(level := 100) -> void:
	_world.add_party(
		[
			_world.make(&"plainmon", [&"pound"], level),
			_world.make(&"aquamon", [&"pound"], level),
			_world.make(&"leafmon", [&"pound"], level)
		]
	)


func _foes(level := 2) -> Array:
	return [
		_world.make(&"flamon", [&"pound"], level),
		_world.make(&"birdmon", [&"pound"], level),
		_world.make(&"icemon", [&"pound"], level)
	]


## Records each place once all six are out, and the targets' labels.
func _watch(screen: WgBattleScreen) -> void:
	screen.ticked.connect(
		func(_seconds: float) -> void:
			if (
				_places.is_empty()
				and range(6).all(func(at: int) -> bool: return screen._bar(at).visible)
			):
				for slot in 6:
					var bar := screen._bar(slot)
					var figures := bar.get_node(bar.hp_label) as CanvasItem
					var right := 0.0
					for part in bar.get_children():
						if part is Control and (part as Control).visible:
							right = maxf(right, (part as Control).get_rect().end.x)
					_places[slot] = [
						screen._picture(slot).visible,
						screen._picture(slot).position,
						bar.position,
						bar.size.x,
						figures.visible,
						right <= bar.size.x,
						(
							(bar.get_node(bar.name_label) as Control).get_rect().end.x
							<= (bar.get_node(bar.gender_label) as Control).position.x
						)
					]
	)
	screen.picked.connect(
		func(_index: int) -> void:
			if screen.phase == &"targets" and _grid.is_empty():
				for path in ScreenPlaces.grid_labels(screen):
					var label := screen.get_node(path) as Label
					_grid.append([label.text, label.modulate.a < 1.0, label.position.x])
	)


## The screen on the triple's menu, Plainmon choosing.
func _on_the_menu() -> WgBattleScreen:
	_party()
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": _triple(_foes())})
	screen.said.connect(func(text: String) -> void: _said.append(text))
	screen.run()
	for _step in 600:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	_world.fake_audio.played.clear()
	return screen


func _key(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func test_each_of_the_six_at_the_reference_s_place_its_bar_compact() -> void:
	_party()
	_world.opened = _watch
	# Each: FIGHT, Pound, the first it reaches.
	for _turn in 6:
		_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _world.play(_triple(_foes()))).is_equal("won")
	assert_array(_world.heard.slice(0, 2)).is_equal(
		["A wild Flamon, Birdmon and Icemon appeared!", "Go! Plainmon, Aquamon, and Leafmon!"]
	)
	var screen := WgBattleScreen.new()
	var anchors := screen.triple_anchors.duplicate()
	var bars := screen.triple_bars.duplicate()
	screen.free()
	assert_array(anchors).is_equal(
		[
			Vector2(45, 160),
			Vector2(130, 110),
			Vector2(110, 180),
			Vector2(195, 130),
			Vector2(175, 200),
			Vector2(260, 150)
		]
	)
	assert_array(bars).is_equal(
		[
			Vector2(2, 193),
			Vector2(2, 5),
			Vector2(108, 196),
			Vector2(108, 8),
			Vector2(214, 199),
			Vector2(214, 11)
		]
	)
	for slot in 6:
		assert_array(_places[slot]).is_equal(
			[true, anchors[slot], bars[slot], WgBattleBar.COMPACT.x, false, true, true]
		)
	# The targets: foes on top, left to right, the player's below; Pound
	# from the left reaches the foes before it and beside, and its ally.
	(
		assert_array(_grid.map(func(at: Array) -> String: return at[0]))
		. is_equal(["Flamon", "Birdmon", "Icemon", "Plainmon", "Aquamon", "Leafmon"])
	)
	(
		assert_array(_grid.map(func(at: Array) -> bool: return at[1]))
		. is_equal([false, false, true, true, false, true])
	)
	var columns: Array = _grid.map(func(at: Array) -> float: return at[2])
	assert_float(columns[1] - columns[0]).is_equal(WgBattleScreen._ScreenChoice.TRIPLE_COLUMN)
	assert_float(columns[5] - columns[4]).is_equal(WgBattleScreen._ScreenChoice.TRIPLE_COLUMN)


func test_the_player_s_picture_stands_as_a_double_s() -> void:
	_party()
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": _triple(_foes())})
	var own := screen.get_node(screen.player_sprite) as Sprite2D
	var intro := WgBattleScreen._ScreenIntro
	assert_vector(own.position).is_equal(intro.PLAYER_AT_DOUBLE + Vector2(intro.SLIDE_X, 0))


func test_the_cursor_goes_round_the_six_as_the_reference_s() -> void:
	var screen := _on_the_menu()
	var steps := {}
	for action: String in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		steps[action] = range(6).map(
			func(at: int) -> int: return ScreenPlaces.grid_step(screen, at, _key(action))
		)
	assert_array(steps["ui_right"]).is_equal([1, 2, 3, 4, 5, 0])
	assert_array(steps["ui_left"]).is_equal([5, 0, 1, 2, 3, 4])
	assert_array(steps["ui_up"]).is_equal([3, 4, 5, 0, 1, 2])
	assert_array(steps["ui_down"]).is_equal([3, 4, 5, 0, 1, 2])
	assert_int(ScreenPlaces.grid_step(screen, 0, _key("ui_accept"))).is_equal(-1)
	assert_array(ScreenPlaces.grid_labels(screen)).is_equal(
		[
			^"Box/Targets/Foe1",
			^"Box/Targets/Foe2",
			^"Box/Targets/Foe3",
			^"Box/Targets/Own1",
			^"Box/Targets/Own2",
			^"Box/Targets/Own3"
		]
	)
	var places := []
	for at in 6:
		places.append([ScreenPlaces.grid_side(screen, at), ScreenPlaces.grid_position(screen, at)])
	assert_array(places).is_equal([[1, 0], [1, 1], [1, 2], [0, 0], [0, 1], [0, 2]])


func test_the_x_key_shifts_an_end_s_pokemon_never_the_middle_s() -> void:
	var screen := _on_the_menu()
	var battle := screen.battle
	var plainmon: WgBattler = battle.sides[0][0]
	var aquamon: WgBattler = battle.sides[0][1]
	# Plainmon, at the left: the decision sound, then Aquamon's menu.
	_world.press("ui_focus_next")
	assert_array(_world.fake_audio.played).contains(["play confirm"])
	assert_object(screen._choosing).is_same(aquamon)
	# Aquamon, at the middle: nothing.
	_world.fake_audio.played.clear()
	_world.press("ui_focus_next")
	assert_array(_world.fake_audio.played).is_empty()
	assert_object(screen._choosing).is_same(aquamon)
	assert_str(screen.phase).is_equal(&"menu")
	# Aquamon then Leafmon fight; Plainmon goes to the middle first.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	for _step in 2000:
		if _said.has("Plainmon moved to the center!") and screen.phase == &"menu":
			break
		if screen.phase in [&"menu", &"moves", &"targets"] and not _world.inputs.is_empty():
			_world.press(_world.inputs.pop_front())
		else:
			screen.advance(0.1)
	assert_array(_said).contains(["Plainmon moved to the center!"])
	assert_int(plainmon.position).is_equal(1)
	assert_object(screen._shown[2]).is_same(plainmon)
	assert_vector(screen._picture(2).position).is_equal(screen._anchor(2))
	assert_object(screen._bar(2).battler).is_same(plainmon)


func test_a_held_end_s_x_key_sounds_and_nothing_more() -> void:
	var screen := _on_the_menu()
	var battle := screen.battle
	var plainmon: WgBattler = battle.sides[0][0]
	plainmon.add_effect(Held.new(battle.active(1, 1)))
	_world.press("ui_focus_next")
	assert_array(_world.fake_audio.played).is_equal(["play confirm"])
	assert_str(screen.phase).is_equal(&"menu")
	assert_object(screen._choosing).is_same(plainmon)


func test_a_shift_calls_both_back_then_sends_them_out_at_their_new_places() -> void:
	var screen := _on_the_menu()
	var battle := screen.battle
	var plainmon: WgBattler = battle.sides[0][0]
	var aquamon: WgBattler = battle.sides[0][1]
	# The logic went on: both hit later in the turn.
	var shown_hp := {}
	for battler: WgBattler in [plainmon, aquamon]:
		shown_hp[battler] = screen._bar(screen._shown.find(battler)).hp
		battler.hp -= 10
	plainmon.position = 1
	aquamon.position = 0
	var event := WgBattleEvent.of(&"swap", plainmon)
	event.what = &"shift"
	event.values = {"other": aquamon}
	await screen._play([event])
	# Each bar at the HP shown so far, not as it is once hit.
	assert_int(screen._bar(2).hp).is_equal(shown_hp[plainmon])
	assert_int(screen._bar(0).hp).is_equal(shown_hp[aquamon])
	var heard := []
	for sound: String in _world.fake_audio.played:
		if sound.begins_with("play") or sound.begins_with("cry"):
			heard.append(sound)
	assert_array(heard).is_equal(
		[
			"play recall",
			"play recall",
			"play send_out",
			"play ball_open",
			"cry plainmon",
			"play send_out",
			"play ball_open",
			"cry aquamon"
		]
	)
	assert_object(screen._shown[2]).is_same(plainmon)
	assert_object(screen._shown[0]).is_same(aquamon)
	for slot: int in [0, 2]:
		assert_bool(screen._picture(slot).visible).is_true()
		assert_vector(screen._picture(slot).position).is_equal(screen._anchor(slot))
		assert_bool(screen._bar(slot).shown).is_true()
	assert_object(screen._bar(2).battler).is_same(plainmon)
	assert_object(screen._bar(0).battler).is_same(aquamon)


func test_a_foe_s_shift_comes_out_of_its_balls_with_no_throw() -> void:
	var screen := _on_the_menu()
	var battle := screen.battle
	# As in a turn.
	battle.turn = 1
	var icemon: WgBattler = battle.sides[1][2]
	var birdmon: WgBattler = battle.sides[1][1]
	icemon.position = 1
	birdmon.position = 2
	var event := WgBattleEvent.of(&"swap", icemon)
	event.what = &"shift"
	event.values = {"other": birdmon}
	await screen._play([event])
	var heard := []
	for sound: String in _world.fake_audio.played:
		if sound.begins_with("play") or sound.begins_with("cry"):
			heard.append(sound)
	assert_array(heard).is_equal(
		[
			"play recall",
			"play recall",
			"play ball_open",
			"cry icemon",
			"play ball_open",
			"cry birdmon"
		]
	)
	assert_object(screen._shown[3]).is_same(icemon)
	assert_object(screen._shown[5]).is_same(birdmon)
	for slot: int in [3, 5]:
		assert_vector(screen._picture(slot).position).is_equal(screen._anchor(slot))
		assert_object(screen._picture(slot).modulate).is_equal(Color.WHITE)


func test_a_shift_to_a_fainted_middle_sends_out_only_the_one_moving() -> void:
	var screen := _on_the_menu()
	var battle := screen.battle
	var plainmon: WgBattler = battle.sides[0][0]
	var aquamon: WgBattler = battle.sides[0][1]
	aquamon.hp = 0
	screen._picture(2).visible = false
	screen._bar(2).shown = false
	plainmon.position = 1
	aquamon.position = 0
	var event := WgBattleEvent.of(&"swap", plainmon)
	event.what = &"shift"
	event.values = {"other": aquamon}
	await screen._play([event])
	assert_int(_world.fake_audio.played.count("play recall")).is_equal(1)
	assert_int(_world.fake_audio.played.count("play send_out")).is_equal(1)
	assert_object(screen._shown[2]).is_same(plainmon)
	assert_object(screen._shown[0]).is_null()
	assert_bool(screen._picture(0).visible).is_false()
	assert_bool(screen._bar(0).shown).is_false()


func test_ally_switch_blurs_each_picture_in_blocks_the_ally_s_first() -> void:
	var screen := _on_the_menu()
	var battle := screen.battle
	var plainmon: WgBattler = battle.sides[0][0]
	var aquamon: WgBattler = battle.sides[0][1]
	# Each step, the blocks of the pictures at Plainmon's and Aquamon's
	# old places.
	var blocks: Array = []
	screen.ticked.connect(
		func(_seconds: float) -> void:
			var step := []
			for slot: int in [0, 2]:
				var blur := screen._picture(slot).material as ShaderMaterial
				step.append(float(blur.get_shader_parameter(&"mosaic")) if blur != null else 1.0)
			blocks.append(step)
	)
	plainmon.position = 1
	aquamon.position = 0
	var event := WgBattleEvent.of(&"swap", plainmon)
	event.what = &"ally_switch"
	event.values = {"other": aquamon}
	var done := [false]
	var playing := func() -> void:
		await screen._play([event])
		done[0] = true
	playing.call()
	for _step in 100:
		if done[0]:
			break
		screen.advance(0.05)
	# Plainmon's old place first, now Aquamon's: up to 10 in 0.25 s, then
	# back; then the other; one second in all (each step seen as the next
	# begins).
	assert_bool(done[0]).is_true()
	assert_int(blocks.size()).is_between(20, 22)
	assert_array(blocks[5]).is_equal([ScreenSwap.MOSAIC, 1.0])
	assert_array(blocks[15]).is_equal([1.0, ScreenSwap.MOSAIC])
	assert_object(screen._picture(0).texture).is_same(screen._textures[aquamon])
	assert_object(screen._picture(2).texture).is_same(screen._textures[plainmon])
	for slot: int in [0, 2]:
		assert_object(screen._picture(slot).material).is_null()
	assert_object(screen._bar(0).battler).is_same(aquamon)
	assert_object(screen._bar(2).battler).is_same(plainmon)
	assert_int(_world.fake_audio.played.count("play recall")).is_equal(0)


func test_the_player_s_three_bars_hidden_while_choosing_shown_on_the_bars_key() -> void:
	var screen := _on_the_menu()
	var shown := func() -> Array:
		return range(6).map(func(at: int) -> bool: return screen._bar(at).shown)
	assert_array(shown.call()).is_equal([false, true, false, true, false, true])
	_world.press("ui_focus_prev")
	assert_array(shown.call()).is_equal([true, true, true, true, true, true])


func test_each_place_s_banner_at_the_reference_s_place() -> void:
	var screen := _on_the_menu()
	var banners := screen.triple_banners.duplicate()
	assert_array(banners).is_equal(
		[
			Vector2(2, 59),
			Vector2(177, 80),
			Vector2(2, 94),
			Vector2(177, 115),
			Vector2(2, 129),
			Vector2(177, 150)
		]
	)
	for slot in 6:
		var event := WgBattleEvent.of(&"ability", screen._shown[slot])
		event.what = &"intimidate"
		WgBattleScreen._ScreenBanner.show(screen, event)
		var banner := screen.get_node(screen.banners[slot]) as Control
		assert_float(banner.get_meta(&"rest")).is_equal(banners[slot].x)
		assert_float(banner.position.y).is_equal(banners[slot].y)


func test_a_ball_at_the_foe_at_the_far_end_goes_there() -> void:
	var screen := _on_the_menu()
	var thrown := screen.get_node(screen.ball) as WgBattleBall
	var flown: Array[Vector2] = []
	screen.ticked.connect(func(_seconds: float) -> void: flown.append(thrown.centre()))
	var event := WgBattleEvent.of(&"throw", screen.battle.sides[1][2])
	event.what = &"poke_ball"
	event.values = {"blocked": true}
	await screen._play([event])
	var ball := WgBattleScreen._ScreenBall
	assert_vector(flown[0]).is_equal(Vector2(-ball.GROUND, 160 - ball.HAND))
	var hit: Vector2 = screen.triple_anchors[5] - Vector2(0, ball.HAND)
	var nearest := INF
	for at in flown:
		nearest = minf(nearest, at.distance_to(hit))
	assert_float(nearest).is_less(3.0)
