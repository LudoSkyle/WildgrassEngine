## Entries in order, each an id, a text, a callable awaited, a story
## condition and a test of what it is shown for: the pause menu's, the
## title's choices, the party screen's choices of a Pokémon, the bag's of an
## item.
extends RefCounted

const _Story := preload("res://addons/wildgrass/story/story.gd")

var _story: _Story
## Each {"id", "text", "callable", "condition", "before", "test"}, in order.
var _entries: Array[Dictionary] = []


func _init(story: _Story) -> void:
	_story = story


## Adds an entry before `before` (the last one if it is not there). An id
## taken again replaces that entry where it stands. `test`, if given, is
## asked what the entry is shown for (`shown(subject)`): true shows it.
func add(
	id: StringName,
	text: String,
	callable: Callable,
	condition: String,
	before: StringName,
	test := Callable()
) -> void:
	var entry := {
		"id": id,
		"text": text,
		"callable": callable,
		"condition": condition,
		"before": before,
		"test": test
	}
	var at := _index(id)
	if at >= 0:
		_entries[at] = entry
		return
	var place := _index(before)
	if place < 0:
		_entries.append(entry)
	else:
		_entries.insert(place, entry)


func remove(id: StringName) -> bool:
	var at := _index(id)
	if at < 0:
		return false
	_entries.remove_at(at)
	return true


## Every entry's id, in order.
func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for entry: Dictionary in _entries:
		found.append(entry["id"])
	return found


## The entries whose condition holds now and whose test, if any, is true
## of `subject`, in order.
func shown(subject: Variant = null) -> Array[Dictionary]:
	return _entries.filter(
		func(entry: Dictionary) -> bool:
			var test: Callable = entry["test"]
			return (
				(
					str(entry["condition"]).is_empty()
					or (_story != null and _story.check(entry["condition"]))
				)
				and (not test.is_valid() or bool(test.call(subject)))
			)
	)


func _index(id: StringName) -> int:
	for index in _entries.size():
		if _entries[index]["id"] == id:
			return index
	return -1
