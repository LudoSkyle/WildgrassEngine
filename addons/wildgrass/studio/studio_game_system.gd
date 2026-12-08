## The game's system as Studio's scripts reach into it (`$game_system`,
## feature 22): the frame of the messages until changed. The Studio layer's;
## nothing of the engine depends on it.
extends RefCounted

## The skin the lists' messages show in from now on (`windowskin_name =
## 'm_22'`), over the player's frame; `null` or empty gives the player's
## back. Read: that skin, else the player's frame.
var windowskin_name: Variant:
	get:
		var events: WgEventsService = _events.get_ref()
		if events == null:
			return ""
		if not events.message_style.is_empty():
			return events.message_style
		return events.dialogue.style if events.dialogue != null else ""
	set(skin):
		var events: WgEventsService = _events.get_ref()
		if events != null:
			events.message_style = str(skin) if skin != null else ""

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)
