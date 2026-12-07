## What the player does that starts an event (feature 21): the action key,
## a step onto one, a step bumping into one. The events service owns it; it
## holds the service weakly.
extends RefCounted

var _service: WeakRef


func _init(service: WgEventsService) -> void:
	_service = weakref(service)


## The action key: the event the player faces (across a counter too), an
## action one or one that starts when bumped into, else an action one under
## the player that can be stepped on. True if one starts.
func by_action(walker: WgWalker) -> bool:
	var events := _events()
	if events.main.is_running():
		return false
	var cell := walker.cell + walker.facing
	for at: Vector2i in [cell, cell + walker.facing]:
		for event in _at(at):
			if (
				(event.page.trigger == WgEventPage.Trigger.ACTION or _touched_by(event))
				and not event.is_stepped_on()
			):
				events.start(event)
				return true
		if at == cell and events.tiles.data(cell, &"counter") != true:
			break
	for event in _at(walker.cell):
		if event.page.trigger == WgEventPage.Trigger.ACTION and event.is_stepped_on():
			events.start(event)
			return true
	return false


## A step of the traveller ends on its cell: an event stepped on there
## starts. True if one does.
func touch_here(walker: WgWalker) -> bool:
	var events := _events()
	if events.main.is_running():
		return false
	for event in _at(walker.cell):
		if _touched_by(event) and event.is_stepped_on():
			events.start(event)
			return true
	return false


## A step of the traveller toward `direction` failed: an event it bumps into
## there starts. True if one does.
func touch_there(walker: WgWalker, direction: Vector2i) -> bool:
	var events := _events()
	if events.main.is_running():
		return false
	for event in _at(walker.cell + direction):
		if _touched_by(event) and not event.is_stepped_on():
			events.start(event)
			return true
	return false


## The events showing on `cell`, on any map shown. A moving event is on the
## cell its step goes to from the step's start, never on the one it leaves;
## one in the air is on none.
func _at(cell: Vector2i) -> Array[WgEvent]:
	var found: Array[WgEvent] = []
	for event in _events().shown():
		if event.page != null and event.destination == cell and not event.is_jumping:
			found.append(event)
	return found


func _events() -> WgEventsService:
	return _service.get_ref() as WgEventsService


static func _touched_by(event: WgEvent) -> bool:
	return event.page.trigger in [WgEventPage.Trigger.TOUCH, WgEventPage.Trigger.EVENT_TOUCH]
