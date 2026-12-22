## Switching protagonists (feature 50): a game following two heroes or
## more, one at a time. Each part of the one played (the bag, the money,
## the party, the trainer, the look, the Pokédex, and any part a game adds)
## is set aside under their name and taken back when they are played
## again; a protagonist never played starts new. The PC's boxes, the story,
## the quests and the clock stay shared, as the reference's. The name of
## the one played is a story value (`current_value`). Kept by the save.
class_name WgProtagonistsService
extends RefCounted

## After `switch_to()`: `to` is played now.
signal switched(from: String, to: String)
## After parts were set aside, taken back or Pokémon given back: what reads
## the trainer, the Pokédex or the money outside their own signals reads
## them again.
signal parts_changed

const _Log := preload("res://addons/wildgrass/core/log/log.gd")

## The engine's parts, in the order added (the reference's order).
const BAG := &"bag"
const MONEY := &"money"
const PARTY := &"party"
const TRAINER := &"trainer"
const LOOK := &"look"
const POKEDEX := &"pokedex"

## The story value holding the name of the protagonist played; unset, the
## one played is named "".
var current_value: StringName = &"protagonist"

var _log: _Log
var _story: WgStoryService
var _bag: WgBagService
var _party: WgPartyService
## Each part's `{state, restore, reset}`, by name, in the order added.
var _parts: Dictionary[StringName, Dictionary] = {}
## What is set aside: each protagonist's name, then each part's state.
var _set_aside: Dictionary[String, Dictionary] = {}


func _init(
	logger: _Log,
	story: WgStoryService,
	bag: WgBagService,
	party: WgPartyService,
	trainer: WgTrainerService,
	player_look: WgPlayerLookService,
	pokedex: WgPokedexService
) -> void:
	_log = logger
	_story = story
	_bag = bag
	_party = party
	add_part(BAG, _bag_state, _restore_bag, _reset_bag)
	add_part(MONEY, _money_state, _restore_money, _reset_money)
	add_part(PARTY, party.state, party.restore, party.reset)
	add_part(TRAINER, trainer.state, trainer.restore, trainer.reset)
	add_part(LOOK, player_look.state, player_look.restore, player_look.reset)
	add_part(POKEDEX, pokedex.state, pokedex.restore, pokedex.reset)


## Adds a part switched with the others: `state()` returns a dictionary
## JSON holds, `restore(state)` puts it back, `reset()` leaves a new one, as
## a part of the save. False, logged, for a name already taken.
func add_part(part_name: StringName, state: Callable, restore: Callable, reset: Callable) -> bool:
	if _parts.has(part_name):
		_log.error(&"protagonists", "a part '%s' is already added" % part_name)
		return false
	_parts[part_name] = {"state": state, "restore": restore, "reset": reset}
	return true


## The parts' names, in the order they are switched.
func part_names() -> Array[StringName]:
	var names: Array[StringName] = []
	names.assign(_parts.keys())
	return names


## The name of the protagonist played.
func current() -> String:
	return _name(_story.value(current_value)) if _story.has_value(current_value) else ""


## Plays `to`: each part of `parts` (every one when empty) is set aside
## under the name of the one played, then what was set aside under `to` is
## taken back (a part never set aside stays new), and `to` is the one
## played. False, nothing done, if `to` is played already.
func switch_to(to: String, parts: Array[StringName] = []) -> bool:
	var from := current()
	if to == from:
		return false
	_keep(from, parts)
	_take(to, parts)
	_story.set_value(current_value, to)
	parts_changed.emit()
	switched.emit(from, to)
	return true


## Sets each part of `parts` (every one when empty) aside under `who`, in
## place of what was there, and leaves a new one in its place.
func set_aside(who: String, parts: Array[StringName] = []) -> void:
	_keep(who, parts)
	parts_changed.emit()


## Takes back each part of `parts` (every one when empty) set aside under
## `who`, then forgets it; a part not set aside stays as it is. A party
## taken back sends the party there to the PC first, as the reference's;
## refused, logged, kept aside, if the boxes cannot hold it. True if a part
## was taken back.
func take_back(who: String, parts: Array[StringName] = []) -> bool:
	var taken := _take(who, parts)
	parts_changed.emit()
	return taken


## True if a part of `who` is set aside.
func has(who: String) -> bool:
	return _set_aside.has(who)


## The parts set aside under `who`.
func parts_of(who: String) -> Array[StringName]:
	var names: Array[StringName] = []
	for part: Variant in _set_aside.get(who, {}):
		names.append(StringName(str(part)))
	return names


## Takes the party's Pokémon at `indexes` out (an index with none skipped),
## as a story event takes them away. `keep`: they are set aside under
## `who` as their party, in place of one set aside there (the reference's
## one place). The Pokémon taken.
func take_pokemon(indexes: Array, who := "", keep := true) -> Array[WgPokemon]:
	var taken: Array[WgPokemon] = []
	for index: Variant in indexes:
		var found := _party.at(int(index)) if index is int or index is float else null
		if found != null and not taken.has(found):
			taken.append(found)
	for pokemon in taken:
		_party.remove(_party.all().find(pokemon))
	if keep:
		var kept := _kept(who)
		kept[str(PARTY)] = {
			"pokemon": taken.map(func(pokemon: WgPokemon) -> Dictionary: return pokemon.to_data())
		}
		parts_changed.emit()
	return taken


## The Pokémon set aside under `who` as their party, in its order, each
## read anew: changing one changes nothing kept.
func pokemon_of(who := "") -> Array[WgPokemon]:
	var kept: Variant = (_set_aside.get(who, {}) as Dictionary).get(str(PARTY), {})
	var listed: Variant = (kept as Dictionary).get("pokemon", []) if kept is Dictionary else []
	var found: Array[WgPokemon] = []
	for data: Variant in listed if listed is Array else []:
		if data is Dictionary:
			found.append(WgPokemon.from_data(data))
	return found


## Gives back the Pokémon set aside under `who` as their party: each in the
## party, else in a box, as withdrawn from the PC, not caught again. One
## with nowhere to go stays set aside. How many were given back.
func give_back_pokemon(who := "") -> int:
	var kept: Dictionary = _set_aside.get(who, {})
	var found: Variant = kept.get(str(PARTY), {})
	var saved: Dictionary = found if found is Dictionary else {}
	var listed: Variant = saved.get("pokemon", [])
	var left: Array = []
	var given := 0
	for data: Variant in listed if listed is Array else []:
		if not data is Dictionary:
			continue
		var pokemon := WgPokemon.from_data(data)
		if _party.put(_party.size(), pokemon):
			pokemon.fetch_picture(&"icon", _party.fetch)
			given += 1
		elif _store(pokemon):
			given += 1
		else:
			left.append(data)
	if left.is_empty():
		kept.erase(str(PARTY))
	else:
		_log.warn(&"protagonists", "%d Pokémon had nowhere to go: kept aside" % left.size())
		kept[str(PARTY)] = {"pokemon": left}
	_forget_if_empty(who)
	parts_changed.emit()
	return given


## The `protagonists` part of a saved game: what is set aside.
func state() -> Dictionary:
	return {"set_aside": _set_aside.duplicate(true)}


func restore(saved: Dictionary) -> void:
	_set_aside.clear()
	var found: Variant = saved.get("set_aside", {})
	for who: Variant in found if found is Dictionary else {}:
		if found[who] is Dictionary:
			_set_aside[str(who)] = (found[who] as Dictionary).duplicate(true)


## A new game: nothing set aside.
func reset() -> void:
	_set_aside.clear()


func _keep(who: String, parts: Array[StringName]) -> void:
	var kept := _kept(who)
	for part in _chosen(parts):
		kept[str(part)] = (_parts[part]["state"] as Callable).call()
		(_parts[part]["reset"] as Callable).call()


func _take(who: String, parts: Array[StringName]) -> bool:
	var kept: Dictionary = _set_aside.get(who, {})
	var taken := false
	for part in _chosen(parts):
		var key := str(part)
		if not kept.has(key) or not kept[key] is Dictionary:
			continue
		if part == PARTY and not _empty_party():
			continue
		(_parts[part]["restore"] as Callable).call(kept[key])
		kept.erase(key)
		taken = true
	_forget_if_empty(who)
	return taken


## The parts asked that are added, in the order added; every one when none
## is asked. One not added is logged.
func _chosen(parts: Array[StringName]) -> Array[StringName]:
	if parts.is_empty():
		return part_names()
	var chosen: Array[StringName] = []
	for part in part_names():
		if part in parts:
			chosen.append(part)
	for part in parts:
		if not _parts.has(part):
			_log.warn(&"protagonists", "no part '%s' to switch" % part)
	return chosen


## What is set aside under `who`, made empty if nothing was.
func _kept(who: String) -> Dictionary:
	if not _set_aside.has(who):
		_set_aside[who] = {}
	return _set_aside[who]


func _forget_if_empty(who: String) -> void:
	if _set_aside.has(who) and (_set_aside[who] as Dictionary).is_empty():
		_set_aside.erase(who)


## Sends the party to the PC, as a party taken back does; false, logged,
## nothing moved, if the boxes cannot hold every one.
func _empty_party() -> bool:
	if _party.is_empty():
		return true
	var boxes := _party.boxes
	if boxes == null or _room(boxes) < _party.size():
		_log.warn(&"protagonists", "the party cannot go to the PC: the party is kept aside")
		return false
	while not _party.is_empty():
		_store(_party.remove(0))
	return true


func _store(pokemon: WgPokemon) -> bool:
	return _party.boxes != null and _party.boxes.store(pokemon) >= 0


## How many Pokémon the boxes can still take.
static func _room(boxes: WgBoxesService) -> int:
	if boxes.config().grows:
		return 1 << 30
	var room := 0
	for box in boxes.count():
		room += boxes.size() - boxes.filled(box)
	return room


## A name as a story value holds it: a whole number written as one (a
## saved game reads numbers back as decimals).
static func _name(value: Variant) -> String:
	if value is float and is_equal_approx(value, roundf(value)):
		return str(int(value))
	return str(value)


func _bag_state() -> Dictionary:
	var saved := _bag.state()
	saved.erase("money")
	return saved


## The bag's items put back; its money stays (a part of its own).
func _restore_bag(saved: Dictionary) -> void:
	var money := _bag.money
	_bag.restore(saved)
	_bag.add_money(money - _bag.money)


func _reset_bag() -> void:
	var money := _bag.money
	_bag.reset()
	_bag.add_money(money)


func _money_state() -> Dictionary:
	return {"money": _bag.money}


func _restore_money(saved: Dictionary) -> void:
	_bag.add_money(int(saved.get("money", 0)) - _bag.money)


func _reset_money() -> void:
	_bag.add_money(-_bag.money)
