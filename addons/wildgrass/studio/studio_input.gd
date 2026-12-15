## Studio's keys as its scripts read them (`Input.press?`, `Input.trigger?`):
## each button's action, `studio_keys.gd`'s. A button with none (START,
## SELECT…) is reported, never held. The Studio layer's; nothing of the
## engine depends on it.
extends RefCounted

const _StudioKeys := preload("res://addons/wildgrass/studio/studio_keys.gd")

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)


## True while Studio's `button` is held (`Input.press?`).
func press(button: Variant) -> bool:
	var action := _action(button)
	return not action.is_empty() and Input.is_action_pressed(action)


## True in the frame Studio's `button` is pressed (`Input.trigger?`).
func trigger(button: Variant) -> bool:
	var action := _action(button)
	return not action.is_empty() and Input.is_action_just_pressed(action)


func _action(button: Variant) -> String:
	var action := _StudioKeys.action_of(button)
	if not action.is_empty() and InputMap.has_action(action):
		return action
	var events: WgEventsService = _events.get_ref()
	if events != null:
		events.report_unsupported("Studio's button %s" % str(button).to_upper())
	return ""
