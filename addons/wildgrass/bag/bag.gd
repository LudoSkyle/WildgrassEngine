# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## What the player carries: items, in the order received, and money.
class_name WgBagService
extends RefCounted

## The count of an item changed.
signal changed(id: StringName, count: int)
signal money_changed(money: int)
## An item was given to the player: by a message, a ball on a map, a quest.
signal given(id: StringName, count: int)
## A pocket's order changed.
signal sorted(pocket: StringName)
## An item was registered, moved or unregistered.
signal registered_changed

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Items := preload("res://addons/wildgrass/bag/items.gd")
const _Quests := preload("res://addons/wildgrass/story/quests.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Entries := preload("res://addons/wildgrass/menu/entries.gd")

## The keys an item can be registered on, in the order offered.
const KEYS: Array[StringName] = [&"up", &"left", &"down", &"right"]
## The story flag that locks the bag (feature 10): see `is_locked()`.
const LOCKED_FLAG := &"bag_locked"
## The room for an item without a limit.
const UNLIMITED := 1 << 30

@warning_ignore("shadowed_global_identifier") var log: _Log
## The items' names as shown, to sort by name; their labels as written
## without it.
var texts: _Texts
## The story, whose `LOCKED_FLAG` locks the bag.
var story: WgStoryService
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
## How the bag screen shows an item, once its `info` key turned it; empty:
## the config's.
var _info: StringName = &""
## The item on each key: key -> id.
var _keys: Dictionary[StringName, StringName] = {}
## The favourites, on no key, in the order registered.
var _favourites: Array[StringName] = []
## The last item the player used in a battle; empty if none.
var _last_battle_item: StringName = &""
## Each pocket's items, in the bag's order, kept until the bag's order
## changes: the reference keeps an order per pocket.
var _by_pocket: Dictionary[StringName, Array] = {}
## Each item's name as shown, accents and case aside, in `_names_locale`.
var _plain_names: Dictionary[StringName, String] = {}
var _names_locale := ""
var _dialogue: _Dialogue
var _screens: _ScreenRegistry
var _reveal: WgScreen
## The choices a game adds to an item's, made once asked.
var _choices: _Entries


func _init(logger: _Log, hook_registry: _Hooks, items_service: _Items, quests: _Quests) -> void:
	log = logger
	_hooks = hook_registry
	_items = items_service
	_quests = quests
	_hooks.add(&"story_term", &"wildgrass_bag", _read_term)
	quests.add_earning(&"money", _give_money, _can_give_money)
	quests.add_earning(&"item", _give_item, _can_give_item)


## Adds the message tags `[give=id]`, `[give=id*n]`, which narrates,
## `[take=id]`, `[take=id*n]`, and `[reveal=id]`, which shows an item
## without giving it (`reveal()`).
func add_tags(dialogue: _Dialogue, screens: _ScreenRegistry) -> void:
	_dialogue = dialogue
	_screens = screens
	# Methods, not lambdas: a lambda would keep this service alive.
	dialogue.add_tag(&"give", _give_tag, true)
	dialogue.add_tag(&"take", _take_tag)
	dialogue.add_tag(&"reveal", _reveal_tag)
	dialogue.message_finished.connect(_close_reveal)
	dialogue.closed.connect(_close_reveal)


## Adds a choice to those the bag opened from the pause menu (its `menu`
## mode) offers on an item: `text` (a text key), `callable(item: WgItem)`
## awaited once taken, shown while the story `condition` holds and
## `test(item)`, if given, is true; before the engine's choice `before`
## (`use`, `give`, `register`, `unregister`, `toss`), else after them, before
## Cancel. An id taken again replaces that choice.
func add_choice(
	id: StringName,
	text: String,
	callable: Callable,
	condition := "",
	before: StringName = &"",
	test := Callable()
) -> void:
	_choice_entries().add(id, text, callable, condition, before, test)


func remove_choice(id: StringName) -> bool:
	return _choice_entries().remove(id)


## The choices added that show on `item` now, in order: each {"id", "text",
## "callable", "before"}.
func choices(item: WgItem) -> Array[Dictionary]:
	return _choice_entries().shown(item)


func _choice_entries() -> _Entries:
	if _choices == null:
		_choices = _Entries.new(story)
	return _choices


## True while the story's `bag_locked` is set: the bag reads empty
## (`count()` 0, no items held, in a pocket or found) and takes nothing out,
## as the reference's; an item given is kept, shown again once unlocked.
## Money is not locked.
func is_locked() -> bool:
	return story != null and story.has(LOCKED_FLAG)


## True if `count` of `id` would fit: a known item, not past `maxCount`, nor
## past 1 for an item not consumed that does not stack.
func can_add(id: StringName, count := 1) -> bool:
	return count <= room(id) and count > 0


## How many more of `id` fit, a locked bag's too; 0 for an unknown item.
func room(id: StringName) -> int:
	var found := _items.item(id)
	if found == null:
		return 0
	var kept: int = _counts.get(id, 0)
	if not found.consumed and not found.stacks:
		return maxi(1 - kept, 0)
	var limit := _items.bag_config().max_count
	return UNLIMITED if limit == 0 else maxi(limit - kept, 0)


## Adds `count` of `id`, all or nothing, counted for quests; false if it
## would not fit.
func add(id: StringName, count := 1) -> bool:
	if not put(id, count):
		return false
	_quests.record(&"obtain_item", id, count)
	return true


## Puts back `count` of `id`, the player's already (stored at the PC): as
## `add()`, not counted for quests.
func put(id: StringName, count := 1) -> bool:
	if not can_add(id, count):
		return false
	if not _counts.has(id):
		_order.append(id)
		_by_pocket.clear()
	_counts[id] = _counts.get(id, 0) + count
	changed.emit(id, _counts[id])
	return true


## The player receives `count` of `id`, all or nothing: by a message's
## `[give]`, a ball on a map, a script, a quest. False, nothing added nor
## logged, if it is unknown or does not fit: the caller says so as it
## wants. Else added and `given` emitted (its jingle).
func receive(id: StringName, count := 1) -> bool:
	if not add(id, count):
		return false
	given.emit(id, count)
	return true


## Removes `count` of `id`; false, removing nothing, if there are fewer.
func remove(id: StringName, count := 1) -> bool:
	return not is_locked() and take_back(id, count)


## Removes `count` of `id` just given, from a locked bag too: what gave them
## could not be done whole. False, removing nothing, if there are fewer.
func take_back(id: StringName, count := 1) -> bool:
	if count <= 0 or _counts.get(id, 0) < count:
		return false
	_counts[id] -= count
	if _counts[id] == 0:
		_counts.erase(id)
		_order.erase(id)
		_by_pocket.clear()
	changed.emit(id, self.count(id))
	return true


## The bag's config: pockets, limits.
func config() -> WgBagConfig:
	return _items.bag_config()


## The item of that id, as `Wildgrass.items.item()`.
func item(id: StringName) -> WgItem:
	return _items.item(id)


## How many of `id` are held; 0 while locked.
func count(id: StringName) -> int:
	return 0 if is_locked() else _counts.get(id, 0)


func has(id: StringName, at_least := 1) -> bool:
	return count(id) >= at_least


## Every item held, in the order received or sorted; none while locked.
func held() -> Array[StringName]:
	return [] if is_locked() else _order.duplicate()


## The items held in a pocket, in the order received or sorted; in a
## `registered` pocket, the items registered that are held. None while
## locked.
func items(pocket: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	if is_locked():
		return found
	if _is_registered_pocket(pocket):
		for id in registered():
			if has(id):
				found.append(id)
		return found
	if _by_pocket.is_empty():
		for id in _order:
			var item := _items.item(id)
			if item != null:
				(
					(
						_by_pocket.get_or_add(item.pocket, [] as Array[StringName])
						as Array[StringName]
					)
					. append(id)
				)
	found.assign(_by_pocket.get(pocket, []))
	return found


## Sorts a pocket, kept in the bag's order and saved: `number`, by the
## items' positions (the data's order); items at one position keep the
## order received, but in a `numbered` pocket go by their number
## (`data.number`, those without last), then by id, the numbers in it
## counted ("tm99" before "tm100"); `name`, by their names as shown
## (`texts`), accents and case aside, the numbers in them counted ("TM2"
## before "TM10"), then as by number; `favourites`, the items registered
## first, in the order of `registered()`, the others keeping theirs. In a
## `registered` pocket, `number` and `name` sort the favourites; the keys'
## items stay first. `backwards`: `number` and `name` the other way round.
func sort(pocket: StringName, by: StringName = &"number", backwards := false) -> void:
	if by != &"number" and by != &"name" and by != &"favourites":
		log.warn(&"bag", "cannot sort by '%s': by number, by name or favourites first" % by)
		return
	var numbered := bool(config().pocket(pocket).get("numbered", false))
	if _is_registered_pocket(pocket):
		if by != &"favourites":
			_favourites = _sorted(_favourites, by, numbered)
			if backwards:
				_favourites.reverse()
			sorted.emit(pocket)
		return
	var ordered := _sorted(items(pocket), by, numbered)
	if backwards and by != &"favourites":
		ordered.reverse()
	var in_pocket: Dictionary[StringName, bool] = {}
	for id in ordered:
		in_pocket[id] = true
	var slots: Array[int] = []
	for index in _order.size():
		if in_pocket.has(_order[index]):
			slots.append(index)
	for index in slots.size():
		_order[slots[index]] = ordered[index]
	_by_pocket.clear()
	sorted.emit(pocket)


## The items held in `pockets` (every pocket but the `registered` ones if
## none are given), pocket by pocket in the bag's order, whose names as
## shown hold `letters` in a row, accents and case aside; an empty letter
## stands for any one.
func find(letters: PackedStringArray, pockets: Array[StringName] = []) -> Array[StringName]:
	var searched: Array[StringName] = pockets.duplicate()
	if searched.is_empty():
		for entry: Dictionary in config().pockets:
			searched.append(StringName(str(entry["id"])))
	var wanted := PackedStringArray()
	for letter in letters:
		wanted.append(_plain(letter))
	var found: Array[StringName] = []
	for pocket in searched:
		if _is_registered_pocket(pocket):
			continue
		for id in items(pocket):
			if _holds(_plain_name(id), wanted):
				found.append(id)
	return found


## Registers `id` on `key` (`up`, `left`, `down`, `right`), or as a
## favourite without one; it leaves the place it had. The item that held
## the key becomes a favourite. False for an unknown item or key.
func register(id: StringName, key: StringName = &"") -> bool:
	if _items.item(id) == null:
		return false
	if not key.is_empty() and key not in KEYS:
		log.warn(&"bag", "cannot register %s on '%s': up, left, down or right" % [id, key])
		return false
	if key.is_empty() and id in _favourites:
		return true
	_leave(id)
	if key.is_empty():
		_favourites.append(id)
	else:
		if _keys.has(key):
			_favourites.append(_keys[key])
		_keys[key] = id
	registered_changed.emit()
	return true


## Unregisters `id`, on a key or a favourite; false if it was not.
func unregister(id: StringName) -> bool:
	if not is_registered(id):
		return false
	_leave(id)
	registered_changed.emit()
	return true


func is_registered(id: StringName) -> bool:
	return id in _favourites or not key_of(id).is_empty()


## The key `id` is registered on; empty for a favourite, or not registered.
func key_of(id: StringName) -> StringName:
	for key in _keys:
		if _keys[key] == id:
			return key
	return &""


## The item registered on `key`; empty if none.
func on_key(key: StringName) -> StringName:
	return _keys.get(key, &"")


## Every item registered, held or not: the keys' (up, left, down, right),
## then the favourites in their order.
func registered() -> Array[StringName]:
	var found: Array[StringName] = []
	for key in KEYS:
		if _keys.has(key):
			found.append(_keys[key])
	found.append_array(_favourites)
	return found


## True if `id` is held, usable outside battle, and has a use.
func can_use(id: StringName) -> bool:
	var found := _items.item(id)
	return found != null and has(id) and found.usable and _items.use_of(found).is_valid()


## Uses an item: what `Wildgrass.items.add_use()` says, awaited, or, for
## one that works on a Pokémon, through the party; a consumed item used up
## is removed, as many as the use says. False if not used.
func use(id: StringName) -> bool:
	if not can_use(id):
		return false
	var found := _items.item(id)
	var result: Variant = await _items.use_of(found).call(id)
	if result is bool and not result or result is int and result <= 0:
		return false
	if found.consumed:
		remove(id, mini(result if result is int else 1, count(id)))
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
	var found: Dictionary = _places.get(mode, {})
	return found.duplicate()


## Keeps where the bag screen is left in `mode`, saved with the game.
func set_place(mode: StringName, pocket: StringName, line: int) -> void:
	_places[mode] = {"pocket": pocket, "line": maxi(line, 0)}


## The last item the player used in a battle (feature 33), saved with the
## game: the reference's X in the battle's choice uses it again. Empty if
## none.
func last_battle_item() -> StringName:
	return _last_battle_item


## Keeps `id` as the last item the player used in a battle.
func set_last_battle_item(id: StringName) -> void:
	_last_battle_item = id


## How the bag screen shows the item under the cursor: `compact` or
## `wide`; the config's `info` until turned.
func info() -> StringName:
	return _info if not _info.is_empty() else StringName(config().info)


## Keeps how the bag screen shows an item, saved with the game.
func set_info(shown: StringName) -> void:
	if String(shown) not in WgBagConfig.INFOS:
		log.warn(&"bag", "info: compact or wide, got '%s'" % shown)
		return
	_info = shown


## Everything, as a dictionary JSON can hold.
func state() -> Dictionary:
	var held := []
	for id in _order:
		held.append([str(id), _counts[id]])
	var places := {}
	for mode in _places:
		places[str(mode)] = {"pocket": str(_places[mode]["pocket"]), "line": _places[mode]["line"]}
	var keys := {}
	for key in _keys:
		keys[str(key)] = str(_keys[key])
	var favourites := []
	for id in _favourites:
		favourites.append(str(id))
	var saved := {
		"items": held,
		"money": _money,
		"places": places,
		"registered": {"keys": keys, "favourites": favourites}
	}
	if not _info.is_empty():
		saved["info"] = str(_info)
	if not _last_battle_item.is_empty():
		saved["last_battle_item"] = str(_last_battle_item)
	return saved


func restore(saved: Dictionary) -> void:
	reset()
	for entry: Variant in saved.get("items", []):
		var pair: Array = entry if entry is Array else []
		if pair.size() == 2:
			var id := StringName(str(pair[0]))
			_order.append(id)
			_counts[id] = int(pair[1])
	_money = int(saved.get("money", 0))
	if str(saved.get("info", "")) in WgBagConfig.INFOS:
		_info = StringName(str(saved["info"]))
	var last := StringName(str(saved.get("last_battle_item", "")))
	if not last.is_empty() and _items.item(last) != null:
		_last_battle_item = last
	var found_places: Variant = saved.get("places", {})
	var places: Dictionary = found_places if found_places is Dictionary else {}
	for mode: Variant in places:
		var kept: Dictionary = places[mode] if places[mode] is Dictionary else {}
		if kept.has("pocket"):
			set_place(
				StringName(str(mode)), StringName(str(kept["pocket"])), int(kept.get("line", 0))
			)
	var found_registered: Variant = saved.get("registered", {})
	if not found_registered is Dictionary:
		return
	var saved_registered: Dictionary = found_registered
	# Each known item once, in its first place: the keys', then the
	# favourites.
	var found_keys: Variant = saved_registered.get("keys", {})
	if found_keys is Dictionary:
		var keys: Dictionary = found_keys
		for key in KEYS:
			var id := StringName(str(keys.get(str(key), "")))
			if not id.is_empty() and not is_registered(id) and _items.item(id) != null:
				_keys[key] = id
	var favourites: Variant = saved_registered.get("favourites", [])
	if favourites is Array:
		for entry: Variant in favourites:
			var id := StringName(str(entry))
			if not id.is_empty() and not is_registered(id) and _items.item(id) != null:
				_favourites.append(id)


func reset() -> void:
	_counts.clear()
	_order.clear()
	_by_pocket.clear()
	_money = 0
	_places.clear()
	_info = &""
	_last_battle_item = &""
	_keys.clear()
	_favourites.clear()


## `ids` sorted `by` number, name or favourites (`sort()`).
func _sorted(ids: Array[StringName], by: StringName, numbered: bool) -> Array[StringName]:
	var ordered: Array[StringName] = ids.duplicate()
	# Ranks looked up in dictionaries: searched in the lists, sorting four
	# hundred items took each comparison through them.
	var before: Dictionary[StringName, int] = {}
	for index in ids.size():
		before[ids[index]] = index
	var names: Dictionary[StringName, String] = {}
	var numbers: Dictionary[StringName, int] = {}
	var id_texts: Dictionary[StringName, String] = {}
	if numbered:
		for id in ids:
			var number := int(_items.item(id).data.get("number", 0))
			numbers[id] = number if number > 0 else 0x7fffffff
			id_texts[id] = String(id)
	var firsts: Dictionary[StringName, int] = {}
	for id in registered():
		firsts[id] = firsts.size()
	if by == &"name":
		for id in ordered:
			names[id] = _plain_name(id)
	ordered.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			if by == &"favourites":
				var rank_a: int = firsts.get(a, firsts.size())
				var rank_b: int = firsts.get(b, firsts.size())
				if rank_a != rank_b:
					return rank_a < rank_b
				return before[a] < before[b]
			if by == &"name" and names[a].naturalnocasecmp_to(names[b]) != 0:
				return names[a].naturalnocasecmp_to(names[b]) < 0
			var left := _items.item(a).position
			var right := _items.item(b).position
			if left != right:
				return left < right
			# Positions left alike (Studio leaves a pocket's at 0): a pocket
			# the games keep in order goes by number, then by id, numbers
			# counted, so tm99 comes before tm100; another keeps its order.
			if numbered:
				if numbers[a] != numbers[b]:
					return numbers[a] < numbers[b]
				var by_id := id_texts[a].naturalnocasecmp_to(id_texts[b])
				if by_id != 0:
					return by_id < 0
			return before[a] < before[b]
	)
	return ordered


## The name of `id` as shown (`texts`; without it, its label as written),
## accents and case aside.
## Kept for the language shown: the search reads every name at each letter.
func _plain_name(id: StringName) -> String:
	var locale := TranslationServer.get_locale()
	if locale != _names_locale:
		_names_locale = locale
		_plain_names.clear()
	if not _plain_names.has(id):
		var item := _items.item(id)
		_plain_names[id] = _plain(texts.label(item.name) if texts != null else item.name)
	return _plain_names[id]


static func _plain(text: String) -> String:
	return TextServerManager.get_primary_interface().strip_diacritics(text).to_lower()


## True if `name` holds `letters` in a row, an empty letter any one.
static func _holds(name: String, letters: PackedStringArray) -> bool:
	for start in name.length() - letters.size() + 1:
		var all := true
		for index in letters.size():
			if not letters[index].is_empty() and name[start + index] != letters[index]:
				all = false
				break
		if all:
			return true
	return false


## Takes `id` off its key, or out of the favourites.
func _leave(id: StringName) -> void:
	_favourites.erase(id)
	var key := key_of(id)
	if not key.is_empty():
		_keys.erase(key)


func _is_registered_pocket(pocket: StringName) -> bool:
	return bool(config().pocket(pocket).get("registered", false))


func _give_tag(value: String) -> void:
	var parts := _parse(value)
	if not receive(parts[0], parts[1]):
		log.warn(&"bag", "%s x%d does not fit in the bag" % [parts[0], parts[1]])
		return
	if reveals(parts[0]):
		reveal(parts[0])


## True if `id` is an item of a pocket that reveals (`reveal` in the bag
## config: key items), shown as it is given.
func reveals(id: StringName) -> bool:
	var found := _items.find(id, false)
	return found != null and bool(_items.bag_config().pocket(found.pocket).get("reveal", false))


## Shows item `id` on the `item_reveal` screen over the message under way,
## which then stays `reveal_seconds` once written, the key not hurrying it;
## both go together. False, logged, for an item the game has not or with
## no message under way.
func reveal(id: StringName) -> bool:
	var shown := _items.find(id, false)
	if shown == null or _dialogue == null or _dialogue.box == null:
		log.warn(
			&"bag",
			"cannot reveal '%s': %s" % [id, "no such item" if shown == null else "no message"]
		)
		return false
	_close_reveal()
	_reveal = _screens.open(&"item_reveal", {"item": shown, "forward": _dialogue.box})
	_dialogue.lock_current(_items.bag_config().reveal_seconds)
	return true


func _reveal_tag(value: String) -> void:
	reveal(StringName(value.strip_edges()))


func _take_tag(value: String) -> void:
	var parts := _parse(value)
	if not remove(parts[0], parts[1]):
		log.warn(&"bag", "cannot take %s x%d: there are %d" % [parts[0], parts[1], count(parts[0])])


## `id` or `id*n` as [id, n].
static func _parse(value: String) -> Array:
	var parts := value.split("*")
	return [
		StringName(parts[0].strip_edges()), maxi(parts[1].to_int(), 1) if parts.size() > 1 else 1
	]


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
	receive(StringName(str(id)), int(count))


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
