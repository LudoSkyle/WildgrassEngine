extends GdUnitTestSuite

# Studio's words for events' scripts on the quests (feature 22): `quests`,
# by Studio's numbers, the engine's quests underneath.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioQuests := preload("res://addons/wildgrass/studio/studio_quests.gd")

var _world: World
var _given: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_given = []
	var quest := WgQuest.new()
	quest.id = &"quest_2"
	quest.set_meta(StudioQuests.NUMBER, 2)
	quest.objectives = [
		_objective(&"speak_to", [0, "Jules"]),
		_objective(&"beat_npc", [1, "Jules", 2], 2),
		_objective(&"custom", [0], 1, true),
		_objective(&"speak_to", [3, "Malo"], 1, true),
	]
	var earning := WgQuestEarning.new()
	earning.kind = &"money"
	earning.args = [300]
	quest.earnings = [earning]
	_world.quests.register(quest)
	var other := WgQuest.new()
	other.id = &"quest_5"
	other.set_meta(StudioQuests.NUMBER, 5)
	other.objectives = [_objective(&"custom", [0])]
	_world.quests.register(other)
	var given := _given
	_world.quests.add_earning(
		&"money", func(amount: int) -> void: given.append("money %d" % amount)
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


static func _objective(
	kind: StringName, args: Array, amount := 1, hidden := false
) -> WgQuestObjective:
	var objective := WgQuestObjective.new()
	objective.kind = kind
	objective.args = args
	objective.target = str(args[0])
	objective.amount = amount
	objective.hidden = hidden
	return objective


func test_a_quest_is_started_its_objectives_done_by_number_then_its_earnings_got() -> void:
	await _world.run_script("quests.start(2)")
	assert_bool(_world.quests.is_active(&"quest_2")).is_true()
	assert_bool(_world.holds("quests.speak_to_npc(2, 1)", null)).is_false()
	await _world.run_script("quests.speak_to_npc(2, 0)")
	await _world.run_script("quests.beat_npc(2, 1)")
	assert_int(_world.quests.progress(&"quest_2", 1)).is_equal(1)
	await _world.run_script("quests.beat_npc(2, 1)")
	assert_bool(_world.holds("quests.goal_shown(2, 2)", null)).is_false()
	assert_bool(_world.holds("quests.complete_custom_objective(2, 0)", null)).is_false()
	await _world.run_script("quests.show_goal(2, 2)")
	assert_bool(_world.holds("quests.goal_shown(2, 2)", null)).is_true()
	assert_bool(_world.holds("quests.complete_custom_objective(2, 0)", null)).is_true()
	assert_bool(_world.holds("quests.complete_custom_objective(2, 0)", null)).is_false()
	await _world.run_script("quests.show_goal(2, 3)")
	assert_bool(_world.holds("quests.finished(2)", null)).is_false()
	assert_bool(_world.holds("quests.speak_to_npc(2, 3)", null)).is_true()
	var asked := [0]
	_world.quests.checked_up.connect(func() -> void: asked[0] += 1)
	await _world.run_script("quests.check_up_signal()")
	assert_int(asked[0]).is_equal(1)
	assert_bool(_world.holds("quests.finished(2)", null)).is_true()
	assert_bool(_world.holds("quests.earnings_got(2)", null)).is_false()
	assert_bool(_world.holds("quests.get_earnings(2)", null)).is_true()
	assert_bool(_world.holds("quests.earnings_got(2)", null)).is_true()
	assert_bool(_world.holds("quests.get_earnings(2)", null)).is_false()
	assert_array(_given).is_equal(["money 300"])
	assert_bool(_world.holds("quests.start(2)", null)).is_false()


func test_a_quest_fails_and_an_objective_of_another_quest_or_none_is_refused() -> void:
	assert_bool(_world.holds("quests.speak_to_npc(2, 0)", null)).is_false()
	await _world.run_script("quests.show_goal(2, 2)")
	await _world.run_script("quests.start(2)")
	assert_bool(_world.holds("quests.goal_shown(2, 2)", null)).is_false()
	assert_bool(_world.holds("quests.beat_npc(2, 0)", null)).is_false()
	assert_bool(_world.holds("quests.beat_npc(5, 1)", null)).is_false()
	assert_bool(_world.holds("quests.failed(2)", null)).is_false()
	assert_bool(_world.holds("quests.fail_quest(2)", null)).is_true()
	assert_bool(_world.holds("quests.failed(2)", null)).is_true()
	assert_bool(_world.holds("quests.speak_to_npc(2, 0)", null)).is_false()
	assert_bool(_world.holds("quests.fail_quest(2)", null)).is_false()
	await _world.run_script("quests.show_goal(2, 2)")
	assert_bool(_world.quests.is_revealed(&"quest_2", 2)).is_false()
	assert_bool(_world.holds("quests.finished(5)", null)).is_false()


func test_a_number_no_quest_has_is_logged() -> void:
	assert_bool(_world.holds("quests.start(9)", null)).is_false()
	assert_bool(_world.holds("quests.finished(9)", null)).is_false()
	assert_bool(_world.holds("quests.goal_shown(9, 0)", null)).is_false()
	assert_array(_world.logged_lines("numbered")).is_equal(
		["ERROR no quest numbered 9", "ERROR no quest numbered 9", "ERROR no quest numbered 9"]
	)


func test_a_quest_started_is_new_until_seen_by_the_player_new_again_once_restarted() -> void:
	var asked := {
		"quests.is_new(2)": false,
		"quests.seen_by_player(2)": false,
		"quests.is_new(9)": false,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	await _world.run_script("quests.start(2)")
	assert_bool(_world.holds("quests.is_new(2)", null)).is_true()
	assert_bool(_world.holds("quests.seen_by_player(2)", null)).is_true()
	assert_bool(_world.story.has(&"quest_seen_quest_2")).is_true()
	var seen := {"quests.is_new(2)": false, "quests.seen_by_player(2)": false}
	assert_dict(_answers(seen)).is_equal(seen)
	# Failed, then started again: new again.
	await _world.run_script("quests.fail_quest(2)")
	assert_bool(_world.holds("quests.is_new(2)", null)).is_false()
	await _world.run_script("quests.start(2)")
	assert_bool(_world.holds("quests.is_new(2)", null)).is_true()


func _answers(asked: Dictionary) -> Dictionary:
	var found := {}
	for script: String in asked:
		found[script] = _world.holds(script, null)
	return found


func test_an_item_told_by_its_symbol_or_number_counts_for_the_quests_not_in_the_bag() -> void:
	var item := WgItem.new()
	item.id = &"potion"
	item.pocket = &"medicine"
	item.data["number"] = 17
	_world.items.register(item)
	var quest := WgQuest.new()
	quest.id = &"quest_7"
	quest.objectives = [_objective(&"obtain_item", ["potion"], 9)]
	_world.quests.register(quest)
	_world.quests.start(&"quest_7")
	await _world.run_script("quests.add_item(&'potion')")
	assert_int(_world.quests.progress(&"quest_7", 0)).is_equal(1)
	await _world.run_script("quests.add_item(17, 3)")
	assert_int(_world.quests.progress(&"quest_7", 0)).is_equal(4)
	await _world.run_script("quests.add_item(18)")
	assert_int(_world.quests.progress(&"quest_7", 0)).is_equal(4)
	assert_int(_world.bag.count(&"potion")).is_equal(0)
