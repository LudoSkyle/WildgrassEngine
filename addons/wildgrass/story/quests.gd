# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## Quests: started, counted toward, finished the moment their last objective
## is done, failed, claimed. Those the game registers, then its resources
## (`res://quests/*.tres`), then what sources give.
class_name WgQuestsService
extends RefCounted

signal started(id: StringName)
signal objective_done(id: StringName, index: int)
signal finished(id: StringName)
signal failed(id: StringName)
## A quest was forgotten: as never started.
signal forgotten(id: StringName)
## What waits to be told should be shown now (`check_up()`): the banner
## listens.
signal checked_up

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")

const ACTIVE := "active"
const FINISHED := "finished"
const FAILED := "failed"

@warning_ignore("shadowed_global_identifier") var log: _Log

var _hooks: _Hooks
var _paths: _Paths
var _read := false
var _sources: Array[Callable] = []
var _quests: Dictionary[StringName, WgQuest] = {}
var _givers: Dictionary[StringName, Callable] = {}
var _checks: Dictionary[StringName, Callable] = {}
## Id -> {"state", "progress": Array[int], "revealed": Array[bool], "claimed"};
## each quest moved to the end as its state changes (`in_state()`).
var _progress: Dictionary[StringName, Dictionary] = {}


func _init(logger: _Log, hook_registry: _Hooks, paths: _Paths) -> void:
	log = logger
	_hooks = hook_registry
	_paths = paths
	_hooks.add(&"story_term", &"wildgrass_quests", _read_term)


## Makes `quest` known, by its id.
func register(quest: WgQuest) -> void:
	if quest.id.is_empty():
		log.error(&"quests", "a quest needs an id")
		return
	_quests[quest.id] = quest


## Adds an origin of quests: `source` returns an array of `WgQuest`, asked
## once, before any quest is asked for.
func add_source(source: Callable) -> void:
	_sources.append(source)


## Every quest id known: registered, the folder's, the sources'.
func ids() -> Array[StringName]:
	_read_all()
	var known: Array[StringName] = []
	known.assign(_quests.keys())
	return known


## Forgets quest `id`: as never started, its objectives counted for nothing,
## its earnings unclaimed. False if it was not started.
func forget(id: StringName) -> bool:
	if not _progress.has(id):
		return false
	_progress.erase(id)
	forgotten.emit(id)
	return true


func quest(id: StringName) -> WgQuest:
	_read_all()
	return _quests.get(id)


## Starts a known quest that is neither active nor finished; a failed one
## starts again from nothing.
func start(id: StringName) -> bool:
	var found := _known(id)
	if found == null or is_active(id) or is_finished(id):
		return false
	var revealed: Array[bool] = []
	var counted: Array[int] = []
	for objective in found.objectives:
		revealed.append(not objective.hidden)
		counted.append(0)
	_progress.erase(id)
	_progress[id] = {"state": ACTIVE, "progress": counted, "revealed": revealed, "claimed": false}
	started.emit(id)
	_check_finished(id)
	return true


## Objective `index` of an active quest is done.
func complete(id: StringName, index: int) -> void:
	var objective := _objective(id, index)
	if objective != null:
		add(id, index, objective.amount)


## Counts `amount` toward objective `index` of an active quest.
func add(id: StringName, index: int, amount := 1) -> void:
	if _objective(id, index) == null or not is_active(id):
		return
	if not is_revealed(id, index):
		log.warn(&"quests", "%s: objective %d is hidden" % [id, index])
		return
	_count(id, index, amount)


## Counts `amount` of `kind` toward `target` for every active quest's
## revealed objectives that match: `target` a name, or a Pokémon
## (`WgPokemon`) whose species is the name. The quests are read first: a
## save loaded holds their progress only; one the game no longer knows
## counts nothing.
func record(kind: StringName, target: Variant, amount := 1) -> void:
	_read_all()
	for id: StringName in _progress.keys():
		if not is_active(id) or not _quests.has(id):
			continue
		var objectives := _quests[id].objectives
		for index in objectives.size():
			var objective := objectives[index]
			if objective.kind == kind and is_revealed(id, index) and _matches(objective, target):
				_count(id, index, amount)
				if not is_active(id):
					break


## Objective `index` counts from now on.
func reveal(id: StringName, index: int) -> void:
	if _objective(id, index) != null and _progress.has(id):
		_progress[id]["revealed"][index] = true


func fail(id: StringName) -> bool:
	if not is_active(id):
		return false
	_set_state(id, FAILED)
	failed.emit(id)
	return true


## The quests in `state` (`ACTIVE`, `FINISHED`, `FAILED`), as the reference
## lists them: in the order they came to it, started, finished or failed. A
## save made before that order was kept lists them in the order started.
func in_state(state: String) -> Array[StringName]:
	_read_all()
	var listed: Array[StringName] = []
	for id: StringName in _progress:
		if _progress[id]["state"] == state and _quests.has(id):
			listed.append(id)
	return listed


func is_active(id: StringName) -> bool:
	return _state(id) == ACTIVE


func is_finished(id: StringName) -> bool:
	return _state(id) == FINISHED


func is_failed(id: StringName) -> bool:
	return _state(id) == FAILED


func progress(id: StringName, index: int) -> int:
	return (
		_progress[id]["progress"][index]
		if _progress.has(id) and _objective(id, index) != null
		else 0
	)


func is_done(id: StringName, index: int) -> bool:
	var objective := _objective(id, index)
	return objective != null and progress(id, index) >= objective.amount


func is_revealed(id: StringName, index: int) -> bool:
	return _progress.has(id) and _progress[id]["revealed"][index]


## Gives the earnings of a finished quest, once: true the first time. Nothing
## is given, and it stays to claim, while an earning would not fit. A kind
## nobody gives is logged, the others given; a quest the game no longer
## knows, logged, gives nothing.
func claim(id: StringName) -> bool:
	if not is_finished(id) or _progress[id]["claimed"]:
		return false
	var found := _known(id)
	if found == null:
		return false
	for earning in found.earnings:
		if _checks.has(earning.kind) and not _checks[earning.kind].callv(earning.args):
			return false
	_progress[id]["claimed"] = true
	for earning in found.earnings:
		if _givers.has(earning.kind):
			_givers[earning.kind].callv(earning.args)
		else:
			log.error(&"quests", "%s: nobody gives the earning '%s'" % [id, earning.kind])
	return true


## Asks for what waits to be told to be shown now, if the map shows: the
## banner shows each quest's news as soon as it can anyway.
func check_up() -> void:
	checked_up.emit()


## True once a finished quest's earnings were given.
func is_claimed(id: StringName) -> bool:
	return is_finished(id) and bool(_progress[id]["claimed"])


## `giver` is called with an earning's arguments when a quest of that kind of
## earning is claimed; `check`, with the same, says whether it would fit.
func add_earning(kind: StringName, giver: Callable, check := Callable()) -> void:
	_givers[kind] = giver
	if check.is_valid():
		_checks[kind] = check
	else:
		_checks.erase(kind)


## Every quest's progress, as a dictionary JSON can hold.
func state() -> Dictionary:
	var saved := {}
	for id: StringName in _progress:
		saved[str(id)] = _progress[id].duplicate(true)
	return saved


func restore(saved: Dictionary) -> void:
	_progress.clear()
	for id: Variant in saved:
		var entry: Dictionary = saved[id]
		var counted: Array[int] = []
		for value: Variant in entry.get("progress", []):
			counted.append(int(value))
		var revealed: Array[bool] = []
		for value: Variant in entry.get("revealed", []):
			revealed.append(bool(value))
		_progress[StringName(str(id))] = {
			"state": str(entry.get("state", ACTIVE)),
			"progress": counted,
			"revealed": revealed,
			"claimed": bool(entry.get("claimed", false))
		}


func reset() -> void:
	_progress.clear()


## Reads the folder's quests and the sources', once, before any quest is
## asked for; the first to name an id keeps it.
func _read_all() -> void:
	if _read:
		return
	_read = true
	for found: WgQuest in _from_folder():
		_add_once(found)
	for source in _sources:
		var given: Variant = source.call()
		for found: Variant in given if given is Array else []:
			if found is WgQuest:
				_add_once(found)


func _add_once(found: WgQuest) -> void:
	if not found.id.is_empty() and not _quests.has(found.id):
		_quests[found.id] = found


func _from_folder() -> Array[WgQuest]:
	var found: Array[WgQuest] = []
	var folder := _paths.resolve(&"quests", "")
	if not DirAccess.dir_exists_absolute(folder):
		return found
	var files := Array(DirAccess.get_files_at(folder)).filter(
		func(file: String) -> bool: return file.get_extension() == "tres"
	)
	files.sort()
	for file: String in files:
		var quest := load(folder + file) as WgQuest
		if quest == null:
			log.error(&"quests", "%s: not a WgQuest" % file)
		else:
			found.append(quest)
	return found


func _count(id: StringName, index: int, amount: int) -> void:
	var objective := _quests[id].objectives[index]
	var before: int = _progress[id]["progress"][index]
	var after := mini(before + amount, objective.amount)
	_progress[id]["progress"][index] = after
	if before < objective.amount and after >= objective.amount:
		objective_done.emit(id, index)
	_check_finished(id)


## Moves quest `id` to the end of the order, in `state`.
func _set_state(id: StringName, state: String) -> void:
	var entry: Dictionary = _progress[id]
	_progress.erase(id)
	entry["state"] = state
	_progress[id] = entry


func _check_finished(id: StringName) -> void:
	if not is_active(id):
		return
	for index in _quests[id].objectives.size():
		if not is_done(id, index):
			return
	_set_state(id, FINISHED)
	finished.emit(id)


## A Pokémon's species is the name matched, its objective's conditions
## asked of it; the filter sees the Pokémon.
func _matches(objective: WgQuestObjective, target: Variant) -> bool:
	var named: Variant = (target as WgPokemon).species if target is WgPokemon else target
	var matches := objective.target.is_empty() or objective.target == str(named)
	if matches and target is WgPokemon and not objective.conditions.is_empty():
		matches = pokemon_meets(target, objective.conditions)
	return bool(_hooks.filter(&"quest_match", matches, [objective, target]))


## True if `pokemon` meets `conditions` (`WgQuestObjective.conditions`).
static func pokemon_meets(pokemon: WgPokemon, conditions: Dictionary) -> bool:
	var species := pokemon.species_data()
	if (
		conditions.has("number")
		and (species == null or species.number != int(conditions["number"]))
	):
		return false
	var form := pokemon.form_data()
	for type: Variant in conditions.get("types", []):
		if form == null or not StringName(str(type)) in form.types:
			return false
	var nature := pokemon.nature_data()
	if conditions.has("nature") and (nature == null or str(nature.id) != str(conditions["nature"])):
		return false
	if conditions.has("min_level") and pokemon.level < int(conditions["min_level"]):
		return false
	if conditions.has("max_level") and pokemon.level > int(conditions["max_level"]):
		return false
	return not conditions.has("level") or pokemon.level == int(conditions["level"])


func _known(id: StringName) -> WgQuest:
	_read_all()
	if not _quests.has(id):
		log.error(&"quests", "unknown quest '%s'" % id)
		return null
	return _quests[id]


func _objective(id: StringName, index: int) -> WgQuestObjective:
	var found := _known(id)
	if found == null:
		return null
	if index < 0 or index >= found.objectives.size():
		log.error(&"quests", "%s has no objective %d" % [id, index])
		return null
	return found.objectives[index]


func _state(id: StringName) -> String:
	return _progress[id]["state"] if _progress.has(id) else ""


func _read_term(read: Variant, term: String, _node: Node) -> Variant:
	for prefix: String in ["quest:", "quest_active:", "quest_failed:"]:
		if term.begins_with(prefix):
			var id := StringName(term.substr(prefix.length()))
			match prefix:
				"quest:":
					return is_finished(id)
				"quest_active:":
					return is_active(id)
				_:
					return is_failed(id)
	return read
