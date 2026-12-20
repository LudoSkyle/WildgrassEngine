## The game's common events (feature 21): each one read once, the one a
## script, a battle or an item wants to run next, and the items of kind
## `event` that start one (feature 32). The events service owns it; it
## holds the service weakly.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")

## A common event to run first as soon as no list holds the player and no
## screen is open; 0: none.
var wanted := 0
## A list to run first, as `wanted` (a move's work on the map, feature 42);
## empty: none.
var wanted_list: Array[WgEventCommand] = []

var _commons: Dictionary[int, WgCommonEvent] = {}
var _listed := false
var _paths: _Paths
var _service: WeakRef


func _init(service: WgEventsService, paths: _Paths) -> void:
	_service = weakref(service)
	_paths = paths


## Common event `number`, or null (logged once).
func common_event(number: int) -> WgCommonEvent:
	if not _commons.has(number):
		var path := _paths.resolve(&"common_events", "%d.tres" % number)
		var loaded: Resource = load(path) if ResourceLoader.exists(path) else null
		if not loaded is WgCommonEvent:
			_events().report_unsupported("common event %d (no %s)" % [number, path])
			return null
		_commons[number] = loaded
	return _commons[number]


## Awaits `callable` as a common event runs, once no list holds the player
## and no screen is open, the player held until it ends (feature 42).
func start_call(callable: Callable) -> void:
	var command := WgEventCall.new()
	command.callable = callable
	wanted_list = [command]


## True while a common event waits to start (`start_common()`): a screen
## that sees it after its work closes, back to the map (feature 32).
func is_common_wanted() -> bool:
	return wanted > 0 or not wanted_list.is_empty()


## Uses an item of kind `event` (feature 32): if its `data.condition` holds
## (a story condition; empty: always), says it is used and starts its
## common event `data.common_event`, to run once the screens are closed;
## else says it is not the time. False if not used: the condition failing,
## no such common event (logged).
func use_item(id: StringName) -> bool:
	var events := _events()
	var found: WgItem = events.items.item(id) if events.items != null else null
	if found == null:
		return false
	var number := int(found.data.get("common_event", 0))
	if common_event(number) == null:
		events.log.error(&"events", "%s: no common event %d to start" % [id, number])
		return false
	if not events.story.check(str(found.data.get("condition", ""))):
		if events.dialogue != null:
			await events.dialogue.say(events.not_now_text)
		return false
	if events.dialogue != null:
		await events.dialogue.say(events.item_used_text, {"values": {"item": found.name}})
	events.start_common(number)
	return true


## The numbers of the common events the game has that run by themselves or
## beside, in order.
func numbers() -> Array[int]:
	if not _listed:
		_listed = true
		var folder := _paths.resolve(&"common_events", "")
		for file in (
			DirAccess.get_files_at(folder)
			if DirAccess.dir_exists_absolute(folder)
			else PackedStringArray()
		):
			var base := file.trim_suffix(".remap").get_basename()
			if file.trim_suffix(".remap").get_extension() == "tres" and base.is_valid_int():
				common_event(int(base))
	var found: Array[int] = []
	for number: int in _commons:
		if _commons[number] != null and _commons[number].trigger != WgCommonEvent.Trigger.NONE:
			found.append(number)
	found.sort()
	return found


func _events() -> WgEventsService:
	return _service.get_ref() as WgEventsService
