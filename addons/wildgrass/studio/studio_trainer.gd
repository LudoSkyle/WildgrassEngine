## The player as a trainer, as Studio's scripts see it (`$trainer`, feature
## 24): its name, its gender. The Studio layer's.
extends RefCounted

## Studio's switch on while a girl is played.
const GENDER_SWITCH := &"switch_1"

## The name of the one played.
var name: String:
	get:
		var trainer := _trainer()
		return str(trainer.get(&"name")) if trainer != null else ""
	set(value):
		var trainer := _trainer()
		if trainer != null:
			trainer.set(&"name", value)

var _events: WeakRef


func _init(events: Object) -> void:
	_events = weakref(events)


## A girl played (true) or a boy; Studio's gender switch follows.
func define_gender(playing_girl: bool) -> void:
	var trainer := _trainer()
	if trainer != null:
		trainer.set(&"girl", playing_girl)
	var events: Object = _events.get_ref()
	var story: Object = events.get(&"story") if events != null else null
	if story != null:
		if playing_girl:
			story.call(&"set_flag", GENDER_SWITCH)
		else:
			story.call(&"clear_flag", GENDER_SWITCH)


func set_gender(playing_girl: bool) -> void:
	define_gender(playing_girl)


func _trainer() -> Object:
	var events: Object = _events.get_ref()
	return events.get(&"trainer") if events != null else null
