extends GdUnitTestSuite

# A double battle played on the battle screen (feature 33, step 8): the
# two wild foes sliding in together, each place where the reference puts
# it, each of the player's Pokémon choosing in turn, Cancel taking back the
# one before's, the targets in the box, the party refusing both on the
# field, the player's bars under the box. The logic: double_battle_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World
## What each menu, move and target chosen showed: `[phase, prompt, index]`.
var _picks: Array = []
## The places shown as the player's two were sent out.
var _places := {}
## The targets' labels, and whether dimmed, when one was chosen.
var _grid: Array = []


func before_test() -> void:
	_picks.clear()
	_places.clear()
	_grid.clear()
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
	_world.opened = _watch


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Records what the screen shows as the player picks and as their two come;
## once both of the player's are out, as `out`.
func _watch(screen: WgBattleScreen) -> void:
	screen.ticked.connect(
		func(_seconds: float) -> void:
			if not _places.has("out 0") and screen._bar(0).visible and screen._bar(2).visible:
				for slot in 4:
					_places["out %d" % slot] = [
						screen._picture(slot).visible,
						screen._picture(slot).position,
						screen._bar(slot).visible,
						screen._bar(slot).position
					]
	)
	screen.picked.connect(
		func(index: int) -> void:
			var prompt := screen.get_node(screen.prompt) as Label
			_picks.append([screen.phase, prompt.text if screen.phase == &"menu" else "", index])
			if screen.phase == &"targets":
				for path in WgBattleScreen._ScreenPlaces.grid_labels(screen):
					var label := screen.get_node(path) as Label
					_grid.append([label.text, label.modulate.a < 1.0])
	)
	screen.said.connect(
		func(text: String) -> void:
			if not text.begins_with("Go!") and not text.begins_with("A wild"):
				return
			_places[text.left(4)] = screen.clock
			for slot in 4:
				var banner := screen.get_node(screen.banners[slot]) as Control
				_places["banner %d" % slot] = [banner.position, screen.double_banners[slot]]
			for slot in 4:
				_places["%s %d" % [text.left(4), slot]] = [
					screen._picture(slot).visible,
					screen._picture(slot).position,
					screen._bar(slot).visible,
					screen._bar(slot).position
				]
	)


func _double(foes: Array) -> WgBattle:
	var battle := _world.battle(_world.party.all(), foes)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	return battle


func _party(count := 2, level := 100) -> void:
	var members := [
		_world.make(&"plainmon", [&"pound"], level),
		_world.make(&"aquamon", [&"pound"], level),
		_world.make(&"leafmon", [&"pound"], level)
	]
	_world.add_party(members.slice(0, count))


func _foes() -> Array:
	return [_world.make(&"flamon", [&"tackle"], 2), _world.make(&"birdmon", [&"tackle"], 2)]


func test_both_wild_foes_slide_in_together_each_place_the_reference_s() -> void:
	_party(2, 50)
	var experience := _world.party.at(1).experience
	for id: StringName in [&"flamon", &"birdmon"]:
		_world.species.find(id).forms[0].base_experience = 100
	_world.species.find(&"birdmon").forms[0].front_offset_y = 7
	var ended := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		_watch(screen)
		screen.closed.connect(
			func() -> void:
				var label := screen._bar(3).get_node(screen._bar(3).hp_label) as CanvasItem
				ended.append_array(
					[
						screen._bar(2).experience,
						screen._shown.slice(0, 4).map(
							func(shown: WgBattler) -> bool: return shown != null
						),
						label.visible,
						screen._picture(3).offset.y
					]
				)
		)
	# Plainmon: FIGHT, Pound, the first foe; Aquamon: FIGHT, Pound, the
	# second.
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"]
	)
	var battle := _double(_foes())
	var screen_places: Array[Vector2] = []
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(_world.heard.slice(0, 2)).is_equal(
		["A wild Flamon and Birdmon appeared!", "Go! Plainmon and Aquamon!"]
	)
	var screen := WgBattleScreen.new()
	screen_places.assign(screen.double_anchors)
	var bars: Array[Vector2] = []
	bars.assign(screen.double_bars)
	screen.free()
	# The two foes came in together: both shown as the first words are
	# said, in one slide's time.
	assert_float(_places["A wi"]).is_less(WgBattleScreen._ScreenIntro.SLIDE * 1.5)
	for slot: int in [1, 3]:
		assert_array(_places["A wi %d" % slot]).is_equal(
			[true, screen_places[slot], true, bars[slot]]
		)
	for slot: int in [0, 2]:
		assert_bool(_places["A wi %d" % slot][0]).is_false()
		assert_array(_places["out %d" % slot]).is_equal(
			[true, screen_places[slot], true, bars[slot]]
		)
	# The banners clear of the bars.
	for slot in 4:
		assert_vector(_places["banner %d" % slot][0]).is_equal(_places["banner %d" % slot][1])
	assert_array(_world.fake_audio.played.slice(0, 5)).is_equal(
		["play battle_start", "memorize", "play wild_battle", "cry flamon", "cry birdmon"]
	)
	assert_array(_world.heard).contains(["The wild Flamon fainted!", "The wild Birdmon fainted!"])
	# The second's experience on its own bar; the foes' places emptied as
	# they fell; the second foe's HP as a gauge only, lifted by its form.
	assert_int(_world.party.at(1).experience).is_greater(experience)
	assert_array(ended).is_equal(
		[
			_world.party.at(1).experience,
			[true, false, true, false],
			false,
			-_world.picture.get_size().y - 7
		]
	)


func test_each_chooses_in_turn_cancel_takes_back_the_one_before_s() -> void:
	_party()
	# Plainmon chooses; Aquamon's menu: Cancel, Plainmon chooses again,
	# then Aquamon.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_cancel"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_right", "ui_accept"])
	assert_str(await _world.play(_double(_foes()))).is_equal("won")
	var menus := _picks.filter(func(pick: Array) -> bool: return pick[0] == &"menu")
	assert_array(menus).is_equal(
		[
			[&"menu", "What will Plainmon do?", 0],
			[&"menu", "What will Aquamon do?", -1],
			[&"menu", "What will Plainmon do?", 0],
			[&"menu", "What will Aquamon do?", 0]
		]
	)
	assert_array(_world.fake_audio.played).contains(["play cancel"])


func test_the_targets_in_the_box_those_out_of_reach_dimmed_the_buzzer() -> void:
	_party()
	# Plainmon: FIGHT, Pound; on the first foe, down to itself: refused;
	# right, down: its partner. Aquamon: FIGHT, Pound, the first foe.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_down", "ui_right", "ui_down", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	# Then each on the foe left.
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	var battle := _double(_foes())
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(_grid.slice(0, 4)).is_equal(
		[["Flamon", false], ["Birdmon", false], ["Plainmon", true], ["Aquamon", false]]
	)
	var targets := _picks.filter(func(pick: Array) -> bool: return pick[0] == &"targets")
	# The second turn, the first foe fallen: on the second, the first it may
	# hit.
	assert_array(targets.map(func(pick: Array) -> int: return pick[2])).is_equal([3, 0, 1, 1])
	assert_array(_world.fake_audio.played).contains(["play buzzer"])
	assert_array(_world.heard).contains(["Plainmon used Pound!"])
	assert_int(battle.sides[0][1].hp).is_less(battle.sides[0][1].max_hp)


func test_the_pointer_chooses_and_clicks_the_menu_the_moves_and_the_targets() -> void:
	_party()
	# Plainmon: over BAG, then the wheel to POKéMON and back up; a click on
	# FIGHT, on Pound; over itself, refused, its click the buzzer; the right
	# button back to the moves; Pound, a click on Birdmon. Aquamon: keys.
	_world.inputs.assign(["point:menu:1", "wheel_down", "wheel_up", "click:menu:0"])
	_world.inputs.append_array(["click:moves:0", "point:targets:2", "click:targets:2"])
	_world.inputs.append_array(["right_button", "click:moves:0", "click:targets:1"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	for _turn in 2:
		_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _world.play(_double(_foes()))).is_equal("won")
	var plainmon := _picks.slice(0, 5).map(func(pick: Array) -> Array: return [pick[0], pick[2]])
	assert_array(plainmon).is_equal(
		[[&"menu", 0], [&"moves", 0], [&"targets", -1], [&"moves", 0], [&"targets", 1]]
	)
	var sounds := _world.fake_audio.played.filter(
		func(played: Variant) -> bool: return played in ["play cursor", "play buzzer"]
	)
	assert_array(sounds.slice(0, 4)).is_equal(
		["play cursor", "play cursor", "play cursor", "play buzzer"]
	)
	assert_array(_world.heard).contains(["Plainmon used Pound!"])


func test_the_party_refuses_each_one_on_the_field() -> void:
	_party(3)
	# POKÉMON; Aquamon, out: Switch, refused; back to the menu; then each
	# fights.
	_world.inputs.assign(
		["ui_down", "ui_accept", "ui_right", "ui_accept", "ui_accept", "ui_accept", "ui_cancel"]
	)
	_world.inputs.append_array(["ui_up", "ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_right", "ui_accept"])
	assert_str(await _world.play(_double(_foes()))).is_equal("won")
	assert_array(_world.boxed).contains(["Aquamon is already in battle!"])


func test_a_wild_double_from_an_encounter_with_others_its_first_two_both_seen() -> void:
	_party()
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"]
	)
	var found := {
		"species": &"flamon",
		"level": 2,
		"nature": &"hardy",
		"others": [{"species": &"birdmon", "level": 2, "nature": &"hardy"}]
	}
	var result := await _world.run(
		func() -> StringName: return await _world.battles.start_wild(found)
	)
	assert_str(result).is_equal("won")
	assert_str(_world.heard[0]).is_equal("A wild Flamon and Birdmon appeared!")
	assert_array([_world.pokedex.is_seen(&"flamon"), _world.pokedex.is_seen(&"birdmon")]).is_equal(
		[true, true]
	)


func test_an_item_from_the_bag_is_the_choosing_one_s_then_the_other_s_menu() -> void:
	_party()
	var item := WgItem.new()
	item.id = &"x_attack"
	item.kind = &"stat_boost"
	item.name = "X Attack"
	item.pocket = &"items"
	item.battle_usable = true
	item.consumed = true
	item.data = {"stat": &"attack", "count": 2}
	_world.items.register(item)
	_world.bag.add(&"x_attack", 2)
	_world.bag.config().battle_pockets.assign(["items"])
	# Each: BAG, the X Attack; then each fights.
	_world.inputs.assign(["ui_right", "ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_left", "ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_right", "ui_accept"])
	var battle := _double(_foes())
	assert_str(await _world.play(battle)).is_equal("won")
	var menus := _picks.filter(func(pick: Array) -> bool: return pick[0] == &"menu")
	assert_array(menus.slice(0, 2)).is_equal(
		[[&"menu", "What will Plainmon do?", 1], [&"menu", "What will Aquamon do?", 1]]
	)
	(
		assert_array([battle.sides[0][0].stages[&"attack"], battle.sides[0][1].stages[&"attack"]])
		. is_equal([2, 2])
	)
	assert_int(_world.bag.count(&"x_attack")).is_equal(0)


func test_a_ball_at_the_foe_left_in_the_second_place_goes_there() -> void:
	_world.add_party(
		[_world.make(&"plainmon", [&"pound"], 100), _world.make(&"aquamon", [&"growl"], 100)]
	)
	var ball := WgItem.new()
	ball.id = &"master_ball"
	ball.kind = &"ball"
	ball.name = "Master Ball"
	ball.pocket = &"balls"
	ball.battle_usable = true
	ball.consumed = true
	ball.data = {"always": true}
	_world.items.register(ball)
	_world.bag.add(&"master_ball")
	_world.bag.config().battle_pockets.assign(["balls"])
	for species: WgSpecies in _world.species.all():
		species.forms[0].catch_rate = 45
	var caught := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.said.connect(
			func(text: String) -> void:
				if text.begins_with("Gotcha!"):
					var thrown := screen.get_node(screen.ball) as WgBattleBall
					caught.append(
						[
							thrown.centre(),
							screen.double_anchors[3] - Vector2(0, 8),
							screen._bar(3).visible,
							screen._picture(3).visible
						]
					)
		)
	# Plainmon on the first foe, Aquamon growls at it; then the ball.
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept"]
	)
	_world.inputs.append_array(["ui_right", "ui_accept", "ui_accept"])
	assert_str(await _world.play(_double(_foes()))).is_equal("caught")
	assert_array(_world.heard).contains(["Gotcha! Birdmon was caught!"])
	assert_int(caught.size()).is_equal(1)
	assert_array((caught[0] as Array).slice(2)).is_equal([false, false])
	assert_vector(caught[0][0]).is_equal(caught[0][1])


func test_a_fainted_foe_leaves_its_place_empty_in_the_targets() -> void:
	_party()
	# Each on the first foe: it falls; the second turn, the grid on the
	# second, the first's place empty.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	for _turn in 8:
		_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	var foes := [_world.make(&"flamon", [&"tackle"], 2), _world.make(&"birdmon", [&"tackle"], 60)]
	assert_str(await _world.play(_double(foes))).is_equal("won")
	assert_array(_grid.slice(8, 10)).is_equal([["", true], ["Birdmon", false]])


func test_the_player_s_bars_lie_under_the_box_seen_between_messages_and_at_y() -> void:
	_party()
	var seen := {}
	_world.opened = func(screen: WgBattleScreen) -> void:
		var box := screen.get_node(screen.box) as Control
		screen.ticked.connect(
			func(_seconds: float) -> void:
				if seen.has("between") or screen.phase != &"playing" or not screen._player_left:
					return
				if not screen._bar(0).visible or not screen._bar(2).visible:
					return
				# The box went once the words were said: both of the
				# player's bars seen, where the box stands.
				seen["between"] = [box.visible, screen._bar(0).visible, screen._bar(2).visible]
				seen["under"] = [
					box.get_rect().encloses(screen._bar(0).get_rect()),
					box.get_rect().encloses(screen._bar(2).get_rect())
				]
		)
		# While a message is written, its box shows.
		screen.ticked.connect(
			func(_seconds: float) -> void:
				if screen.phase == &"message":
					seen["messages"] = seen.get("messages", true) and box.is_visible_in_tree()
		)
		screen.picked.connect(
			func(_index: int) -> void:
				if seen.has("menu"):
					return
				var menu := screen.get_node(screen.menu) as CanvasItem
				seen["menu"] = menu.is_visible_in_tree()
				# Y hides the box, the menu with it; another key leaves it
				# hidden; Cancel, Y or Confirm brings it back.
				var states := []
				for key: String in [
					"ui_focus_prev",
					"ui_left",
					"ui_cancel",
					"ui_focus_prev",
					"ui_focus_prev",
					"ui_focus_prev",
					"ui_accept"
				]:
					_world.press(key)
					states.append(box.visible)
				seen["keys"] = states
		)
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"]
	)
	assert_str(await _world.play(_double(_foes()))).is_equal("won")
	assert_array(seen["between"]).is_equal([false, true, true])
	assert_bool(seen["messages"]).is_true()
	assert_array(seen["under"]).is_equal([true, true])
	assert_bool(seen["menu"]).is_true()
	assert_array(seen["keys"]).is_equal([false, false, true, false, true, false, true])
	# The reference's places: the foes' bars at the top, the player's at the
	# bottom; each place's banner.
	var screen := WgBattleScreen.new()
	assert_array(screen.double_bars).is_equal(
		[Vector2(2, 195), Vector2(48, 9), Vector2(138, 192), Vector2(184, 12)]
	)
	assert_array(screen.double_banners).is_equal(
		[Vector2(2, 59), Vector2(177, 115), Vector2(2, 94), Vector2(177, 150)]
	)
	screen.free()


func test_a_single_battle_keeps_its_box_between_messages() -> void:
	_party(1)
	var seen := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		var box := screen.get_node(screen.box) as Control
		screen.said.connect(func(_text: String) -> void: seen.append(box.visible))
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 2)))).is_equal(
		"won"
	)
	assert_bool(seen.is_empty()).is_false()
	assert_bool(seen.all(func(shown: bool) -> bool: return shown)).is_true()


func test_a_move_refused_between_two_shows_the_moves_again_in_their_box() -> void:
	_world.add_party(
		[
			_world.make(&"plainmon", [&"tackle", &"pound"], 100),
			_world.make(&"aquamon", [&"pound"], 100)
		]
	)
	_world.party.at(0).moves[0].pp = 0
	var shown := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.picked.connect(
			func(_index: int) -> void:
				if screen.phase == &"moves":
					shown.append(screen._node(screen.moves_panel).is_visible_in_tree())
		)
	# Plainmon: FIGHT, Tackle at a foe refused (no PP), then Pound at a foe;
	# Aquamon: FIGHT, Pound, a foe.
	_world.inputs.assign(
		[
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_right",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept"
		]
	)
	assert_str(await _world.play(_double(_foes()))).is_equal("won")
	assert_array(_world.heard).contains(["But there was no PP left for the move!"])
	assert_array(shown).is_equal([true, true, true])


func test_ally_switch_blurs_each_picture_into_the_other_s_its_bar_at_once() -> void:
	_party()
	var battle := _double(_foes())
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	var first: WgBattler = battle.sides[0][0]
	var second: WgBattler = battle.sides[0][1]
	first.position = 0
	second.position = 1
	screen._shown[0] = first
	screen._shown[2] = second
	screen._bar(0).show_battler(first)
	screen._bar(2).show_battler(second)
	screen._bar(0).shown = true
	screen._bar(2).shown = true
	# The logic went on: both hit later in the turn.
	var shown_hp := {first: first.hp, second: second.hp}
	first.hp -= 10
	second.hp -= 20
	first.position = 1
	second.position = 0
	var event := WgBattleEvent.of(&"swap", first)
	event.what = &"ally_switch"
	event.values = {"other": second}
	await screen._play([event])
	# Each bar at the HP shown so far, not as it is once hit.
	assert_int(screen._bar(0).hp).is_equal(shown_hp[second])
	assert_int(screen._bar(2).hp).is_equal(shown_hp[first])
	assert_object(screen._shown[0]).is_same(second)
	assert_object(screen._shown[2]).is_same(first)
	assert_object(screen._picture(0).texture).is_same(screen._textures[second])
	assert_object(screen._picture(2).texture).is_same(screen._textures[first])
	for slot: int in [0, 2]:
		assert_bool(screen._picture(slot).visible).is_true()
		assert_vector(screen._picture(slot).position).is_equal(screen._anchor(slot))
	assert_object(screen._bar(0).battler).is_same(second)
	assert_object(screen._bar(2).battler).is_same(first)
	# One fainted: its place's picture and bar hidden.
	second.hp = 0
	await screen._play([event])
	assert_object(screen._shown[0]).is_same(first)
	assert_bool(screen._picture(2).visible).is_false()
	assert_bool(screen._bar(2).shown).is_false()
	assert_object(screen._bar(0).battler).is_same(first)


func test_ally_switch_with_an_ally_not_shown_moves_its_bar_at_the_hp_shown() -> void:
	_party()
	var battle := _double(_foes())
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	var first: WgBattler = battle.sides[0][0]
	var second: WgBattler = battle.sides[0][1]
	screen._shown[0] = first
	screen._bar(0).show_battler(first)
	screen._bar(0).shown = true
	# The logic went on: hit later in the turn.
	var shown_hp := first.hp
	first.hp -= 10
	first.position = 1
	second.position = 0
	var event := WgBattleEvent.of(&"swap", first)
	event.what = &"ally_switch"
	event.values = {"other": second}
	await screen._play([event])
	# At once at its new place, at the HP shown so far.
	assert_object(screen._shown[2]).is_same(first)
	assert_object(screen._bar(2).battler).is_same(first)
	assert_int(screen._bar(2).hp).is_equal(shown_hp)


func test_the_victory_music_waits_for_the_last_foe_to_faint() -> void:
	_party()
	# Plainmon: FIGHT, Pound, the first foe; Aquamon: FIGHT, Pound, the
	# second: both fall the same turn.
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"]
	)
	assert_str(await _world.play(_double(_foes()))).is_equal("won")
	var played := _world.fake_audio.played
	var faints: Array[int] = []
	for at in played.size():
		if played[at] == "play faint":
			faints.append(at)
	assert_int(faints.size()).is_equal(2)
	assert_int(played.count("play wild_victory")).is_equal(1)
	assert_int(played.find("play wild_victory")).is_greater(faints[1])


func test_each_pokemon_s_moves_show_the_cursor_on_the_move_it_chose_last() -> void:
	_world.add_party(
		[
			_world.make(&"plainmon", [&"pound", &"tackle"], 100),
			_world.make(&"aquamon", [&"pound", &"tackle"], 100)
		]
	)
	var foes := [
		_world.make(&"flamon", [&"tackle"], 100), _world.make(&"birdmon", [&"tackle"], 100)
	]
	# Plainmon: FIGHT, right to Tackle, chosen, the first foe; Aquamon: FIGHT,
	# the move under the cursor, the first foe. Then each takes the move
	# under its cursor again.
	_world.inputs.assign(["ui_accept", "ui_right", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	_world.stop_on = WgBattleScreen
	await _world.play(_double(foes))
	var moves := _picks.filter(func(pick: Array) -> bool: return pick[0] == &"moves")
	# Aquamon's first: Pound, not Plainmon's Tackle; the second turn, each
	# its own.
	assert_array(moves.map(func(pick: Array) -> int: return pick[2])).is_equal([1, 0, 1, 0])
