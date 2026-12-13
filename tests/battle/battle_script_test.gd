extends GdUnitTestSuite

# A battle's own script (feature 33, step 11): its moments, in order, the
# move's blows, none once the battle is over; the lines its trainer says,
# its sounds and waits, as events.

const World := preload("res://tests/support/battle_world.gd")


## Each moment marked by a line of its own, its arguments kept.
class Recorder:
	extends WgBattleScript

	var calls: Array[String] = []
	var blows: Array[Dictionary] = []

	func prepare(battle: WgBattle) -> void:
		_mark(battle, "prepare")

	func before_sending(battle: WgBattle) -> void:
		_mark(battle, "before_sending")

	func on_begin(battle: WgBattle) -> void:
		_mark(battle, "on_begin")

	func after_attack(battle: WgBattle, user: WgBattler, move: WgMove) -> void:
		_mark(battle, "after_attack %s %s" % [user.pokemon.species, move.id])
		blows.append_array(battle.blows)

	func on_turn_end(battle: WgBattle) -> void:
		_mark(battle, "on_turn_end")

	func _mark(battle: WgBattle, what: String) -> void:
		calls.append(what)
		battle.say("script." + what.get_slice(" ", 0))


var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _trainer() -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = &"palbolsky"
	trainer.title = "Arena Master"
	trainer.name = "Palbolsky"
	return trainer


## A trainer's battle of `own` against `foe`, `script` its own; its events
## once started in `started`.
func _battle(own: Array, foe: Array, script: WgBattleScript, started: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"trainer")
	battle.config.critical_rates.assign([0])
	battle.setup.player = "Red"
	battle.setup.trainers.assign([_trainer()])
	battle.setup.trainer_bags.assign([{}])
	battle.setup.battle_script = script
	started.append_array(battle.start())
	return battle


func _turn(battle: WgBattle, choice: WgBattleChoice) -> Array[WgBattleEvent]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	return events


## The script's lines, the challenge, the trainer's picture and the moves
## used, in order.
static func _landmarks(events: Array) -> Array[String]:
	var found: Array[String] = []
	for event: WgBattleEvent in events:
		if event.kind == &"trainer":
			found.append("trainer " + event.what)
		elif event.kind != &"message":
			continue
		elif event.key.begins_with("script."):
			found.append(event.key)
		elif event.key.begins_with("wg.battle.trainer.challenge"):
			found.append("challenge")
		elif event.key.begins_with("wg.battle.trainer.sent_out"):
			found.append("sent_out")
		elif event.key.begins_with("wg.battle.used"):
			found.append("used " + str(event.values["move"]))
	return found


func test_its_hooks_are_called_at_the_battle_s_moments_in_order() -> void:
	var recorder := Recorder.new()
	var events := []
	var own := _world.make(&"sparkmon", [&"tackle"], 51)
	var foe := _world.make(&"plainmon", [&"tackle"], 50)
	var battle := _battle([own], [foe], recorder, events)
	(
		assert_array(_landmarks(events))
		. is_equal(
			[
				"script.prepare",
				"trainer in",
				"challenge",
				"script.before_sending",
				"trainer out",
				"sent_out",
				"script.on_begin",
			]
		)
	)
	var turn := _turn(battle, WgBattleChoice.use(0))
	(
		assert_array(_landmarks(turn))
		. is_equal(
			[
				"used Tackle",
				"script.after_attack",
				"used Tackle",
				"script.after_attack",
				"script.on_turn_end",
			]
		)
	)
	assert_array(recorder.calls.slice(3)).is_equal(
		["after_attack sparkmon tackle", "after_attack plainmon tackle", "on_turn_end"]
	)


func test_after_an_attack_the_move_s_blows_are_kept() -> void:
	var recorder := Recorder.new()
	var own := _world.make(&"flamon", [&"ember"], 55)
	var foe := _world.make(&"leafmon", [&"tackle"], 50, {"ivs": {&"hp": 31}})
	var battle := _battle([own], [foe], recorder, [])
	battle.config.critical_rates.assign([0, 100000])
	_turn(battle, WgBattleChoice.use(0))
	# One blow each attack: the foe's own, not the player's kept.
	assert_int(recorder.blows.size()).is_equal(2)
	var first: Dictionary = recorder.blows[0]
	assert_object(first["target"]).is_same(battle.sides[1][0])
	assert_bool(first["critical"]).is_true()
	assert_float(first["effectiveness"]).is_equal(2.0)


func test_once_the_battle_is_over_the_turn_s_end_is_not_called() -> void:
	var recorder := Recorder.new()
	var own := _world.make(&"plainmon", [&"tackle"], 100)
	var foe := _world.make(&"plainmon", [&"tackle"], 2)
	var battle := _battle([own], [foe], recorder, [])
	_turn(battle, WgBattleChoice.use(0))
	assert_bool(battle.is_over()).is_true()
	assert_array(recorder.calls).contains(["after_attack plainmon tackle"])
	assert_array(recorder.calls).not_contains(["on_turn_end"])


func test_in_a_wild_battle_before_sending_comes_first() -> void:
	var recorder := Recorder.new()
	var battle := _world.battle([_world.make(&"plainmon")], [_world.make(&"plainmon")])
	battle.setup.battle_script = recorder
	var events := battle.start()
	assert_array(World.keys(events).slice(0, 3)).is_equal(
		["script.prepare", "script.before_sending", "wg.wild.appeared"]
	)


func test_a_battle_over_as_it_starts_does_not_begin() -> void:
	var recorder := Recorder.new()
	var own := _world.make(&"plainmon")
	own.hp = 0
	var battle := _battle([own], [_world.make(&"plainmon")], recorder, [])
	assert_bool(battle.is_over()).is_true()
	assert_array(recorder.calls).is_equal(["prepare", "before_sending"])


func test_a_trainer_speaks_its_lines_held_between_its_coming_and_going() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon")], null, [])
	WgBattleScript.speak(battle, ["dialogs.17.212", "dialogs.17.213"], {"player": "Red"})
	var events := battle.events.duplicate()
	assert_array(World.said(events)).is_equal(
		["trainer speak", "dialogs.17.212", "dialogs.17.213", "trainer spoken"]
	)
	assert_str(events[1].what).is_equal("held")
	assert_str(events[2].what).is_equal("held")
	assert_dict(events[1].values).is_equal({"player": "Red"})


func test_its_sounds_and_waits_are_events() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"plainmon")], null, [])
	WgBattleScript.play_ambience(battle, &"crowd", 0.8, 1.0)
	WgBattleScript.wait(battle, 0.5)
	WgBattleScript.fade_ambience(battle, 1.0)
	WgBattleScript.music_pitch(battle, 1.1)
	var events := battle.events
	assert_array(World.said(events)).is_equal(["ambience crowd", "wait ", "ambience ", "music "])
	assert_dict(events[0].values).is_equal({"volume": 0.8, "pitch": 1.0})
	assert_dict(events[1].values).is_equal({"seconds": 0.5})
	assert_dict(events[2].values).is_equal({"seconds": 1.0})
	assert_dict(events[3].values).is_equal({"pitch": 1.1})
