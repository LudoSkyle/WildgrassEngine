extends GdUnitTestSuite

# The items kept at the PC: moved between the bag and the PC all or nothing,
# their limits, what a new game holds, and the saved game.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _pc: WgPcService
var _bag: WgBagService
var _changes: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_pc = _world.pc
	_bag = _world.bag
	_changes = []
	_pc.changed.connect(
		func(id: StringName, count: int) -> void: _changes.append("%s %d" % [id, count])
	)
	_item(&"potion", &"medicine")
	_item(&"antidote", &"medicine")
	_item(&"poke_ball", &"balls")
	_item(&"tm01", &"tms").consumed = false
	_item(&"bell", &"key_items")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, pocket: StringName) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.pocket = pocket
	_world.items.register(item)
	return item


func _config(values: Dictionary) -> void:
	_world.sandbox.write_json("config/pc.json", values)


func _through_json(state: Variant) -> Dictionary:
	return JSON.parse_string(JSON.stringify(state))


## What the bag and the PC hold of `id`.
func _held(id: StringName) -> Array[int]:
	return [_bag.count(id), _pc.count(id)]


func test_a_deposit_moves_items_from_the_bag_all_or_nothing() -> void:
	_bag.add(&"potion", 5)
	assert_bool(_pc.deposit(&"potion", 3)).is_true()
	assert_array(_held(&"potion")).is_equal([2, 3])
	for refused: int in [3, 0, -1]:
		assert_bool(_pc.deposit(&"potion", refused)).is_false()
	assert_bool(_pc.deposit(&"antidote")).is_false()
	assert_array(_held(&"potion")).is_equal([2, 3])
	assert_bool(_pc.deposit(&"potion", 2)).is_true()
	assert_array(_held(&"potion")).is_equal([0, 5])
	assert_array(_changes).is_equal(["potion 3", "potion 5"])


func test_a_withdrawal_moves_items_to_the_bag_all_or_nothing() -> void:
	_pc.add(&"potion", 120)
	_pc.add(&"antidote", 2)
	_bag.add(&"potion", 90)
	_changes.clear()
	assert_int(_pc.most_withdrawn(&"potion")).is_equal(9)
	assert_bool(_pc.withdraw(&"potion", 10)).is_false()
	assert_array(_held(&"potion")).is_equal([90, 120])
	assert_bool(_pc.withdraw(&"potion", 9)).is_true()
	assert_array(_held(&"potion")).is_equal([99, 111])
	assert_int(_pc.most_withdrawn(&"antidote")).is_equal(2)
	for refused: int in [3, 0, -1]:
		assert_bool(_pc.withdraw(&"antidote", refused)).is_false()
	assert_bool(_pc.withdraw(&"antidote", 2)).is_true()
	assert_array(_held(&"antidote")).is_equal([2, 0])
	assert_array(_pc.stored()).is_equal([&"potion"])
	assert_array(_changes).is_equal(["potion 111", "antidote 0"])


func test_whoever_hears_of_a_move_finds_each_item_in_one_place() -> void:
	var seen: Array[int] = []
	var add_up := func(id: StringName, _count: int) -> void:
		seen.append(_bag.count(id) + _pc.count(id))
	_bag.add(&"potion", 5)
	_bag.changed.connect(add_up)
	_pc.changed.connect(add_up)
	_pc.deposit(&"potion", 3)
	_pc.withdraw(&"potion", 2)
	assert_array(seen).is_equal([5, 5, 5, 5])


func test_a_move_the_bag_refuses_loses_and_doubles_nothing() -> void:
	var refusing := RefusingBag.new(_world.logger, _world.hooks, _world.items, _world.quests)
	var pc := WgPcService.new(_world.logger, _world.config, _world.hooks, _world.items, refusing)
	refusing.add(&"potion", 2)
	pc.add(&"potion", 3)
	refusing.refuses = true
	assert_bool(pc.deposit(&"potion")).is_false()
	assert_bool(pc.withdraw(&"potion")).is_false()
	assert_array([refusing.count(&"potion"), pc.count(&"potion")]).is_equal([2, 3])


func test_items_withdrawn_are_neither_announced_nor_counted_for_quests() -> void:
	var quest := WgQuest.new()
	quest.id = &"heal"
	var objective := WgQuestObjective.new()
	objective.kind = &"obtain_item"
	objective.target = "potion"
	objective.amount = 3
	quest.objectives = [objective]
	_world.quests.register(quest)
	_world.quests.start(&"heal")
	var gifts: Array[StringName] = []
	_bag.given.connect(func(id: StringName, _count: int) -> void: gifts.append(id))
	_bag.add(&"potion", 2)
	_pc.deposit(&"potion", 2)
	assert_bool(_pc.withdraw(&"potion", 2)).is_true()
	assert_bool(_world.quests.is_finished(&"heal")).is_false()
	assert_array(gifts).is_empty()
	_bag.add(&"potion")
	assert_bool(_world.quests.is_finished(&"heal")).is_true()


func test_an_item_registered_keeps_its_key_while_stored() -> void:
	_bag.add(&"potion")
	_bag.register(&"potion", &"left")
	_pc.deposit(&"potion")
	assert_str(String(_bag.on_key(&"left"))).is_equal("potion")
	_pc.withdraw(&"potion")
	assert_str(String(_bag.on_key(&"left"))).is_equal("potion")


func test_a_locked_bag_gives_and_takes_nothing() -> void:
	_bag.add(&"potion", 2)
	_pc.add(&"potion", 3)
	_world.story.set_flag(&"bag_locked")
	assert_array([_pc.most_deposited(&"potion"), _pc.most_withdrawn(&"potion")]).is_equal([0, 0])
	assert_bool(_pc.deposit(&"potion")).is_false()
	assert_bool(_pc.withdraw(&"potion")).is_false()
	_world.story.clear_flag(&"bag_locked")
	assert_array(_held(&"potion")).is_equal([2, 3])


func test_a_key_item_is_neither_stored_nor_tossed_but_one_stored_before_comes_out() -> void:
	_bag.add(&"bell", 2)
	assert_int(_pc.most_deposited(&"bell")).is_equal(0)
	assert_bool(_pc.deposit(&"bell")).is_false()
	assert_bool(_pc.add(&"bell")).is_false()
	# Its pocket reveals since.
	_pc.restore({"items": [["bell", 3]]})
	assert_bool(_pc.can_toss(&"bell")).is_false()
	assert_bool(_pc.toss(&"bell")).is_false()
	assert_bool(_pc.withdraw(&"bell", 3)).is_true()
	assert_array(_held(&"bell")).is_equal([5, 0])


func test_an_item_not_consumed_is_stored_once_and_never_tossed_unless_it_stacks() -> void:
	assert_bool(_pc.add(&"tm01", 2)).is_false()
	assert_bool(_pc.add(&"tm01")).is_true()
	_bag.add(&"tm01")
	assert_bool(_pc.deposit(&"tm01")).is_false()
	assert_bool(_pc.withdraw(&"tm01")).is_false()
	assert_array(_held(&"tm01")).is_equal([1, 1])
	assert_bool(_pc.toss(&"tm01")).is_false()
	_world.items.item(&"tm01").stacks = true
	assert_bool(_pc.deposit(&"tm01")).is_true()
	assert_bool(_pc.toss(&"tm01")).is_false()
	assert_array(_held(&"tm01")).is_equal([0, 2])


func test_items_stored_are_tossed_all_or_nothing() -> void:
	_pc.add(&"potion", 3)
	for refused: int in [4, 0, -1]:
		assert_bool(_pc.toss(&"potion", refused)).is_false()
	assert_bool(_pc.toss(&"nope")).is_false()
	assert_bool(_pc.toss(&"potion", 2)).is_true()
	assert_int(_pc.count(&"potion")).is_equal(1)
	assert_array(_changes).is_equal(["potion 3", "potion 1"])


func test_the_pc_holds_999_of_an_item_and_any_number_of_items_by_default() -> void:
	assert_bool(_pc.config().item_storage).is_false()
	assert_int(_pc.config().max_items).is_equal(0)
	assert_bool(_pc.add(&"potion", 1000)).is_false()
	assert_bool(_pc.add(&"potion", 999)).is_true()
	assert_bool(_pc.add(&"potion")).is_false()
	assert_bool(_pc.add(&"nope")).is_false()


func test_the_config_limits_the_different_items_and_each_one_s_count() -> void:
	_config({"max_items": 2, "max_count": 0})
	assert_bool(_pc.add(&"potion", 5000)).is_true()
	assert_bool(_pc.add(&"antidote")).is_true()
	assert_bool(_pc.add(&"poke_ball")).is_false()
	assert_bool(_pc.add(&"antidote", 4)).is_true()
	_bag.add(&"poke_ball")
	assert_int(_pc.most_deposited(&"poke_ball")).is_equal(0)
	_pc.toss(&"antidote", 5)
	assert_bool(_pc.deposit(&"poke_ball")).is_true()


func test_a_negative_limit_is_logged_and_the_default_kept() -> void:
	_config({"max_items": -1, "max_count": -5})
	assert_array([_pc.config().max_items, _pc.config().max_count]).is_equal([0, 999])
	assert_str("\n".join(_world.logged)).contains("max_items cannot be negative")
	assert_str("\n".join(_world.logged)).contains("max_count cannot be negative")


func test_limits_lowered_since_cut_nothing_and_only_refuse_more() -> void:
	_config({"max_items": 1, "max_count": 10})
	_pc.restore({"items": [["potion", 50], ["antidote", 2]]})
	assert_array(_pc.stored()).is_equal([&"potion", &"antidote"])
	assert_int(_pc.count(&"potion")).is_equal(50)
	assert_int(_pc.room(&"potion")).is_equal(0)
	assert_bool(_pc.add(&"potion")).is_false()
	assert_bool(_pc.add(&"antidote", 8)).is_true()
	assert_bool(_pc.withdraw(&"potion", 45)).is_true()
	assert_int(_pc.room(&"potion")).is_equal(5)


func test_a_pocket_s_items_stored_are_listed_in_the_order_stored() -> void:
	for id: StringName in [&"potion", &"poke_ball", &"antidote"]:
		_pc.add(id)
	_pc.add(&"potion")
	assert_array(_pc.items(&"medicine")).is_equal([&"potion", &"antidote"])
	assert_array(_pc.items(&"balls")).is_equal([&"poke_ball"])
	assert_array(_pc.items(&"berries")).is_empty()


func test_an_item_the_game_no_longer_has_is_kept_unseen_taking_no_place() -> void:
	_config({"max_items": 1})
	_pc.restore({"items": [["gone", 4]]})
	_world.logged.clear()
	assert_array(_pc.stored()).is_empty()
	assert_array(_pc.items(&"medicine")).is_empty()
	assert_bool(_pc.add(&"potion")).is_true()
	for moved: bool in [_pc.add(&"gone"), _pc.withdraw(&"gone"), _pc.toss(&"gone")]:
		assert_bool(moved).is_false()
	assert_array(_pc.state()["items"]).is_equal([["gone", 4], ["potion", 1]])
	assert_array(_world.logged).is_empty()


func test_the_items_stored_go_through_json_a_broken_entry_left_out() -> void:
	_pc.add(&"potion", 3)
	_pc.add(&"antidote", 1)
	var saved := _through_json(_pc.state())
	_pc.reset()
	assert_array(_pc.stored()).is_empty()
	_pc.restore(saved)
	assert_array(_pc.state()["items"]).is_equal([["potion", 3], ["antidote", 1]])
	_pc.restore(
		{
			"items":
			[["potion", 2], ["potion", 9], ["antidote"], "x", ["poke_ball", 0], ["tm01", "a"]]
		}
	)
	assert_array(_pc.state()["items"]).is_equal([["potion", 2]])
	_pc.restore({"items": "none"})
	assert_array(_pc.stored()).is_empty()


func test_an_empty_pc_writes_no_part_and_a_game_without_one_empties_it() -> void:
	_world.save.write(1)
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))
	assert_bool((file["parts"] as Dictionary).has("pc")).is_false()
	_pc.add(&"potion", 3)
	_world.save.write(2)
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_int(_pc.count(&"potion")).is_equal(0)
	assert_bool(await _world.save.load_game(2)).is_true()
	assert_int(_pc.count(&"potion")).is_equal(3)


func test_items_deposited_saved_and_loaded_come_out_with_the_storage_off_too() -> void:
	_bag.add(&"potion", 5)
	_pc.deposit(&"potion", 4)
	assert_bool(_pc.config().item_storage).is_false()
	_world.save.write(1)
	_world.save.new_game(2)
	assert_array(_held(&"potion")).is_equal([0, 0])
	await _world.save.load_game(1)
	assert_array(_held(&"potion")).is_equal([1, 4])
	assert_bool(_pc.withdraw(&"potion", 4)).is_true()
	assert_array(_held(&"potion")).is_equal([5, 0])


func test_a_new_game_s_pc_holds_the_starting_items_a_loaded_one_none() -> void:
	_config({"item_storage": true, "starting_items": {"potion": 2, "tm01": 1}})
	_world.save.write(1)
	_world.save.new_game(2)
	assert_array(_pc.state()["items"]).is_equal([["potion", 2], ["tm01", 1]])
	await _world.save.load_game(1)
	assert_array(_pc.stored()).is_empty()


func test_the_storage_off_a_new_game_s_pc_is_empty() -> void:
	_config({"starting_items": {"potion": 2}})
	_world.save.new_game(1)
	assert_array(_pc.stored()).is_empty()


func test_a_starting_item_that_cannot_be_stored_is_logged_and_left_out() -> void:
	_config(
		{
			"item_storage": true,
			"starting_items":
			{"nope": 1, "bell": 1, "antidote": 1000, "poke_ball": "two", "potion": 1}
		}
	)
	_world.logged.clear()
	_world.save.new_game(1)
	assert_array(_pc.state()["items"]).is_equal([["potion", 1]])
	assert_int(_world.logged.size()).is_equal(4)
	for left: String in ["nope x1", "bell x1", "antidote x1000", "poke_ball xtwo"]:
		assert_str("\n".join(_world.logged)).contains("starting_items: %s left out" % left)


func test_protagonists_share_the_pc_unless_a_game_parts_it() -> void:
	var protagonists := _world.services.protagonists
	_pc.add(&"potion", 3)
	protagonists.switch_to("May")
	assert_int(_pc.count(&"potion")).is_equal(3)
	protagonists.add_part(&"pc", _pc.state, _pc.restore, _pc.reset)
	protagonists.switch_to("Brendan")
	assert_array(_pc.stored()).is_empty()
	protagonists.switch_to("May")
	assert_int(_pc.count(&"potion")).is_equal(3)
	# Brendan's, set aside empty, comes back empty.
	protagonists.switch_to("Brendan")
	assert_array(_pc.stored()).is_empty()


func test_conditions_read_the_pc_and_has_the_bag_alone() -> void:
	_pc.add(&"potion", 2)
	var story := _world.story
	assert_bool(story.check("stored:potion, stored:potion*2, !stored:potion*3")).is_true()
	assert_bool(story.check("!has:potion, !stored:antidote")).is_true()


## A game's bag that refuses every move.
class RefusingBag:
	extends WgBagService
	var refuses := false

	func remove(id: StringName, count := 1) -> bool:
		return not refuses and super.remove(id, count)

	func put(id: StringName, count := 1) -> bool:
		return not refuses and super.put(id, count)
