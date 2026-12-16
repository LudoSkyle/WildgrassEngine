## The steps of a Studio move route (feature 10 quater): each of RPG Maker's
## route commands as the engine's `WgMoveStep`, its sheet, sound and script
## found as the events reader finds them; and the steps of one kind in the
## routes a list sets. The events reader owns it; it holds the reader
## weakly.
extends RefCounted

const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")

var _events: WeakRef


## The route commands of `code` in the routes the commands of `lists` set.
static func route_steps(lists: Array, code: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for list: Variant in lists:
		for command: Variant in list if list is Array else []:
			if command is Dictionary and _StudioEvents.code_of(command) == 209:
				var route: Variant = _StudioEvents.parameters_of(command, [0, {}])[1]
				for step: Variant in (
					(route as Dictionary).get("list", []) if route is Dictionary else []
				):
					if step is Dictionary and _StudioEvents.code_of(step) == code:
						found.append(step)
	return found


func _init(events: _StudioEvents) -> void:
	_events = weakref(events)


## A route's command, its code a step's kind, as the engine's step.
func step_of(command: Dictionary) -> WgMoveStep:
	var events := _reader()
	var step := WgMoveStep.new()
	step.kind = int(command["code"]) as WgMoveStep.Kind
	var p: Array = _StudioEvents.parameters_of(command)
	match step.kind:
		WgMoveStep.Kind.JUMP:
			step.offset = Vector2i(int(p[0]), int(p[1]))
		WgMoveStep.Kind.WAIT, WgMoveStep.Kind.SWITCH_ON, WgMoveStep.Kind.SWITCH_OFF:
			step.value = int(p[0])
		WgMoveStep.Kind.SPEED, WgMoveStep.Kind.FREQUENCY, WgMoveStep.Kind.OPACITY:
			step.value = int(p[0])
		WgMoveStep.Kind.BLENDING:
			step.value = int(p[0])
		WgMoveStep.Kind.GRAPHIC:
			var sheet := str(p[0])
			step.sheet = (
				events.texture_of.call(events.sheet_path(sheet)) if not sheet.is_empty() else null
			)
			step.direction = _StudioEvents.DIRECTIONS.get(int(p[2]), Vector2i.DOWN)
			step.pattern = int(p[3])
		WgMoveStep.Kind.SOUND:
			var sound: Dictionary = p[0] if p[0] is Dictionary else {}
			var source := _StudioEvents.sound_file(
				events.data_folder, "se", str(sound.get("name", ""))
			)
			if source.is_empty() or not _StudioSounds.is_played(source):
				events.raw_counts["route: a sound with no file Godot plays"] = (
					events.raw_counts.get("route: a sound with no file Godot plays", 0) + 1
				)
			else:
				step.sound = StringName(_StudioSounds.game_file(source))
			step.volume = int(sound.get("volume", 100))
			step.pitch = int(sound.get("pitch", 100))
		WgMoveStep.Kind.CALL:
			step.call = events.translated(str(p[0]), false)
			if step.call.is_empty():
				step.original = str(p[0])
				var what := "route script %s" % events.script_method(step.original)
				events.raw_counts[what] = events.raw_counts.get(what, 0) + 1
	return step


func _reader() -> _StudioEvents:
	return _events.get_ref() as _StudioEvents
