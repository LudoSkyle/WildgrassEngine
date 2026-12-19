extends GdUnitTestSuite

# Studio's experience screen in battle (feature 33, step 9): a run of
# experience at once over the battle blurred, as the reference's: its
# line, a panel for each of the player's Pokémon, every gauge at once,
# each level reached with its stats' panel until Confirm.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Experience := preload("res://addons/wildgrass/studio/look/studio_battle_experience.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const BitmapFont := preload("res://tests/support/studio_bitmap_font.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)
	for id: StringName in [&"plainmon", &"aquamon", &"leafmon"]:
		_world.species.find(id).forms[0].growth_rate = WgExperience.Growth.NORMAL
	_world.species.find(&"flamon").forms[0].base_experience = 100


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _picture(picture_name: String) -> Texture2D:
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	return Look.picture(look, look.interface_folder, picture_name)


## Studio's fonts 0 and 20 as two bitmap fonts whose widths a test knows.
func _with_fonts() -> void:
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	look.fonts["20"] = {"file": "Small.ttf", "size": 13, "line": 13}
	for id: String in ["0", "20"]:
		var path := look.fonts_folder.path_join(str(look.fonts[id]["file"]))
		look.built["font %s %d" % [path, Look.font_size(look, id)]] = BitmapFont.make()


## Studio's battle screen on a wild battle of a level-5 Plainmon (at its
## level's experience) and a level-5 Aquamon (at `aquamon_experience`)
## against a level-10 Flamon at 1 HP, knocked out by the Plainmon's
## Tackle: `[screen, the turn's events, where its run of experience
## starts]`. The Plainmon gains 142 (a level), the Aquamon 71.
func _knocked_out(aquamon_experience := 125) -> Array:
	var party := [_world.make(&"plainmon", [&"tackle"], 5), _world.make(&"aquamon", [&"tackle"], 5)]
	party[0].experience = WgExperience.total(WgExperience.Growth.NORMAL, 5)
	party[1].experience = aquamon_experience
	_world.add_party(party)
	var battle := _world.wild(_world.make(&"flamon", [&"splash"], 10))
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgStudioBattleScreen
	battle.start()
	battle.sides[1][0].hp = 1
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	var start := events.find_custom(
		func(event: WgBattleEvent) -> bool: return event.key.begins_with("wg.battle.gained")
	)
	return [screen, events, start]


## Plays the run on `screen`; `[the index it returned]` once done.
func _play(screen: WgStudioBattleScreen, events: Array[WgBattleEvent], start: int) -> Array:
	var played := [-1]
	var playing := func() -> void:
		played[0] = await Experience.play(screen, screen._order, events, start)
	playing.call()
	return played


## A step: `[experience reached, whether a level, its moves to learn]`.
static func _step_shown(step: Array) -> Array:
	return [step[0], step[1] != null, (step[2] as Array).size()]


func _panel(screen: WgStudioBattleScreen, at: int) -> Control:
	return screen.experience_screen().panel(at)


func _text(node: Node, path: String) -> String:
	return (node.get_node(path) as Label).text


func _fill(screen: WgStudioBattleScreen, at: int) -> float:
	var fill := _panel(screen, at).get_node(^"Gauge/Fill") as TextureRect
	return (fill.texture as AtlasTexture).region.size.x


func test_its_numbers_as_the_reference_counts_them() -> void:
	# The points passed, rounded down; at once if it takes no time.
	for counted: Array in [[0.0, 100], [0.5, 130], [0.99, 160], [1.0, 160], [2.0, 160]]:
		assert_int(Experience.experience_at(100, 160, counted[0], 1.0)).is_equal(counted[1])
	assert_int(Experience.experience_at(100, 160, 0.0, 0.0)).is_equal(160)
	# Three drawings a second, again and again.
	for drawn: Array in [[0.0, 0], [0.34, 1], [0.67, 2], [0.99, 2], [1.0, 0], [1.4, 1]]:
		assert_int(Experience.arrow_drawing(drawn[0])).is_equal(drawn[1])
	# Up from the bottom to 144 in 0.1 s, in whole pixels, and down.
	for placed: Array in [[0.0, false, 240.0], [0.03, false, 211.0], [0.1, false, 144.0]]:
		assert_float(Experience.stats_y(placed[0], placed[1])).is_equal(placed[2])
	for placed: Array in [[0.0, true, 144.0], [0.03, true, 172.0], [0.2, true, 240.0]]:
		assert_float(Experience.stats_y(placed[0], placed[1])).is_equal(placed[2])
	# Full at the next level's threshold; none at the level limit.
	var pokemon := _world.make(&"plainmon", [&"tackle"], 5)
	assert_float(Experience.share_of(pokemon, 5, 125)).is_equal(0.0)
	assert_int(roundi(Experience.share_of(pokemon, 5, 170) * 10000)).is_equal(4945)
	assert_float(Experience.share_of(pokemon, 5, 216)).is_equal(1.0)
	assert_float(Experience.share_of(pokemon, 5, 400)).is_equal(1.0)
	pokemon.maker.level_limit = 5
	assert_float(Experience.share_of(pokemon, 5, 170)).is_equal(0.0)


func test_a_run_s_steps_up_to_each_level_its_gains_summed() -> void:
	var made := _knocked_out()
	var events: Array[WgBattleEvent] = made[1]
	var start: int = made[2]
	var battle: WgBattle = (made[0] as WgStudioBattleScreen).battle
	var plainmon: WgBattler = battle.sides[0][0]
	var aquamon: WgBattler = battle.sides[0][1]
	var end := Experience.run_end(events, start)
	assert_int(end).is_equal(events.size())
	var parts := Experience.plan(events, start, end)
	assert_int(int(parts[plainmon]["gained"])).is_equal(142)
	assert_int(int(parts[aquamon]["gained"])).is_equal(71)
	var steps: Array = parts[plainmon]["steps"]
	(
		assert_array(steps.map(func(step: Array) -> Array: return [step[0], step[1] != null]))
		. is_equal([[216, true], [267, false]])
	)
	assert_int((steps[0][1] as WgBattleEvent).to).is_equal(6)
	(
		assert_array(
			(parts[aquamon]["steps"] as Array).map(func(step: Array) -> int: return step[0])
		)
		. is_equal([196])
	)
	# As the run begins: the level and experience before it.
	assert_array(Experience.then_of(plainmon, events, start)).is_equal([5, 125])
	assert_array(Experience.then_of(plainmon, events, end)).is_equal([6, 267])
	# A run ends at the first event of another kind; nothing after the
	# gains: none.
	var cut: Array[WgBattleEvent] = events.slice(0, end)
	cut.append(WgBattleEvent.of(&"faint", plainmon))
	cut.append(WgBattleEvent.message("wg.battle.gained", {}))
	assert_int(Experience.run_end(cut, start)).is_equal(end)
	assert_int(Experience.run_end(events, 0)).is_equal(0)


func test_two_runs_of_one_pokemon_merge_up_to_a_level() -> void:
	var made := _knocked_out()
	var plainmon: WgBattler = (made[0] as WgStudioBattleScreen).battle.sides[0][0]
	var events: Array[WgBattleEvent] = []
	for gained: Array in [[100, 150], [150, 216], [216, 230], [230, 240]]:
		var event := WgBattleEvent.of(&"experience", plainmon)
		event.from = gained[0]
		event.to = gained[1]
		events.append(event)
		if gained[1] == 216:
			var level := WgBattleEvent.of(&"level", plainmon)
			level.to = 6
			events.append(level)
			var learnt := WgBattleEvent.of(&"learn", plainmon)
			events.append(learnt)
	var steps: Array = Experience.plan(events, 0, events.size())[plainmon]["steps"]
	var shown := steps.map(_step_shown)
	assert_array(shown).is_equal([[216, true, 1], [240, false, 0]])


func test_the_battle_s_order_swaps_the_one_sent_out_with_the_one_at_its_place() -> void:
	var made := _knocked_out()
	var battle: WgBattle = (made[0] as WgStudioBattleScreen).battle
	var own: Array = battle.sides[0]
	var third := WgBattler.new()
	var order := [own[0], own[1], third]
	var events: Array[WgBattleEvent] = []
	for sent: Array in [[third, 0], [battle.sides[1][0], 0], [own[0], 0], [own[1], 0, &"faint"]]:
		var event := WgBattleEvent.of(sent[2] if sent.size() > 2 else &"send_out", sent[0])
		event.values = {"position": sent[1]}
		events.append(event)
	assert_array(Experience.order_after(order, events, 1)).is_equal([third, own[1], own[0]])
	assert_array(order).is_equal([own[0], own[1], third])
	assert_array(Experience.order_after(order, events, 2)).is_equal([third, own[1], own[0]])
	# Only one sent out moves; none to a place past the order.
	assert_array(Experience.order_after(order, events, 4)).is_equal([own[0], own[1], third])
	events[0].values = {"position": 1}
	assert_array(Experience.order_after([third], events, 1)).is_equal([third])


func test_its_line_then_every_gauge_at_once_then_the_level_s_stats_until_confirm() -> void:
	var made := _knocked_out()
	var screen: WgStudioBattleScreen = made[0]
	var events: Array[WgBattleEvent] = made[1]
	var heard: Array[String] = []
	screen.said.connect(func(text: String) -> void: heard.append(text))
	var layer := screen.experience_screen()
	# Over the battle, under the box; the battle blurred beneath.
	assert_int(layer.get_index()).is_less(screen._node(screen.box).get_index())
	assert_object((layer.get_node(^"Blur") as ColorRect).material).is_not_null()
	assert_bool(layer.visible).is_false()
	# The Plainmon's bar shown.
	screen._shown[0] = screen.battle.sides[0][0]
	screen._bar(0).show_battler(screen._shown[0])
	screen._bar(0).level = 5
	screen._bar(0).show_experience(125)
	# The logic went on: hit later in the turn, after its level.
	var level_hp := -1
	for event in events:
		if event.kind == &"level" and event.battler == screen._shown[0]:
			level_hp = int(event.values["hp"])
	# Shown before its level: its HP less what the level added.
	for event in events:
		if event.kind == &"level" and event.battler == screen._shown[0]:
			var before: Array = event.values["before"]
			var after: Array = event.values["after"]
			screen._bar(0).show_hp(level_hp - int(after[0]) + int(before[0]))
	screen._shown[0].hp = level_hp - 3
	_world.fake_audio.played.clear()
	var played := _play(screen, events, made[2])
	assert_bool(layer.visible).is_true()
	assert_array(heard).is_equal(["Your Pokémon gained Exp. Points!"])
	var plainmon := _panel(screen, 0)
	var aquamon := _panel(screen, 1)
	(
		assert_array(
			[
				plainmon.position,
				aquamon.position,
				_panel(screen, 2).visible,
				_panel(screen, 5).visible
			]
		)
		. is_equal([Vector2(17, 10), Vector2(162, 20), false, false])
	)
	assert_object((plainmon.get_node(^"Background") as TextureRect).texture).is_same(
		_picture("battle/expbar")
	)
	(
		assert_array(
			[
				_text(plainmon, "Name"),
				_text(plainmon, "Level"),
				_text(plainmon, "Gained"),
				_text(aquamon, "Gained"),
				(plainmon.get_node(^"Arrow") as CanvasItem).visible,
				_fill(screen, 0),
			]
		)
		. is_equal(["Plainmon", "Lv.5", "+142", "+71", false, 0.0])
	)
	assert_float((plainmon.get_node(^"Gauge") as Control).position.y).is_equal(29.0)
	# Its line written then said, every gauge fills at once.
	for _press in 2:
		_world.press("ui_accept")
		screen.advance(0.0)
	assert_array(_world.fake_audio.played).contains(["play experience_gain"])
	for _step in 12:
		screen.advance(0.1)
	# 1.2 s in: the Plainmon's at 197 (63 of 79), the Aquamon's done at 196.
	assert_array([_fill(screen, 0), _fill(screen, 1)]).is_equal([63.0, 62.0])
	for _step in 4:
		screen.advance(0.1)
	# Its level: the sound stopped, the arrow, its new level, its stats
	# coming up.
	assert_array(_world.fake_audio.played).contains(["stop effects", "play level_up"])
	(
		assert_array(
			[
				_text(plainmon, "Level"),
				(plainmon.get_node(^"Arrow") as CanvasItem).visible,
				_fill(screen, 0),
				layer.stats().position.y,
			]
		)
		. is_equal(["Lv.6", true, 0.0, 240.0])
	)
	screen.advance(0.05)
	assert_float(layer.stats().position.y).is_equal(192.0)
	screen.advance(0.05)
	screen.advance(0.0)
	assert_array([layer.stats().position.y, screen.phase]).is_equal([144.0, &"stats"])
	assert_str(_text(layer.stats().get_node(^"Row0"), "Stat")).is_equal("MAX HP")
	assert_str(_text(layer.stats(), "Name")).is_equal("Plainmon")
	# Its arrow blinking at the screen's clock.
	var arrow := plainmon.get_node(^"Arrow") as TextureRect
	var drawn := (arrow.texture as AtlasTexture).region.position.x
	screen.advance(0.34)
	assert_float((arrow.texture as AtlasTexture).region.position.x).is_equal(fmod(drawn + 11, 33))
	for _step in 20:
		screen.advance(0.1)
	assert_str(screen.phase).is_equal("stats")
	_world.press("ui_accept")
	for _step in 3:
		screen.advance(0.1)
	assert_float(layer.stats().position.y).is_equal(240.0)
	assert_bool((plainmon.get_node(^"Arrow") as CanvasItem).visible).is_false()
	for _step in 10:
		screen.advance(0.1)
	# Done: gone, the player's bar at its level and experience.
	assert_bool(layer.visible).is_false()
	assert_int(played[0]).is_equal(events.size())
	var bar := screen._bar(0)
	assert_array([bar.level, bar.experience]).is_equal([6, 267])
	# At its HP at that level, not as it is once hit.
	assert_int(bar.hp).is_equal(level_hp)


func test_its_panels_and_stats_as_the_reference_lays_them_out() -> void:
	_with_fonts()
	var plain := _world.species.find(&"plainmon").forms[0]
	plain.pictures[&"icon"] = ImageTexture.create_from_image(
		Image.create(64, 32, false, Image.FORMAT_RGBA8)
	)
	var screen: WgStudioBattleScreen = _knocked_out()[0]
	var layer := screen.experience_screen()
	var look := layer._frame.look
	var plainmon: WgBattler = screen.battle.sides[0][0]
	var aquamon: WgBattler = screen.battle.sides[0][1]
	assert_float(layer.stats().position.y).is_equal(240.0)
	var levels := {plainmon: 5, aquamon: 5}
	layer.show_panels([plainmon, aquamon], levels, {plainmon: 125, aquamon: 125}, {plainmon: 142})
	var panel := _panel(screen, 0)
	_assert_written(layer, panel.get_node(^"Name"), Vector2(37, 3), 10, "0", 16)
	_assert_written(layer, panel.get_node(^"Level"), Vector2(37, 18), 10, "20", 13)
	var gained := panel.get_node(^"Gained") as Label
	_assert_written(
		layer, gained, Vector2(116 - Text.width_of(look, "+142", "20"), 18), 10, "20", 13
	)
	# None gained: no "+".
	assert_str(_text(_panel(screen, 1), "Gained")).is_equal("")
	(
		assert_array(
			[
				(panel.get_node(^"Gender") as Control).position,
				(panel.get_node(^"Icon") as Control).position,
				(panel.get_node(^"Arrow") as Control).position,
				((panel.get_node(^"Icon") as TextureRect).texture as AtlasTexture).region,
			]
		)
		. is_equal(
			[
				Vector2(37 + Text.width_of(look, "Plainmon") + 5, 6),
				Vector2(1, 2),
				Vector2(124, 7),
				Rect2(0, 0, 32, 32),
			]
		)
	)
	var stats := layer.stats()
	assert_object((stats.get_node(^"Background") as TextureRect).texture).is_same(
		_picture("battle/exp_stats_bar")
	)
	layer.show_stats(plainmon, [10, 10, 10, 10, 10, 10], [12, 13, 14, 15, 16, 17], layer.stat_texts)
	var named := layer._frame.label(layer, Vector2(160, 9), 0, HORIZONTAL_ALIGNMENT_CENTER, 0)
	Experience._write(named, "Plainmon")
	var name_label := stats.get_node(^"Name") as Label
	assert_that(name_label.position).is_equal(named.position)
	assert_that(name_label.get_theme_color(&"font_color")).is_equal(
		named.get_theme_color(&"font_color")
	)
	named.free()
	assert_that((stats.get_node(^"Gender") as Control).position).is_equal(Vector2(220, 11))
	for at in 6:
		var row := stats.get_node(NodePath("Row%d" % at))
		var top := Vector2(13 + 156 * (at / 3), 31 + 19 * (at % 3))
		var value := str(12 + at)
		_assert_written(layer, row.get_node(^"Stat"), top, 10, "0", 0)
		var right := 130 + 156 * (at / 3) - Text.width_of(look, value)
		_assert_written(layer, row.get_node(^"Value"), Vector2(right, top.y), 0, "0", 0)
		_assert_written(layer, row.get_node(^"Gain"), Vector2(top.x + 126, top.y), 16, "0", 0)
	(
		assert_array(
			[_text(stats.get_node(^"Row5"), "Value"), _text(stats.get_node(^"Row5"), "Gain")]
		)
		. is_equal(["17", "+7"])
	)
	assert_object((stats.get_node(^"Gender") as TextureRect).texture).is_not_null()
	# The gauge: its background row, its fill the row below.
	var gauge := panel.get_node(^"Gauge") as TextureRect
	var fill := gauge.get_node(^"Fill") as TextureRect
	assert_object((gauge.texture as AtlasTexture).atlas).is_same(
		_picture("battle/bars_exp_distrib")
	)
	(
		assert_array(
			[(gauge.texture as AtlasTexture).region, (fill.texture as AtlasTexture).region]
		)
		. is_equal([Rect2(0, 0, 79, 2), Rect2(0, 2, 0, 2)])
	)
	# The arrow from its first drawing as its level rises, a third of a
	# second each.
	var arrow := panel.get_node(^"Arrow") as TextureRect
	layer.advance(0.5)
	layer.show_level(0, plainmon, 6, 216, true)
	assert_float((arrow.texture as AtlasTexture).region.position.x).is_equal(0.0)
	layer.advance(0.4)
	assert_float((arrow.texture as AtlasTexture).region.position.x).is_equal(11.0)
	# Stats it does not know: their rows hidden.
	layer.show_stats(plainmon, [10], [12], layer.stat_texts)
	(
		assert_array(
			[
				(stats.get_node(^"Row0") as CanvasItem).visible,
				(stats.get_node(^"Row1") as CanvasItem).visible
			]
		)
		. is_equal([true, false])
	)


## `written` as Studio writes a text in its box at `at`, `height` high, in
## color `color` and font `font`.
func _assert_written(
	layer: Experience, written: Label, at: Vector2, color: int, font: String, height: int
) -> void:
	var twin := layer._frame.label(
		layer, at, 0, HORIZONTAL_ALIGNMENT_LEFT, color, font, false, height
	)
	(
		assert_array(
			[
				written.position,
				written.get_theme_color(&"font_color"),
				written.get_theme_font_size(&"font_size"),
			]
		)
		. is_equal(
			[
				twin.position,
				twin.get_theme_color(&"font_color"),
				twin.get_theme_font_size(&"font_size")
			]
		)
	)
	assert_object(written.get_theme_font(&"font")).is_same(twin.get_theme_font(&"font"))
	twin.free()


func test_the_screen_s_order_its_own_pokemon_the_one_sent_out_at_its_place() -> void:
	var party := [
		_world.make(&"plainmon", [&"tackle"], 5),
		_world.make(&"aquamon", [&"tackle"], 5),
		_world.make(&"leafmon", [&"tackle"], 5),
	]
	_world.add_party(party)
	var battle := _world.wild(_world.make(&"flamon", [&"splash"], 10))
	var own: Array = battle.sides[0]
	(own[2] as WgBattler).trainer_index = 1
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgStudioBattleScreen
	# The ally's not in it.
	assert_array(screen._order).is_equal([own[0], own[1]])
	var sent := WgBattleEvent.of(&"send_out", own[1])
	sent.values = {"position": 0}
	var gained := WgBattleEvent.message("wg.battle.gained", {})
	var events: Array[WgBattleEvent] = [sent, gained]
	# A run after it: the one sent out first.
	screen._experiences(events, 1)
	assert_str(_text(_panel(screen, 0), "Name")).is_equal("Aquamon")
	assert_array(screen._order).is_equal([own[0], own[1]])
	for _press in 3:
		_world.press("ui_accept")
		screen.advance(0.1)
	# Once played: kept.
	var playing := func() -> void: await screen._play([sent] as Array[WgBattleEvent])
	playing.call()
	for _step in 100:
		screen.advance(0.1)
	assert_array(screen._order).is_equal([own[1], own[0]])


func test_a_gain_alone_is_said_once_on_its_screen() -> void:
	var screen: WgStudioBattleScreen = _knocked_out()[0]
	var heard: Array[String] = []
	screen.said.connect(func(text: String) -> void: heard.append(text))
	var playing := func() -> void:
		await screen._play([WgBattleEvent.message("wg.battle.gained", {})] as Array[WgBattleEvent])
	playing.call()
	for _step in 20:
		if _step % 4 == 0:
			_world.press("ui_accept")
		screen.advance(0.1)
	assert_array(heard).is_equal(["Your Pokémon gained Exp. Points!"])


func test_a_level_reached_last_leaves_no_arrow() -> void:
	# The Aquamon reaches its level 6 with its last point, the Plainmon goes
	# on to 267 after its own.
	var made := _knocked_out(145)
	var screen: WgStudioBattleScreen = made[0]
	var events: Array[WgBattleEvent] = made[1]
	var played := _play(screen, events, made[2])
	for step in 200:
		if step % 10 == 0:
			_world.press("ui_accept")
		screen.advance(0.1)
	assert_int(played[0]).is_equal(events.size())
	for at in 2:
		assert_bool((_panel(screen, at).get_node(^"Arrow") as CanvasItem).visible).is_false()


func test_a_battle_won_shows_its_screen_not_each_gain_s_line_nor_the_level_up_screen() -> void:
	_world.species.find(&"plainmon").forms[0].moves.assign(
		[{"how": &"level", "level": 6, "move": &"growl"}]
	)
	var plainmon := _world.make(&"plainmon", [&"tackle"], 5)
	plainmon.experience = WgExperience.total(WgExperience.Growth.NORMAL, 5)
	_world.add_party([plainmon])
	var foe := _world.make(&"flamon", [&"splash"], 10)
	foe.hp = 1
	# FIGHT, Tackle, the move learnt, then the stats' panel.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(foe))).is_equal("won")
	assert_array(_world.heard).contains(["Your Pokémon gained Exp. Points!"])
	assert_bool(_world.heard.any(func(text: String) -> bool: return "142" in text)).is_false()
	assert_int(_world.level_ups).is_equal(0)
	assert_int(plainmon.level).is_equal(6)
	# Its move learnt as its stats show.
	assert_bool(plainmon.knows(&"growl")).is_true()


func test_a_trainer_s_next_pokemon_sent_out_after_its_screen() -> void:
	var plainmon := _world.make(&"plainmon", [&"tackle"], 5)
	plainmon.experience = WgExperience.total(WgExperience.Growth.NORMAL, 5)
	_world.add_party([plainmon])
	var foes := [_world.make(&"flamon", [&"splash"], 10), _world.make(&"flamon", [&"splash"], 10)]
	for foe: WgPokemon in foes:
		foe.hp = 1
	var joey := WgTrainer.new()
	joey.title = "Youngster"
	joey.name = "Joey"
	var battle := _world.battle(_world.party.all(), foes, 1, &"trainer")
	battle.config.critical_rates.assign([0])
	battle.setup.trainers.assign([joey])
	# FIGHT, Tackle, the stats' panel; again for the next one.
	var presses: Array[String] = []
	presses.resize(12)
	presses.fill("ui_accept")
	_world.inputs.assign(presses)
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(_world.heard).contains(["Youngster Joey sent out Flamon!"])
