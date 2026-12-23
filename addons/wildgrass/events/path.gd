## A walker finding its way to a cell or to another walker, then walking it
## (feature 22, step 5), as the reference's path requests: the search runs
## over a few ticks, the cheapest way first (a cell costs 10, or what the
## `path_cost(cost, cell, walker)` filter hook says; going on straight costs
## one less); once found, the walker walks it, and the path is searched
## again when its way is blocked or the walker it goes to moves. Its last step
## is the one that brings the walker within `radius` cells of its target
## (`away`: farther than `radius` from it, fleeing it; `edge`: on or past the
## line of its target cell that way): it ends once that step does, or when no
## way is found and no try is left. The events service owns it
## and ticks it; the walker's mover walks it.
extends RefCounted

## What the request is doing.
enum State { SEARCH, WATCH, WAIT, RELOAD }

## Cells looked at in a tick, at most.
const CELLS_PER_TICK := 150
## Time a tick's search may take, at most, in microseconds.
const TICK_BUDGET_USEC := 4000
## Searches when none is found, by default.
const TRIES := 5
## Ticks waited before searching again when none was found.
const RETRY_TICKS := 60
## Steps ahead watched for something in the way.
const LOOK_AHEAD := 9
## A cell's cost when no hook says otherwise.
const COST := 10
## The directions tried from each cell, in the reference's order.
const DIRECTIONS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
## A target walker this far away (cells) is watched less closely.
const FAR := 15
## ...and is followed again only once it moved this far.
const FAR_MOVE := 10

var walker: WgWalker
## Time a tick's search may take, in microseconds: one cell at least.
var tick_budget_usec := TICK_BUDGET_USEC
## The cell to reach (world cells), unless `target` is set.
var target_cell := Vector2i.ZERO
## The walker to reach, or null.
var target: WgWalker
var radius := 0
## Fleeing the target: reached once farther than `radius` cells from it.
var away := false
## A way (`Vector2i.UP` toward the top…): reached on or past the target
## cell's line that way, whatever the cell along it; zero: the target itself.
var edge := Vector2i.ZERO
## Searches left when none is found; -1: as many as needed.
var tries := TRIES
var running := false
var state := State.SEARCH
## The directions to walk; empty while searching.
var steps: Array[Vector2i] = []
var index := 0
## True once its target is reached, its last step maybe still under way: no
## other is taken.
var arrived := false
## True once it ended: reached, or given up.
var ended := false

var _hooks: WgHooksService
var _tries := TRIES
var _wait := 0
## The cheapest cells not yet looked at: [cost, Vector3i(x, y, level), direction from the last].
var _open: Array[Array] = []
## Cells looked at: Vector3i -> [the cell before, direction].
var _closed: Dictionary[Vector3i, Array] = {}
## The cells in `_open`, to tell at once.
var _opened: Dictionary[Vector3i, bool] = {}
## Where the search starts.
var _start := Vector3i.ZERO
## Where the target walker was last seen.
var _seen := Vector2i.ZERO


func _init(moved: WgWalker, hooks: WgHooksService, options: Dictionary) -> void:
	walker = moved
	_hooks = hooks
	radius = maxi(int(options.get("radius", 0)), 0)
	running = bool(options.get("running", false))
	away = bool(options.get("away", false))
	var way: Variant = options.get("edge")
	edge = way if way is Vector2i else Vector2i.ZERO
	var given: Variant = options.get("tries", TRIES)
	tries = -1 if given is StringName or given is String or int(given) < 0 else int(given)
	_tries = tries
	_reload()


## Goes to `cell` (world cells).
func to_cell(cell: Vector2i) -> void:
	target_cell = cell
	target = null


## Goes to `other`.
func to_walker(other: WgWalker) -> void:
	target = other
	_seen = other.destination


## True while it waits for its way: searching.
func is_pending() -> bool:
	return steps.is_empty() and state != State.WATCH


## A tick of the reference's request: reached, it ends; else it searches,
## watches its way, or waits to search again.
func tick() -> void:
	if ended:
		return
	if target != null and not is_instance_valid(target):
		ended = true
		return
	# Better than the reference, whose path ends as its last step starts: what
	# waits for it would find the walker moving, a turn refused.
	if arrived or _reached(walker.destination):
		arrived = true
		ended = not walker.is_moving
		return
	match state:
		State.SEARCH:
			_search()
		State.WATCH:
			if not walker.is_moving:
				watch()
		State.WAIT:
			_wait -= 1
			if _wait <= 0:
				state = State.RELOAD
		State.RELOAD:
			_reload()


## The next direction to walk, or zero.
func next_step() -> Vector2i:
	return steps[index] if index < steps.size() else Vector2i.ZERO


func _reached(cell: Vector2i) -> bool:
	var goal := target.destination if target != null else target_cell
	if edge != Vector2i.ZERO:
		var past := cell - goal
		return past.x * edge.x + past.y * edge.y >= 0
	var gap := absi(goal.x - cell.x) + absi(goal.y - cell.y)
	return gap > radius if away else gap <= radius


func _reload() -> void:
	steps.clear()
	index = 0
	# From where its step under way ends, as the reference's cell.
	_start = Vector3i(walker.destination.x, walker.destination.y, walker.destination_level)
	_open = [[0, _start, Vector2i.ZERO]]
	_closed = {}
	_closed[_start] = []
	_opened = {}
	state = State.SEARCH


func _search() -> void:
	if target != null and _target_moved():
		state = State.RELOAD
		return
	var started := Time.get_ticks_usec()
	for _cell in CELLS_PER_TICK:
		# The reference's count of cells, but never more than a slice of a
		# frame: a big map's cells cost more here, the way found a tick later.
		if _cell > 0 and Time.get_ticks_usec() - started > tick_budget_usec:
			return
		var found: Variant = _look()
		if found is bool:
			if not found:
				if tries < 0 or _tries - 1 > 0:
					_tries = _tries - 1 if tries >= 0 else _tries
					state = State.WAIT
					_wait = RETRY_TICKS
				else:
					ended = true
				return
			continue
		_tries = tries
		steps = found
		index = 0
		state = State.WATCH
		return


## Looks at the cheapest open cell: its way (an Array) once a cell next to
## it is reached; false when none is left; true to go on.
func _look() -> Variant:
	if _open.is_empty():
		return false
	var node: Array = _open.pop_front()
	var here: Vector3i = node[1]
	_opened.erase(here)
	if not _closed.has(here):
		_closed[here] = [node[3], node[2]] if node.size() > 3 else []
	for direction in DIRECTIONS:
		var after: Variant = _move(here, direction)
		if after == null:
			continue
		var next: Vector3i = after
		if next == _start:
			continue
		if _reached(Vector2i(next.x, next.y)):
			_closed[next] = [here, direction]
			return _way(next)
		if _closed.has(next) or _opened.has(next):
			continue
		var cost: int = (
			node[0] + _cost(Vector2i(next.x, next.y)) - (1 if node[2] == direction else 0)
		)
		var at := 0
		while at < _open.size() and _open[at][0] < cost:
			at += 1
		_open.insert(at, [cost, next, direction, here])
		_opened[next] = true
	return true


## Where a step `direction` from `here` lands, jumps included, or null.
func _move(here: Vector3i, direction: Vector2i) -> Variant:
	var tiles: WgTilesService = walker.walkers.tiles
	var cell := Vector2i(here.x, here.y)
	var after := cell + direction
	if walker.jumps and tiles.is_ledge(cell, direction, here.z):
		if not tiles.can_jump(cell, direction, here.z, walker):
			return null
		var landing := after + direction
		return Vector3i(landing.x, landing.y, tiles.level_after(after, direction, here.z))
	if tiles.can_step(cell, direction, here.z, walker):
		var level: int = tiles.level_after(cell, direction, here.z)
		return Vector3i(after.x, after.y, level)
	return null


func _cost(cell: Vector2i) -> int:
	return int(_hooks.filter(&"path_cost", COST, [cell, walker])) if _hooks != null else COST


## The directions from the start to `cell`.
func _way(cell: Vector3i) -> Array[Vector2i]:
	var way: Array[Vector2i] = []
	var key := cell
	while not (_closed[key] as Array).is_empty():
		way.push_front(_closed[key][1])
		key = _closed[key][0]
	return way


## Asked by its mover on its cell, before each step: the target walker
## moved, or its way blocked within `LOOK_AHEAD` steps: searched again
## (false).
func watch() -> bool:
	if state != State.WATCH:
		return false
	if target != null and _target_moved() or _blocked():
		state = State.RELOAD
		return false
	return true


func _target_moved() -> bool:
	var at := target.destination
	var here := walker.cell
	if absi(at.x - here.x) + absi(at.y - here.y) > FAR:
		if absi(_seen.x - at.x) + absi(_seen.y - at.y) > FAR_MOVE:
			_seen = at
			return true
		return false
	var moved := _seen != at
	_seen = at
	return moved


func _blocked() -> bool:
	var here := Vector3i(walker.cell.x, walker.cell.y, walker.level)
	for at in range(index, mini(steps.size(), index + LOOK_AHEAD)):
		var after: Variant = _move(here, steps[at])
		if after == null:
			return true
		here = after
	return false
