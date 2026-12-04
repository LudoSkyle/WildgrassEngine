extends GdUnitTestSuite

# The battle screen (feature 33): a wild battle played on it from the
# transition to the map, won, fled, lost, a switch and a fainted Pokémon
# replaced through the party screen; its timings, its gauge, its words and
# sounds; the encounters' start.

const World := preload("res://tests/support/battle_world.gd")

var _world: World
var _audio: FakeAudio
## What the battle screen said, in order.
var _said: Array[String] = []
## What `_run` presses, in order, whenever a screen waits for the player.
var _inputs: Array[String] = []
var _picture: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.screens.register(&"battle", "res://addons/wildgrass/battle/battle_screen.tscn")
	_world.screens.register(&"battle_transition", "res://addons/wildgrass/battle/battle_transition.tscn")
	_audio = FakeAudio.new()
	_picture = ImageTexture.create_from_image(Image.create(64, 48, false, Image.FORMAT_RGBA8))
	for species: WgSpecies in _world.species.all():
		species.forms[0].pictures[&"front"] = _picture
		species.forms[0].pictures[&"back"] = _picture
	var battles := _world.battles
	battles.party = _world.party
	battles.audio = _audio
	battles.screens = _world.screens
	battles.maker = _world.pokemon
	battles.trainer = _world.trainer
	battles.maps = _world.maps
	battles.story = _world.story
	battles.screen_services = {"texts": _world.texts, "dialogue": _world.dialogue, "audio": _audio, "screens": _world.screens,
		"moves": _world.moves, "types": _world.types, "party": _world.party}
	_world.party.screen_services["audio"] = _audio
	_world.trainer.name = "Red"
	_said = []
	_inputs = []


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _party(members: Array) -> void:
	for member: WgPokemon in members:
		_world.party.add(member)


func _battle(foe: WgPokemon) -> WgBattle:
	var battle := _world.battle(_world.party.all(), [foe])
	battle.config.critical_rates.assign([0])
	return battle


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _screen() -> WgBattleScreen:
	var open := _world.screens.stack().filter(func(each: WgScreen) -> bool: return each is WgBattleScreen)
	return open[0] if not open.is_empty() else null


## Plays `battle` from its transition to its end, 0.1 s a step, pressing
## `_inputs` one by one whenever a screen waits for the player; its result.
func _run(battle: WgBattle) -> StringName:
	var ended := [false, &""]
	var play := func() -> void:
		ended[1] = await _world.battles.play(battle)
		ended[0] = true
	play.call()
	var connected := false
	for _step in 20000:
		if ended[0]:
			break
		var top := _world.screens.top()
		if top is WgBattleScreen and not connected:
			top.said.connect(func(text: String) -> void: _said.append(text))
			connected = true
		if top is WgBattleScreen and top.phase in [&"menu", &"moves"]:
			assert_bool(_inputs.is_empty()).override_failure_message("the battle waits, nothing left to press").is_false()
			if _inputs.is_empty():
				break
			_press(_inputs.pop_front())
		elif top is WgBattleScreen or top is WgBattleTransition:
			top.advance(0.1)
		elif _world.dialogue.box != null and _world.dialogue.box.visible and top == _world.dialogue.box:
			# The box shows its choices a frame later.
			for _frame in 3:
				await await_idle_frame()
			var box := _world.dialogue.box
			if box == null or _world.screens.top() != box:
				continue
			box.set_process(false)
			box.advance(10.0)
			if not _inputs.is_empty():
				_press(_inputs.pop_front())
		elif top is WgPartyScreen and not _inputs.is_empty():
			_press(_inputs.pop_front())
		else:
			break
	assert_bool(ended[0]).override_failure_message("the battle did not end").is_true()
	return ended[1]


func test_a_battle_won_from_the_transition_to_the_map() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _run(_battle(_world.make(&"flamon", [&"tackle"], 5)))).is_equal("won")
	assert_array(_said).is_equal(["A wild Flamon appeared!", "Go! Plainmon!", "Plainmon used Tackle!", "The wild Flamon fainted!"])
	assert_array(_audio.played).is_equal(["memorize", "play wild_battle", "cry flamon", "play send_out", "play ball_open", "cry plainmon", "play confirm", "play confirm", "play move_effective", "play faint", "cry flamon", "play wild_victory", "restore"])
	assert_array(_world.screens.stack()).is_empty()
	assert_int(_world.party.at(0).moves[0].pp).is_equal(9)


func test_the_music_an_event_chose_plays_instead() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_audio.battle_music = {"name": &"gym", "volume": 0.8, "pitch": 1.0}
	_inputs.assign(["ui_accept", "ui_accept"])
	await _run(_battle(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_audio.played.slice(0, 2)).is_equal(["memorize", "music gym 0.8"])


func test_run_away_back_at_once() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 50)])
	# RUN: the cursor down then right.
	_inputs.assign(["ui_down", "ui_right", "ui_accept"])
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 5))
	assert_str(await _run(battle)).is_equal("fled")
	assert_array(_said.slice(-1)).is_equal(["You got away safely!"])
	assert_array(_audio.played).contains(["play escape"])


func test_fight_s_moves_cancel_back_to_the_menu_and_a_move_without_pp_says_so() -> void:
	_party([_world.make(&"plainmon", [&"tackle", &"growl"], 100)])
	_world.party.at(0).moves[1].pp = 0
	# FIGHT, back; FIGHT, Growl refused, the moves still shown: Tackle.
	_inputs.assign(["ui_accept", "ui_cancel", "ui_accept", "ui_right", "ui_accept", "ui_left", "ui_accept"])
	await _run(_battle(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_said).is_equal(["A wild Flamon appeared!", "Go! Plainmon!", "But there was no PP left for the move!", "Plainmon used Tackle!", "The wild Flamon fainted!"])


func test_the_bag_buzzes_until_it_comes() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_inputs.assign(["ui_right", "ui_accept", "ui_left", "ui_accept", "ui_accept"])
	await _run(_battle(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_audio.played).contains(["play buzzer"])


func test_lost_its_words_then_the_party_healed_where_it_stands() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_inputs.assign(["ui_accept", "ui_accept"])
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 100))
	assert_str(await _run(battle)).is_equal("lost")
	assert_array(_said.slice(-2)).is_equal(["Red has no more Pokémon that can fight!", "Red blacked out!"])
	assert_int(_world.party.at(0).hp).is_equal(_world.party.at(0).max_hp())


func test_a_battle_that_may_be_lost_leaves_the_party_as_it_is() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_inputs.assign(["ui_accept", "ui_accept"])
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 100))
	battle.setup.can_lose = true
	assert_str(await _run(battle)).is_equal("lost")
	assert_bool(_said.has("Red blacked out!")).is_false()
	assert_int(_world.party.at(0).hp).is_equal(0)


func test_pokemon_switches_through_the_party_screen_refusing_the_one_out() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 50), _world.make(&"aquamon", [&"tackle"], 100)])
	# POKÉMON; the first, out: Switch, refused, said; the second: Switch;
	# then FIGHT (the cursor kept on POKÉMON), Tackle.
	_inputs.assign(["ui_down", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept", "ui_accept"])
	_inputs.append_array(["ui_up", "ui_accept", "ui_accept"])
	var battle := _battle(_world.make(&"flamon", [&"swords_dance"], 5))
	await _run(battle)
	assert_array(_said).contains(["Plainmon, switch out! Come back!", "Go! Aquamon!"])
	assert_object(battle.active(0)).is_same(battle.sides[0][1])


func test_a_fainted_pokemon_is_replaced_cancel_refused() -> void:
	var weak := _world.make(&"plainmon", [&"tackle"], 5)
	_party([weak, _world.make(&"aquamon", [&"water_gun"], 100)])
	# FIGHT, Tackle; it faints: Cancel refused, the second sent; FIGHT.
	_inputs.assign(["ui_accept", "ui_accept", "ui_cancel", "ui_right", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 60))
	assert_str(await _run(battle)).is_equal("won")
	assert_array(_audio.played).contains(["play buzzer"])
	assert_array(_said).contains(["Go! Plainmon!", "Go! Aquamon!"])
	assert_bool(_said.has("Plainmon fainted!")).is_true()


func test_the_gauge_goes_1_hp_a_frame_in_12_to_60_frames_the_target_blinking() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 50))
	var given := _world.battles.screen_services.duplicate()
	given["battle"] = battle
	var screen: WgBattleScreen = _world.screens.open(&"battle", given)
	var foe: WgBattler = battle.sides[1][0]
	screen._shown[1] = foe
	screen._bar(1).show_battler(foe)
	for case: Array in [[5, 12], [30, 30], [100, 60]]:
		var event := WgBattleEvent.of(&"hp", foe)
		event.from = 175
		event.to = 175 - case[0]
		event.what = &"effective"
		var steps := [0]
		var hp := func() -> void:
			await screen._hp(event)
			steps[0] = -steps[0]
		hp.call()
		# The blink: 3 × 0.2 s, hidden then shown.
		for frame in 36:
			assert_bool(screen._picture(1).visible).is_equal(frame % 12 >= 6)
			screen.advance(1.0 / 60.0)
		while steps[0] >= 0 and steps[0] < 100:
			steps[0] += 1
			screen.advance(1.0 / 60.0)
		assert_int(-steps[0]).is_equal(case[1])
		assert_int(screen._bar(1).hp).is_equal(175 - case[0])
	screen.close()


func test_the_gauge_s_colours_and_width() -> void:
	assert_array([WgBattleBar.gauge_width(175, 175), WgBattleBar.gauge_width(1, 175), WgBattleBar.gauge_width(0, 175), WgBattleBar.gauge_width(88, 175)]).is_equal([92, 1, 0, 47])
	assert_array([WgBattleBar.gauge_state(0.5), WgBattleBar.gauge_state(0.49), WgBattleBar.gauge_state(1.0 / 6.0), WgBattleBar.gauge_state(0.16)]).is_equal([2, 1, 1, 0])


func test_the_fast_key_plays_it_four_times_faster() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var given := _world.battles.screen_services.duplicate()
	given["battle"] = _battle(_world.make(&"flamon", [&"tackle"], 5))
	var screen: WgBattleScreen = _world.screens.open(&"battle", given)
	var clock := screen.clock
	screen.advance(0.5)
	assert_float(screen.clock - clock).is_equal_approx(0.5, 0.0001)
	screen.fast = true
	screen.advance(0.5)
	assert_float(screen.clock - clock).is_equal_approx(2.5, 0.0001)
	screen.close()


func test_a_message_goes_on_by_itself_after_two_seconds_or_at_confirm() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var given := _world.battles.screen_services.duplicate()
	given["battle"] = _battle(_world.make(&"flamon", [&"tackle"], 5))
	var screen: WgBattleScreen = _world.screens.open(&"battle", given)
	_world.dialogue.letters_per_second = 0.0
	var done := [false]
	var say := func() -> void:
		await screen.say("Hello")
		done[0] = true
	say.call()
	screen.advance(1.9)
	assert_bool(done[0]).is_false()
	screen.advance(0.2)
	assert_bool(done[0]).is_true()
	done[0] = false
	say.call()
	_press("ui_accept")
	screen.advance(0.01)
	assert_bool(done[0]).is_true()
	screen.close()


func test_the_transition_flashes_then_fades_to_black_in_two_seconds() -> void:
	var transition: WgBattleTransition = _world.screens.open(&"battle_transition", {})
	var veil := transition.get_node("Veil") as ColorRect
	var done := [false]
	var run := func() -> void:
		await transition.run()
		done[0] = true
	run.call()
	# Each flash's peak: its colour.
	var peaks: Array[Color] = []
	var lit := false
	for _frame in 90:
		transition.advance(1.0 / 60.0)
		if veil.modulate.a > 0.9 and not lit:
			peaks.append(veil.color)
		lit = veil.modulate.a > 0.9
	assert_array(peaks).is_equal([Color.WHITE, Color.BLACK, Color.WHITE, Color.BLACK, Color.WHITE, Color.BLACK])
	assert_bool(done[0]).is_false()
	for _frame in 30:
		transition.advance(1.0 / 60.0)
	assert_bool(done[0]).is_true()
	assert_object(veil.color).is_equal(Color.BLACK)
	assert_float(veil.modulate.a).is_equal(1.0)
	transition.close()


func test_a_step_in_the_grass_starts_a_wild_battle_with_the_event_s_rules() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.battles.seed(1)
	var found := {"species": &"flamon", "form": 0, "level": 5, "shiny": false, "gender": WgPokemon.Gender.NONE, "nature": &"hardy", "can_flee": false, "can_lose": true}
	_inputs.assign(["ui_down", "ui_right", "ui_accept", "ui_up", "ui_left", "ui_accept", "ui_accept"])
	var ended := [false, &""]
	var start := func() -> void:
		ended[1] = await _world.battles.start_wild(found)
		ended[0] = true
	start.call()
	var connected := false
	var rules := []
	for _step in 20000:
		if ended[0]:
			break
		var top := _world.screens.top()
		if top is WgBattleScreen and not connected:
			top.said.connect(func(text: String) -> void: _said.append(text))
			connected = true
			rules = [top.battle.setup.can_flee, top.battle.setup.can_lose]
		if top is WgBattleScreen and top.phase in [&"menu", &"moves"] and not _inputs.is_empty():
			_press(_inputs.pop_front())
		elif top != null and top.has_method(&"advance"):
			top.advance(0.1)
		else:
			break
	assert_str(ended[1]).is_equal("won")
	assert_array(rules).is_equal([false, true])
	assert_array(_said).contains(["You can't escape!"])


func test_the_no_escape_flag_keeps_the_player_from_running_and_is_cleared() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.battles.config().no_escape_flag = "switch_41"
	_world.story.set_flag(&"switch_41")
	_inputs.assign(["ui_down", "ui_right", "ui_accept", "ui_up", "ui_left", "ui_accept", "ui_accept"])
	var found := {"species": &"flamon", "level": 5, "nature": &"hardy"}
	var ended := [false]
	var start := func() -> void:
		await _world.battles.start_wild(found)
		ended[0] = true
	start.call()
	var connected := false
	for _step in 20000:
		if ended[0]:
			break
		var top := _world.screens.top()
		if top is WgBattleScreen and not connected:
			top.said.connect(func(text: String) -> void: _said.append(text))
			connected = true
		if top is WgBattleScreen and top.phase in [&"menu", &"moves"] and not _inputs.is_empty():
			_press(_inputs.pop_front())
		elif top != null and top.has_method(&"advance"):
			top.advance(0.1)
		else:
			break
	assert_array(_said).contains(["You can't escape!"])
	assert_bool(_world.story.has(&"switch_41")).is_false()


class FakeAudio extends RefCounted:
	var played: Array = []
	var battle_music := {}

	func memorize() -> void:
		played.append("memorize")

	func restore() -> void:
		played.append("restore")

	func play(role: StringName) -> void:
		played.append("play %s" % role)

	func play_music(sound_name: StringName, volume := 1.0, _pitch := 1.0) -> void:
		played.append("music %s %s" % [sound_name, volume])

	func cry(species: StringName, _form := 0, _volume := 1.0, _force := false) -> bool:
		played.append("cry %s" % species)
		return true
