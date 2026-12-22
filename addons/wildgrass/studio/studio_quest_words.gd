## Studio's quests as its scripts call them (`$quests`, feature 7): by
## Studio's numbers (kept in each quest's metadata), the engine's quests underneath. A
## quest is finished the moment its last objective is done, as the engine
## finishes it, and the banner tells it as soon as the map shows. The Studio
## layer's; nothing of the engine depends on it.
extends RefCounted

const _StudioBag := preload("res://addons/wildgrass/studio/studio_bag.gd")
const _StudioQuests := preload("res://addons/wildgrass/studio/studio_quests.gd")
## The story's flag of a quest the player has seen since it started.
const SEEN_FLAG := "quest_seen_%s"

var _quests: WgQuestsService
var _story: WeakRef
var _bag: _StudioBag


## `bag`: Studio's bag, reading an item by its symbol or its number.
func _init(quests: WgQuestsService, story: WgStoryService = null, bag: _StudioBag = null) -> void:
	_bag = bag
	_quests = quests
	_story = weakref(story)


## The id of the quest numbered `number`; empty, logged, if none.
func id_of(number: int) -> StringName:
	for id: StringName in _quests.ids():
		var found := _quests.quest(id)
		if _StudioQuests.number_of(found) == number:
			return id
	_quests.log.error(&"quests", "no quest numbered %d" % number)
	return &""


## Starts quest `number` (`start`); false if unknown, active or finished.
## Started, it is new to the player again.
func start(number: int) -> bool:
	var id := id_of(number)
	if id.is_empty() or not _quests.start(id):
		return false
	var story: WgStoryService = _story.get_ref()
	if story != null:
		story.clear_flag(StringName(SEEN_FLAG % id))
	return true


## True if active quest `number` was not seen by the player since it
## started (`new?`; `new` is every script's constructor in Godot).
func is_new(number: int) -> bool:
	var id := id_of(number)
	var story: WgStoryService = _story.get_ref()
	return (
		not id.is_empty()
		and _quests.is_active(id)
		and story != null
		and not story.has(StringName(SEEN_FLAG % id))
	)


## Active quest `number` seen by the player (`seen_by_player`), kept in the
## story; true if it was new.
# Better than the reference: its `new?` and `seen_by_player` always answer
# false, its flag never set.
func seen_by_player(number: int) -> bool:
	if not is_new(number):
		return false
	(_story.get_ref() as WgStoryService).set_flag(StringName(SEEN_FLAG % id_of(number)))
	return true


## Its objective to speak to NPC `npc` is done (`speak_to_npc`); false if
## it is not active or has no such objective shown.
func speak_to_npc(number: int, npc: int) -> bool:
	var at := _objective(number, &"speak_to", npc)
	if at < 0:
		return false
	_quests.complete(id_of(number), at)
	return true


## `count` of the item `id` (its symbol or its number) counted as obtained
## for every active quest asking for it (`add_item`); none given.
func add_item(id: Variant, count := 1) -> void:
	_quests.record(&"obtain_item", _bag.item_id(id) if _bag != null else str(id), count)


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
