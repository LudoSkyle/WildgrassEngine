## What tests and sets the story's values in a Studio event (feature 10
## quater): a page's condition, a conditional branch (111) and the operand
## of a variables command (122), Studio's items read by number. The
## commands of the events reader own it; it holds the reader weakly.
extends RefCounted

const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")

var _events: WeakRef
var _items: Dictionary[int, StringName] = {}


## A page's condition as a story condition.
static func condition_of(condition: Dictionary) -> String:
	var terms: Array[String] = []
	for key: String in ["switch1", "switch2"]:
		if condition.get(key + "_valid", false):
			terms.append("switch_%d" % int(condition.get(key + "_id", 0)))
	if condition.get("variable_valid", false):
		terms.append(
			(
				"variable_%d >= %d"
				% [int(condition.get("variable_id", 0)), int(condition.get("variable_value", 0))]
			)
		)
	if condition.get("self_switch_valid", false):
		terms.append("local:%s" % str(condition.get("self_switch_ch", "A")))
	return ", ".join(terms)


func _init(events: _StudioEvents) -> void:
	_events = weakref(events)


## Conditional Branch (111) as `WgEventIf`; one the engine does not test
## yet is unsupported, counted by what it tests.
func conditional_branch(p: Array) -> WgEventIf:
	var events := _reader()
	var made := WgEventIf.new()
	match int(p[0]):
		0:
			made.kind = WgEventIf.Kind.SWITCH
			made.number = int(p[1])
			made.on = int(p[2]) == 0
		1:
			made.kind = WgEventIf.Kind.VARIABLE
			made.number = int(p[1])
			made.against_variable = int(p[2]) != 0
			made.value = int(p[3])
			made.comparison = clampi(int(p[4]), 0, 5) as WgEventIf.Comparison
		2:
			made.kind = WgEventIf.Kind.LOCAL_SWITCH
			made.letter = str(p[1])
			made.on = int(p[2]) == 0
		3:
			made.kind = WgEventIf.Kind.TIMER
			made.value = int(p[1])
			made.on = int(p[2]) == 0
		6:
			made.kind = WgEventIf.Kind.FACING
			made.number = int(p[1])
			made.direction = _StudioEvents.DIRECTIONS.get(int(p[2]), Vector2i.DOWN)
		7:
			made.kind = WgEventIf.Kind.MONEY
			made.value = int(p[1])
			made.on = int(p[2]) == 0
		8:
			made.kind = WgEventIf.Kind.ITEM
			made.item = item_of(int(p[1]))
		11:
			made.kind = WgEventIf.Kind.KEY
			made.action = _StudioEvents.BUTTONS.get(int(p[1]), &"ui_accept")
		12:
			var source := events.translated(str(p[1]), true)
			if source.is_empty():
				made.kind = WgEventIf.Kind.UNSUPPORTED
				made.about = "a script to write: %s" % events.to_write(str(p[1]))
				var what := "condition: script %s" % events.script_method(str(p[1]))
				events.raw_counts[what] = events.raw_counts.get(what, 0) + 1
			else:
				made.kind = WgEventIf.Kind.SCRIPT
				made.source = source
		_:
			var what: String = (
				"script %s" % events.script_method(str(p[1]))
				if int(p[0]) == 12
				else (
					["actor", "enemy", "", "", "", "", "weapon", "armor"][clampi(
						int(p[0]) - 4, 0, 7
					)]
					+ " condition"
				)
			)
			made.kind = WgEventIf.Kind.UNSUPPORTED
			made.about = what
			events.raw_counts["condition: " + what] = (
				events.raw_counts.get("condition: " + what, 0) + 1
			)
	return made


## Control Variables (122) as `WgEventSetVariables`; an operand the engine
## does not read yet is unsupported, counted.
func control_variables(p: Array) -> WgEventSetVariables:
	var events := _reader()
	var made := WgEventSetVariables.new()
	made.first = int(p[0])
	made.last = int(p[1])
	made.operation = clampi(int(p[2]), 0, 5) as WgEventSetVariables.Operation
	var operands := WgEventSetVariables.Operand
	match int(p[3]):
		0:
			made.operand = operands.CONSTANT
			made.value = int(p[4])
		1:
			made.operand = operands.VARIABLE
			made.value = int(p[4])
		2:
			made.operand = operands.RANDOM
			made.value = int(p[4])
			made.value_max = int(p[5])
		3:
			made.operand = operands.ITEM
			made.item = item_of(int(p[4]))
		6:
			made.operand = operands.CHARACTER
			made.value = int(p[4])
			made.character_value = clampi(int(p[5]), 0, 5) as WgEventSetVariables.Of
		7:
			made.operand = operands.GAME
			made.game_value = clampi(int(p[4]), 0, 6) as WgEventSetVariables.Game
		_:
			made.operand = operands.UNSUPPORTED
			made.about = "actor" if int(p[3]) == 4 else "enemy"
			events.raw_counts["operand: " + made.about] = (
				events.raw_counts.get("operand: " + made.about, 0) + 1
			)
	return made


## The item numbered `id` in Studio, by its dbSymbol.
func item_of(id: int) -> StringName:
	if _items.is_empty():
		var folder := _reader().data_folder.path_join("Studio/items")
		for file in (
			DirAccess.get_files_at(folder)
			if DirAccess.dir_exists_absolute(folder)
			else PackedStringArray()
		):
			var parsed: Variant = (
				JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
				if file.ends_with(".json")
				else null
			)
			var item: Dictionary = parsed if parsed is Dictionary else {}
			if item.has("id"):
				_items[int(item["id"])] = StringName(str(item.get("dbSymbol", "")))
	return _items.get(id, StringName("item_%d" % id))


func _reader() -> _StudioEvents:
	return _events.get_ref() as _StudioEvents
