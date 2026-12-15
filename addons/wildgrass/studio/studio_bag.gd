## The bag as Studio's scripts call it (`$bag`): items put in, taken out or
## counted, nothing said, no jingle. An item is its symbol or Studio's
## number of it. `locked` hides the menu's Bag: the story flag `bag_locked`.
extends RefCounted

## The flag a locked bag sets (feature 10).
const LOCKED_FLAG := WgBagService.LOCKED_FLAG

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
