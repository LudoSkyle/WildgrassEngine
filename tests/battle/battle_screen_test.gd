# gdlint: disable=max-file-lines
# Over 1000 lines since the 100-column reformat: split by subject next.
extends GdUnitTestSuite

# The battle screen (feature 33): a wild battle played on it from the
# transition to the map, won, fled, lost, a switch and a fainted Pokémon
# replaced through the party screen; its timings, its gauge, its words and
# sounds; the encounters' start.

const World := preload("res://tests/support/battle_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const CatchTest := preload("res://tests/battle/catch_test.gd")

var _world: World
var _audio: FakeAudio
## What the battle screen said, in order.
var _said: Array[String] = []
## What `_run` presses, in order, whenever a screen waits for the player.
var _inputs: Array[String] = []
## What the dialogue box said over the battle, in order.
var _boxed: Array[String] = []
## How many `level_up` screens showed.
var _level_ups := 0
## The battle's line when a `level_up` screen showed, and how much of it.
var _under_level_up := []
var _picture: Texture2D
## Typed on the naming screen, then confirmed.
var _nickname := ""
## How many Pokédex entries showed.
var _entries := 0


func before_test() -> void:
	_world = World.new(self)
	_world.screens.register(&"battle", "res://addons/wildgrass/battle/battle_screen.tscn")
	_world.screens.register(
		&"battle_transition", "res://addons/wildgrass/battle/battle_transition.tscn"
	)
	_audio = FakeAudio.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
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
	battles.bag = _world.bag
	battles.pokedex = _world.pokedex
	battles.events = _world.events
	battles.encounters = _world.encounters
	# The screens play on the recorder too.
	_world.services.audio = _audio
	_world.party.audio = _audio
	_world.trainer.name = "Red"
	_said = []
	_inputs = []
	_boxed = []
	_level_ups = 0
	_under_level_up = []
	_nickname = ""
	_entries = 0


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
	var open := _world.screens.stack().filter(
		func(each: WgScreen) -> bool: return each is WgBattleScreen
	)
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
			(top as WgBattleScreen).said.connect(func(text: String) -> void: _said.append(text))
			connected = true
		if top is WgBattleScreen and (top as WgBattleScreen).phase in [&"menu", &"moves"]:
			(
				assert_bool(_inputs.is_empty())
				. override_failure_message("the battle waits, nothing left to press")
				. is_false()
			)
			if _inputs.is_empty():
				break
			_press(_inputs.pop_front())
		elif top is WgBattleScreen:
			(top as WgBattleScreen).advance(0.1)
		elif top is WgBattleTransition:
			(top as WgBattleTransition).advance(0.1)
		elif (
			_world.dialogue.box != null
			and _world.dialogue.box.visible
			and top == _world.dialogue.box
		):
			# The box shows its choices a frame later.
			for _frame in 3:
				await await_idle_frame()
			var box := _world.dialogue.box
			if box == null or _world.screens.top() != box:
				continue
			box.set_process(false)
			box.advance(10.0)
			_boxed.append(box.shown_text())
			# A line alone goes on at confirm.
			_press(_inputs.pop_front() if not _inputs.is_empty() else "ui_accept")
		elif (top is WgPartyScreen or top is WgBagScreen) and not _inputs.is_empty():
			_press(_inputs.pop_front())
		elif top is WgNamingScreen:
			# It starts with the Pokémon's name: erased first.
			for _letter in (top as WgNamingScreen).chars.size():
				(top as WgNamingScreen).remove_char()
			for letter in _nickname:
				(top as WgNamingScreen).add_char(letter)
			(top as WgNamingScreen).confirm()
		elif top is WgPokedexEntryScreen:
			_entries += 1
			_press("ui_cancel")
		elif top is WgLevelUpScreen:
			_level_ups += 1
			var line := _screen().get_node(_screen().message) as Label
			_under_level_up.append([line.text, line.visible_characters])
			_press("ui_accept")
		else:
			break
	assert_bool(ended[0]).override_failure_message("the battle did not end").is_true()
	return ended[1]


func test_a_battle_won_from_the_transition_to_the_map() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _run(_battle(_world.make(&"flamon", [&"tackle"], 5)))).is_equal("won")
	assert_array(_said).is_equal(
		[
			"A wild Flamon appeared!",
			"Go! Plainmon!",
			"Plainmon used Tackle!",
			"The wild Flamon fainted!"
		]
	)
	assert_array(_audio.played).is_equal(
		[
			"memorize",
			"play wild_battle",
			"cry flamon",
			"play send_out",
			"play ball_open",
			"cry plainmon",
			"play confirm",
			"play confirm",
			"play move_effective",
			"play faint",
			"cry flamon",
			"play wild_victory",
			"restore"
		]
	)
	assert_array(_world.screens.stack()).is_empty()
	assert_int(_world.party.at(0).moves[0].pp).is_equal(9)


func test_a_foe_knocked_out_counts_as_defeated_and_beaten() -> void:
	var quests := CatchTest.FakeQuests.new(_world.logger, _world.hooks, _world.paths)
	_world.battles.quests = quests
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_inputs.assign(["ui_accept", "ui_accept"])
	await _run(_battle(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(quests.recorded).is_equal(["beat_pokemon flamon"])
	assert_int(_world.pokedex.defeated(&"flamon")).is_equal(1)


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
	_inputs.assign(
		["ui_accept", "ui_cancel", "ui_accept", "ui_right", "ui_accept", "ui_left", "ui_accept"]
	)
	await _run(_battle(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_said).is_equal(
		[
			"A wild Flamon appeared!",
			"Go! Plainmon!",
			"But there was no PP left for the move!",
			"Plainmon used Tackle!",
			"The wild Flamon fainted!"
		]
	)


## An item of the bag's `pocket`, usable in a battle, `count` of it.
func _bag_item(
	id: StringName, kind: StringName, pocket: StringName, data := {}, count := 1
) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.kind = kind
	item.name = String(id).capitalize()
	item.pocket = pocket
	item.battle_usable = true
	item.data = data
	_world.items.register(item)
	_world.bag.add(id, count)
	for species: WgSpecies in _world.species.all():
		species.forms[0].catch_rate = 45
	return item


func test_a_ball_from_the_bag_catches_the_pokemon_its_entry_its_nickname_then_the_party() -> void:
	_world.screens.register(
		&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn"
	)
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_bag_item(&"master_ball", &"ball", &"balls", {"always": true})
	_world.bag.config().battle_pockets.assign(["balls"])
	_nickname = "Sparky"
	var quests := CatchTest.FakeQuests.new(_world.logger, _world.hooks, _world.paths)
	_world.battles.quests = quests
	# BAG, the ball; Yes to a nickname.
	_inputs.assign(["ui_right", "ui_accept", "ui_accept"])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	assert_str(await _run(_battle(foe))).is_equal("caught")
	# At level 100, no experience.
	assert_array(_said.slice(2)).is_equal(
		["Gotcha! Flamon was caught!", "Flamon's data was added to the Pokédex."]
	)
	assert_array(_boxed).is_equal(["Give a nickname to the Flamon you caught?"])
	assert_int(_entries).is_equal(1)
	assert_object(_world.party.at(1)).is_same(foe)
	assert_array([foe.nickname, foe.ball, _world.bag.count(&"master_ball")]).is_equal(
		["Sparky", &"master_ball", 0]
	)
	assert_bool(_world.pokedex.is_caught(&"flamon")).is_true()
	assert_array(quests.recorded).is_equal(["catch_pokemon flamon", "beat_pokemon flamon"])
	assert_int(_world.pokedex.defeated(&"flamon")).is_equal(0)
	assert_array(_audio.played.slice(_audio.played.find("play confirm"))).is_equal(
		[
			"play confirm",
			"play send_out",
			"play ball_open",
			"play ball_bounce",
			"play ball_bounce",
			"play ball_bounce",
			"play ball_shake",
			"play ball_shake",
			"play ball_shake",
			"play ball_caught",
			"play caught",
			"play wild_victory",
			"restore"
		]
	)
	assert_array(_world.screens.stack()).is_empty()


func test_a_full_party_boxes_the_caught_one_no_nickname_no_entry_with_the_pokedex_closed() -> void:
	_world.screens.register(
		&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn"
	)
	_world.pokedex.config().condition = "has_dex"
	for _index in 6:
		_world.party.add(_world.make(&"plainmon", [&"tackle"], 100))
	_bag_item(&"master_ball", &"ball", &"balls", {"always": true})
	_world.bag.config().battle_pockets.assign(["balls"])
	# BAG, the ball; Cancel answers No.
	_inputs.assign(["ui_right", "ui_accept", "ui_accept", "ui_cancel"])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	assert_str(await _run(_battle(foe))).is_equal("caught")
	assert_array(_said.slice(-1)).is_equal(["Flamon has been transferred to Box 1!"])
	assert_int(_entries).is_equal(0)
	assert_object(_world.boxes.at(0, 0)).is_same(foe)
	assert_str(foe.nickname).is_equal("")
	# Not shown, but caught.
	assert_bool(_world.pokedex.is_caught(&"flamon")).is_true()


func test_a_species_already_caught_no_entry_its_name_kept_no_nickname() -> void:
	_world.screens.register(
		&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn"
	)
	_world.pokedex.catch(&"flamon")
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_bag_item(&"master_ball", &"ball", &"balls", {"always": true})
	_world.bag.config().battle_pockets.assign(["balls"])
	# Yes to a nickname, then the species' name confirmed.
	_nickname = "Flamon"
	_inputs.assign(["ui_right", "ui_accept", "ui_accept"])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	assert_str(await _run(_battle(foe))).is_equal("caught")
	assert_array(_said.slice(2)).is_equal(["Gotcha! Flamon was caught!"])
	assert_array(_boxed).is_equal(["Give a nickname to the Flamon you caught?"])
	assert_int(_entries).is_equal(0)
	assert_str(foe.nickname).is_equal("")


func test_no_nickname_question_when_the_config_says_none() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_bag_item(&"master_ball", &"ball", &"balls", {"always": true})
	_world.bag.config().battle_pockets.assign(["balls"])
	_nickname = "Sparky"
	# BAG, the ball: no question.
	_inputs.assign(["ui_right", "ui_accept", "ui_accept"])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	var battle := _battle(foe)
	battle.config.nickname_question = false
	assert_str(await _run(battle)).is_equal("caught")
	assert_array(_boxed).is_empty()
	assert_array([foe.nickname, _world.party.at(1)]).is_equal(["", foe])


func test_a_ball_broken_free_shakes_as_many_times_as_drawn_then_the_foe_s_turn() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_bag_item(&"poke_ball", &"ball", &"balls")
	_world.bag.config().battle_pockets.assign(["balls"])
	# At full HP, a rate of 1 draws no shake.
	_world.species.find(&"flamon").forms[0].catch_rate = 1
	# BAG, the ball; then FIGHT, Tackle.
	_inputs.assign(["ui_right", "ui_accept", "ui_accept", "ui_left", "ui_accept", "ui_accept"])
	assert_str(await _run(_battle(_world.make(&"flamon", [&"splash"], 5)))).is_equal("won")
	assert_array(_said.slice(2, 4)).is_equal(
		["Oh no! The Pokémon broke free!", "The wild Flamon used Splash!"]
	)
	assert_int(_audio.played.count("play ball_shake")).is_equal(0)
	assert_array(_audio.played).contains(["play ball_break"])


func test_a_potion_from_the_bag_on_the_pokemon_the_party_screen_gives_then_the_foe_s_turn() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.party.at(0).hp -= 30
	_bag_item(&"potion", &"heal", &"medicine", {"hp": 20}, 2)
	_world.bag.config().battle_pockets.assign(["medicine"])
	# BAG, the potion, the first Pokémon; then FIGHT, Tackle.
	_inputs.assign(
		["ui_right", "ui_accept", "ui_accept", "ui_accept", "ui_left", "ui_accept", "ui_accept"]
	)
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 5))
	assert_str(await _run(battle)).is_equal("won")
	assert_array(_said.slice(2, 5)).is_equal(
		["Red used Potion.", "Plainmon's HP was restored.", "The wild Flamon used Tackle!"]
	)
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_cancel_on_the_party_goes_back_to_the_bag_and_on_the_bag_to_the_menu() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.party.at(0).hp -= 30
	_bag_item(&"potion", &"heal", &"medicine", {"hp": 20})
	_world.bag.config().battle_pockets.assign(["medicine"])
	_inputs.assign(
		[
			"ui_right",
			"ui_accept",
			"ui_accept",
			"ui_cancel",
			"ui_cancel",
			"ui_left",
			"ui_accept",
			"ui_accept"
		]
	)
	await _run(_battle(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_said).is_equal(
		[
			"A wild Flamon appeared!",
			"Go! Plainmon!",
			"Plainmon used Tackle!",
			"The wild Flamon fainted!"
		]
	)
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_lost_its_words_then_the_party_healed_where_it_stands() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_inputs.assign(["ui_accept", "ui_accept"])
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 100))
	assert_str(await _run(battle)).is_equal("lost")
	assert_array(_said.slice(-3)).is_equal(
		[
			"Red has no more Pokémon that can fight!",
			"Red panicked and dropped $0...",
			"Red blacked out!"
		]
	)
	assert_int(_world.party.at(0).hp).is_equal(_world.party.at(0).max_hp())


func test_won_its_experience_said_the_level_shown_its_move_learnt_over_the_battle() -> void:
	_world.screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")
	_world.species.find(&"flamon").forms[0].base_experience = 100
	_world.species.find(&"plainmon").forms[0].moves.assign(
		[{"how": &"level", "level": 6, "move": &"growl"}]
	)
	_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_inputs.assign(["ui_accept", "ui_accept"])
	var battle := _battle(_world.make(&"flamon", [&"splash"], 10))
	battle.sides[1][0].hp = 1
	assert_str(await _run(battle)).is_equal("won")
	assert_array(_said.slice(-3)).is_equal(
		["The wild Flamon fainted!", "Plainmon gained 142 Exp. Points!", "Plainmon grew to Lv. 6!"]
	)
	assert_int(_level_ups).is_equal(1)
	# The level's line said whole first.
	assert_array(_under_level_up).is_equal([["Plainmon grew to Lv. 6!", -1]])
	assert_array(_boxed).is_equal(["Plainmon learned Growl!"])
	assert_array(_audio.played).contains(["play experience_gain", "play level_up"])
	var own := _world.party.at(0)
	assert_array([own.level, own.experience, own.knows(&"growl")]).is_equal([6, 242, true])
	assert_int(_world.pokedex.defeated(&"flamon")).is_equal(1)
	assert_array(_world.screens.stack()).is_empty()


func test_a_move_to_learn_with_four_known_given_up_over_the_battle() -> void:
	_world.screens.register(
		&"move_teaching", "res://addons/wildgrass/party/move_teaching_screen.tscn"
	)
	_world.species.find(&"flamon").forms[0].base_experience = 100
	_world.species.find(&"plainmon").forms[0].moves.assign(
		[{"how": &"level", "level": 6, "move": &"bite"}]
	)
	var known: Array[StringName] = [&"tackle", &"growl", &"slash", &"facade"]
	_party([_world.make(&"plainmon", known, 5)])
	# FIGHT, Tackle; the question's second page; no move forgotten: No,
	# then give up: Yes.
	_inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_down", "ui_accept", "ui_accept"])
	var battle := _battle(_world.make(&"flamon", [&"splash"], 10))
	battle.sides[1][0].hp = 1
	assert_str(await _run(battle)).is_equal("won")
	var own := _world.party.at(0)
	assert_array([own.level, own.knows(&"bite")]).is_equal([6, false])
	(
		assert_array(own.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal(known)
	)
	assert_array(_boxed).contains(["Plainmon did not learn Bite."])


func test_the_experience_gauge_goes_1_point_a_frame_a_whole_gauge_in_2_seconds_at_most() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 5), _world.make(&"aquamon", [&"tackle"], 50)])
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 50))
	var given := {"battle": battle}
	var screen: WgBattleScreen = _world.screens.open(&"battle", given)
	# Fast growth: level 5 at 100, 6 at 172; level 50 at 100000, 51 at 106120.
	for case: Array in [
		[0, 100, 110, 10, 110], [0, 100, 172, 72, 172], [1, 100000, 103060, 60, 103060]
	]:
		var own: WgBattler = battle.sides[0][case[0]]
		screen._shown[0] = own
		screen._bar(0).show_battler(own)
		var event := WgBattleEvent.of(&"experience", own)
		event.from = case[1]
		event.to = case[2]
		var steps := [0]
		var filled := func() -> void:
			await screen._experience(event)
			steps[0] = -steps[0]
		filled.call()
		while steps[0] >= 0 and steps[0] < 200:
			steps[0] += 1
			screen.advance(1.0 / 60.0)
		assert_int(-steps[0]).is_equal(case[3])
		assert_int(screen._bar(0).experience).is_equal(case[4])
	# The foe's bar has no gauge.
	screen._bar(1).show_battler(battle.sides[1][0])
	(
		assert_bool(
			(screen._bar(1).get_node(screen._bar(1).experience_gauge) as CanvasItem).visible
		)
		. is_false()
	)
	screen.close()


func test_after_a_battle_won_or_fled_who_gained_a_level_evolves_not_after_one_lost() -> void:
	_world.species.find(&"plainmon").forms[0].evolutions.assign(
		[{"species": &"aquamon", "form": 0, "conditions": [{"type": &"min_level", "value": 6}]}]
	)
	for case: Array in [
		["won", ["ui_accept", "ui_accept"], 5, &"aquamon"],
		["fled", ["ui_down", "ui_right", "ui_accept"], 5, &"aquamon"],
		["lost", ["ui_accept", "ui_accept"], 100, &"plainmon"],
		["not leveled", ["ui_down", "ui_right", "ui_accept"], 5, &"plainmon"]
	]:
		_world.party.reset()
		var own := _world.make(&"plainmon", [&"tackle"], 6)
		_party([own])
		_inputs.assign(case[1])
		var battle := _battle(_world.make(&"flamon", [&"tackle"], case[2]))
		battle.sides[1][0].hp = 1
		if case[0] != "not leveled":
			battle.leveled.append(own)
		assert_str(await _run(battle)).is_equal(case[0] if case[0] != "not leveled" else "fled")
		assert_str(own.species).override_failure_message(case[0]).is_equal(case[3])


func test_lost_money_by_the_badges_payout_and_the_highest_level_at_most_what_is_held() -> void:
	var fainted := _world.make(&"aquamon", [&"tackle"], 12)
	fainted.hp = 0
	_party([fainted, _world.make(&"plainmon", [&"tackle"], 5)])
	var egg := _world.make(&"leafmon", [&"tackle"], 90)
	egg.steps_left = 100
	_world.party.add(egg)
	_world.bag.add_money(1000)
	# No badges variable: the first payout.
	assert_int(_world.battles.lose_money()).is_equal(8 * 12)
	assert_int(_world.bag.money).is_equal(1000 - 96)
	_world.battles.config().badges_variable = "variable_5"
	_world.story.set_value(&"variable_5", 2)
	assert_int(_world.battles.lose_money()).is_equal(24 * 12)
	_world.story.set_value(&"variable_5", 40)
	assert_int(_world.battles.lose_money()).is_equal(616)
	assert_int(_world.bag.money).is_equal(0)
	assert_int(_world.battles.lose_money()).is_equal(0)


## Two maps saved, field and town (number 3); the player on field; the
## return point town (5, 6), common event 3 after a defeat: the player.
func _return_point() -> WgWalker:
	(_world.config.get_config(&"map") as WgMapConfig).numbers[3] = &"town"
	var build := MapBuilder.new(_world.sandbox)
	for id: String in ["field", "town"]:
		var made := build.map(&"", Vector2i(12, 12))
		MapBuilder.spawn(made, "Spawn", _world.tiles.center_of(Vector2i(1, 1)), Vector2i.DOWN)
		build.save(id, made)
	_world.map({}, Vector2i(12, 12))
	var player := _world.walker(Vector2i(0, 0), WgPlayerInput.new())
	_world.maps.traveller = player
	await _world.maps.go_to(&"field", &"Spawn")
	var rules := _world.battles.config()
	rules.return_map_variable = "variable_47"
	rules.return_x_variable = "variable_48"
	rules.return_y_variable = "variable_49"
	rules.defeat_common_event = 3
	for value: Array in [[&"variable_47", 3], [&"variable_48", 5], [&"variable_49", 6]]:
		_world.story.set_value(value[0], value[1])
	return player


func test_a_defeat_sends_the_player_to_the_return_point_list_stopped_common_event_wanted() -> void:
	var player := await _return_point()
	assert_dict(_world.battles.return_point()).is_equal({"map": &"town", "cell": Vector2i(5, 6)})
	_world.bag.add_money(500)
	# The list that started the battle.
	_world.events.main.setup([WgEventCommand.new()] as Array[WgEventCommand], null)
	assert_bool(_world.events.main.is_running()).is_true()
	_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _run(_battle(_world.make(&"flamon", [&"tackle"], 100)))).is_equal("lost")
	assert_array(_said.slice(-3)).is_equal(
		[
			"Red has no more Pokémon that can fight!",
			"Red panicked and dropped $40...",
			"Red blacked out!"
		]
	)
	assert_int(_world.bag.money).is_equal(460)
	assert_str(_world.maps.current_id).is_equal("town")
	assert_array([player.cell, player.facing]).is_equal([Vector2i(5, 6), Vector2i.UP])
	assert_bool(_world.events.main.is_running()).is_false()
	assert_bool(_world.events.commons.is_common_wanted()).is_true()
	# The common event heals: the party is left to it.
	assert_int(_world.party.at(0).hp).is_equal(0)
	assert_array(_world.screens.stack()).is_empty()


func test_a_list_s_battle_lost_ends_the_list_then_the_common_event_runs_at_the_return_point(
) -> void:
	var player := await _return_point()
	_world.sandbox.set_setting(
		"wildgrass/paths/common_events", _world.sandbox.root + "common_events/"
	)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "common_events")
	var healing := WgCommonEvent.new()
	var healed := WgEventSetSwitches.new()
	healed.first = 9
	healed.last = 9
	healing.commands = [healed]
	ResourceSaver.save(healing, _world.sandbox.root + "common_events/3.tres")
	_world.encounters.start = _world.battles.start_wild
	_world.encounters.pending = {"species": &"flamon", "level": 100, "nature": &"hardy"}
	var after := WgEventSetSwitches.new()
	after.first = 8
	after.last = 8
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(4, 4))
	var page := WgEventPage.new()
	page.trigger = WgEventPage.Trigger.AUTORUN
	page.commands.assign([WgEventWildBattle.new(), after])
	event.pages = [page]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_inputs.assign(["ui_accept", "ui_accept"])
	var battled := false
	for _step in 3000:
		_world.events.advance(0.1)
		var top := _world.screens.top()
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves"]
			and not _inputs.is_empty()
		):
			battled = true
			_press(_inputs.pop_front())
		elif top != null and top.has_method(&"advance"):
			# Whatever is on top, moved on: a battle, its transition, a message.
			top.call(&"advance", 0.1)
		elif _world.story.has(&"switch_9"):
			break
		await get_tree().process_frame
	assert_bool(battled).is_true()
	(
		assert_bool(_world.story.has(&"switch_9"))
		. override_failure_message("the common event did not run")
		. is_true()
	)
	(
		assert_bool(_world.story.has(&"switch_8"))
		. override_failure_message("the list went on")
		. is_false()
	)
	assert_str(_world.maps.current_id).is_equal("town")
	assert_array([player.cell, player.facing]).is_equal([Vector2i(5, 6), Vector2i.UP])
	assert_bool(_world.events.main.is_running()).is_false()


func test_no_return_point_without_a_map_numbered() -> void:
	var rules := _world.battles.config()
	assert_dict(_world.battles.return_point()).is_empty()
	rules.return_map_variable = "variable_47"
	assert_dict(_world.battles.return_point()).is_empty()
	_world.story.set_value(&"variable_47", 9)
	assert_dict(_world.battles.return_point()).is_empty()
	assert_array(_world.logged).contains(
		["WARN no map numbered 9 to go back to after a defeat: give it in the map config's numbers"]
	)


func test_the_experience_rules_from_the_flags_the_bag_and_the_pokemon_config() -> void:
	var share := WgItem.new()
	share.id = &"exp_share"
	share.pocket = &"items"
	_world.items.register(share)
	var setup := WgBattleSetup.new()
	_world.battles.experience_rules(setup)
	(
		assert_array(
			[setup.experience, setup.scaled_experience, setup.hard_experience, setup.exp_share]
		)
		. is_equal([true, false, false, false])
	)
	var rules := _world.battles.config()
	rules.no_experience_flag = "switch_42"
	rules.scaled_experience_flag = "switch_50"
	rules.hard_experience_flag = "switch_40"
	for flag: StringName in [&"switch_42", &"switch_50", &"switch_40"]:
		_world.story.set_flag(flag)
	_world.bag.add(&"exp_share")
	_world.battles.experience_rules(setup)
	(
		assert_array(
			[setup.experience, setup.scaled_experience, setup.hard_experience, setup.exp_share]
		)
		. is_equal([false, true, true, true])
	)
	assert_array(setup.ev_limits).is_equal([252, 510])
	var limits := _world.pokemon.config()
	limits.max_ev = 100
	limits.max_ev_total = 300
	_world.battles.experience_rules(setup)
	assert_array(setup.ev_limits).is_equal([100, 300])
	# Who would evolve by its level now.
	_world.species.find(&"plainmon").forms[0].evolutions.assign(
		[{"species": &"aquamon", "form": 0, "conditions": [{"type": &"min_level", "value": 6}]}]
	)
	(
		assert_array(
			[
				setup.evolves.call(_world.make(&"plainmon", [&"tackle"], 6)),
				setup.evolves.call(_world.make(&"plainmon", [&"tackle"], 5))
			]
		)
		. is_equal([true, false])
	)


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
	_inputs.assign(
		[
			"ui_down",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_right",
			"ui_accept",
			"ui_accept"
		]
	)
	_inputs.append_array(["ui_up", "ui_accept", "ui_accept"])
	var battle := _battle(_world.make(&"flamon", [&"swords_dance"], 5))
	await _run(battle)
	assert_array(_said).contains(["Plainmon, switch out! Come back!", "Go! Aquamon!"])
	assert_object(battle.active(0)).is_same(battle.sides[0][1])


func test_a_fainted_pokemon_is_replaced_cancel_refused() -> void:
	var weak := _world.make(&"plainmon", [&"tackle"], 5)
	_party([weak, _world.make(&"aquamon", [&"water_gun"], 100)])
	# FIGHT, Tackle; it faints: Cancel refused, the second sent; FIGHT.
	_inputs.assign(
		[
			"ui_accept",
			"ui_accept",
			"ui_cancel",
			"ui_right",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept"
		]
	)
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 60))
	assert_str(await _run(battle)).is_equal("won")
	assert_array(_audio.played).contains(["play buzzer"])
	assert_array(_said).contains(["Go! Plainmon!", "Go! Aquamon!"])
	assert_bool(_said.has("Plainmon fainted!")).is_true()


func test_the_gauge_goes_1_hp_a_frame_in_12_to_60_frames_the_target_blinking() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _battle(_world.make(&"flamon", [&"tackle"], 50))
	var given := {"battle": battle}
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
	(
		assert_array(
			[
				WgBattleBar.gauge_width(175, 175),
				WgBattleBar.gauge_width(1, 175),
				WgBattleBar.gauge_width(0, 175),
				WgBattleBar.gauge_width(88, 175)
			]
		)
		. is_equal([92, 1, 0, 47])
	)
	(
		assert_array(
			[
				WgBattleBar.gauge_state(0.5),
				WgBattleBar.gauge_state(0.49),
				WgBattleBar.gauge_state(1.0 / 6.0),
				WgBattleBar.gauge_state(0.16)
			]
		)
		. is_equal([2, 1, 1, 0])
	)


func test_the_fast_key_plays_it_four_times_faster() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var given := {"battle": _battle(_world.make(&"flamon", [&"tackle"], 5))}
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
	var given := {"battle": _battle(_world.make(&"flamon", [&"tackle"], 5))}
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
	var transition: WgBattleTransition = _world.screens.open(&"battle_transition")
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
	assert_array(peaks).is_equal(
		[Color.WHITE, Color.BLACK, Color.WHITE, Color.BLACK, Color.WHITE, Color.BLACK]
	)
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
	var found := {
		"species": &"flamon",
		"form": 0,
		"level": 5,
		"shiny": false,
		"gender": WgPokemon.Gender.NONE,
		"nature": &"hardy",
		"can_flee": false,
		"can_lose": true
	}
	_inputs.assign(
		["ui_down", "ui_right", "ui_accept", "ui_up", "ui_left", "ui_accept", "ui_accept"]
	)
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
			(top as WgBattleScreen).said.connect(func(text: String) -> void: _said.append(text))
			connected = true
			var setup := (top as WgBattleScreen).battle.setup
			rules = [setup.can_flee, setup.can_lose]
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves"]
			and not _inputs.is_empty()
		):
			_press(_inputs.pop_front())
		elif top != null and top.has_method(&"advance"):
			# Whatever is on top, moved on: a battle, its transition, a message.
			top.call(&"advance", 0.1)
		else:
			break
	assert_str(ended[1]).is_equal("won")
	assert_array(rules).is_equal([false, true])
	assert_array(_said).contains(["You can't escape!"])


func test_the_no_escape_flag_keeps_the_player_from_running_and_is_cleared() -> void:
	_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.battles.config().no_escape_flag = "switch_41"
	_world.story.set_flag(&"switch_41")
	_inputs.assign(
		["ui_down", "ui_right", "ui_accept", "ui_up", "ui_left", "ui_accept", "ui_accept"]
	)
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
			(top as WgBattleScreen).said.connect(func(text: String) -> void: _said.append(text))
			connected = true
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves"]
			and not _inputs.is_empty()
		):
			_press(_inputs.pop_front())
		elif top != null and top.has_method(&"advance"):
			# Whatever is on top, moved on: a battle, its transition, a message.
			top.call(&"advance", 0.1)
		else:
			break
	assert_array(_said).contains(["You can't escape!"])
	assert_bool(_world.story.has(&"switch_41")).is_false()


## The audio service, what the battle asks of it recorded instead of played.
class FakeAudio:
	extends WgAudioService
	var played: Array = []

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
