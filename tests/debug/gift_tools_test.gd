extends GdUnitTestSuite

# The debug tools that give: items in any number, money, badges.

const World := preload("res://tests/support/walking_world.gd")
const _GiftTools := preload("res://addons/wildgrass/debug/gift_tools.gd")

var _world: World
var _gifts: _GiftTools


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_gifts = _world.debug_tools.gifts


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, name: String, pocket: StringName, kept := false) -> void:
	var item := WgItem.new()
	item.id = id
	item.name = name
	item.pocket = pocket
	item.consumed = not kept
	_world.items.register(item)


func _shown(lines: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for line in lines:
		found.append(_world.debug.label_of(line, _world.texts))
	return found


func _run(line: Dictionary) -> Variant:
	return (line["action"] as Callable).call()


## Runs a line that asks a number, without waiting for it.
func _start(line: Dictionary) -> void:
	(line["action"] as Callable).call()


## The number asked, written out; `keys` pressed on it.
func _answer(keys: Array[String]) -> String:
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	var shown := "%s %s" % [box.shown_text(), (box.get_node("Number/Value") as Label).text]
	for key in keys:
		var event := InputEventAction.new()
		event.action = key
		event.pressed = true
		_world.screens.handle_input(event)
	await get_tree().process_frame
	return shown


func _has_line(id: StringName) -> bool:
	return _world.debug.lines(&"engine").any(
		func(line: Dictionary) -> bool: return line["id"] == id
	)


func test_items_are_listed_by_pocket_with_how_many_the_bag_holds() -> void:
	assert_bool(_has_line(&"give_items")).is_false()
	_item(&"repel", "Repel", &"items")
	_item(&"potion", "Potion", &"medicine")
	_item(&"antidote", "Antidote", &"medicine")
	_item(&"bike", "Bike", &"key_items", true)
	assert_bool(_has_line(&"give_items")).is_true()
	_world.bag.add(&"potion", 3)
	assert_array(_shown(_gifts.pocket_lines())).is_equal(["Items", "Medicine", "Key Items"])
	assert_array(_shown(_gifts.item_lines(&"medicine"))).is_equal(["Antidote: 0", "Potion: 3"])


func test_an_item_s_number_is_asked_up_to_the_bag_s_most_and_set() -> void:
	_world.sandbox.write_json("config/bag.json", {"max_count": 40})
	_item(&"potion", "Potion", &"medicine")
	_world.bag.add(&"potion", 3)
	_start(_gifts.item_lines(&"medicine")[0])
	assert_str(await _answer(["ui_right", "ui_accept"])).is_equal("Potion? 3")
	assert_int(_world.bag.count(&"potion")).is_equal(13)
	_start(_gifts.item_lines(&"medicine")[0])
	await _answer(["ui_down", "ui_accept"])
	assert_int(_world.bag.count(&"potion")).is_equal(12)
	_start(_gifts.item_lines(&"medicine")[0])
	await _answer(["ui_down", "ui_cancel"])
	assert_int(_world.bag.count(&"potion")).is_equal(12)
	_gifts.set_count(&"potion", 500)
	assert_int(_world.bag.count(&"potion")).is_equal(40)
	_gifts.set_count(&"potion", 0)
	assert_bool(_world.bag.has(&"potion")).is_false()


func test_an_item_kept_is_given_once_and_a_bag_of_no_limit_asks_up_to_999() -> void:
	_world.sandbox.write_json("config/bag.json", {"max_count": 0})
	_item(&"bike", "Bike", &"key_items", true)
	_item(&"potion", "Potion", &"medicine")
	assert_int(_gifts.most_of(&"bike")).is_equal(1)
	assert_int(_gifts.most_of(&"potion")).is_equal(999)
	_gifts.set_count(&"bike", 5)
	assert_int(_world.bag.count(&"bike")).is_equal(1)
	_world.items.item(&"bike").stacks = true
	assert_int(_gifts.most_of(&"bike")).is_equal(999)


func test_money_is_added_by_amounts_filled_emptied_or_asked() -> void:
	_world.sandbox.write_json("config/bag.json", {"max_money": 50000})
	_world.bag.add_money(500)
	assert_array(_shown(_world.debug.lines(&"engine"))).contains(["Money: $500"])
	var lines := _gifts.money_lines()
	assert_array(_shown(lines)).is_equal(
		["+$1,000", "+$10,000", "+$100,000", "The most", "None", "Another amount"]
	)
	assert_bool(_run(lines[0])).is_true()
	assert_int(_world.bag.money).is_equal(1500)
	_run(lines[1])
	assert_int(_world.bag.money).is_equal(11500)
	_run(lines[4])
	assert_int(_world.bag.money).is_equal(0)
	_run(lines[3])
	assert_int(_world.bag.money).is_equal(50000)
	_start(lines[5])
	assert_str(await _answer(["ui_down", "ui_accept"])).is_equal("Money: $50,000 50000")
	assert_int(_world.bag.money).is_equal(49999)
	_start(lines[5])
	await _answer(["ui_down", "ui_cancel"])
	assert_int(_world.bag.money).is_equal(49999)


func test_a_badge_is_given_or_taken_in_place() -> void:
	_world.sandbox.write_json("config/trainer.json", {"badges": ["stone", "wave"]})
	_world.trainer.give_badge(&"wave")
	assert_array(_shown(_gifts.badge_lines())).is_equal(["stone: off", "wave: on"])
	assert_bool(_run(_gifts.badge_lines()[0])).is_true()
	assert_bool(_run(_gifts.badge_lines()[1])).is_true()
	assert_array(_shown(_gifts.badge_lines())).is_equal(["stone: on", "wave: off"])


func test_a_game_of_no_badge_has_no_badges_page() -> void:
	assert_bool(_has_line(&"badges")).is_true()
	_world.trainer.config().badges = []
	assert_bool(_has_line(&"badges")).is_false()
