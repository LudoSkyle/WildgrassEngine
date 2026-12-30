# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## The boxes (feature 33, step 4): where a Pokémon goes when the party has
## no room, as the reference's storage. `Wildgrass.boxes`. Its methods move
## Pokémon between the boxes and the party, name the boxes, change their
## wallpapers, add, remove and sort them, for the PC's screen (`boxes`,
## `WgBoxesScreen`, feature 37) or a game's own. The battle boxes (the config's
## `battle_boxes`), a few Pokémon each, are kept apart from the boxes.
##
## Saved with the game. A stored Pokémon is kept as its saved data and made
## the first time it is asked for: a save with hundreds stored loads as
## fast as one with none.
class_name WgBoxesService
extends RefCounted

## A Pokémon came or left.
signal changed

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")
## How long a frame makes Pokémon of the boxes about to show (`advance()`):
## thirty of them took 2 to 10 ms, too much for the frame a box changes.
const PREPARE_BUDGET_USEC := 2_000
## The room of boxes that grow.
const UNLIMITED := 1 << 30

@warning_ignore("shadowed_global_identifier") var log: _Log
## Gets the current box's index (the `boxes` config's `current_value`).
var story: WgStoryService
## Shows the boxes' names.
var texts: WgTextsService
## Orders the boxes sorted: by the Pokédex shown.
var pokedex: WgPokedexService
## The box stored to first; it follows where the last Pokémon went. Set,
## its Pokémon and those of the boxes beside it are made and their icons
## asked for (`fetch`) the next frames (`advance()`).
var current := 0:
	set(value):
		current = value
		_write_current()
		_prepare_shown()
## Asks for a file, read in a thread (`Wildgrass.data.fetch()`): the
## icons of the Pokémon stored and of the boxes about to show. None: they
## are read as they show, and nothing is made before.
var fetch := Callable()
## The battle box shown last. Set, its Pokémon and those of the battle
## boxes beside it are made and their icons asked for, as the current box's.
var current_battle := 0:
	set(value):
		current_battle = value
		_prepare_shown()
## How long a frame makes Pokémon about to show; -1: one a frame.
var prepare_budget_usec := PREPARE_BUDGET_USEC

var _config: _ConfigRegistry
var _maker: _PokemonMaker
## Each box: `{name, wallpaper, slots}`; a slot holds null, a Pokémon's
## saved data, or the Pokémon made from it. Only the boxes used so far: the
## others are empty, their wallpaper their number's.
var _boxes: Array[Dictionary] = []
## How many boxes, once grown, added or removed; -1: the config's count.
var _count := -1
## Each battle box's slots, as a box's; only those used so far.
var _battles: Array[Array] = []
## The places whose Pokémon are made the next frames: `(0, box, slot)`, or
## `(1, battle box, slot)`.
var _preparing: Array[Vector3i] = []


func _init(logger: _Log, config_registry: _ConfigRegistry, maker: _PokemonMaker) -> void:
	log = logger
	_config = config_registry
	_maker = maker


func config() -> WgBoxesConfig:
	return _config.get_config(&"boxes") as WgBoxesConfig


## How many boxes there are now: the config's, or another number once
## grown, added or removed.
func count() -> int:
	return _count if _count >= 0 else config().count


## How many Pokémon a box holds.
func size() -> int:
	return config().size


## Box `box`'s name as shown: the one it was given, else the config's
## label, else `wg.box.name` with its number (from 1).
func name(box: int) -> String:
	var label := ""
	if box >= 0 and box < _boxes.size():
		label = str(_boxes[box].get("name", ""))
	var names := config().names
	if label.is_empty() and box >= 0 and box < names.size():
		label = names[box]
	var values := {}
	if label.is_empty():
		label = "wg.box.name"
		values = {"number": box + 1}
	return texts.label(label, values) if texts != null else label


## Names box `box` `given`; empty: its name from the config again.
func rename(box: int, given: String) -> void:
	if not _is_box(box):
		return
	_ensure(box)
	_boxes[box]["name"] = given
	changed.emit()


## Box `box`'s wallpaper, 1 to the config's `wallpapers`: the one chosen,
## else the box's number's for the boxes of a new game (wrapping past the
## last), else the first. 0 for no box.
func wallpaper(box: int) -> int:
	if not _is_box(box):
		return 0
	if box < _boxes.size():
		return int(_boxes[box]["wallpaper"])
	return _first_wallpaper(box)


## Gives box `box` wallpaper `chosen`, 1 to the config's `wallpapers`;
## another is refused.
func set_wallpaper(box: int, chosen: int) -> bool:
	if not _is_box(box) or chosen < 1 or chosen > config().wallpapers:
		return false
	_ensure(box)
	_boxes[box]["wallpaper"] = chosen
	changed.emit()
	return true


## Makes, a frame's budget at a time, the Pokémon of the current box and
## of the boxes either side of it, and asks for their icons: on the PC's
## screen, a box shown or browsed to is there at once. The engine calls it
## each frame.
func advance() -> void:
	var began := Time.get_ticks_usec()
	while not _preparing.is_empty():
		var place: Vector3i = _preparing.pop_front()
		var pokemon := at(place.y, place.z) if place.x == 0 else battle_at(place.y, place.z)
		if pokemon != null:
			pokemon.fetch_picture(&"icon", fetch)
		if Time.get_ticks_usec() - began >= prepare_budget_usec:
			return


## The Pokémon in `box` at `slot`, made the first time; null if none.
func at(box: int, slot: int) -> WgPokemon:
	if box < 0 or box >= _boxes.size():
		return null
	return _made(_boxes[box]["slots"], slot)


## How many battle boxes there are: the config's `battle_boxes`.
func battle_count() -> int:
	return config().battle_boxes


## How many Pokémon a battle box holds.
func battle_size() -> int:
	return config().battle_size


## Battle box `box`'s name: `wg.box.battle_name` with its number (from 1),
## as the reference's "#1".
func battle_name(box: int) -> String:
	var values := {"number": box + 1}
	return texts.label("wg.box.battle_name", values) if texts != null else "#%d" % (box + 1)


## The Pokémon in battle box `box` at `slot`; null if none.
func battle_at(box: int, slot: int) -> WgPokemon:
	if box < 0 or box >= _battles.size():
		return null
	return _made(_battles[box], slot)


## Takes the Pokémon out of battle box `box` at `slot`; null if none.
func battle_take(box: int, slot: int) -> WgPokemon:
	var found := battle_at(box, slot)
	if found != null:
		_battles[box][slot] = null
		changed.emit()
	return found


## Puts `pokemon` in battle box `box` at `slot`, an empty place: bound,
## healed as a box's. False, nothing changed, for a place taken or none.
func battle_put(box: int, slot: int, pokemon: WgPokemon) -> bool:
	if pokemon == null or not _is_battle_place(box, slot):
		return false
	_ensure_battle(box)
	if _battles[box][slot] != null:
		return false
	_keep(pokemon)
	_battles[box][slot] = pokemon
	changed.emit()
	return true


## Swaps two places of the battle boxes, empty ones included. False for a
## place that is none.
func battle_swap(box: int, slot: int, other_box: int, other_slot: int) -> bool:
	if not (_is_battle_place(box, slot) and _is_battle_place(other_box, other_slot)):
		return false
	_ensure_battle(maxi(box, other_box))
	var held: Variant = _battles[box][slot]
	_battles[box][slot] = _battles[other_box][other_slot]
	_battles[other_box][other_slot] = held
	changed.emit()
	return true


## The Pokémon `slots` holds at `slot`, made from its data the first time;
## null if none.
func _made(slots: Array, slot: int) -> WgPokemon:
	if slot < 0 or slot >= slots.size():
		return null
	var held: Variant = slots[slot]
	if held is Dictionary:
		var made := WgPokemon.from_data(held as Dictionary)
		if not _maker.bind(made):
			log.warn(
				&"boxes", "the stored Pokémon's species '%s' is not in the game" % made.species
			)
		_maker.settle_loaded([made] as Array[WgPokemon])
		slots[slot] = made
		return made
	return held as WgPokemon


## Takes the Pokémon out of `box` at `slot`; null if none.
func take(box: int, slot: int) -> WgPokemon:
	var found := at(box, slot)
	if found != null:
		_boxes[box]["slots"][slot] = null
		changed.emit()
	return found


## Puts `pokemon` in `box` at `slot`, an empty place: bound, healed if the
## config says so. False, nothing changed, for a place taken or none.
func put(box: int, slot: int, pokemon: WgPokemon) -> bool:
	if pokemon == null or not _is_box(box) or slot < 0 or slot >= size():
		return false
	_ensure(box)
	var slots: Array = _boxes[box]["slots"]
	if slots[slot] != null:
		return false
	_keep(pokemon)
	slots[slot] = pokemon
	changed.emit()
	return true


## Swaps what `box` holds at `slot` with what `other_box` holds at
## `other_slot`, empty places included. False for a place that is none.
func swap(box: int, slot: int, other_box: int, other_slot: int) -> bool:
	if not (_is_place(box, slot) and _is_place(other_box, other_slot)):
		return false
	_ensure(maxi(box, other_box))
	var slots: Array = _boxes[box]["slots"]
	var others: Array = _boxes[other_box]["slots"]
	var held: Variant = slots[slot]
	slots[slot] = others[other_slot]
	others[other_slot] = held
	changed.emit()
	return true


## Adds a box after the last, named `given` (empty: its name from the
## config), on the first wallpaper; its index.
func add_box(given := "") -> int:
	var box := count()
	_ensure(box)
	_boxes[box]["name"] = given
	changed.emit()
	return box


## Removes box `box`, only if it is empty and not the last box left; the
## current box stays the one it was, else the one before.
## *Better than the reference*: it removes the last box left, or one past
## the end, and keeps a current box that no longer is.
func remove_box(box: int) -> bool:
	if not _is_box(box) or count() <= 1 or filled(box) > 0:
		return false
	_ensure(count() - 1)
	_boxes.remove_at(box)
	_count = _boxes.size()
	var shown := current - 1 if current > box else current
	current = clampi(shown, 0, _count - 1)
	changed.emit()
	return true


## Packs box `box` from its first place, sorted by the Pokédex shown (a
## species not in it last), then species, then form.
func sort(box: int) -> void:
	if not _is_box(box) or box >= _boxes.size():
		return
	var held := _held(box)
	held.sort_custom(_before)
	_fill(box, held)
	changed.emit()


## Sorts every Pokémon of every box as `sort()`, packed from the first box.
func sort_all() -> void:
	var held: Array[WgPokemon] = []
	for box in _boxes.size():
		held.append_array(_held(box))
	held.sort_custom(_before)
	for box in _boxes.size():
		_fill(box, held.slice(box * size(), (box + 1) * size()))
	changed.emit()


## How many Pokémon `box` holds.
func filled(box: int) -> int:
	if box < 0 or box >= _boxes.size():
		return 0
	return (
		(_boxes[box]["slots"] as Array)
		. filter(func(held: Variant) -> bool: return held != null)
		. size()
	)


## A Pokémon can be stored: a box has room, or a new one can be made.
func can_store() -> bool:
	if config().grows:
		return true
	for box in count():
		if filled(box) < size():
			return true
	return false


## How many Pokémon `store()` would take in now.
func room() -> int:
	if config().grows:
		return UNLIMITED
	var free := 0
	for box in count():
		free += maxi(size() - filled(box), 0)
	return free


## Stores `pokemon`, as the reference's: the current box, else the first
## with room (it becomes the current box), else a new box if the config
## lets them grow. Healed if the config says so. Its box, or -1 if none had
## room.
func store(pokemon: WgPokemon) -> int:
	if pokemon == null:
		return -1
	var box := current if _has_room(current) else -1
	if box < 0:
		for index in count():
			if _has_room(index):
				box = index
				break
	if box < 0:
		if not config().grows:
			return -1
		box = count()
	_ensure(box)
	var slots: Array = _boxes[box]["slots"]
	_keep(pokemon)
	slots[slots.find(null)] = pokemon
	current = box
	changed.emit()
	return box


## The `boxes` part of a saved game: each box's name given, wallpaper and
## Pokémon as data; how many boxes; the current box; the battle boxes'
## Pokémon and the one shown.
func state() -> Dictionary:
	var saved := []
	for box in _boxes:
		saved.append(
			{"name": box["name"], "wallpaper": box["wallpaper"], "slots": _saved(box["slots"])}
		)
	var battles := []
	for slots in _battles:
		battles.append(_saved(slots))
	return {
		"boxes": saved,
		"count": _count,
		"current": current,
		"battle": battles,
		"battle_current": current_battle
	}


## Puts back what `state()` saw; its Pokémon are made when asked for.
func restore(saved: Dictionary) -> void:
	_boxes.clear()
	var listed: Variant = saved.get("boxes", [])
	for entry: Variant in listed if listed is Array else []:
		if not entry is Dictionary:
			continue
		var box: Dictionary = entry
		var slots := []
		var held_list: Variant = box.get("slots", [])
		for held: Variant in held_list if held_list is Array else []:
			slots.append(held if held is Dictionary else null)
		slots.resize(maxi(slots.size(), size()))
		var shown := int(box.get("wallpaper", _first_wallpaper(_boxes.size())))
		_boxes.append({"name": str(box.get("name", "")), "wallpaper": shown, "slots": slots})
	_count = int(saved.get("count", -1))
	if _count >= 0:
		_count = maxi(_count, _boxes.size())
	elif _boxes.size() > config().count:
		_count = _boxes.size()
	current = clampi(int(saved.get("current", 0)), 0, maxi(count() - 1, 0))
	_battles.clear()
	var battles: Variant = saved.get("battle", [])
	for entry: Variant in battles if battles is Array else []:
		var slots := []
		for held: Variant in entry if entry is Array else []:
			slots.append(held if held is Dictionary else null)
		slots.resize(maxi(slots.size(), battle_size()))
		_battles.append(slots)
	current_battle = clampi(int(saved.get("battle_current", 0)), 0, maxi(battle_count() - 1, 0))
	changed.emit()


## A new game: every box empty.
func reset() -> void:
	_boxes.clear()
	_count = -1
	current = 0
	_battles.clear()
	current_battle = 0
	changed.emit()


func _has_room(box: int) -> bool:
	return box >= 0 and box < count() and filled(box) < size()


func _is_box(box: int) -> bool:
	return box >= 0 and box < count()


func _is_place(box: int, slot: int) -> bool:
	return _is_box(box) and slot >= 0 and slot < size()


func _is_battle_place(box: int, slot: int) -> bool:
	return box >= 0 and box < battle_count() and slot >= 0 and slot < battle_size()


## The battle boxes up to `box` made, empty.
func _ensure_battle(box: int) -> void:
	while _battles.size() <= box:
		var slots := []
		slots.resize(battle_size())
		_battles.append(slots)


## `slots` as saved: each Pokémon as its data.
static func _saved(slots: Array) -> Array:
	var saved := []
	for held: Variant in slots:
		saved.append((held as WgPokemon).to_data() if held is WgPokemon else held)
	return saved


## The boxes up to `box` made, those past the count grown on wallpaper 1.
func _ensure(box: int) -> void:
	while _boxes.size() <= box:
		var slots := []
		slots.resize(size())
		var shown := _first_wallpaper(_boxes.size())
		_boxes.append({"name": "", "wallpaper": shown, "slots": slots})
	if box >= count():
		_count = box + 1


## A box's wallpaper before any is chosen: the box's number's for those of
## a new game, the first for those grown or added, as the reference's.
## *Better than the reference*: past the wallpapers, a new game's box
## wraps to the first ones, where the reference draws one at random.
func _first_wallpaper(box: int) -> int:
	if box >= config().count:
		return 1
	return box % config().wallpapers + 1


## Lists the places of the current box and of the boxes either side of
## it, then the battle boxes' the same, for `advance()`, in place of those
## listed before.
func _prepare_shown() -> void:
	_preparing.clear()
	if not fetch.is_valid():
		return
	var all_slots: Array[Array] = []
	for entry in _boxes:
		all_slots.append(entry["slots"])
	_list_beside(0, current, count(), all_slots)
	_list_beside(1, current_battle, battle_count(), _battles)


## Lists the places held in `shown` of `all_slots` and either side of it,
## wrapping over `total`, as `(kind, box, slot)`.
func _list_beside(kind: int, shown: int, total: int, all_slots: Array[Array]) -> void:
	var listed: Array[int] = []
	for beside: int in [0, 1, -1]:
		var box := wrapi(shown + beside, 0, total)
		if box >= all_slots.size() or listed.has(box):
			continue
		listed.append(box)
		var slots: Array = all_slots[box]
		for slot in slots.size():
			if slots[slot] != null:
				_preparing.append(Vector3i(kind, box, slot))


## Healed if the config says so, bound, and its icon asked for.
func _keep(pokemon: WgPokemon) -> void:
	if config().heal_stored:
		pokemon.heal()
	_maker.bind(pokemon)
	WgTemporaryForms.in_box(pokemon)
	pokemon.fetch_picture(&"icon", fetch)


## The Pokémon of `box`, made, in order of their places.
func _held(box: int) -> Array[WgPokemon]:
	var held: Array[WgPokemon] = []
	for slot in size():
		var found := at(box, slot)
		if found != null:
			held.append(found)
	return held


## Box `box` holding `held` from its first place, the rest empty.
func _fill(box: int, held: Array) -> void:
	var slots: Array = _boxes[box]["slots"]
	slots.fill(null)
	for index in held.size():
		slots[index] = held[index]


## The order of sorted boxes: the Pokédex's number (none: last), species,
## form.
func _before(a: WgPokemon, b: WgPokemon) -> bool:
	var number_a := _number(a.species)
	var number_b := _number(b.species)
	if number_a != number_b:
		return number_a < number_b
	if a.species != b.species:
		return String(a.species) < String(b.species)
	return a.form < b.form


func _number(species: StringName) -> int:
	var number := pokedex.number_of(species) if pokedex != null else 0
	return number if number > 0 else 1 << 30


func _write_current() -> void:
	var value := config().current_value if _config != null else ""
	if story != null and not value.is_empty():
		story.set_value(StringName(value), current)
