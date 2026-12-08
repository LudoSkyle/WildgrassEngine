## Who moves the walkers that move by themselves (feature 21): each one's
## mover, the routes commands impose on them and the paths they walk
## (feature 22). The events service owns it; it holds the service weakly.
extends RefCounted

const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Mover := preload("res://addons/wildgrass/events/mover.gd")
const _Path := preload("res://addons/wildgrass/events/path.gd")

## Who moves each walker moving by itself or along a route imposed.
var _movers: Dictionary[WgWalker, _Mover] = {}
## Time not yet counted in the paths' ticks.
var _path_time := 0.0
var _hooks: _Hooks
var _service: WeakRef


func _init(service: WgEventsService, hooks: _Hooks) -> void:
	_service = weakref(service)
	_hooks = hooks


## Has `walker` (the player or an event) follow `route` now; its own way of
## moving waits until the route ends.
func force_route(walker: WgWalker, route: WgMoveRoute) -> void:
	var mover := _mover_of(walker)
	_events().walkers.drive(walker, mover.drive)
	mover.force(route)


## True while a walker follows a route a command imposed, or a path.
func any_forced_route() -> bool:
	prune()
	for mover: _Mover in _movers.values():
		if mover.forced != null or mover.path != null:
			return true
	return false


## True while `walker` follows a route a command imposed, or a path.
func is_forced(walker: WgWalker) -> bool:
	prune()
	var mover := _movers.get(walker) as _Mover
	return mover != null and (mover.forced != null or mover.path != null)


## Has `walker` walk to `target` (see `WgEventsService.walk_path()`).
func walk_path(walker: WgWalker, target: Variant, options := {}) -> void:
	if walker == null or not (target is Vector2i or target is WgWalker):
		return
	var walking := _Path.new(walker, _hooks, options)
	if target is WgWalker:
		walking.to_walker(target)
	else:
		walking.to_cell(target)
	var mover := _mover_of(walker)
	_events().walkers.drive(walker, mover.drive)
	mover.walk_path(walking)


## The route or the moves of its own of `walker` wait `ticks` of RPG
## Maker's (the reference's character's wait): nothing for a walker with
## neither. In a route's step, the step takes its tick.
func wait_moves(walker: WgWalker, ticks: int) -> void:
	var mover := _movers.get(walker) as _Mover
	if mover != null:
		mover.wait(ticks)


## `walker` takes a step at random within `rect`, its cells counted from its
## map's origin; outside it, a step toward its centre (the mover's
## `step_random_within()`). Its stop between moves starts again if it goes.
func step_random_within(walker: WgWalker, rect: Rect2i) -> void:
	if walker != null:
		_mover_or_new(walker).step_random_within(rect)


## `walker` takes a step at random onto a cell whose tile data `data_name`
## is `value`, if it stands on one (the mover's `step_random_on_tile()`).
func step_random_on_tile(walker: WgWalker, data_name: StringName, value: Variant) -> void:
	if walker != null:
		_mover_or_new(walker).step_random_on_tile(data_name, value)


## `walker` stops following its path, if it has one.
func stop_path(walker: WgWalker) -> void:
	var mover := _movers.get(walker) as _Mover
	if mover == null or mover.path == null:
		return
	mover.end_path()
	route_ended(walker)


## Called by a mover as the route imposed on `walker` ends.
func route_ended(walker: WgWalker) -> void:
	var mover := _movers.get(walker) as _Mover
	if mover != null and not mover.is_needed():
		_movers.erase(walker)
		_events().walkers.undrive(walker)


## Runs `source`, a route step's script, for `walker` at once: it does not
## wait for it.
func run_step_script(walker: WgWalker, source: String) -> void:
	var events := _events()
	var map := _map_of(walker)
	var place := (
		"%s %s, a route's step" % [events.maps.id_of(map) if map != null else &"", walker.name]
	)
	var made := events.scripts.make(source, false, place, events, null, walker as WgEvent, {})
	if made != null:
		made.moving = walker
		made.call(&"run")


## Moves `event` as its page says: a mover while it moves by itself,
## else its page's pace; a route imposed on it ends.
func set_moves(event: WgEvent) -> void:
	var walkers := _events().walkers
	var moved: WgWalker = event
	var mover := _movers.get(moved) as _Mover
	if (
		event.page != null and event.page.move_type != WgEventPage.MoveType.FIXED
		or mover != null and mover.path != null
	):
		if mover == null:
			mover = _Mover.new(_events(), event)
			_movers[moved] = mover
		mover.set_page(event.page)
		walkers.drive(event, mover.drive)
		return
	if mover != null:
		_movers.erase(moved)
		walkers.undrive(event)
	event.pace = _Mover.pace_of(event.page.move_speed) if event.page != null else 0.0


## The paths' ticks, at RPG Maker's 60 a second: one ended stops.
func advance(delta: float) -> void:
	_path_time += delta
	while _path_time >= _Mover.TICK * 0.999:
		_path_time -= _Mover.TICK
		for walker: WgWalker in _movers.keys():
			var mover := _movers[walker]
			if mover.path == null:
				continue
			mover.path.tick()
			if mover.path.ended:
				stop_path(walker)


## Forgets the movers of walkers freed with their map. A typed dictionary
## cannot erase a freed key: the living are kept instead.
func prune() -> void:
	if _movers.keys().all(func(walker: Variant) -> bool: return is_instance_valid(walker)):
		return
	var living: Dictionary[WgWalker, _Mover] = {}
	for walker: Variant in _movers.keys():
		if is_instance_valid(walker):
			living[walker] = _movers[walker]
	_movers = living


## Ends every route imposed and every path; the events' own ways of moving
## stay: a game loaded after its map is built keeps its characters walking.
func stop_all() -> void:
	var walkers := _events().walkers
	for walker: Variant in _movers.keys():
		# A freed key cannot even be read in a typed dictionary.
		if not is_instance_valid(walker):
			continue
		var mover := _movers[walker] as _Mover
		mover.end_path()
		mover.forced = null
		if not mover.is_needed():
			walkers.undrive(walker)
	prune()
	for walker: WgWalker in _movers.keys():
		if not _movers[walker].is_needed():
			_movers.erase(walker)


## The mover of `walker`, made if it has none.
func _mover_of(walker: WgWalker) -> _Mover:
	var mover := _movers.get(walker) as _Mover
	if mover == null:
		mover = _Mover.new(_events(), walker)
		_movers[walker] = mover
	return mover


## The mover of `walker`, or one made for this move and not kept: a walker
## that does not move by itself has none to keep.
func _mover_or_new(walker: WgWalker) -> _Mover:
	var mover := _movers.get(walker) as _Mover
	return mover if mover != null else _Mover.new(_events(), walker)


func _events() -> WgEventsService:
	return _service.get_ref() as WgEventsService


static func _map_of(node: Node) -> WgMap:
	var at := node
	while at != null and not at is WgMap:
		at = at.get_parent()
	return at as WgMap
