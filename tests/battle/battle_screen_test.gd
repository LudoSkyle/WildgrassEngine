extends GdUnitTestSuite

# The battle screen (feature 33): a wild battle played on it from the
# transition to the map, won, fled, a ball or a potion from the bag, a
# Pokémon caught and welcomed, a switch and a fainted Pokémon replaced
# through the party screen, the experience and levels gained; its timings,
# its gauges, its words and sounds. The battles around it:
# battle_start_end_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")
const CatchTest := preload("res://tests/battle/catch_test.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_a_battle_won_from_the_transition_to_the_map() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))).is_equal(
		"won"
	)
	assert_array(_world.heard).is_equal(
		[
			"A wild Flamon appeared!",
			"Go! Plainmon!",
			"Plainmon used Tackle!",
			"The wild Flamon fainted!"
		]
	)
	assert_array(_world.fake_audio.played).is_equal(
		[
			"play battle_start",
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


func test_run_away_back_at_once() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	# RUN: the cursor down then right.
	_world.inputs.assign(["ui_down", "ui_right", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	assert_str(await _world.play(battle)).is_equal("fled")
	assert_array(_world.heard.slice(-1)).is_equal(["You got away safely!"])
	assert_array(_world.fake_audio.played).contains(["play escape"])


func test_a_foe_that_runs_away_ends_the_battle_at_once_with_no_victory() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.battles.config().result_flags.assign({"fled": "switch_35", "foe_fled": "switch_34"})
	# No critical hit drawn.
	_world.battles.config().critical_rates.assign([0])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var shown: Array[WgBattleScreen] = []
	_world.opened = func(screen: WgBattleScreen) -> void: shown.append(screen)
	var found := {"species": &"flamon", "level": 50, "foe_flees": true}
	(
		assert_str(
			await _world.run(func() -> StringName: return await _world.battles.start_wild(found))
		)
		. is_equal("foe_fled")
	)
	# Not faded out: back at once.
	assert_float(shown[0].modulate.a).is_equal(1.0)
	assert_bool(_world.story.has(&"switch_34")).is_true()
	assert_bool(_world.story.has(&"switch_35")).is_false()
	assert_array(_world.heard.slice(-2)).is_equal(
		["Plainmon used Tackle!", "The wild Flamon fled from battle!"]
	)
	assert_array(_world.fake_audio.played).not_contains(["play wild_victory", "play escape"])


func test_fight_s_moves_cancel_back_to_the_menu_and_a_move_without_pp_says_so() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle", &"growl"], 100)])
	_world.party.at(0).moves[1].pp = 0
	# FIGHT, back; FIGHT, Growl refused, the moves still shown: Tackle.
	_world.inputs.assign(
		["ui_accept", "ui_cancel", "ui_accept", "ui_right", "ui_accept", "ui_left", "ui_accept"]
	)
	await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_world.heard).is_equal(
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
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_bag_item(&"master_ball", &"ball", &"balls", {"always": true})
	_world.bag.config().battle_pockets.assign(["balls"])
	_world.nickname = "Sparky"
	var quests := CatchTest.FakeQuests.new(_world.logger, _world.hooks, _world.paths)
	_world.battles.quests = quests
	# A catch is its own result: its flag alone, the won one cleared.
	_world.battles.config().result_flags.assign({"won": "switch_37", "caught": "switch_38"})
	_world.story.set_flag(&"switch_37")
	# BAG, the ball; Yes to a nickname.
	_world.inputs.assign(["ui_right", "ui_accept", "ui_accept"])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	assert_str(await _world.play(_world.wild(foe))).is_equal("caught")
	assert_array([_world.story.has(&"switch_37"), _world.story.has(&"switch_38")]).is_equal(
		[false, true]
	)
	# At level 100, no experience.
	assert_array(_world.heard.slice(2)).is_equal(
		["Gotcha! Flamon was caught!", "Flamon's data was added to the Pokédex."]
	)
	assert_array(_world.boxed).is_equal(["Give a nickname to the Flamon you caught?"])
	assert_int(_world.entries).is_equal(1)
	assert_object(_world.party.at(1)).is_same(foe)
	assert_array([foe.nickname, foe.ball, _world.bag.count(&"master_ball")]).is_equal(
		["Sparky", &"master_ball", 0]
	)
	assert_bool(_world.pokedex.is_caught(&"flamon")).is_true()
	assert_array(quests.recorded).is_equal(
		["catch_pokemon flamon L5", "see_pokemon flamon", "beat_pokemon flamon"]
	)
	assert_int(_world.pokedex.defeated(&"flamon")).is_equal(0)
	(
		assert_array(_world.fake_audio.played.slice(_world.fake_audio.played.find("play confirm")))
		. is_equal(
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
	_world.inputs.assign(["ui_right", "ui_accept", "ui_accept", "ui_cancel"])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	assert_str(await _world.play(_world.wild(foe))).is_equal("caught")
	assert_array(_world.heard.slice(-1)).is_equal(["Flamon has been transferred to Box 1!"])
	assert_int(_world.entries).is_equal(0)
	assert_object(_world.boxes.at(0, 0)).is_same(foe)
	assert_str(foe.nickname).is_equal("")
	# Not shown, but caught.
	assert_bool(_world.pokedex.is_caught(&"flamon")).is_true()


## A French line with the species' article, its gender given (TXT-022).
func _french_species(key: String, line: String) -> Translation:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message(key, line)
	french.add_message("species.flamon.name", "Flamon")
	french.add_message("species.flamon.gender", "m")
	french.add_message("wg.article.definite.m", "le ")
	TranslationServer.add_translation(french)
	TranslationServer.set_locale("fr")
	_world.species.find(&"flamon").name = "species.flamon.name"
	return french


func test_the_box_s_line_takes_the_article_of_the_caught_one_s_species() -> void:
	var french := _french_species("wg.box.sent", "{article:definite:pokemon}{pokemon} va en {box}.")
	for _index in 6:
		_world.party.add(_world.make(&"plainmon", [&"tackle"], 100))
	_bag_item(&"master_ball", &"ball", &"balls", {"always": true})
	_world.bag.config().battle_pockets.assign(["balls"])
	_world.inputs.assign(["ui_right", "ui_accept", "ui_accept", "ui_cancel"])
	var result := await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	TranslationServer.remove_translation(french)
	TranslationServer.set_locale("en")
	assert_str(result).is_equal("caught")
	assert_array(_world.heard.slice(-1)).is_equal(["le Flamon va en Box 1."])


func test_the_level_s_line_takes_the_article_of_the_pokemon_s_species() -> void:
	var french := _french_species(
		"wg.party.grew", "{article:definite:pokemon}{pokemon} monte au N. {level} !"
	)
	_world.species.find(&"plainmon").forms[0].base_experience = 100
	_world.add_party([_world.make(&"flamon", [&"tackle"], 5)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"plainmon", [&"splash"], 10))
	battle.sides[1][0].hp = 1
	var result := await _world.play(battle)
	TranslationServer.remove_translation(french)
	TranslationServer.set_locale("en")
	assert_str(result).is_equal("won")
	assert_array(_world.heard).contains(["le Flamon monte au N. 6 !"])


func test_a_species_already_caught_no_entry_its_name_kept_no_nickname() -> void:
	_world.screens.register(
		&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn"
	)
	_world.pokedex.catch(&"flamon")
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_bag_item(&"master_ball", &"ball", &"balls", {"always": true})
	_world.bag.config().battle_pockets.assign(["balls"])
	# Yes to a nickname, then the species' name confirmed.
	_world.nickname = "Flamon"
	_world.inputs.assign(["ui_right", "ui_accept", "ui_accept"])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	assert_str(await _world.play(_world.wild(foe))).is_equal("caught")
	assert_array(_world.heard.slice(2)).is_equal(["Gotcha! Flamon was caught!"])
	assert_array(_world.boxed).is_equal(["Give a nickname to the Flamon you caught?"])
	assert_int(_world.entries).is_equal(0)
	assert_str(foe.nickname).is_equal("")


func test_no_nickname_question_when_the_config_says_none() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_bag_item(&"master_ball", &"ball", &"balls", {"always": true})
	_world.bag.config().battle_pockets.assign(["balls"])
	_world.nickname = "Sparky"
	# BAG, the ball: no question.
	_world.inputs.assign(["ui_right", "ui_accept", "ui_accept"])
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	var battle := _world.wild(foe)
	battle.config.nickname_question = false
	assert_str(await _world.play(battle)).is_equal("caught")
	assert_array(_world.boxed).is_empty()
	assert_array([foe.nickname, _world.party.at(1)]).is_equal(["", foe])


func test_a_ball_broken_free_shakes_as_many_times_as_drawn_then_the_foe_s_turn() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_bag_item(&"poke_ball", &"ball", &"balls")
	_world.bag.config().battle_pockets.assign(["balls"])
	# At full HP, a rate of 1 draws no shake.
	_world.species.find(&"flamon").forms[0].catch_rate = 1
	# BAG, the ball; then FIGHT, Tackle.
	_world.inputs.assign(
		["ui_right", "ui_accept", "ui_accept", "ui_left", "ui_accept", "ui_accept"]
	)
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"splash"], 5)))).is_equal(
		"won"
	)
	assert_array(_world.heard.slice(2, 4)).is_equal(
		["Oh no! The Pokémon broke free!", "The wild Flamon used Splash!"]
	)
	assert_int(_world.fake_audio.played.count("play ball_shake")).is_equal(0)
	assert_array(_world.fake_audio.played).contains(["play ball_break"])


func test_a_potion_from_the_bag_on_the_pokemon_the_party_screen_gives_then_the_foe_s_turn() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.party.at(0).hp -= 30
	_bag_item(&"potion", &"heal", &"medicine", {"hp": 20}, 2)
	_world.bag.config().battle_pockets.assign(["medicine"])
	# BAG, the potion, the first Pokémon; then FIGHT, Tackle.
	_world.inputs.assign(
		["ui_right", "ui_accept", "ui_accept", "ui_accept", "ui_left", "ui_accept", "ui_accept"]
	)
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(_world.heard.slice(2, 5)).is_equal(
		["Red used Potion.", "Plainmon's HP was restored.", "The wild Flamon used Tackle!"]
	)
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_the_battle_s_words_take_the_gender_of_an_item_named_by_its_key() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("wg.battle.item.used", "{player} utilise {article:definite:item}{item} !")
	french.add_message("item.potion.name", "Potion")
	french.add_message("item.potion.gender", "f")
	french.add_message("wg.article.definite.f", "la ")
	TranslationServer.add_translation(french)
	TranslationServer.set_locale("fr")
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.party.at(0).hp -= 30
	_bag_item(&"potion", &"heal", &"medicine", {"hp": 20}, 2).name = "item.potion.name"
	_world.bag.config().battle_pockets.assign(["medicine"])
	_world.inputs.assign(
		["ui_right", "ui_accept", "ui_accept", "ui_accept", "ui_left", "ui_accept", "ui_accept"]
	)
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	assert_str(await _world.play(battle)).is_equal("won")
	TranslationServer.remove_translation(french)
	TranslationServer.set_locale("en")
	assert_array(_world.heard).contains(["Red utilise la Potion !"])


func test_cancel_on_the_party_goes_back_to_the_bag_and_on_the_bag_to_the_menu() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.party.at(0).hp -= 30
	_bag_item(&"potion", &"heal", &"medicine", {"hp": 20})
	_world.bag.config().battle_pockets.assign(["medicine"])
	_world.inputs.assign(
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
	await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_world.heard).is_equal(
		[
			"A wild Flamon appeared!",
			"Go! Plainmon!",
			"Plainmon used Tackle!",
			"The wild Flamon fainted!"
		]
	)
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_won_its_experience_said_the_level_shown_its_move_learnt_over_the_battle() -> void:
	_world.screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")
	_world.species.find(&"flamon").forms[0].base_experience = 100
	_world.species.find(&"plainmon").forms[0].moves.assign(
		[{"how": &"level", "level": 6, "move": &"growl"}]
	)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"splash"], 10))
	battle.sides[1][0].hp = 1
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(_world.heard.slice(-3)).is_equal(
		["The wild Flamon fainted!", "Plainmon gained 142 Exp. Points!", "Plainmon grew to Lv. 6!"]
	)
	assert_int(_world.level_ups).is_equal(1)
	# The level's line said whole first.
	assert_array(_world.under_level_up).is_equal([["Plainmon grew to Lv. 6!", -1]])
	assert_array(_world.boxed).is_equal(["Plainmon learned Growl!"])
	assert_array(_world.fake_audio.played).contains(["play experience_gain", "play level_up"])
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
	_world.add_party([_world.make(&"plainmon", known, 5)])
	# FIGHT, Tackle; the question's second page; no move forgotten: No,
	# then give up: Yes.
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_down", "ui_accept", "ui_accept"]
	)
	var battle := _world.wild(_world.make(&"flamon", [&"splash"], 10))
	battle.sides[1][0].hp = 1
	assert_str(await _world.play(battle)).is_equal("won")
	var own := _world.party.at(0)
	assert_array([own.level, own.knows(&"bite")]).is_equal([6, false])
	(
		assert_array(own.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal(known)
	)
	assert_array(_world.boxed).contains(["Plainmon did not learn Bite."])


func test_the_experience_gauge_goes_1_point_a_frame_a_whole_gauge_in_2_seconds_at_most() -> void:
	_world.add_party(
		[_world.make(&"plainmon", [&"tackle"], 5), _world.make(&"aquamon", [&"tackle"], 50)]
	)
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 50))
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


func test_pokemon_switches_through_the_party_screen_refusing_the_one_out() -> void:
	_world.add_party(
		[_world.make(&"plainmon", [&"tackle"], 50), _world.make(&"aquamon", [&"tackle"], 100)]
	)
	# POKÉMON; the first, out: Switch, refused, said; the second: Switch;
	# then FIGHT (the cursor kept on POKÉMON), Tackle.
	_world.inputs.assign(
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
	_world.inputs.append_array(["ui_up", "ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"swords_dance"], 5))
	await _world.play(battle)
	assert_array(_world.heard).contains(["Plainmon, switch out! Come back!", "Go! Aquamon!"])
	assert_object(battle.active(0)).is_same(battle.sides[0][1])


func test_a_fainted_pokemon_is_replaced_cancel_refused() -> void:
	var weak := _world.make(&"plainmon", [&"tackle"], 5)
	_world.add_party([weak, _world.make(&"aquamon", [&"water_gun"], 100)])
	# FIGHT, Tackle; it faints: Cancel refused, the second sent; FIGHT.
	_world.inputs.assign(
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
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 60))
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(_world.fake_audio.played).contains(["play buzzer"])
	assert_array(_world.heard).contains(["Go! Plainmon!", "Go! Aquamon!"])
	assert_bool(_world.heard.has("Plainmon fainted!")).is_true()


func test_u_turn_waits_for_the_party_screen_then_the_turn_goes_on() -> void:
	_world.add_party(
		[_world.make(&"plainmon", [&"u_turn"], 50), _world.make(&"aquamon", [&"water_gun"], 100)]
	)
	# FIGHT, U-turn; the party screen: Cancel refused, the second sent;
	# then FIGHT, Water Gun until the end.
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_cancel", "ui_right", "ui_accept", "ui_accept"]
	)
	for _press in 12:
		_world.inputs.append("ui_accept")
	var battle := _world.wild(_world.make(&"flamon", [&"growl"], 45))
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(_world.fake_audio.played).contains(["play buzzer"])
	# The foe hurt: "Go!" said its way ("You're in charge, …").
	var sent := _world.heard.find_custom(
		func(line: String) -> bool: return line.ends_with("Aquamon!") and line != "Go! Aquamon!"
	)
	assert_int(sent).is_greater(-1)
	# The foe's Growl after the switch, on the one that came.
	assert_int(_world.heard.find("The wild Flamon used Growl!")).is_greater(sent)
	assert_object(battle.active(0)).is_same(battle.sides[0][1])


func test_the_gauge_goes_1_hp_a_frame_in_12_to_60_frames_the_target_blinking() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 50))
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
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var given := {"battle": _world.wild(_world.make(&"flamon", [&"tackle"], 5))}
	var screen: WgBattleScreen = _world.screens.open(&"battle", given)
	var clock := screen.clock
	screen.advance(0.5)
	assert_float(screen.clock - clock).is_equal_approx(0.5, 0.0001)
	screen.fast = true
	screen.advance(0.5)
	assert_float(screen.clock - clock).is_equal_approx(2.5, 0.0001)
	screen.close()


func test_a_message_goes_on_by_itself_after_two_seconds_or_at_confirm() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var given := {"battle": _world.wild(_world.make(&"flamon", [&"tackle"], 5))}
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
	_world.press("ui_accept")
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


func test_a_form_changed_shows_its_picture_on_the_field() -> void:
	var school := _world.make(&"schoolmon", [&"splash"], 30)
	var shapes: Array[ImageTexture] = []
	var species: WgSpecies = _world.species.find(&"schoolmon")
	for shape: WgSpeciesForm in species.forms:
		var texture := ImageTexture.create_from_image(
			Image.create(8 + shape.form, 8, false, Image.FORMAT_RGBA8)
		)
		shape.pictures[&"front"] = texture
		shapes.append(texture)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(school)
	var foe: WgBattler = battle.sides[1][0]
	# Its picture is its battler's form's, not its Pokémon's.
	foe.change_form(1)
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	assert_object(screen._textures[foe]).is_same(shapes[1])
	foe.change_form(0)
	screen._change_form(WgBattleEvent.of(&"form", foe))
	assert_object(screen._textures[foe]).is_same(shapes[0])
	assert_object(screen._picture(1).texture).is_not_same(shapes[0])
	foe.change_form(1)
	screen._shown[1] = foe
	foe.change_form(0)
	screen._change_form(WgBattleEvent.of(&"form", foe))
	assert_object(screen._picture(1).texture).is_same(shapes[0])
	# Through the events.
	foe.change_form(1)
	var event := WgBattleEvent.of(&"form", foe)
	await screen._play([event])
	assert_object(screen._picture(1).texture).is_same(shapes[1])


func test_a_message_s_pause_holds_its_writing_and_is_never_shown() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var given := {"battle": _world.wild(_world.make(&"flamon", [&"tackle"], 5))}
	var screen: WgBattleScreen = _world.screens.open(&"battle", given)
	_world.dialogue.letters_per_second = 10.0
	var heard: Array[String] = []
	screen.said.connect(func(text: String) -> void: heard.append(text))
	screen.say("Go 1.[pause=0.5]2.")
	var shown := screen.get_node(screen.message) as Label
	assert_str(shown.text).is_equal("Go 1.2.")
	assert_array(heard).is_equal(["Go 1.2."])
	# Five letters in 0.5 s, then 0.5 s held, then the last two.
	screen.advance(0.55)
	assert_int(shown.visible_characters).is_equal(5)
	screen.advance(0.4)
	assert_int(shown.visible_characters).is_equal(5)
	screen.advance(0.15)
	assert_int(shown.visible_characters).is_equal(6)
	screen.advance(0.2)
	assert_int(shown.visible_characters).is_equal(-1)
	screen.advance(2.0)
	# Confirmed while it holds: written at once, the next one not held.
	screen.say("A[pause=5]B")
	screen.advance(0.15)
	_world.press("ui_accept")
	screen.advance(0.01)
	assert_int(shown.visible_characters).is_equal(-1)
	screen.advance(2.0)
	screen.say("CD")
	screen.advance(0.15)
	assert_int(shown.visible_characters).is_equal(1)
	screen.close()


func test_a_pause_of_a_line_gone_up_holds_the_writing_no_more() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var given := {"battle": _world.wild(_world.make(&"flamon", [&"tackle"], 5))}
	var screen: WgBattleScreen = _world.screens.open(&"battle", given)
	_world.dialogue.letters_per_second = 10.0
	screen.say("Go[pause=0.5]!\nOn\nUp")
	var shown := screen.get_node(screen.message) as Label
	screen.advance(1.5)
	assert_array([shown.text, shown.visible_characters]).is_equal(["Go!\nOn", -1])
	assert_bool(screen.waits_confirm).is_true()
	_world.press("ui_accept")
	for _tick in 40:
		if shown.text == "On\nUp":
			break
		screen.advance(0.05)
	assert_array([shown.text, shown.visible_characters]).is_equal(["On\nUp", 3])
	# Its pause long written, the third line goes on at once.
	screen.advance(0.25)
	assert_int(shown.visible_characters).is_equal(-1)
	screen.close()


## The screen on the moves of Plainmon knowing Tackle; without `panel`,
## the scene's description panel taken away.
func _on_the_moves(panel := true) -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	var shown := screen.get_node(screen.description) as Control
	if not panel:
		shown.free()
	screen.run()
	if panel:
		# Unseen as the battle begins.
		screen.advance(0.05)
		assert_bool(shown.visible).is_false()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	_world.press("ui_accept")
	assert_str(screen.phase).is_equal(&"moves")
	_world.fake_audio.played.clear()
	return screen


func _written(screen: WgBattleScreen) -> Array:
	var panel := screen.get_node(screen.description)
	return ["Name", "Type", "Category", "Power", "Accuracy", "Pp", "Text"].map(
		func(part: String) -> String: return (panel.get_node(part) as Label).text
	)


func test_the_description_key_on_the_moves_shows_the_move_s_over_the_player_s_bars() -> void:
	var tackle: WgMove = _world.moves.find(&"tackle")
	tackle.description = "A full-body charge."
	_world.types.find(&"normal").name = "Normal"
	var screen := _on_the_moves()
	var slot := screen._choosing.moves[0]
	slot.pp -= 1
	var panel := screen.get_node(screen.description) as Control
	assert_int(panel.get_index()).is_greater(screen._node(screen.box).get_index())
	var own_bar := screen._bar(0)
	assert_bool(own_bar.visible).is_false()
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"description")
	assert_array(_world.fake_audio.played).is_equal(["play confirm"])
	assert_bool(screen._node(screen.box).visible).is_false()
	assert_bool(own_bar.visible).is_true()
	assert_array(_written(screen)).is_equal(
		[
			"Tackle",
			"Type Normal",
			"Category Physical",
			"Power 40",
			"Accuracy 100",
			"PP %d/%d" % [slot.pp, slot.max_pp],
			"A full-body charge."
		]
	)
	# It fades in in 0.1 s, the keys waiting for it.
	screen.advance(0.0)
	assert_bool(panel.visible).is_false()
	screen.advance(0.05)
	assert_bool(panel.visible).is_true()
	assert_float(panel.modulate.a).is_equal_approx(0.5, 0.001)
	_world.press("ui_cancel")
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_str(screen.phase).is_equal(&"description")
	assert_array(_world.fake_audio.played).is_equal(["play confirm"])
	screen.advance(0.05)
	assert_float(panel.modulate.a).is_equal(1.0)
	_world.press("ui_cancel")
	assert_str(screen.phase).is_equal(&"moves")
	assert_array(_world.fake_audio.played).is_equal(["play confirm", "play cancel"])
	assert_bool(screen._node(screen.box).visible).is_true()
	assert_bool(own_bar.visible).is_false()
	# It fades out in 0.1 s, the moves waiting for it.
	screen.advance(0.05)
	assert_float(panel.modulate.a).is_equal_approx(0.5, 0.001)
	_world.press("ui_accept")
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"moves")
	screen.advance(0.05)
	assert_bool(panel.visible).is_false()
	# Its key takes it away too.
	_world.press("ui_focus_next")
	screen.advance(0.1)
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"moves")
	assert_array(_world.fake_audio.played.slice(2)).is_equal(["play confirm", "play cancel"])


func test_a_move_without_power_nor_accuracy_shows_none_its_category_s_word() -> void:
	var tackle: WgMove = _world.moves.find(&"tackle")
	tackle.power = 0
	tackle.accuracy = 0
	tackle.category = WgMove.Category.STATUS
	# Its name a key of the engine's words; no type.
	tackle.name = "wg.summary.status"
	tackle.type = &""
	var screen := _on_the_moves()
	var logged := _world.logged.size()
	_world.press("ui_focus_next")
	assert_array(_written(screen).slice(0, 5)).is_equal(
		["Status", "Type ", "Category Status", "Power ---", "Accuracy ---"]
	)
	assert_int(_world.logged.size()).is_equal(logged)


func test_without_a_description_panel_or_its_key_the_moves_stay() -> void:
	var screen := _on_the_moves(false)
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"moves")
	assert_array(_world.fake_audio.played).is_equal(["play buzzer"])
	assert_bool(screen._node(screen.box).visible).is_true()
	_world.press("ui_accept")
	assert_str(screen.phase).is_not_equal(&"moves")


func test_the_description_s_key_none_it_does_nothing() -> void:
	var screen := _on_the_moves()
	screen.battle.config.description_action = ""
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"moves")
	assert_array(_world.fake_audio.played).is_empty()


func test_a_move_the_game_does_not_know_has_no_description() -> void:
	var screen := _on_the_moves()
	screen._choosing.moves[0].move = &"unknown"
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"moves")
	assert_array(_world.fake_audio.played).is_equal(["play buzzer"])


func test_the_description_s_key_is_its_own_even_one_the_moves_read() -> void:
	var screen := _on_the_moves()
	screen.battle.config.description_action = "ui_cancel"
	_world.press("ui_cancel")
	assert_str(screen.phase).is_equal(&"description")
	assert_array(_world.fake_audio.played).is_equal(["play confirm"])


func test_a_description_key_the_input_map_lacks_does_nothing_quietly() -> void:
	var screen := _on_the_moves()
	screen.battle.config.description_action = "wg_no_such_action"
	assert_error(func() -> void: _world.press("ui_focus_next")).is_success()
	assert_str(screen.phase).is_equal(&"moves")


func test_a_status_tints_the_pokemon_s_picture_going_and_coming_back() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.start()
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var foe := battle.active(1, 0)
	screen._shown[1] = foe
	var sprite := screen._picture(1)
	sprite.visible = true
	sprite.modulate = Color(1, 1, 1, 0.5)
	foe.status = &"burn"
	screen.clock = 0.0
	screen.advance(0.0)
	assert_that(sprite.modulate).is_equal(Color(1, 1, 1, 0.5))
	# Hidden, it is not tinted.
	screen.clock = 2.0
	sprite.visible = false
	screen.advance(0.0)
	assert_that(sprite.modulate).is_equal(Color(1, 1, 1, 0.5))
	# At its strongest halfway through the loop, the picture's alpha kept.
	sprite.visible = true
	screen.advance(0.0)
	var burnt := screen.tints[&"burn"]
	burnt.a = 0.5
	assert_bool(sprite.modulate.is_equal_approx(burnt)).is_true()
	foe.status = &""
	screen.advance(0.0)
	assert_that(sprite.modulate).is_equal(Color(1, 1, 1, 0.5))
	assert_object(sprite.material).is_null()


func test_the_victory_music_waits_for_the_player_s_pokemon_fainting_after_the_last_foe() -> void:
	# Double-Edge knocks the foe out, its recoil the player's Pokémon; the
	# player still has another: won.
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"double_edge"], 50), _world.make(&"aquamon", [&"tackle"], 50)],
		[_world.make(&"flamon", [&"tackle"], 5)]
	)
	battle.sides[0][0].hp = 1
	battle.sides[1][0].hp = 1
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(battle)).is_equal("won")
	var played := _world.fake_audio.played
	assert_int(played.count("play faint")).is_equal(2)
	assert_int(played.count("play wild_victory")).is_equal(1)
	# The turn all played first: the second faint, the recoil's.
	assert_int(played.find("play wild_victory")).is_greater(played.rfind("play faint"))
