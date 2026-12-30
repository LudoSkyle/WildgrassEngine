# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## The items the player keeps at the PC, in the order stored. An item moves
## between the bag and the PC all or nothing: never lost, never doubled. It
## is not received again as it comes back, nor used up as it leaves. A
## pocket that reveals (the key items) is neither stored nor tossed. The
## PC's Pokémon are `Wildgrass.boxes`. `open()` turns the PC on.
class_name WgPcService
extends RefCounted

## The count of an item stored changed.
signal changed(id: StringName, count: int)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Items := preload("res://addons/wildgrass/bag/items.gd")
const _Bag := preload("res://addons/wildgrass/bag/bag.gd")
const _Menu := preload("res://addons/wildgrass/pc/pc_menu.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log
## What the PC asks as it opens: the engine gives it its services.
var menu: _Menu

var _config: _ConfigRegistry
var _items: _Items
var _bag: _Bag
## Every item stored, in the order stored, those the game no longer has too.
var _counts: Dictionary[StringName, int] = {}


func _init(
	logger: _Log, config_registry: _ConfigRegistry, hooks: _Hooks, items_service: _Items, bag: _Bag
) -> void:
	log = logger
	_config = config_registry
	_items = items_service
	_bag = bag
	menu = _Menu.new(self, bag)
	hooks.add(&"story_term", &"wildgrass_pc", _read_term)
	hooks.add(&"new_game", &"wildgrass_pc", _put_starting_items.unbind(1))


func config() -> WgPcConfig:
	return _config.get_config(&"pc") as WgPcConfig


## Turns the PC on, and waits until the player leaves it: it asks what to
## open, the Pokémon's boxes, the items (with `item_storage`) or a line of the
## game's (`add_choice()`); with the boxes alone, opens them at once.
func open() -> void:
	await menu.open()


## Adds a line to those the PC asks, before `before` (`pokemon`, `items`, a
## game's), else after them, before Log off: `text` (a text key), shown while
## the story `condition` holds; `callable` is awaited once taken, then the PC
## asks again, unless it returns true: the player leaves it. An id taken again
## replaces that line, the engine's too.
func add_choice(
	id: StringName, text: String, callable: Callable, condition := "", before: StringName = &""
) -> void:
	menu.add(id, text, callable, condition, before)


func remove_choice(id: StringName) -> bool:
	return menu.remove(id)


## Every line's id, in order, Log off aside.
func choices() -> Array[StringName]:
	return menu.ids()


## How many of `id` are stored.
func count(id: StringName) -> int:
	return _counts.get(id, 0)


func has(id: StringName, at_least := 1) -> bool:
	return count(id) >= at_least


## Every item stored, in the order stored; one the game no longer has is
## kept, saved, and not listed.
func stored() -> Array[StringName]:
	var found: Array[StringName] = []
	for id in _counts:
		if _items.find(id, false) != null:
			found.append(id)
	return found


## The items stored of one of the bag's pockets, in the order stored.
func items(pocket: StringName) -> Array[StringName]:
	return stored().filter(
		func(id: StringName) -> bool: return _items.find(id, false).pocket == pocket
	)


## How many more of `id` the PC takes: 0 for an unknown item, one of a
## pocket that reveals, or a new one past `max_items`; an item not consumed
## that does not stack is stored once.
func room(id: StringName) -> int:
	var item := _items.find(id, false)
	if item == null or _bag.reveals(id):
		return 0
	var limits := config()
	if limits.max_items > 0 and not _counts.has(id) and stored().size() >= limits.max_items:
		return 0
	if not item.consumed and not item.stacks:
		return maxi(1 - count(id), 0)
	return _Bag.UNLIMITED if limits.max_count == 0 else maxi(limits.max_count - count(id), 0)


## Puts `count` of `id` in the PC, not taken from the bag, all or nothing;
## false, nothing stored, if there is no `room()` for them.
func add(id: StringName, count := 1) -> bool:
	if count <= 0 or count > room(id):
		return false
	_change(id, count)
	changed.emit(id, self.count(id))
	return true


## How many of `id` the player may store now: what the bag holds, no more
## than the PC takes; 0 while the bag is locked.
func most_deposited(id: StringName) -> int:
	return mini(_bag.count(id), room(id))


## Moves `count` of `id` from the bag to the PC; false, nothing moved, if
## `count` is below 1 or above `most_deposited()`.
func deposit(id: StringName, count := 1) -> bool:
	if count <= 0 or count > most_deposited(id):
		return false
	# Stored before the bag tells it changed: whoever listens finds each item
	# in one place.
	_change(id, count)
	if not _bag.remove(id, count):
		_change(id, -count)
		return false
	changed.emit(id, self.count(id))
	return true


## How many of `id` the player may take out now: what the PC holds, no more
## than the bag takes; 0 while the bag is locked.
func most_withdrawn(id: StringName) -> int:
	if _bag.is_locked() or _items.find(id, false) == null:
		return 0
	return mini(count(id), _bag.room(id))


## Moves `count` of `id` from the PC to the bag, neither announced nor
## counted for quests; false, nothing moved, if `count` is below 1 or above
## `most_withdrawn()`.
func withdraw(id: StringName, count := 1) -> bool:
	if count <= 0 or count > most_withdrawn(id):
		return false
	_change(id, -count)
	if not _bag.put(id, count):
		_change(id, count)
		return false
	changed.emit(id, self.count(id))
	return true


## True if `id` may be thrown away, as from the bag: an item consumed, not
## of a pocket that reveals.
func can_toss(id: StringName) -> bool:
	var item := _items.find(id, false)
	return item != null and item.consumed and not _bag.reveals(id)


## Throws away `count` of `id` stored; false, nothing gone, if it may not be
## (`can_toss()`) or if fewer are stored.
func toss(id: StringName, count := 1) -> bool:
	if count <= 0 or count > self.count(id) or not can_toss(id):
		return false
	_change(id, -count)
	changed.emit(id, self.count(id))
	return true


## Everything, as a dictionary JSON can hold.
func state() -> Dictionary:
	var kept := []
	for id in _counts:
		kept.append([str(id), _counts[id]])
	return {"items": kept}


## The `pc` part of a saved game: `state()`, or null, no part written, with
## nothing stored.
func saved_state() -> Variant:
	return null if _counts.is_empty() else state()


## Puts back what `state()` gave, past the limits too if the game lowered
## them since; an item twice keeps its first count.
func restore(saved: Dictionary) -> void:
	reset()
	var listed: Variant = saved.get("items", [])
	for entry: Variant in listed if listed is Array else []:
		var pair: Array = entry if entry is Array else []
		if pair.size() != 2 or not (pair[1] is float or pair[1] is int):
			continue
		var id := StringName(str(pair[0]))
		if int(pair[1]) > 0 and not _counts.has(id):
			_counts[id] = int(pair[1])


func reset() -> void:
	_counts.clear()


## Adds `by`, below 0 to take, to the count of `id`; at 0 it leaves the PC.
func _change(id: StringName, by: int) -> void:
	_counts[id] = count(id) + by
	if _counts[id] <= 0:
		_counts.erase(id)


## A new game's items, the config's; one that cannot be stored is logged.
func _put_starting_items() -> void:
	var limits := config()
	if not limits.item_storage:
		return
	for id: Variant in limits.starting_items:
		var given: Variant = limits.starting_items[id]
		var amount := int(given) if given is int or given is float else 0
		if not add(StringName(str(id)), amount):
			var asked := str(given).trim_suffix(".0")
			log.warn(
				&"pc",
				"starting_items: %s x%s left out: unknown, a key item or too many" % [id, asked]
			)


## `stored:potion`, `stored:potion*3`: at least.
func _read_term(read: Variant, term: String, _node: Node) -> Variant:
	if not term.begins_with("stored:"):
		return read
	var parts := term.trim_prefix("stored:").split("*")
	return has(StringName(parts[0]), int(parts[1]) if parts.size() > 1 else 1)
