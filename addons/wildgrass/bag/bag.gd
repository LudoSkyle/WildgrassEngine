## What the player carries: items, in the order received, and money.
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Items := preload("res://addons/wildgrass/bag/items.gd")
const _Quests := preload("res://addons/wildgrass/story/quests.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

## The count of an item changed.
signal changed(id: StringName, count: int)
signal money_changed(money: int)
## An item was given to the player: by a message, a ball on a map, a quest.
signal given(id: StringName, count: int)
## A pocket's order changed.
signal sorted(pocket: StringName)

@warning_ignore("shadowed_global_identifier")
var log: _Log
## The items' names as shown, to sort by name; their labels as written
## without it.
var texts: _Texts
var money: int:
	get:
		return _money

var _hooks: _Hooks
var _items: _Items
var _quests: _Quests
var _counts: Dictionary[StringName, int] = {}
## Every item held, in the order received.
var _order: Array[StringName] = []
var _money := 0
## Where the bag screen was left in each mode: mode -> `{pocket, line}`.
var _places: Dictionary[StringName, Dictionary] = {}
var _dialogue: _Dialogue
var _screens: _ScreenRegistry
var _reveal: WgScreen


func _init(logger: _Log, hook_registry: _Hooks, items_service: _Items, quests: _Quests) -> void:
	log = logger
	_hooks = hook_registry
	_items = items_service
	_quests = quests
	_hooks.add(&"story_term", &"wildgrass_bag", _read_term)
	quests.add_earning(&"money", _give_money, _can_give_money)
	quests.add_earning(&"item", _give_item, _can_give_item)


## Adds the message tags `[give=id]`, `[give=id*n]`, which narrates, and
## `[take=id]`, `[take=id*n]`.
func add_tags(dialogue: _Dialogue, screens: _ScreenRegistry) -> void:
	_dialogue = dialogue
	_screens = screens
	# Methods, not lambdas: a lambda would keep this service alive.
	dialogue.add_tag(&"give", _give_tag, true)
	dialogue.add_tag(&"take", _take_tag)
	dialogue.message_finished.connect(_close_reveal)
	dialogue.closed.connect(_close_reveal)


## True if `count` of `id` would fit: a known item, not past `maxCount`, nor
## past 1 for an item not consumed that does not stack.
func can_add(id: StringName, count := 1) -> bool:
	var found := _items.item(id)
	if found == null or count <= 0:
		return false
	var after: int = _counts.get(id, 0) + count
	if not found.consumed and not found.stacks:
		return after <= 1
	var limit := _items.bag_config().max_count
	return limit == 0 or after <= limit


## Adds `count` of `id`, all or nothing; false if it would not fit.
func add(id: StringName, count := 1) -> bool:
	if not can_add(id, count):
		return false
	if not _counts.has(id):
		_order.append(id)
	_counts[id] = _counts.get(id, 0) + count
	changed.emit(id, _counts[id])
	_quests.record(&"obtain_item", id, count)
	return true


## Adds as a gift (`given`), logging a refusal.
func give(id: StringName, count := 1) -> bool:
	if not add(id, count):
		log.warn(&"bag", "%s x%d does not fit in the bag" % [id, count])
		return false
	given.emit(id, count)
	return true


## Removes `count` of `id`; false, removing nothing, if there are fewer.
func remove(id: StringName, count := 1) -> bool:
	if count <= 0 or self.count(id) < count:
		return false
	_counts[id] -= count
	if _counts[id] == 0:
		_counts.erase(id)
		_order.erase(id)
	changed.emit(id, self.count(id))
	return true


## The bag's config: pockets, limits.
func config() -> WgBagConfig:
	return _items.bag_config()


## The item of that id, as `Wildgrass.items.item()`.
func item(id: StringName) -> WgItem:
	return _items.item(id)


func count(id: StringName) -> int:
	return _counts.get(id, 0)


func has(id: StringName, at_least := 1) -> bool:
	return count(id) >= at_least


## The items held in a pocket, in the order received or sorted.
func items(pocket: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for id in _order:
		var item := _items.item(id)
		if item != null and item.pocket == pocket:
			found.append(id)
	return found


## Sorts a pocket, kept in the bag's order and saved: `number`, by the
## items' positions (the data's order); `name`, by their names as shown
## (`texts`), accents and case aside, the numbers in them counted ("TM2"
## before "TM10"), then by position. Ties keep the order they had.
func sort(pocket: StringName, by: StringName = &"number") -> void:
	if by != &"number" and by != &"name":
		log.warn(&"bag", "cannot sort by '%s': by number or by name" % by)
		return
	var ordered := items(pocket)
	var before := ordered.duplicate()
	var names := {}
	if by == &"name":
		var server := TextServerManager.get_primary_interface()
		for id in ordered:
			var shown := texts.label(_items.item(id).name) if texts != null else _items.item(id).name
			names[id] = server.strip_diacritics(shown)
	ordered.sort_custom(func(a: StringName, b: StringName) -> bool:
		if by == &"name" and names[a].naturalnocasecmp_to(names[b]) != 0:
			return names[a].naturalnocasecmp_to(names[b]) < 0
		var left := _items.item(a).position
		var right := _items.item(b).position
		return left < right or (left == right and before.find(a) < before.find(b)))
	var slots: Array[int] = []
	for index in _order.size():
		if _order[index] in ordered:
			slots.append(index)
	for index in slots.size():
		_order[slots[index]] = ordered[index]
	sorted.emit(pocket)


## True if `id` is held, usable outside battle, and has a use.
func can_use(id: StringName) -> bool:
	var found := _items.item(id)
	return found != null and has(id) and found.usable and _items.use_of(found).is_valid()


## Uses an item: what `Wildgrass.items.add_use()` says, awaited; a consumed
## item used up is removed. False if not used.
func use(id: StringName) -> bool:
	if not can_use(id):
		return false
	var found := _items.item(id)
	var result: Variant = await _items.use_of(found).call(id)
	if result is bool and not result:
		return false
	if found.consumed:
		remove(id)
	return true


func add_money(amount: int) -> void:
	_set_money(_money + amount)


## Spends `amount`; false, spending nothing, if there is not enough.
func spend(amount: int) -> bool:
	if amount < 0 or amount > _money:
		return false
	_set_money(_money - amount)
	return true


## Where the bag screen was left in `mode`: `{pocket, line}`, the pocket
## shown and the cursor's line in it; empty if never left in that mode.
func place(mode: StringName) -> Dictionary:
	return _places.get(mode, {}).duplicate()


## Keeps where the bag screen is left in `mode`, saved with the game.
func set_place(mode: StringName, pocket: StringName, line: int) -> void:
	_places[mode] = {"pocket": pocket, "line": maxi(line, 0)}


## Everything, as a dictionary JSON can hold.
func state() -> Dictionary:
	var held := []
	for id in _order:
		held.append([str(id), _counts[id]])
	var places := {}
	for mode in _places:
		places[str(mode)] = {"pocket": str(_places[mode]["pocket"]), "line": _places[mode]["line"]}
	return {"items": held, "money": _money, "places": places}


func restore(saved: Dictionary) -> void:
	reset()
	for entry: Variant in saved.get("items", []):
		if entry is Array and entry.size() == 2:
			var id := StringName(str(entry[0]))
			_order.append(id)
			_counts[id] = int(entry[1])
	_money = int(saved.get("money", 0))
	var places: Variant = saved.get("places", {})
	if places is Dictionary:
		for mode: Variant in places:
			var kept: Variant = places[mode]
			if kept is Dictionary and kept.has("pocket"):
				set_place(StringName(str(mode)), StringName(str(kept["pocket"])), int(kept.get("line", 0)))


func reset() -> void:
	_counts.clear()
	_order.clear()
	_money = 0
	_places.clear()


func _give_tag(value: String) -> void:
	var parts := _parse(value)
	if not give(parts[0], parts[1]):
		return
	var given_item := _items.item(parts[0])
	if not _items.bag_config().pocket(given_item.pocket).get("reveal", false):
		return
	_close_reveal()
	_reveal = _screens.open(&"item_reveal", {"item": given_item, "forward": _dialogue.box})
	_dialogue.lock_current(_items.bag_config().reveal_seconds)


func _take_tag(value: String) -> void:
	var parts := _parse(value)
	if not remove(parts[0], parts[1]):
		log.warn(&"bag", "cannot take %s x%d: there are %d" % [parts[0], parts[1], count(parts[0])])


## `id` or `id*n` as [id, n].
static func _parse(value: String) -> Array:
	var parts := value.split("*")
	return [StringName(parts[0].strip_edges()), maxi(parts[1].to_int(), 1) if parts.size() > 1 else 1]


func _close_reveal() -> void:
	if is_instance_valid(_reveal) and not _reveal.is_closed():
		_reveal.close()
	_reveal = null


func _set_money(value: int) -> void:
	var kept := clampi(value, 0, _items.bag_config().max_money)
	if kept != _money:
		_money = kept
		money_changed.emit(_money)


func _give_money(amount: Variant) -> void:
	add_money(int(amount))


func _can_give_money(_amount: Variant) -> bool:
	return true


func _give_item(id: Variant, count: Variant = 1) -> void:
	give(StringName(str(id)), int(count))


func _can_give_item(id: Variant, count: Variant = 1) -> bool:
	return can_add(StringName(str(id)), int(count))


## `has:potion`, `has:potion*3`, `money:500`: at least.
func _read_term(read: Variant, term: String, _node: Node) -> Variant:
	if term.begins_with("has:"):
		var parts := term.substr(4).split("*")
		return has(StringName(parts[0]), int(parts[1]) if parts.size() > 1 else 1)
	if term.begins_with("money:"):
		return _money >= term.substr(6).to_int()
	return read
