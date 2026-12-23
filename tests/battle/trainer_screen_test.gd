extends GdUnitTestSuite

# A trainer's battle started and played on the battle screen (feature 33,
# steps 7a to 7c): `Wildgrass.battles.start_trainer`, what it refuses, its
# words heard, the money won and lost, a battle that may be lost; its
# picture in, out and back, its musics, the party balls.

const World := preload("res://tests/support/battle_screen_world.gd")
const ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Joey, its party one Flamon of `level`, registered.
func _joey(level: int, money := 10) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = &"joey"
	trainer.title = "Youngster"
	trainer.name = "Joey"
	trainer.money = money
	trainer.won_text = "My Flamon!"
	trainer.lost_text = "Too easy!"
	trainer.party.assign([{"species": &"flamon", "level": level, "moves": [&"tackle"]}])
	_world.battles.trainers.register(trainer)
	return trainer


## Starts Joey's battle, `options` given, and plays it to its end.
func _start(options := {}) -> StringName:
	return await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(&"joey", options)
	)


func test_won_its_words_heard_and_its_money_in_the_bag() -> void:
	_joey(5, 10)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.bag.add_money(1000)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	# The challenge is said as the screen opens, before the world listens:
	# trainer_battle_test.gd has it.
	assert_array(_world.heard).contains(
		[
			"Youngster Joey sent out Flamon!",
			"You defeated Youngster Joey!",
			"My Flamon!",
			"Red received $50 for winning!"
		]
	)
	assert_int(_world.bag.money).is_equal(1050)


func test_its_trainer_uses_an_item_of_a_copy_of_its_bag_each_battle() -> void:
	var joey := _joey(5, 10)
	joey.ai = 4
	joey.bag[&"x_attack"] = 1
	var item := WgItem.new()
	item.id = &"x_attack"
	item.kind = &"stat_boost"
	item.name = "X Attack"
	item.battle_usable = true
	item.data = {"stat": &"attack", "count": 2}
	_world.items.register(item)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	assert_array(_world.heard).contains(["Joey used X Attack."])
	assert_dict(joey.bag).is_equal({&"x_attack": 1})


func test_the_money_won_stops_at_the_bag_s_most() -> void:
	_joey(5, 10)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var most := _world.bag.config().max_money
	_world.bag.add_money(most - 20)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	assert_int(_world.bag.money).is_equal(most)


func test_lost_its_text_then_the_player_gives_money_to_the_winner_and_blacks_out() -> void:
	_joey(100)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.bag.add_money(1000)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("lost")
	assert_array(_world.heard.slice(-4)).is_equal(
		[
			"Too easy!",
			"Red has no more Pokémon that can fight!",
			"Red gave $40 to the winner...",
			"Red blacked out!"
		]
	)
	assert_int(_world.bag.money).is_equal(960)


func test_lost_when_it_may_be_its_text_alone_nothing_taken() -> void:
	_joey(100)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.bag.add_money(1000)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start({"can_lose": true})).is_equal("lost")
	assert_str(_world.heard.back()).is_equal("Too easy!")
	assert_int(_world.bag.money).is_equal(1000)
	assert_int(_world.party.at(0).hp).is_equal(0)


func test_no_battle_against_an_unknown_trainer_one_with_no_pokemon_nor_with_no_able_party() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	assert_str(await _world.battles.start_trainer(&"nobody")).is_empty()
	var joey := _joey(5)
	joey.party.assign([{"species": &"nobodymon", "level": 5}])
	assert_str(await _world.battles.start_trainer(&"joey")).is_empty()
	_joey(5)
	_world.party.at(0).hp = 0
	assert_str(await _world.battles.start_trainer(&"joey")).is_empty()
	assert_object(_world.battle_screen()).is_null()
	assert_array(_world.fake_audio.played).is_empty()


## The trainer's picture as the screen opens (`[shown, black]`), then as
## each line is said (`[line, shown, at its place]`), a critical hit's
## line left out (the battle's draws are not the test's).
func _watch_picture() -> Array:
	var seen := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		var sprite := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
		var vs := screen.get_node(screen.vs) as Control
		var seen_now := func() -> bool: return sprite.visible and sprite.modulate.a > 0.0
		# As the screen opens: the VS, its big artwork unseen.
		seen.append([seen_now.call(), vs.visible])
		screen.said.connect(
			func(text: String) -> void:
				if text != "A critical hit!":
					seen.append([text, seen_now.call(), sprite.position])
		)
	return seen


func test_its_picture_comes_says_its_challenge_leaves_and_comes_back_once_beaten() -> void:
	var joey := _joey(5, 10)
	joey.picture = _world.picture
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var seen := _watch_picture()
	assert_str(await _start()).is_equal("won")
	(
		assert_array(seen)
		. is_equal(
			[
				# Unseen over the VS as the screen comes from black; in the
				# middle of the band for its challenge; leaving as it sends
				# its first out; back on the box, the VS gone.
				[false, true],
				["You are challenged by Youngster Joey!", true, Vector2(160, 119)],
				["Youngster Joey sent out Flamon!", true, Vector2(160, 119)],
				["Go! Plainmon!", false, Vector2(480, 188)],
				["Plainmon used Tackle!", false, Vector2(480, 188)],
				["The opposing Flamon fainted!", false, Vector2(480, 188)],
				["You defeated Youngster Joey!", true, Vector2(160, 188)],
				["My Flamon!", true, Vector2(160, 188)],
				["Red received $50 for winning!", true, Vector2(160, 188)]
			]
		)
	)
	# Its Pokémon came out of a ball, not sliding in as a wild one.
	assert_int(_world.fake_audio.played.count("play ball_open")).is_equal(2)


func test_lost_its_picture_comes_back_before_its_text() -> void:
	var joey := _joey(100)
	joey.picture = _world.picture
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var seen := _watch_picture()
	assert_str(await _start({"can_lose": true})).is_equal("lost")
	assert_array(seen.back()).is_equal(["Too easy!", true, Vector2(160, 188)])
	assert_bool(seen[-2][1]).is_false()


func test_a_trainer_with_no_picture_shows_none() -> void:
	_joey(5, 10)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var seen := _watch_picture()
	assert_str(await _start()).is_equal("won")
	assert_array(seen[0]).is_equal([false, true])
	for row: Array in seen.slice(1):
		assert_bool(row[1]).override_failure_message(str(row)).is_false()
	assert_int(seen.size()).is_greater(4)


func test_its_battle_plays_the_trainer_battle_music_then_the_trainer_victory_one() -> void:
	# Two musics of the `audio` config.
	for role: String in ["trainer_battle", "trainer_victory"]:
		assert_str(_world.audio.config().sounds[role]["kind"]).is_equal("music")
	_joey(5, 10).picture = _world.picture
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	assert_array(_world.fake_audio.played).is_equal(
		[
			"play battle_start",
			"memorize",
			"play trainer_battle",
			"play ball_open",
			"cry flamon",
			"play send_out",
			"play ball_open",
			"cry plainmon",
			"play confirm",
			"play confirm",
			"play move_effective",
			"play faint",
			"cry flamon",
			"play trainer_victory",
			"restore"
		]
	)


func test_its_musics_the_battle_s_own_else_the_trainer_s() -> void:
	var joey := _joey(5, 10)
	joey.music = &"joey_battle"
	joey.won_music = &"joey_beaten"
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start({"music": &"duel"})).is_equal("won")
	var played := _world.fake_audio.played
	assert_array(played).contains(["music duel 1.0", "music joey_beaten 1.0"])
	assert_array(played).not_contains(["music joey_battle 1.0", "play trainer_battle"])
	assert_array(played).not_contains(["play trainer_victory", "play wild_victory"])
	# Over the one an event chose, which comes over the `trainer_victory` role.
	played.clear()
	_world.fake_audio.battle_won_music = {"name": &"chosen", "volume": 0.8, "pitch": 1.0}
	for own: StringName in [&"joey_beaten", &""]:
		joey.won_music = own
		_world.inputs.assign(["ui_accept", "ui_accept"])
		_world.party.at(0).hp = _world.party.at(0).max_hp()
		assert_str(await _start({"music": &"duel"})).is_equal("won")
	assert_int(played.count("music joey_beaten 1.0")).is_equal(1)
	assert_int(played.count("music chosen 0.8")).is_equal(1)
	assert_array(played).not_contains(["play trainer_victory"])
	joey.won_music = &"joey_beaten"
	_world.fake_audio.battle_won_music = {}
	# With none given, the trainer's.
	played.clear()
	_world.inputs.assign(["ui_accept", "ui_accept"])
	_world.party.at(0).hp = _world.party.at(0).max_hp()
	assert_str(await _start()).is_equal("won")
	assert_array(played).contains(["music joey_battle 1.0"])
	assert_array(played).not_contains(["music duel 1.0", "play trainer_battle"])


func test_lost_its_lost_music_plays_as_the_last_pokemon_faints_none_the_battle_s_goes_on() -> void:
	var joey := _joey(100)
	joey.lost_music = &"joey_won"
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start({"can_lose": true})).is_equal("lost")
	var played := _world.fake_audio.played
	var faint := played.find("play faint")
	assert_int(faint).is_greater(0)
	assert_array(played.slice(faint)).is_equal(
		["play faint", "cry plainmon", "music joey_won 1.0", "play recall", "restore"]
	)
	# None: no music after the faint.
	joey.lost_music = &""
	played.clear()
	_world.party.at(0).hp = _world.party.at(0).max_hp()
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start({"can_lose": true})).is_equal("lost")
	faint = played.find("play faint")
	assert_array(played.slice(faint)).is_equal(
		["play faint", "cry plainmon", "play recall", "restore"]
	)


func test_the_party_balls_show_while_the_player_chooses_in_a_trainer_s_battle_only() -> void:
	_joey(5, 10)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var shown := {}
	_world.opened = func(screen: WgBattleScreen) -> void:
		# The player chooses (no time goes by); the rest of the time.
		var seen := func(choosing: bool) -> void:
			var balls := screen.get_node_or_null(^"PartyBalls") as Control
			shown[str([choosing, balls != null and balls.visible])] = true
		screen.picked.connect(func(_index: int) -> void: seen.call(true))
		screen.ticked.connect(func(_seconds: float) -> void: seen.call(false))
	assert_str(await _start()).is_equal("won")
	assert_bool(shown.has(str([true, true]))).is_true()
	assert_bool(shown.has(str([true, false]))).is_false()
	assert_bool(shown.has(str([false, true]))).is_false()
	# A wild battle: none.
	shown.clear()
	_world.party.at(0).hp = _world.party.at(0).max_hp()
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))).is_equal(
		"won"
	)
	assert_dict(shown).is_equal({str([true, false]): true, str([false, false]): true})


func test_each_party_ball_shows_none_fainted_a_status_or_fine() -> void:
	var battle := _world.battle(
		[
			_world.make(&"plainmon"),
			_world.make(&"plainmon"),
			_world.make(&"plainmon"),
			_world.make(&"plainmon")
		],
		[_world.make(&"flamon")]
	)
	battle.sides[0][1].status = &"poison"
	battle.sides[0][2].hp = 0
	battle.sides[0][3].pokemon.steps_left = 100
	assert_array(ScreenTrainer.ball_states(battle, 0)).is_equal(
		[&"fine", &"status", &"fainted", &"none", &"none", &"none"]
	)
	assert_array(ScreenTrainer.ball_states(battle, 1)).is_equal(
		[&"fine", &"none", &"none", &"none", &"none", &"none"]
	)
	# Six at most.
	var seven: Array[WgPokemon] = []
	for _at in 7:
		seven.append(_world.make(&"plainmon"))
	battle = _world.battle(seven, [_world.make(&"flamon")])
	assert_int(ScreenTrainer.ball_states(battle, 0).size()).is_equal(6)


func test_its_lost_music_plays_once_as_the_player_s_last_pokemon_faints_after_the_foe_s() -> void:
	var joey := _joey(5)
	joey.lost_music = &"joey_won"
	# Double-Edge knocks the foe out, its recoil the player's Pokémon.
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"double_edge"], 50)],
		[_world.make(&"flamon", [&"tackle"], 5)],
		1,
		&"trainer"
	)
	battle.setup.trainers.assign([joey])
	battle.setup.can_lose = true
	battle.sides[0][0].hp = 1
	battle.sides[1][0].hp = 1
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(battle)).is_equal("lost")
	var played := _world.fake_audio.played
	assert_int(played.count("play faint")).is_equal(2)
	assert_int(played.count("music joey_won 1.0")).is_equal(1)
	assert_int(played.find("music joey_won 1.0")).is_greater(played.rfind("play faint"))


## How many times "Switch?" was asked.
func _asked() -> int:
	return (
		_world.boxed.filter(func(text: String) -> bool: return text.begins_with("Youngster")).size()
	)


## Joey with two Flamon of level 5; the player with Plainmon and Aquamon.
func _two_on_two() -> void:
	_joey(5).party.append({"species": &"flamon", "level": 5, "moves": [&"tackle"]})
	_world.add_party(
		[_world.make(&"plainmon", [&"tackle"], 100), _world.make(&"aquamon", [&"tackle"], 100)]
	)


func test_its_first_pokemon_down_the_player_is_asked_to_switch_yes_then_the_party() -> void:
	_two_on_two()
	# FIGHT, Tackle; "Switch?", on two pages: on, yes; the party: the
	# second, Switch; FIGHT, Tackle.
	_world.inputs.assign(
		[
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_right",
			"ui_accept",
			"ui_accept",
			"ui_accept",
			"ui_accept"
		]
	)
	assert_str(await _start()).is_equal("won")
	assert_int(_asked()).is_equal(1)
	assert_str(" ".join(_world.boxed.slice(0, 2))).is_equal(
		"Youngster Joey is about to send in Flamon. Will you switch your Pokémon?"
	)
	var come_back := _world.heard.find_custom(
		func(text: String) -> bool: return text.contains("Plainmon") and text.ends_with("back!")
	)
	assert_int(come_back).is_greater(0)
	assert_str(_world.heard[come_back + 1]).ends_with("Aquamon!")
	assert_int(_world.heard.rfind("Youngster Joey sent out Flamon!")).is_greater(come_back)
	assert_array(_world.heard).contains(["Aquamon used Tackle!"])


func test_no_or_the_party_cancelled_its_pokemon_comes_the_player_s_stays() -> void:
	for answer: Array in [["ui_accept", "ui_cancel"], ["ui_accept", "ui_accept", "ui_cancel"]]:
		_world.heard.clear()
		_world.boxed.clear()
		while not _world.party.is_empty():
			_world.party.remove(0)
		_two_on_two()
		_world.inputs.assign(["ui_accept", "ui_accept"] + answer + ["ui_accept", "ui_accept"])
		assert_str(await _start()).override_failure_message(str(answer)).is_equal("won")
		assert_int(_asked()).is_equal(1)
		var back := func(text: String) -> bool: return text.ends_with("back!")
		assert_bool(_world.heard.any(back)).is_false()
		assert_int(_world.heard.count("Plainmon used Tackle!")).is_equal(2)


func test_the_battle_style_set_asks_nothing() -> void:
	_two_on_two()
	_world.battles.offers_switch = false
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	assert_array(_world.boxed).is_empty()
	assert_int(_world.heard.count("Plainmon used Tackle!")).is_equal(2)


func test_a_screen_freed_on_the_party_offered_lets_its_battle_go() -> void:
	_two_on_two()
	# FIGHT, Tackle; "Switch?", on two pages: on, yes; the party stays open.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	_world.stop_on = WgPartyScreen
	await _start()
	assert_object(_world.screens.top()).is_instanceof(WgPartyScreen)
	var battle := _world.battle_screen().battle
	assert_object(battle.offered).is_not_null()
	var kept: WeakRef = weakref(battle)
	battle = null
	var heard := _world.fake_audio.played.duplicate()
	var said := _world.heard.duplicate()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_world.root.free()
	assert_array(_world.fake_audio.played).is_equal(heard)
	assert_array(_world.heard).is_equal(said)
	assert_float(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)).is_equal(orphans)
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)
	assert_object(kept.get_ref()).is_null()


func test_a_screen_freed_as_a_switch_is_offered_lets_its_battle_go() -> void:
	_two_on_two()
	# FIGHT, Tackle; "Switch?" stays asked.
	_world.inputs.assign(["ui_accept", "ui_accept"])
	_world.stop_on = WgMessageBox
	await _start()
	assert_object(_world.screens.top()).is_instanceof(WgMessageBox)
	var battle := _world.battle_screen().battle
	assert_object(battle.offered).is_not_null()
	var kept: WeakRef = weakref(battle)
	battle = null
	var heard := _world.fake_audio.played.duplicate()
	var said := _world.heard.duplicate()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_world.root.free()
	assert_array(_world.fake_audio.played).is_equal(heard)
	assert_array(_world.heard).is_equal(said)
	assert_float(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)).is_equal(orphans)
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)
	assert_object(kept.get_ref()).is_null()


func test_the_party_balls_are_drawn_again_at_each_choice() -> void:
	var battle := _world.battle([_world.make(&"plainmon")], [_world.make(&"flamon")])
	battle.setup.trainers.append(WgTrainer.new())
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var balls := screen.get_node(^"PartyBalls") as WgBattlePartyBalls
	ScreenTrainer.balls(screen, true)
	await await_idle_frame()
	assert_str(balls.drawn[0][0]).is_equal("fine")
	ScreenTrainer.balls(screen, false)
	battle.sides[0][0].status = &"poison"
	ScreenTrainer.balls(screen, true)
	await await_idle_frame()
	assert_str(balls.drawn[0][0]).is_equal("status")


func test_the_no_ball_flag_sends_its_first_pokemon_without_a_ball_once_and_is_cleared() -> void:
	_joey(5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.battles.config().no_ball_flag = "switch_45"
	_world.story.set_flag(&"switch_45")
	# A wild battle leaves it on: a trainer's first Pokémon only.
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 2)))).is_equal(
		"won"
	)
	assert_bool(_world.story.has(&"switch_45")).is_true()
	var balls := func() -> int: return _world.fake_audio.played.count("play ball_open")
	var thrown: int = balls.call()
	_world.party.heal()
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	assert_bool(_world.story.has(&"switch_45")).is_false()
	# The player's ball opens; the foe's Flamon glides in with none.
	assert_int(balls.call() - thrown).is_equal(1)
	thrown = balls.call()
	_world.party.heal()
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	assert_int(balls.call() - thrown).is_equal(2)
