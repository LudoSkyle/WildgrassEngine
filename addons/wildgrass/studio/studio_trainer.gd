## The player as a trainer, as Studio's scripts see it (`$trainer`, feature
## 24): its name, its gender. The Studio layer's.
extends RefCounted

## Studio's switch on while a girl is played.
const GENDER_SWITCH := &"switch_1"

## The name of the one played.
var name: String:
	get:
		var trainer := _trainer()
		return trainer.name if trainer != null else ""
	set(value):
		var trainer := _trainer()
		if trainer != null:
			trainer.name = str(value)

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)


## A girl played (true) or a boy. Written through Studio's gender switch,
## which the trainer holds once Studio is installed, so that what reads the
## switch hears of it.
func define_gender(playing_girl: bool) -> void:
	var events: WgEventsService = _events.get_ref()
	var story: WgStoryService = events.story if events != null else null
	if story != null:
		if playing_girl:
			story.set_flag(GENDER_SWITCH)
		else:
			story.clear_flag(GENDER_SWITCH)
	var trainer := _trainer()
	if trainer != null:
		trainer.girl = playing_girl


func set_gender(playing_girl: bool) -> void:
	define_gender(playing_girl)


func _trainer() -> WgTrainerService:
	var events: WgEventsService = _events.get_ref()
	return events.trainer if events != null else null
