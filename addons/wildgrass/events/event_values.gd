## The game's values a list reads (feature 21): the timer, and the map,
## the money and the play time for a variable. The events service owns it;
## it holds the service weakly.
extends RefCounted

var _service: WeakRef


func _init(service: WgEventsService) -> void:
	_service = weakref(service)


## The timer's seconds, or null while it is off.
func timer_seconds() -> Variant:
	_events().report_unsupported("the timer")
	return null


func game_value(which: int) -> int:
	var events := _events()
	match which:
		WgEventSetVariables.Game.MAP_ID:
			var digits := String(events.maps.current_id).right(3)
			return int(digits) if digits.is_valid_int() else 0
		WgEventSetVariables.Game.MONEY:
			return events.money()
		WgEventSetVariables.Game.PLAY_TIME:
			return int(events.clock.seconds) if events.clock != null else 0
	events.report_unsupported("game value %s" % WgEventSetVariables.Game.keys()[which])
	return 0


func _events() -> WgEventsService:
	return _service.get_ref() as WgEventsService
