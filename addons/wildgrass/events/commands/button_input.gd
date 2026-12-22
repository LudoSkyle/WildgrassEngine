## RPG Maker's Button Input Processing: the list waits for a button pressed,
## from the frame after this one, then sets variable `variable` to its number
## in `buttons` (an input action -> its number; RPG Maker's: 2 down, 4 left,
## 6 right, 8 up, 12 cancel, 13 the action key). Two pressed in one frame:
## the last of `buttons`. An action the project has not is logged, never
## pressed.
class_name WgEventButtonInput
extends WgEventCommand

@export var variable := 1
@export var buttons: Dictionary[StringName, int] = {
	&"ui_down": 2,
	&"ui_left": 4,
	&"ui_right": 6,
	&"ui_up": 8,
	&"ui_cancel": 12,
	&"ui_accept": 13,
}


func run(running: _Run) -> bool:
	var story := running.story
	var key := StringName("variable_%d" % variable)
	var listened: Dictionary[StringName, int] = {}
	for action: StringName in buttons:
		if InputMap.has_action(action):
			listened[action] = buttons[action]
		else:
			running.log.error(&"events", "button input: no action '%s'" % action)
	var asked := Engine.get_process_frames()
	running.hold(
		func() -> bool:
			if Engine.get_process_frames() == asked:
				return true
			var pressed := 0
			for action: StringName in listened:
				if Input.is_action_just_pressed(action):
					pressed = listened[action]
			if pressed == 0:
				return true
			story.set_value(key, pressed)
			return false
	)
	return true
