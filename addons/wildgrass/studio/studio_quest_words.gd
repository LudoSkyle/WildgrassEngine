## Studio's quests as its scripts call them (`$quests`, feature 7): by
## Studio's numbers (kept in each quest's metadata), the engine's quests underneath. A
## quest is finished the moment its last objective is done, as the engine
## finishes it, and the banner tells it as soon as the map shows. The Studio
## layer's; nothing of the engine depends on it.
extends RefCounted

const _StudioQuests := preload("res://addons/wildgrass/studio/studio_quests.gd")

var _quests: WgQuestsService


func _init(quests: WgQuestsService) -> void:
	_quests = quests


## The id of the quest numbered `number`; empty, logged, if none.
func id_of(number: int) -> StringName:
	for id: StringName in _quests.ids():
		var found := _quests.quest(id)
		if _StudioQuests.number_of(found) == number:
			return id
	_quests.log.error(&"quests", "no quest numbered %d" % number)
	return &""


## Starts quest `number` (`start`); false if unknown, active or finished.
func start(number: int) -> bool:
	var id := id_of(number)
	return not id.is_empty() and _quests.start(id)


## Its objective to speak to NPC `npc` is done (`speak_to_npc`); false if
## it is not active or has no such objective shown.
func speak_to_npc(number: int, npc: int) -> bool:
	var at := _objective(number, &"speak_to", npc)
	if at < 0:
		return false
	_quests.complete(id_of(number), at)
	return true


## NPC `npc` beaten once more for quest `number` (`beat_npc`).
func beat_npc(number: int, npc: int) -> bool:
	var at := _objective(number, &"beat_npc", npc)
	if at < 0:
		return false
	_quests.add(id_of(number), at, 1)
	return true


## Its own objective `objective` is done (`complete_custom_objective`);
## false if it was already.
func complete_custom_objective(number: int, objective: int) -> bool:
	var at := _objective(number, &"custom", objective)
	if at < 0 or _quests.is_done(id_of(number), at):
		return false
	_quests.complete(id_of(number), at)
	return true


## Shows objective `index` of quest `number` (`show_goal`): it counts from
## now on.
func show_goal(number: int, index: int) -> void:
	var id := id_of(number)
	if not id.is_empty() and _quests.is_active(id):
		_quests.reveal(id, index)


## True if objective `index` of active quest `number` shows (`goal_shown?`).
func goal_shown(number: int, index: int) -> bool:
	var id := id_of(number)
	return not id.is_empty() and _quests.is_active(id) and _quests.is_revealed(id, index)


## Fails active quest `number` (`fail_quest`).
func fail_quest(number: int) -> bool:
	var id := id_of(number)
	return not id.is_empty() and _quests.fail(id)


## `finished?`
func finished(number: int) -> bool:
	var id := id_of(number)
	return not id.is_empty() and _quests.is_finished(id)


## `failed?`
func failed(number: int) -> bool:
	var id := id_of(number)
	return not id.is_empty() and _quests.is_failed(id)


## Gives the earnings of finished quest `number`, once (`get_earnings`).
func get_earnings(number: int) -> bool:
	var id := id_of(number)
	return not id.is_empty() and _quests.claim(id)


## True if its earnings were given (`earnings_got?`).
func earnings_got(number: int) -> bool:
	var id := id_of(number)
	return not id.is_empty() and _quests.is_claimed(id)


## The reference finishes its quests and shows their banners here
## (`check_up_signal`). The engine finishes a quest the moment its last
## objective is done; the banners waiting show now, if the map shows.
func check_up_signal() -> void:
	_quests.check_up()


## The index of active quest `number`'s objective of `kind` for `index`
## (its first argument), shown; -1 if none.
func _objective(number: int, kind: StringName, index: int) -> int:
	var id := id_of(number)
	if id.is_empty() or not _quests.is_active(id):
		return -1
	var objectives := _quests.quest(id).objectives
	for at in objectives.size():
		var objective := objectives[at]
		if (
			objective.kind == kind
			and not objective.args.is_empty()
			and int(objective.args[0]) == index
			and _quests.is_revealed(id, at)
		):
			return at
	return -1
