## The honey trees (`Wildgrass.honey_trees`, feature 42), as the
## reference's: Honey slathered on a tree draws a Pokémon of one of the
## `encounters` config's `honey_tree_pokemon` columns; it can be fought once
## `honey_tree_wait` seconds of the player's clock have passed, and leaves
## with the honey at `honey_tree_leave`. A tree is named by its number, 0 to
## `honey_tree_count` - 1. Saved (`honey_trees`).
class_name WgHoneyTrees
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

## The reference's draws, each the upper ends of its slices out of 100: the
## Pokémon's index in its column; the column, on a tree that is no Munchlax
## tree and on one that is; the shakes, by column.
const MON_INDEXES: Array[int] = [40, 60, 80, 90, 95, 100]
const COLUMNS: Array[int] = [10, 80, 100]
const MUNCHLAX_COLUMNS: Array[int] = [9, 29, 99, 100]
const SHAKES: Array = [[], [20, 79, 99, 100], [1, 21, 96, 100], [1, 2, 7, 100]]
## The chance out of 100 that the last tree (`last_tree`) draws the last
## Pokémon's index again (`last_mon_index`).
const LAST_MON_INDEX_CHANCES := 90

## The tree and the Pokémon's index the game says were the last, as the
## reference's; the engine sets neither: -1 and 0 until a game does.
var last_tree := -1
var last_mon_index := 0
## The player's id, for the Munchlax trees: given by the engine.
var trainer: WgTrainerService
## The player's clock in seconds: replaced by the tests.
var now := func() -> int: return int(Time.get_unix_time_from_system())

var _log: _Log
var _config: _ConfigRegistry
var _rng := RandomNumberGenerator.new()
var _trees: Dictionary[int, Dictionary] = {}


func _init(log: _Log, config: _ConfigRegistry) -> void:
	_log = log
	_config = config


func config() -> WgEncountersConfig:
	return _config.get_config(&"encounters") as WgEncountersConfig


func seed(value: int) -> void:
	_rng.seed = value


## Tree `id` as kept: its `column` (0: none), `mon_index`, `shakes` and
## `slathered` (the clock's seconds then); a tree never slathered has
## column 0. A number past the trees is logged, and kept all the same, as
## the reference's.
func tree(id: int) -> Dictionary:
	if id < 0 or id >= config().honey_tree_count:
		_log.error(
			&"encounters", "no honey tree %d (trees 0 to %d)" % [id, config().honey_tree_count - 1]
		)
	return (_trees.get(id, {"column": 0, "mon_index": 0, "shakes": 0}) as Dictionary).duplicate()


## True while a Pokémon waits in tree `id`: slathered, its honey not gone.
func has_pokemon(id: int) -> bool:
	var kept := tree(id)
	return int(kept["column"]) != 0 and now.call() - int(kept["slathered"]) < _leave()


## True once its Pokémon may be fought: there, and the wait over.
func can_battle(id: int) -> bool:
	return has_pokemon(id) and now.call() - int(tree(id)["slathered"]) > config().honey_tree_wait


## Slathers tree `id` now: its column, the Pokémon's index and its shakes
## drawn again.
func slather(id: int) -> void:
	var column := _slice(MUNCHLAX_COLUMNS if is_munchlax_tree(id) else COLUMNS)
	var index := last_mon_index
	if id != last_tree or _rng.randi_range(0, 99) >= LAST_MON_INDEX_CHANCES:
		index = _slice(MON_INDEXES)
	var shakes: Array = SHAKES[column] if column < SHAKES.size() else []
	_trees[id] = {
		"column": column,
		"mon_index": index,
		"shakes": _slice(shakes),
		"slathered": int(now.call()),
	}


## True if tree `id` draws from the Munchlax trees' columns: as the
## reference's, a byte of the player's id divisible by the trees' count
## makes every tree one.
func is_munchlax_tree(_id: int) -> bool:
	var player := trainer.id if trainer != null else 0
	var count := maxi(config().honey_tree_count, 1)
	for shift: int in [0, 8, 16, 24]:
		if ((player >> shift) & 0xFF) % count == 0:
			return true
	return false


## The Pokémon waiting in tree `id`: `species` and `level` (the config's
## `honey_tree_levels`); empty if none, or its column has none there.
func pokemon_in(id: int) -> Dictionary:
	if not has_pokemon(id):
		return {}
	var kept := tree(id)
	var columns := config().honey_tree_pokemon
	var column := int(kept["column"])
	var listed: Array = columns[column] if column < columns.size() else []
	var index := int(kept["mon_index"])
	if index >= listed.size():
		return {}
	var levels := config().honey_tree_levels
	return {
		"species": StringName(str(listed[index])),
		"level": _rng.randi_range(levels.x, levels.y),
	}


## Takes the Pokémon out of tree `id` for its battle: `pokemon_in()`, the
## tree empty after.
func take(id: int) -> Dictionary:
	var found := pokemon_in(id)
	if _trees.has(id):
		_trees[id]["column"] = 0
	return found


## The `honey_trees` part of a saved game.
func state() -> Dictionary:
	var trees := {}
	for id: int in _trees:
		trees[str(id)] = _trees[id].duplicate()
	return {"trees": trees, "last_tree": last_tree, "last_mon_index": last_mon_index}


## Puts back the trees `state()` gave; a tree not of numbers is left.
func restore(saved: Dictionary) -> void:
	reset()
	var trees: Variant = saved.get("trees", {})
	for key: Variant in trees as Dictionary if trees is Dictionary else {}:
		var kept: Variant = trees[key]
		if not str(key).is_valid_int() or not kept is Dictionary:
			continue
		var made := {}
		for field: String in ["column", "mon_index", "shakes", "slathered"]:
			made[field] = int((kept as Dictionary).get(field, 0))
		_trees[int(str(key))] = made
	last_tree = int(saved.get("last_tree", -1))
	last_mon_index = int(saved.get("last_mon_index", 0))


## No tree slathered: a new game.
func reset() -> void:
	_trees.clear()
	last_tree = -1
	last_mon_index = 0


func _leave() -> int:
	return config().honey_tree_leave


## The index of the slice a draw out of 100 falls in; 0 past them all.
func _slice(ends: Array) -> int:
	var drawn := _rng.randi_range(0, 99)
	for at in ends.size():
		if drawn < int(ends[at]):
			return at
	return 0
