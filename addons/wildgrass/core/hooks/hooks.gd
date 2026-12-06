## Named, ordered extension points. Handlers run by priority (lowest first),
## then in the order they were first added. Adding a handler under an existing
## name replaces it in place.
class_name WgHooksService
extends RefCounted

## event -> entries {"name": StringName, "callable": Callable, "priority": int, "order": int}
var _events: Dictionary[StringName, Array] = {}
var _next_order := 0
## event -> its entries in run order, sorted once: some events run for each
## cell looked at (`can_step`). Dropped when a handler is added or removed;
## a run under way keeps the array it took.
var _run_order: Dictionary[StringName, Array] = {}


func add(event: StringName, handler_name: StringName, callable: Callable, priority := 0) -> void:
	var entries: Array = _events.get_or_add(event, [])
	_run_order.erase(event)
	for entry: Dictionary in entries:
		if entry["name"] == handler_name:
			entry["callable"] = callable
			entry["priority"] = priority
			return
	entries.append(
		{"name": handler_name, "callable": callable, "priority": priority, "order": _next_order}
	)
	_next_order += 1


## Returns false if there was no such handler.
func remove(event: StringName, handler_name: StringName) -> bool:
	var entries: Array = _events.get(event, [])
	for index in entries.size():
		if entries[index]["name"] == handler_name:
			entries.remove_at(index)
			_run_order.erase(event)
			return true
	return false


func has(event: StringName, handler_name: StringName) -> bool:
	return names(event).has(handler_name)


## Handler names of an event, in run order.
func names(event: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for entry: Dictionary in _sorted(event):
		result.append(entry["name"])
	return result


## Calls every handler with `args`. Handlers whose object was freed are dropped.
func run(event: StringName, args: Array = []) -> void:
	for entry: Dictionary in _sorted(event):
		var callable: Callable = entry["callable"]
		if callable.is_valid():
			callable.callv(args)
		else:
			remove(event, entry["name"])


## Passes `value` through every handler; each receives it first, then `args`,
## and returns the new value.
func filter(event: StringName, value: Variant, args: Array = []) -> Variant:
	for entry: Dictionary in _sorted(event):
		var callable: Callable = entry["callable"]
		if callable.is_valid():
			value = callable.callv([value] + args)
		else:
			remove(event, entry["name"])
	return value


## A snapshot, so handlers may add or remove handlers while running: an
## array never changed once made.
func _sorted(event: StringName) -> Array:
	var cached: Variant = _run_order.get(event)
	if cached != null:
		return cached
	var registered: Array = _events.get(event, [])
	var entries := registered.duplicate()
	entries.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return (
				a["priority"] < b["priority"]
				or (a["priority"] == b["priority"] and a["order"] < b["order"])
			)
	)
	_run_order[event] = entries
	return entries
