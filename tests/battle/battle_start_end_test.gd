extends GdUnitTestSuite

# The battles around the battle screen (feature 33): a battle started (the
# music an event chose, a step in the grass, the no-escape flag) and ended
# (a foe defeated and beaten, the evolutions after, a defeat's words, its
# money and its return point, a battle that may be lost), and the
# experience rules. The screen itself: battle_screen_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const CatchTest := preload("res://tests/battle/catch_test.gd")
const EventRun := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	# The handler keeps the battles it was given: let them go.
	_world.hooks.remove(&"blacked_out", &"test")
	_world.root.free()
	_world.cleanup()


## What the `blacked_out` hook is given, each time: [the battle, the map
## shown then].
func _blacked_out() -> Array:
	var blacked := []
	_world.hooks.add(
		&"blacked_out",
		&"test",
		func(battle: WgBattle) -> void: blacked.append([battle, _world.maps.current_id])
	)
	return blacked


func test_a_foe_knocked_out_counts_as_seen_defeated_and_beaten() -> void:
	var quests := CatchTest.FakeQuests.new(_world.logger, _world.hooks, _world.paths)
	_world.battles.quests = quests
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(quests.recorded).is_equal(["see_pokemon flamon", "beat_pokemon flamon"])
	assert_int(_world.pokedex.defeated(&"flamon")).is_equal(1)


func test_the_music_an_event_chose_once_won_plays_instead() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.fake_audio.battle_won_music = {"name": &"won", "volume": 0.8, "pitch": 1.0}
	_world.inputs.assign(["ui_accept", "ui_accept"])
	await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_world.fake_audio.played).contains(["play wild_battle", "music won 0.8"])
	assert_array(_world.fake_audio.played).not_contains(["play wild_victory"])


func test_the_music_an_event_chose_plays_instead() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.fake_audio.battle_music = {"name": &"gym", "volume": 0.8, "pitch": 1.0}
	_world.inputs.assign(["ui_accept", "ui_accept"])
	await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_world.fake_audio.played.slice(0, 3)).is_equal(
		["play battle_start", "memorize", "music gym 0.8"]
	)


func test_lost_its_words_then_the_party_healed_where_it_stands() -> void:
	var blacked := _blacked_out()
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 100))
	assert_str(await _world.play(battle)).is_equal("lost")
	# The `blacked_out` hook, once, with the battle.
	assert_array(blacked).is_equal([[battle, &""]])
	assert_array(_world.heard.slice(-3)).is_equal(
		[
			"Red has no more Pokémon that can fight!",
			"Red panicked and dropped $0...",
			"Red blacked out!"
		]
	)
	assert_int(_world.party.at(0).hp).is_equal(_world.party.at(0).max_hp())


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
		_world.add_party([own])
		_world.inputs.assign(case[1])
		var battle := _world.wild(_world.make(&"flamon", [&"tackle"], case[2]))
		battle.sides[1][0].hp = 1
		if case[0] != "not leveled":
			battle.leveled.append(own)
		assert_str(await _world.play(battle)).is_equal(
			case[0] if case[0] != "not leveled" else "fled"
		)
		assert_str(own.species).override_failure_message(case[0]).is_equal(case[3])


func test_after_a_battle_whose_count_reached_its_number_evolves_and_the_pokerus_spreads() -> void:
	var counting := {"type": &"move_hits", "value": 1, "move": &"tackle"}
	_world.species.find(&"plainmon").forms[0].evolutions.assign(
		[{"species": &"aquamon", "form": 0, "conditions": [counting]}]
	)
	var own := _world.make(&"plainmon", [&"tackle"], 50)
	var infected := _world.make(&"leafmon", [&"tackle"], 50)
	infected.pokerus = 0x12
	_world.add_party([own, infected])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.sides[1][0].hp = 1
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(battle.leveled).is_equal([own])
	assert_str(own.species).is_equal("aquamon")
	assert_bool(WgPokerus.is_infected(own)).is_true()


func test_its_evolutions_come_over_the_battle_screen_which_closes_after_the_last() -> void:
	_world.species.find(&"plainmon").forms[0].evolutions.assign(
		[{"species": &"aquamon", "form": 0, "conditions": [{"type": &"min_level", "value": 6}]}]
	)
	var party := [
		_world.make(&"plainmon", [&"tackle"], 6), _world.make(&"plainmon", [&"tackle"], 6)
	]
	_world.add_party(party)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.sides[1][0].hp = 1
	battle.leveled.append_array(party)
	var shown: Array[WgBattleScreen] = []
	_world.opened = func(screen: WgBattleScreen) -> void: shown.append(screen)
	# Whether the battle screen is still open as each one evolves.
	var open: Array[bool] = []
	var evolving := func() -> void: open.append(not shown[0].is_closed())
	_world.party.changed.connect(evolving)
	assert_str(await _world.play(battle)).is_equal("won")
	_world.party.changed.disconnect(evolving)
	(
		assert_array(party.map(func(pokemon: WgPokemon) -> StringName: return pokemon.species))
		. is_equal([&"aquamon", &"aquamon"])
	)
	assert_array(open).contains_exactly([true, true])
	assert_bool(shown[0].is_closed()).is_true()


func test_the_map_stands_still_from_a_battle_s_start_to_its_evolutions_after() -> void:
	_world.species.find(&"plainmon").forms[0].evolutions.assign(
		[{"species": &"aquamon", "form": 0, "conditions": [{"type": &"min_level", "value": 6}]}]
	)
	var own := _world.make(&"plainmon", [&"tackle"], 6)
	_world.add_party([own])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.sides[1][0].hp = 1
	battle.leveled.append(own)
	# Seen as the battle screen opens, and as the Pokémon evolves after it.
	var seen: Array[bool] = []
	var battles := _world.battles
	_world.opened = func(_screen: WgBattleScreen) -> void: seen.append(battles.playing)
	var evolving := func() -> void: seen.append(battles.playing)
	_world.party.changed.connect(evolving)
	assert_bool(battles.playing).is_false()
	assert_str(await _world.play(battle)).is_equal("won")
	_world.party.changed.disconnect(evolving)
	assert_str(own.species).is_equal("aquamon")
	assert_array(seen).contains_exactly([true, true])
	assert_bool(battles.playing).is_false()
	# The events and the screen are told so by the engine.
	assert_array([_world.events.paused.call(), _world.screen.paused.call()]).is_equal(
		[false, false]
	)
	battles.playing = true
	assert_array([_world.events.paused.call(), _world.screen.paused.call()]).is_equal([true, true])
	battles.playing = false


func test_lost_money_by_the_badges_payout_and_the_highest_level_at_most_what_is_held() -> void:
	var fainted := _world.make(&"aquamon", [&"tackle"], 12)
	fainted.hp = 0
	_world.add_party([fainted, _world.make(&"plainmon", [&"tackle"], 5)])
	var egg := _world.make(&"leafmon", [&"tackle"], 90)
	egg.steps_left = 100
	_world.party.add(egg)
	_world.bag.add_money(1000)
	# No badges: the first payout.
	assert_int(_world.battles.lose_money()).is_equal(8 * 12)
	assert_int(_world.bag.money).is_equal(1000 - 96)
	var trainer := _world.battles.player
	trainer.give_badge(&"badge_1")
	trainer.give_badge(&"badge_2")
	assert_int(_world.battles.lose_money()).is_equal(24 * 12)
	# Past the table: its last.
	trainer.config().badges.assign(range(1, 13).map(func(n: int) -> String: return "b%d" % n))
	for n in range(3, 13):
		trainer.give_badge(StringName("b%d" % n))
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
	var blacked := _blacked_out()
	assert_dict(_world.battles.return_point()).is_equal({"map": &"town", "cell": Vector2i(5, 6)})
	_world.bag.add_money(500)
	# The list that started the battle.
	_world.events.main.setup([WgEventCommand.new()] as Array[WgEventCommand], null)
	assert_bool(_world.events.main.is_running()).is_true()
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 100)))).is_equal(
		"lost"
	)
	assert_array(_world.heard.slice(-3)).is_equal(
		[
			"Red has no more Pokémon that can fight!",
			"Red panicked and dropped $40...",
			"Red blacked out!"
		]
	)
	assert_int(_world.bag.money).is_equal(460)
	assert_str(_world.maps.current_id).is_equal("town")
	# The hook ran on the map the player lost on, before it was sent back.
	assert_int(blacked.size()).is_equal(1)
	assert_str(blacked[0][1]).is_equal("field")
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
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battled := false
	for _step in 3000:
		_world.events.advance(0.1)
		var top := _world.screens.top()
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves"]
			and not _world.inputs.is_empty()
		):
			battled = true
			_world.press(_world.inputs.pop_front())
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


## A list, not the main one (a parallel one, a common event's): a wild
## battle against a level 100 flamon (`can_lose` or not), then switch 8 on;
## the battle played and lost, the list advanced once more.
func _parallel_list_lost(can_lose: bool) -> EventRun:
	await _return_point()
	_world.encounters.start = _world.battles.start_wild
	_world.encounters.pending = {"species": &"flamon", "level": 100, "nature": &"hardy"}
	var battle := WgEventWildBattle.new()
	battle.can_lose = can_lose
	var after := WgEventSetSwitches.new()
	after.first = 8
	after.last = 8
	var parallel := EventRun.new(_world.events)
	parallel.setup([battle, after] as Array[WgEventCommand], null)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battled := false
	for _step in 3000:
		parallel.advance(0.1)
		var top := _world.screens.top()
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves"]
			and not _world.inputs.is_empty()
		):
			battled = true
			_world.press(_world.inputs.pop_front())
		elif top != null and top.has_method(&"advance"):
			top.call(&"advance", 0.1)
		elif battled:
			break
		await get_tree().process_frame
	parallel.advance(0.1)
	assert_bool(battled).is_true()
	return parallel


func test_a_parallel_list_s_battle_lost_ends_that_list_too() -> void:
	var parallel := await _parallel_list_lost(false)
	assert_str(_world.maps.current_id).is_equal("town")
	assert_bool(parallel.is_running()).is_false()
	(
		assert_bool(_world.story.has(&"switch_8"))
		. override_failure_message("the list went on")
		. is_false()
	)
	assert_int(_world.events.sent_back).is_equal(1)


func test_a_list_s_battle_that_may_be_lost_lets_it_go_on() -> void:
	await _parallel_list_lost(true)
	# An event's wild battle plays the battle's start sound, as any battle.
	assert_str(_world.fake_audio.played[0]).is_equal("play battle_start")
	assert_str(_world.maps.current_id).is_equal("field")
	assert_bool(_world.story.has(&"switch_8")).is_true()
	assert_int(_world.events.sent_back).is_equal(0)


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
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 100))
	battle.setup.can_lose = true
	var blacked := _blacked_out()
	assert_str(await _world.play(battle)).is_equal("lost")
	assert_bool(_world.heard.has("Red blacked out!")).is_false()
	assert_array(blacked).is_empty()
	assert_int(_world.party.at(0).hp).is_equal(0)


func test_a_step_in_the_grass_starts_a_wild_battle_with_the_event_s_rules_and_rate() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.battles.seed(1)
	var found := {
		"species": &"flamon",
		"form": 0,
		"level": 5,
		"shiny_rate": 1,
		"gender": WgPokemon.Gender.NONE,
		"nature": &"hardy",
		"can_flee": false,
		"can_lose": true
	}
	_world.inputs.assign(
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
			(top as WgBattleScreen).said.connect(
				func(text: String) -> void: _world.heard.append(text)
			)
			connected = true
			var setup := (top as WgBattleScreen).battle.setup
			var foe: WgBattler = (top as WgBattleScreen).battle.sides[1][0]
			rules = [setup.can_flee, setup.can_lose, foe.pokemon.is_shiny()]
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves"]
			and not _world.inputs.is_empty()
		):
			_world.press(_world.inputs.pop_front())
		elif top != null and top.has_method(&"advance"):
			# Whatever is on top, moved on: a battle, its transition, a message.
			top.call(&"advance", 0.1)
		else:
			break
	assert_str(ended[1]).is_equal("won")
	assert_array(rules).is_equal([false, true, true])
	assert_array(_world.heard).contains(["You can't escape!"])


func test_a_battle_s_result_turns_its_flag_on_and_the_others_off() -> void:
	_world.battles.config().result_flags.assign(
		{
			"won": "switch_37",
			"lost": "switch_36",
			"fled": "switch_35",
			"blown_away": "switch_35",
			"caught": "switch_38"
		}
	)
	for case: Array in [
		["won", ["ui_accept", "ui_accept"], 5, &"switch_37"],
		["fled", ["ui_down", "ui_right", "ui_accept"], 5, &"switch_35"],
		["lost", ["ui_accept", "ui_accept"], 100, &"switch_36"],
	]:
		_world.party.reset()
		_world.add_party([_world.make(&"plainmon", [&"tackle"], 6)])
		for flag: StringName in [&"switch_35", &"switch_36", &"switch_37", &"switch_38"]:
			_world.story.set_flag(flag)
		_world.inputs.assign(case[1])
		var battle := _world.wild(_world.make(&"flamon", [&"tackle"], case[2]))
		battle.sides[1][0].hp = 1
		battle.setup.can_lose = true
		assert_str(await _world.play(battle)).is_equal(case[0])
		(
			assert_array(
				[&"switch_35", &"switch_36", &"switch_37", &"switch_38"].filter(
					func(flag: StringName) -> bool: return _world.story.has(flag)
				)
			)
			. override_failure_message(case[0])
			. is_equal([case[3]])
		)


func test_no_result_flags_leave_the_story_as_it_is() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.story.set_flag(&"switch_37")
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))).is_equal(
		"won"
	)
	assert_bool(_world.story.has(&"switch_37")).is_true()


func test_a_battle_its_screen_never_showed_turns_no_flag_and_ends_nothing() -> void:
	_world.battles.config().result_flags.assign({"won": "switch_37", "lost": "switch_36"})
	_world.screens.register(&"battle", _world.sandbox.root + "missing.tscn")
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.story.set_flag(&"switch_37")
	var ended: Array[StringName] = []
	_world.battles.ended.connect(func(how: StringName) -> void: ended.append(how))
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))).is_empty()
	assert_bool(_world.story.has(&"switch_37")).is_true()
	assert_array(ended).is_empty()


func test_a_wild_battle_against_a_pokemon_ready_fights_that_pokemon_itself() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var ready := _world.make(&"flamon", [&"tackle"], 5)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var result := await _world.run(
		func() -> StringName:
			return await _world.battles.start_wild({"species": &"flamon", "pokemon": ready})
	)
	assert_str(result).is_equal("won")
	assert_int(ready.hp).is_equal(0)


func test_the_no_escape_flag_keeps_the_player_from_running_and_is_cleared() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.battles.config().no_escape_flag = "switch_41"
	_world.story.set_flag(&"switch_41")
	_world.inputs.assign(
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
			(top as WgBattleScreen).said.connect(
				func(text: String) -> void: _world.heard.append(text)
			)
			connected = true
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves"]
			and not _world.inputs.is_empty()
		):
			_world.press(_world.inputs.pop_front())
		elif top != null and top.has_method(&"advance"):
			# Whatever is on top, moved on: a battle, its transition, a message.
			top.call(&"advance", 0.1)
		else:
			break
	assert_array(_world.heard).contains(["You can't escape!"])
	assert_bool(_world.story.has(&"switch_41")).is_false()


func test_a_wild_pokemon_of_form_minus_1_is_of_a_form_drawn_among_its_species() -> void:
	var vivillon := WgSpecies.new()
	vivillon.id = &"vivillon"
	# No form 0: one not drawn would be of none.
	for number: int in [1, 2]:
		var form := WgSpeciesForm.new()
		form.form = number
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 50
		vivillon.forms.append(form)
	_world.species.register(vivillon)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var forms := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		forms.append(screen.battle.sides[1][0].pokemon.form)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var result := await _world.run(
		func() -> StringName:
			return await _world.battles.start_wild({"species": &"vivillon", "form": -1, "level": 2})
	)
	assert_str(result).is_equal("won")
	assert_array(forms).has_size(1)
	assert_array([1, 2]).contains([forms[0]])
