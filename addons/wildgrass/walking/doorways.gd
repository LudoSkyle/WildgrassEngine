## The traveller going through a door that opens (`WgDoor.opens()`): the
## door opens before the step onto it, the traveller goes in and is hidden,
## it shuts, then its warp starts. Arriving at such a door, the traveller
## comes out of it once the map shows, and it shuts behind. The walkers
## service owns it; it holds the service weakly.
extends RefCounted

var _service: WeakRef
## The door the traveller comes out of once the map shows; null: none.
var _leaving: WgDoor
## The traveller, while hidden behind a door.
var _hidden: WgWalker
## Counts the maps covered: what waited through one ends there.
var _visit := 0


func _init(service: WgWalkersService) -> void:
	_service = weakref(service)
	service.hooks.add(&"step_taken", &"wildgrass_doorways", _step_taken)
	service.maps.covered.connect(_forget)
	service.maps.cleared.connect(_forget)
	service.maps.traveller_arrived.connect(_on_traveller_arrived)


## `walker`, the traveller, ended its step on the contact door `door`: its
## warp, the door shut first if it was opened.
func go_through(walker: WgWalker, door: WgDoor) -> void:
	var walkers := _walkers()
	if not door.is_open:
		walkers.maps.use(door)
		return
	var hold := walkers.occupy(walker, self)
	_hide(walker)
	if await _move(door, false) and await walkers.maps.use(door):
		return
	# Its warp refused (no such map): the traveller stands on the door.
	_show()
	if is_instance_valid(walker):
		walkers.release(walker, hold)


## The map shows: the traveller comes out of the door it arrived at.
func come_out() -> void:
	var door := _leaving
	_leaving = null
	var walkers := _walkers()
	var walker := walkers.maps.traveller as WgWalker
	if door == null or walker == null:
		return
	var visit := _visit
	var hold := walkers.occupy(walker, self)
	var opened := await _move(door, true)
	if visit != _visit or not is_instance_valid(walker):
		return
	_show()
	if opened and walker.step(door.way_out()):
		await walker.step_finished
	if visit != _visit or not is_instance_valid(walker):
		return
	walkers.release(walker, hold)
	if is_instance_valid(door):
		_move(door, false)


## The player's step toward a door that opens: held, the door opens, then it
## steps, walking.
func _step_taken(taken: bool, walker: WgWalker, direction: Vector2i) -> bool:
	var walkers := _walkers()
	if taken or walker != walkers.maps.traveller or walker.is_moving:
		return taken
	var door := walkers.door_at(walker.cell + direction)
	if door == null or not door.opens() or not walker.can_step(direction):
		return taken
	_go_in(walker, door, direction)
	return true


func _go_in(walker: WgWalker, door: WgDoor, direction: Vector2i) -> void:
	var walkers := _walkers()
	var hold := walkers.occupy(walker, self)
	walker.turn(direction)
	var opened := await _move(door, true)
	if not is_instance_valid(walker):
		return
	# Let go once it steps: its end on the door holds it again.
	var stepped := opened and walker.step(direction)
	walkers.release(walker, hold)
	if opened and not stepped:
		_move(door, false)


## Opens or shuts `door` and waits for it; false if the map changed or the
## door went meanwhile.
func _move(door: WgDoor, opening: bool) -> bool:
	var maps := _walkers().maps
	var visit := _visit
	maps.door_moved.emit(door, opening)
	var seconds := door.move(opening)
	if seconds > 0.0:
		await door.get_tree().create_timer(seconds, false).timeout
	else:
		await door.get_tree().process_frame
	if visit != _visit or maps.is_changing or not is_instance_valid(door):
		return false
	door.settle()
	return true


## Under the transition: arrived at a door that opens, the traveller waits
## behind it, hidden. Not while a scene waits: it finds the traveller out.
func _on_traveller_arrived(_direction: Vector2i, point: Node2D) -> void:
	var walkers := _walkers()
	var door := point as WgDoor
	var walker := walkers.maps.traveller as WgWalker
	if door == null or walker == null or not door.opens() or _scene_waits():
		return
	var at := walkers.tiles.cell_of(door.global_position)
	if walkers.tiles.cell_of(walker.global_position) != at + door.way_out():
		return
	walker.global_position = walkers.tiles.center_of(at)
	_hide(walker)
	_leaving = door


## True if a list holds the player, or an event of the map starts by itself.
func _scene_waits() -> bool:
	var events := _walkers().events
	if events == null:
		return false
	if events.main.is_running():
		return true
	for event in events.events_of(events.maps.current):
		if (
			event.page != null
			and event.page.trigger == WgEventPage.Trigger.AUTORUN
			and not event.page.commands.is_empty()
		):
			return true
	return false


func _hide(walker: WgWalker) -> void:
	if walker.visible:
		walker.visible = false
		_hidden = walker


func _show() -> void:
	if is_instance_valid(_hidden):
		_hidden.visible = true
	_hidden = null


func _forget() -> void:
	_visit += 1
	_leaving = null
	_show()


func _walkers() -> WgWalkersService:
	return _service.get_ref() as WgWalkersService
