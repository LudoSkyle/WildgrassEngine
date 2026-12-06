## The player's hold while the list holding the player runs (feature 21):
## the event that list runs for, locked facing the player, and the hold on
## the player, released as the list ends. The events service owns it; it
## holds the service weakly.
extends RefCounted

const _Run := preload("res://addons/wildgrass/events/event_run.gd")

## The event the main list runs for, when the player started it.
var _locked: WgEvent
## The player's hold while the main list runs: [walker, number].
var _hold: Array = []
var _service: WeakRef


func _init(service: WgEventsService) -> void:
	_service = weakref(service)


## Called by a run as it ends.
func run_finished(run: _Run) -> void:
	if run != _events().main:
		return
	unlock()


## The `lists` part of a saved game: nothing is kept, its restore and reset
## stop all (`WgEventsService.stop_all()`).
func state() -> Dictionary:
	return {}


## `event` runs the main list for the player: it turns to the player and
## stays until the list ends.
func lock(event: WgEvent) -> void:
	_locked = event
	event.lock(_events().maps.traveller as Node2D)


## The event locked goes free and the player's hold ends.
func unlock() -> void:
	if _locked != null and is_instance_valid(_locked):
		_locked.unlock()
	forget()


## Forgets the event locked (freed with its map) and ends the player's
## hold.
func forget() -> void:
	_locked = null
	release_player()


func hold_player() -> void:
	var events := _events()
	var walkers := events.walkers
	var player := events.maps.traveller as WgWalker
	if player == null or (not _hold.is_empty() and _hold[0] == player and walkers.is_busy(player)):
		return
	_hold = [player, walkers.occupy(player, events)]


func release_player() -> void:
	if _hold.is_empty():
		return
	if is_instance_valid(_hold[0]):
		_events().walkers.release(_hold[0], _hold[1])
	_hold = []


func _events() -> WgEventsService:
	return _service.get_ref() as WgEventsService
