## The lists' messages as a saved game keeps them (feature 21): where they
## show, whether with their frame, and their frame until changed, as the
## reference's system keeps its text options and its skin. Their font until
## changed is not kept, as the reference's window does not keep it. The
## events service owns it; it holds the service weakly.
extends RefCounted

const PLACES: Array[String] = ["top", "middle", "bottom"]

var _service: WeakRef


func _init(service: WgEventsService) -> void:
	_service = weakref(service)


## The `messages` part of a saved game.
func state() -> Dictionary:
	var events: WgEventsService = _service.get_ref()
	if events == null:
		return {}
	return {
		"place": events.message_place,
		"frame": events.message_frame,
		"style": events.message_style,
	}


## Puts a saved game's back: a place not known is the bottom.
func restore(saved: Dictionary) -> void:
	var events: WgEventsService = _service.get_ref()
	if events == null:
		return
	var place := str(saved.get("place", "bottom"))
	events.message_place = place if place in PLACES else "bottom"
	events.message_frame = bool(saved.get("frame", true))
	events.message_style = str(saved.get("style", ""))


## A new game's: at the bottom, with their frame, the player's.
func reset() -> void:
	restore({})
