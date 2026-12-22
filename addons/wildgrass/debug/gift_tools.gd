## The debug tools that give, on the `engine` page: an item in any number,
## money, badges. What they change is the game's, saved with it.
extends RefCounted

const _Debug := preload("res://addons/wildgrass/debug/debug.gd")
const _PickLines := preload("res://addons/wildgrass/debug/pick_lines.gd")

const PAGE := _Debug.ENGINE
## The most of an item asked where the bag has no limit.
const NO_LIMIT := 999
## The amounts the Money page adds.
const AMOUNTS: Array[int] = [1000, 10000, 100000]

var _services_ref: WeakRef
var _s: WgServices:
	get:
		return _services_ref.get_ref() as WgServices


## Adds the tools to `debug`, using `services`.
func _init(debug: _Debug, services: WgServices) -> void:
	_services_ref = weakref(services)
	debug.add_page(
		&"give_items",
		"wg.debug.give_items",
		{"page": PAGE, "lines": pocket_lines, "shown": _has_items}
	)
	debug.add_page(&"money", money_label, {"page": PAGE, "lines": money_lines})
	debug.add_page(
		&"badges", "wg.debug.badges", {"page": PAGE, "lines": badge_lines, "shown": _has_badges}
	)


## A line per pocket the game has items for.
func pocket_lines() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for pocket in _s.bag.config().pockets:
		var id := StringName(str(pocket["id"]))
		if _s.items.ids().any(func(item: StringName) -> bool: return _is_in(item, id)):
			var name := str(pocket.get("name", id))
			found.append({"label": name, "lines": item_lines.bind(id)})
	return found


## A line per item of `pocket`, with how many the bag holds; chosen, that
## number is asked.
func item_lines(pocket: StringName) -> Array[Dictionary]:
	var found := _PickLines.items(
		_s, _ask_count, func(item: WgItem) -> bool: return item.pocket == pocket
	)
	for line in found:
		var held := _s.bag.count(line["pick"])
		line["label"] = _label("wg.debug.value", {"name": line["label"], "value": held})
	return found


## The bag then holds `count` of `id`, no more than it can.
func set_count(id: StringName, count: int) -> void:
	var more := clampi(count, 0, most_of(id)) - _s.bag.count(id)
	if more > 0:
		_s.bag.add(id, more)
	elif more < 0:
		_s.bag.remove(id, -more)


## The most of `id` the bag holds.
func most_of(id: StringName) -> int:
	var item := _s.items.item(id)
	if not item.consumed and not item.stacks:
		return 1
	var limit := _s.bag.config().max_count
	return limit if limit > 0 else NO_LIMIT


func money_label() -> String:
	return _label("wg.debug.money", {"money": _s.bag.money})


## Each amount added, the most, none, then an amount asked; its page stays.
func money_lines() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for amount in AMOUNTS:
		found.append(
			{
				"label": _label("wg.debug.money.add", {"money": amount}),
				"action": func() -> bool: return set_money(_s.bag.money + amount)
			}
		)
	var most := _s.bag.config().max_money
	found.append({"label": "wg.debug.money.most", "action": set_money.bind(most)})
	found.append({"label": "wg.debug.money.none", "action": set_money.bind(0)})
	found.append({"label": "wg.debug.money.other", "action": _ask_money})
	return found


## The player then has `money`, no more than the bag's most.
func set_money(money: int) -> bool:
	_s.bag.add_money(money - _s.bag.money)
	return true


## A line per badge of the `trainer` config, on or off, turned over in
## place.
func badge_lines() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: String in _s.trainer.config().badges:
		var text := "wg.debug.flag_on" if _s.trainer.has_badge(id) else "wg.debug.flag_off"
		found.append({"label": _label(text, {"name": id}), "action": toggle_badge.bind(id)})
	return found


func toggle_badge(id: StringName) -> bool:
	if _s.trainer.has_badge(id):
		_s.trainer.take_badge(id)
	else:
		_s.trainer.give_badge(id)
	return true


func _ask_count(id: StringName) -> bool:
	var asked: Variant = await _s.dialogue.ask_number(
		_label("wg.debug.value_ask", {"name": _label(_s.items.item(id).name)}),
		{"min": 0, "max": most_of(id), "default": _s.bag.count(id)}
	)
	if asked != null:
		set_count(id, int(asked))
	return true


func _ask_money() -> bool:
	var asked: Variant = await _s.dialogue.ask_number(
		money_label(), {"min": 0, "max": _s.bag.config().max_money, "default": _s.bag.money}
	)
	if asked != null:
		set_money(int(asked))
	return true


func _is_in(id: StringName, pocket: StringName) -> bool:
	var item := _s.items.item(id)
	return item != null and item.pocket == pocket


func _has_items() -> bool:
	return not _s.items.ids().is_empty()


func _has_badges() -> bool:
	return not _s.trainer.config().badges.is_empty()


func _label(text: String, values := {}) -> String:
	return _s.texts.label(text, values)
