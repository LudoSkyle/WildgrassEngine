## The bag as Studio's scripts call it (`$bag`): items put in, taken out or
## counted, nothing said, no jingle. An item is its symbol or Studio's
## number of it. `locked` hides the menu's Bag: the story flag `bag_locked`.
extends RefCounted

const _StudioItems := preload("res://addons/wildgrass/studio/studio_items.gd")

## The flag a locked bag sets (feature 10).
const LOCKED_FLAG := WgBagService.LOCKED_FLAG
## Studio's favourites pocket, by its symbol.
const FAVORITES := &"favorites"
## Studio's id of no item.
const NONE := &"__undef__"

## True while the menu's Bag is hidden and the bag reads empty
## (`WgBagService.is_locked()`).
var locked: bool:
	get:
		return _story != null and bool(_story.has(LOCKED_FLAG))
	set(value):
		if _story == null:
			return
		if value:
			_story.set_flag(LOCKED_FLAG)
		else:
			_story.clear_flag(LOCKED_FLAG)

## The last item the player used in a battle, its id; empty if none
## (`last_battle_item_db_symbol`).
var last_battle_item_db_symbol: StringName:
	get:
		return _bag.last_battle_item() if _bag != null else &""
	set(value):
		if _bag != null:
			_bag.set_last_battle_item(value)

var _bag: WgBagService
var _items: WgItemsService
var _story: WgStoryService


func _init(bag: WgBagService, items: WgItemsService, story: WgStoryService = null) -> void:
	_bag = bag
	_items = items
	_story = story


## Puts `count` of `id` in the bag, past the bag's limits refused (logged).
func add_item(id: Variant, count := 1) -> void:
	if count < 0:
		remove_item(id, -count)
		return
	var item := item_id(id)
	if _bag != null and not item.is_empty() and not bool(_bag.add(item, count)):
		_bag.log.warn(&"bag", "%s x%d does not fit in the bag" % [item, count])


## Takes `count` of `id` out, as many as there are if fewer (Studio's 999:
## all of them).
func remove_item(id: Variant, count := 999) -> void:
	if count < 0:
		add_item(id, -count)
		return
	var item := item_id(id)
	if _bag != null and not item.is_empty():
		var taken := mini(count, int(_bag.count(item)))
		if taken > 0:
			_bag.remove(item, taken)


## `add_item` (`store_item`).
func store_item(id: Variant, count := 1) -> void:
	add_item(id, count)


## `remove_item` (`drop_item`).
func drop_item(id: Variant, count := 999) -> void:
	remove_item(id, count)


## True if the bag holds nothing, or is locked (`empty?`).
func empty() -> bool:
	return _bag == null or _bag.held().is_empty()


## The items of Studio's pocket `socket` (its number, or `:favorites`), in
## the bag's order; none for a pocket Studio has not (`get_order`).
func get_order(socket: Variant) -> Array[StringName]:
	return _bag.items(_pocket_of(socket)) if _bag != null else []


## Sorts Studio's pocket `socket` by the items' numbers and gives its items
## (`reset_order`, `sort_ids`).
func reset_order(socket: Variant) -> Array[StringName]:
	return _sorted(socket, &"number")


func sort_ids(socket: Variant) -> Array[StringName]:
	return reset_order(socket)


## Sorts Studio's pocket `socket` by the items' names as shown
## (`sort_alpha`); `reverse`, the reference's Z to A, is not the engine's:
## logged, sorted A to Z.
func sort_alpha(socket: Variant, reverse := false) -> Array[StringName]:
	if reverse and _bag != null:
		_bag.log.warn(&"bag", "sort_alpha: Z to A is sorted A to Z")
	return _sorted(socket, &"name")


## The items registered on the four keys, up, left, down and right,
## `:__undef__` where none is (`shortcuts`, `get_shortcuts`).
func shortcuts() -> Array[StringName]:
	var found: Array[StringName] = []
	for key in WgBagService.KEYS:
		var item := _bag.on_key(key) if _bag != null else &""
		found.append(item if not item.is_empty() else NONE)
	return found


func get_shortcuts() -> Array[StringName]:
	return shortcuts()


## The last item the player used in a battle, its id (`last_battle_item`);
## empty if none.
func last_battle_item() -> StringName:
	return last_battle_item_db_symbol


## True if the bag holds `quantity` of `id` at least (`contain_item?`).
func contain_item(id: Variant, quantity := 1) -> bool:
	return item_quantity(id) >= quantity


## The same (`has_item?`).
func has_item(id: Variant, quantity := 1) -> bool:
	return contain_item(id, quantity)


## How many of `id` the bag holds.
func item_quantity(id: Variant) -> int:
	var item := item_id(id)
	return int(_bag.count(item)) if _bag != null and not item.is_empty() else 0


## The id of `id`, a symbol or Studio's number of the item (the first time,
## every item read to find it); empty if no item has that number.
func item_id(id: Variant) -> StringName:
	if not (id is int or id is float):
		return StringName(str(id))
	if _items == null:
		return &""
	if not _items.has_meta(&"studio_numbers"):
		var numbers := {}
		for known: StringName in _items.ids():
			var found: WgItem = _items.item(known)
			if found != null and found.data.has("number"):
				numbers[int(found.data["number"])] = known
		_items.set_meta(&"studio_numbers", numbers)
	return (_items.get_meta(&"studio_numbers") as Dictionary).get(int(id), &"")


func _sorted(socket: Variant, by: StringName) -> Array[StringName]:
	var pocket := _pocket_of(socket)
	if _bag == null or pocket.is_empty():
		return []
	_bag.sort(pocket, by)
	return _bag.items(pocket)


## The engine's pocket of Studio's `socket`; empty if none.
func _pocket_of(socket: Variant) -> StringName:
	if str(socket) == str(FAVORITES):
		socket = 8
	return _StudioItems._pocket(int(socket)) if socket is int or socket is float else &""
