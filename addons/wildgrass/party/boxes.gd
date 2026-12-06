## The boxes (feature 33, step 4): where a Pokémon goes when the party has
## no room, as the reference's storage. `Wildgrass.boxes`. A box only
## receives here; the PC's screen is a feature of its own.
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

@warning_ignore("shadowed_global_identifier") var log: _Log
## Gets the current box's index (the `boxes` config's `current_value`).
var story: WgStoryService
## Shows the boxes' names.
var texts: WgTextsService
## The box stored to first; it follows where the last Pokémon went.
var current := 0:
	set(value):
		current = value
		_write_current()

var _config: _ConfigRegistry
var _maker: _PokemonMaker
## Each box: `{name, slots}`; a slot holds null, a Pokémon's saved data, or
## the Pokémon made from it.
var _boxes: Array[Dictionary] = []


func _init(logger: _Log, config_registry: _ConfigRegistry, maker: _PokemonMaker) -> void:
	log = logger
	_config = config_registry
	_maker = maker


func config() -> WgBoxesConfig:
	return _config.get_config(&"boxes") as WgBoxesConfig


## How many boxes there are now: the config's, or more once grown.
func count() -> int:
	return maxi(_boxes.size(), config().count)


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


## The Pokémon in `box` at `slot`, made the first time; null if none.
func at(box: int, slot: int) -> WgPokemon:
	if box < 0 or box >= _boxes.size():
		return null
	var slots: Array = _boxes[box]["slots"]
	if slot < 0 or slot >= slots.size():
		return null
	var held: Variant = slots[slot]
	if held is Dictionary:
		var made := WgPokemon.from_data(held as Dictionary)
		if not _maker.bind(made):
			log.warn(
				&"boxes", "the stored Pokémon's species '%s' is not in the game" % made.species
			)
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
	if config().heal_stored:
		pokemon.heal()
	_maker.bind(pokemon)
	slots[slots.find(null)] = pokemon
	current = box
	changed.emit()
	return box


## The `boxes` part of a saved game: each box's name given, its Pokémon as
## data; the current box.
func state() -> Dictionary:
	var saved := []
	for box in _boxes:
		var slots := []
		for held: Variant in box["slots"]:
			slots.append((held as WgPokemon).to_data() if held is WgPokemon else held)
		saved.append({"name": box.get("name", ""), "slots": slots})
	return {"boxes": saved, "current": current}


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
		_boxes.append({"name": str(box.get("name", "")), "slots": slots})
	current = clampi(int(saved.get("current", 0)), 0, maxi(count() - 1, 0))
	changed.emit()


## A new game: every box empty.
func reset() -> void:
	_boxes.clear()
	current = 0
	changed.emit()


func _has_room(box: int) -> bool:
	return box >= 0 and box < count() and filled(box) < size()


func _ensure(box: int) -> void:
	while _boxes.size() <= box:
		var slots := []
		slots.resize(size())
		_boxes.append({"name": "", "slots": slots})


func _write_current() -> void:
	var value := config().current_value if _config != null else ""
	if story != null and not value.is_empty():
		story.set_value(StringName(value), current)
