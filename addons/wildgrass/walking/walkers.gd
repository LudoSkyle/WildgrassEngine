# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## The walkers in the game: who stands or steps where, so that no two go to the
## same cell, and what they need to walk.
class_name WgWalkersService
extends RefCounted

## A walker's step starts, leaving `cell` toward `direction`.
signal walker_left(walker: WgWalker, cell: Vector2i, direction: Vector2i, running: bool)
## A walker's step is halfway into `cell`: it is in it now.
signal walker_entered(walker: WgWalker, cell: Vector2i)
## A walker comes to `cell`, `how`: `&"step"`, a step (or a slide) starts
## toward it; `&"jump"`, a jump starts toward it; `&"landed"`, a jump ended
## on it; `&"placed"`, it was put there at once (`place_at()`, the
## traveller's arrival).
signal walker_moved(walker: WgWalker, cell: Vector2i, how: StringName)
## `leader` leads another walker, or no one any more (`lead()`, `let_go()`).
signal led_changed(leader: WgWalker)
## The traveller's step or slide ended, its own or a script's; not a
## jump, as the reference's. `counted` as the reference counts the
## player's steps (`traveller_moved()`).
signal traveller_stepped(counted: bool)

## The group of the walkers in the tree.
const GROUP := &"wildgrass_walkers"
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _Tiles := preload("res://addons/wildgrass/tiles/tiles.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Story := preload("res://addons/wildgrass/story/story.gd")
const _Bag := preload("res://addons/wildgrass/bag/bag.gd")
const _Menu := preload("res://addons/wildgrass/menu/menu.gd")

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const WALK_OPTIONS: Array[String] = ["face", "run", "skip_blocked"]
## Cells a path search visits per frame.
const SEARCH_CELLS_PER_FRAME := 25

@warning_ignore("shadowed_global_identifier") var log: _Log
var config: _ConfigRegistry
var hooks: _Hooks
var screens: _ScreenRegistry
var maps: _Maps
var tiles: _Tiles
## Says the tile messages; set once the dialogue service exists.
var dialogue: _Dialogue
## What characters say follows it; set once the story service exists.
var story: _Story
## Events start through it (feature 21); set once the events service exists.
## Held weakly: the events service holds the walkers.
var events: WgEventsService:
	get:
		return _events.get_ref() if _events != null else null
	set(value):
		_events = weakref(value) if value != null else null
## Item balls give through it; set once the bag service exists.
var bag: _Bag
## The pause menu, opened by the player's `menu` action.
var menu: _Menu
## The wild encounters, set by the engine: a step in grass may bring one.
var encounters: WgEncountersService
## The party, whose eggs hatched on a step play there (`encounter_at`).
var party: WgPartyService
## The player runs as it walks, the run action not held (the `auto_run`
## option, feature 10).
var auto_run := false
## True while a battle is played: nobody but the traveller moves by
## themselves then, whatever the config says.
var in_battle: Callable = func() -> bool: return false
## The walkers' chance: whether a step into the deep swamp holds the player,
## and for how many turns. `seed()` fixes it.
var random := RandomNumberGenerator.new()

var _events: WeakRef
## The `movement` config's shadow pictures by path; null: none there.
var _shadow_pictures := {}
## Who drives each driven walker (`drive()`).
var _drivers: Dictionary[WgWalker, Callable] = {}

## Walker -> the [cell, level] pairs it holds: where it stands, and where its
## step goes.
var _held: Dictionary[WgWalker, Array] = {}
## (x, y, level) -> the walkers holding that cell: `at()` asked for each cell
## looked at. Untyped: a freed walker stays until its cell is settled again.
var _by_cell: Dictionary = {}
var _missing_actions: Array[String] = []
## Walker -> [what it interacts with (weakly), the interaction's number].
var _busy: Dictionary[WgWalker, Array] = {}
var _interactions := 0
var _scripts: Dictionary[WgWalker, Walk] = {}
var _still: Dictionary[WgWalker, bool] = {}
## True while a path is searched: characters do not block it, they move.
var _searching := false
## Leader -> the walker it leads (`lead()`). Untyped: a freed walker stays
## a key until pruned.
var _led: Dictionary = {}
## A walker led -> its leader, while its step waits for the one under way.
var _late: Dictionary = {}
## Leader -> the callables its signals call, to disconnect them.
var _lead_calls: Dictionary = {}


## A walk a script asked for, and how it ended.
class Walk:
	signal finished
	var steps: Array[Vector2i] = []
	var index := 0
	var face := true
	var run := false
	var skip_blocked := false
	var waited := 0.0
	var done := false
	var result := false

	func finish(value: bool) -> void:
		if done:
			return
		done = true
		result = value
		finished.emit()


func _init(
	logger: _Log,
	config_registry: _ConfigRegistry,
	hook_registry: _Hooks,
	screen_registry: _ScreenRegistry,
	maps_service: _Maps,
	tiles_service: _Tiles
) -> void:
	log = logger
	config = config_registry
	hooks = hook_registry
	screens = screen_registry
	maps = maps_service
	tiles = tiles_service
	hooks.add(&"can_step", &"wildgrass_walkers", _keep_walkers_apart)
	hooks.add(&"story_term", &"wildgrass_walkers", _story_term)
	hooks.add(&"map_built", &"wildgrass_walkers", _on_map_built)
	maps.map_changed.connect(_on_map_changed)
	maps.cleared.connect(_end_all)


## `faces:<data>` in a story condition: the cell the player faces has that
## tile data set (feature 2); `faces:<data>=<value>`, set to that value.
## `on:<data>` and `on:<data>=<value>`, the cell the player stands on
## (feature 33: a cave, the sea). False without a player.
func _story_term(read: Variant, term: String, _node: Node) -> Variant:
	if read != null or not (term.begins_with("faces:") or term.begins_with("on:")):
		return read
	var player := maps.traveller as WgWalker
	if player == null:
		return false
	var facing := term.begins_with("faces:")
	var parts := term.substr(6 if facing else 3).split("=", true, 1)
	var found: Variant = tiles.data(
		player.cell + (player.facing if facing else Vector2i.ZERO),
		StringName(parts[0].strip_edges())
	)
	if parts.size() > 1:
		return found != null and str(found) == parts[1].strip_edges()
	return _is_set(found)


## True for a tile data other than its layer's default (feature 2).
static func _is_set(found: Variant) -> bool:
	if found == null:
		return false
	if found is Vector2 or found is Vector2i:
		return found != found * 0
	return (
		bool(found)
		if typeof(found) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]
		else not str(found).is_empty()
	)


## Fixes the walkers' chance (`random`), for a test or a replay.
func seed(value: int) -> void:
	random.seed = value


## The walker standing or stepping into `cell` on `level`, or null. Walkers
## going `through` are never found.
func at(cell: Vector2i, level := 0) -> WgWalker:
	for walker: Variant in _by_cell.get(Vector3i(cell.x, cell.y, level), []):
		if is_instance_valid(walker) and not (walker as WgWalker).through:
			return walker
	return null


## Every walker on the maps.
func all() -> Array[WgWalker]:
	var found: Array[WgWalker] = []
	for walker: Variant in _held:
		if is_instance_valid(walker):
			found.append(walker)
	return found


## `walker` now holds `cell` on `level`, as well as what it held.
func hold(walker: WgWalker, cell: Vector2i, level: int) -> void:
	var held: Array = _held.get_or_add(walker, [])
	held.append([cell, level])
	var here: Array = _by_cell.get_or_add(Vector3i(cell.x, cell.y, level), [])
	here.append(walker)


## `walker` holds only `cell` on `level`.
func settle(walker: WgWalker, cell: Vector2i, level: int) -> void:
	_unindex(walker)
	_held[walker] = []
	hold(walker, cell, level)


## `walker` holds nothing any more; a walk it was on ends.
func forget(walker: WgWalker) -> void:
	_unindex(walker)
	_held.erase(walker)
	_still.erase(walker)
	_drivers.erase(walker)
	_end_walk(walker, false)


## `walker` out of the cells' index.
func _unindex(walker: WgWalker) -> void:
	for held: Array in _held.get(walker, []):
		var key := Vector3i(held[0].x, held[0].y, held[1])
		var there: Array = _by_cell.get(key, [])
		there.erase(walker)
		if there.is_empty():
			_by_cell.erase(key)


## The door standing in `cell` of the current map, or null.
func door_at(cell: Vector2i) -> WgDoor:
	if maps.current == null:
		return null
	return _door_in(maps.current, cell)


func _door_in(node: Node, cell: Vector2i) -> WgDoor:
	for child: Node in node.get_children():
		if child is WgDoor and tiles.cell_of((child as WgDoor).global_position) == cell:
			return child
		var found := _door_in(child, cell)
		if found != null:
			return found
	return null


## The interactable covering `cell` on `level`, faced in `direction`, or null.
func interactable_at(
	tree: SceneTree, cell: Vector2i, level: int, direction: Vector2i
) -> WgInteractable:
	for node: Node in tree.get_nodes_in_group(WgInteractable.GROUP):
		var interactable := node as WgInteractable
		var holder := interactable.get_parent() as WgWalker
		var origin := (
			holder.destination if holder != null else tiles.cell_of(interactable.global_position)
		)
		if interactable.covers(origin, cell, level, direction):
			return interactable
	return null


## The cells `walker` faces, as the action key reads them (feature 4): the
## one in front, then the one past it when that one is a counter. Look in
## that order, on `walker.level`, and stop at the first that answers: the
## interactables and the events read them so.
func faced_cells(walker: WgWalker) -> Array[Vector2i]:
	var cell := walker.cell + walker.facing
	if tiles.data(cell, &"counter") == true:
		return [cell, cell + walker.facing]
	return [cell]


## `walker` interacts with what it faces (`faced_cells()`): an interactable,
## an event, then a tile's `message` data; then the `interact` filter hook.
## Returns once the interaction ended.
func interact(walker: WgWalker) -> void:
	var cell := walker.cell + walker.facing
	var target: WgInteractable = null
	for at in faced_cells(walker):
		cell = at
		target = interactable_at(walker.get_tree(), at, walker.level, walker.facing)
		if target != null:
			break
	_interactions += 1
	var number := _interactions
	_busy[walker] = [weakref(target if target != null else walker), number]
	var handled := false
	if target != null:
		await target.interact(walker)
		handled = true
	elif events != null and events.start_by_action(walker):
		handled = true
	else:
		var message: Variant = tiles.data(cell, &"message")
		if message is String and not (message as String).is_empty() and dialogue != null:
			await dialogue.say(message)
			handled = true
	hooks.filter(&"interact", handled, [cell, walker])
	if _busy.has(walker) and _busy[walker][1] == number:
		_busy.erase(walker)


## True if an interactable that blocks covers `cell` on `level`. One inside a
## walker does not: the walker holds its cell.
func _blocked(tree: SceneTree, cell: Vector2i, level: int) -> bool:
	for node: Node in tree.get_nodes_in_group(WgInteractable.GROUP):
		var blocking := node as WgInteractable
		if (
			blocking.blocks
			and blocking.level == level
			and not blocking.get_parent() is WgWalker
			and Rect2i(tiles.cell_of(blocking.global_position), blocking.size).has_point(cell)
		):
			return true
	return false


## Runs the enabled trigger under `walker`, the traveller, after its own step:
## it is held at once, until the trigger returns. Not while a script walks it
## or it is held already.
func trigger_at(walker: WgWalker) -> void:
	if is_scripted(walker) or is_busy(walker) or not walker.is_inside_tree():
		return
	var found: WgTrigger = null
	for node: Node in walker.get_tree().get_nodes_in_group(WgTrigger.GROUP):
		var trigger := node as WgTrigger
		if (
			trigger.enabled
			and trigger.covers(tiles.cell_of(trigger.global_position), walker.cell, walker.level)
		):
			found = trigger
			break
	if found == null:
		return
	walker.is_sliding = false
	_interactions += 1
	var number := _interactions
	_busy[walker] = [weakref(found), number]
	await found.trigger(walker)
	if _busy.has(walker) and _busy[walker][1] == number:
		_busy.erase(walker)


## A step of `walker`, the traveller, may bring out a wild Pokémon: it is
## held until it is over. Not while it interacts, a script walks it, a screen
## is open or the map changes. A step not `counted` (a jump, a slide) counts
## no countdown down (feature 31). The Repel worn off on this step is said
## first, then the eggs hatched play (`play_hatched()` of the party), as the
## reference's.
func encounter_at(walker: WgWalker, counted := true) -> void:
	if (
		walker != maps.traveller
		or is_scripted(walker)
		or is_busy(walker)
		or maps.is_changing
		or not screens.stack().is_empty()
	):
		return
	var pokemon: Dictionary = encounters.roll(walker, counted) if encounters != null else {}
	var repel_ended: bool = encounters != null and encounters.repel_ended()
	var hatched := party != null and party.has_hatched()
	if pokemon.is_empty() and not repel_ended and not hatched:
		return
	walker.is_sliding = false
	_interactions += 1
	var number := _interactions
	_busy[walker] = [weakref(walker), number]
	# The Repel wore off on this step: said first, as the reference's.
	if repel_ended:
		await encounters.end_repel()
	if hatched:
		await party.play_hatched()
	if not pokemon.is_empty():
		await encounters.meet(pokemon)
	if _busy.has(walker) and _busy[walker][1] == number:
		_busy.erase(walker)


## True while `walker` interacts: until the interaction returns, what it
## interacts with is freed, or the map changes.
func is_busy(walker: WgWalker) -> bool:
	if not _busy.has(walker):
		return false
	if not is_instance_valid((_busy[walker][0] as WeakRef).get_ref()):
		_busy.erase(walker)
		return false
	return true


## Walks `walker` through `directions`, one step each; returns true once
## done, false if cut short: a warp or a reload, the walker freed, another walk
## for it, or a cell that stayed taken for `patience` seconds. Options: `face`
## (true; false backs away), `run`, `skip_blocked` (skips a taken cell instead
## of waiting).
func walk(walker: WgWalker, directions: Array, options := {}) -> bool:
	if not is_instance_valid(walker):
		return false
	for key: Variant in options:
		if str(key) not in WALK_OPTIONS:
			log.warn(&"walking", "unknown walk option '%s'" % key)
	_end_walk(walker, false)
	var request := Walk.new()
	for direction: Variant in directions:
		request.steps.append(direction)
	request.face = options.get("face", true)
	request.run = options.get("run", false)
	request.skip_blocked = options.get("skip_blocked", false)
	_scripts[walker] = request
	if not request.done:
		await request.finished
	return request.result


## Walks `walker` to the world cell `cell` by a path found through what
## `can_step` allows, over a few frames; false if there is none within
## `pathCells`, or as `walk()`.
func walk_to(walker: WgWalker, cell: Vector2i, options := {}) -> bool:
	var path: Variant = await _find_path(walker, cell)
	if path == null:
		return false
	return await walk(walker, path, options)


## The traveller `walker` ended a move, `walked` if it was a step (not a
## jump nor a slide): `traveller_stepped`, counted if it walked of its own,
## no script running and nothing said, as the reference counts the
## player's steps. A jump (`jumped`) ends no step there: nothing.
func traveller_moved(walker: WgWalker, walked: bool, jumped := false) -> void:
	if jumped:
		return
	var running := events != null and events.main != null and events.main.is_running()
	traveller_stepped.emit(
		walked and not is_scripted(walker) and not running and screens.stack().is_empty()
	)


## True while a script walks `walker`: its controller waits.
func is_scripted(walker: WgWalker) -> bool:
	return _scripts.has(walker) or _drivers.has(walker)


## Drives `walker` instead of its controller, whatever holds the player:
## `driver(walker, delta)` is asked each time the walker is free to step,
## until `undrive()` (an event's move route). A scripted walk goes first.
func drive(walker: WgWalker, driver: Callable) -> void:
	_drivers[walker] = driver


func undrive(walker: WgWalker) -> void:
	_drivers.erase(walker)


## Asked by a scripted walker free to step: its next step, or the end.
func drive_script(walker: WgWalker, delta: float) -> void:
	if not _scripts.has(walker):
		var driver: Callable = _drivers[walker]
		if driver.is_valid():
			driver.call(walker, delta)
		else:
			_drivers.erase(walker)
		return
	var request := _scripts[walker]
	if walker.waits_for_sheet():
		return
	while request.index < request.steps.size():
		var direction := request.steps[request.index]
		if walker.can_step(direction):
			request.index += 1
			request.waited = 0.0
			walker.step(direction, request.run, request.face)
			return
		if not request.skip_blocked:
			if request.face:
				walker.turn(direction)
			request.waited += delta
			if request.waited >= movement().patience:
				_end_walk(walker, false)
			return
		request.index += 1
	_end_walk(walker, true)


func _end_walk(walker: WgWalker, result: bool) -> void:
	if _scripts.has(walker):
		var request := _scripts[walker]
		_scripts.erase(walker)
		request.finish(result)


## The directions from `walker`'s cell to `target`, or null.
func _find_path(walker: WgWalker, target: Vector2i) -> Variant:
	if not is_instance_valid(walker) or not walker.is_inside_tree():
		return null
	var tree := walker.get_tree()
	var start := Vector3i(walker.cell.x, walker.cell.y, walker.level)
	var came_from: Dictionary[Vector3i, Array] = {start: []}
	var queue: Array[Vector3i] = [start]
	var visited := 0
	var budget := movement().path_cells
	while not queue.is_empty():
		if visited > 0 and visited % SEARCH_CELLS_PER_FRAME == 0:
			await tree.process_frame
			if not is_instance_valid(walker):
				return null
		var here: Vector3i = queue.pop_front()
		if Vector2i(here.x, here.y) == target:
			var path: Array[Vector2i] = []
			var key := here
			while key != start:
				path.push_front(came_from[key][1])
				key = came_from[key][0]
			return path
		visited += 1
		if visited > budget:
			return null
		_searching = true
		for next: Array in _moves_from(walker, here):
			if not came_from.has(next[0]):
				came_from[next[0]] = [here, next[1]]
				queue.append(next[0])
		_searching = false
	return null


## [cell and level after, direction] for each step `walker` could take from
## `here`, jumps included.
func _moves_from(walker: WgWalker, here: Vector3i) -> Array[Array]:
	var moves: Array[Array] = []
	var cell := Vector2i(here.x, here.y)
	for direction in DIRECTIONS:
		var after := cell + direction
		var level := here.z
		if walker.jumps and tiles.is_ledge(cell, direction, here.z):
			if not tiles.can_jump(cell, direction, here.z, walker):
				continue
			level = tiles.level_after(after, direction, here.z)
			after += direction
		elif tiles.can_step(cell, direction, here.z, walker):
			level = tiles.level_after(cell, direction, here.z)
		else:
			continue
		moves.append([Vector3i(after.x, after.y, level), direction])
	return moves


## Has `follower` take a step each time `leader` does, as the reference's
## followers: toward the cell `leader` left (by the way `leader` faces), the
## same way for a diagonal step, at `leader`'s pace, stairs slowing it no
## more (in step, as the reference's follower never falls behind); put on
## `leader`'s cell when `leader` is. Any walker, the player too, whoever
## drives it. One leads one; a walker led may lead another. Null
## `follower`: `let_go()`.
func lead(leader: WgWalker, follower: WgWalker) -> void:
	if leader == null:
		return
	if follower == null or follower == leader:
		let_go(leader)
		return
	for known: Variant in _led.keys():
		if not is_instance_valid(known):
			_led.erase(known)
			_lead_calls.erase(known)
	_led[leader] = follower
	if not _lead_calls.has(leader):
		var calls := [_on_leader_stepped.bind(leader), _on_leader_placed.bind(leader)]
		_lead_calls[leader] = calls
		leader.step_started.connect(calls[0])
		leader.placed.connect(calls[1])
	led_changed.emit(leader)


## `leader` leads no one any more.
func let_go(leader: WgWalker) -> void:
	if leader == null or not _led.has(leader):
		return
	var follower: Variant = _led[leader]
	_led.erase(leader)
	if is_instance_valid(follower):
		_late.erase(follower)
	var calls: Array = _lead_calls.get(leader, [])
	_lead_calls.erase(leader)
	if is_instance_valid(leader) and not calls.is_empty():
		leader.step_started.disconnect(calls[0])
		leader.placed.disconnect(calls[1])
	if is_instance_valid(leader):
		led_changed.emit(leader)


## The walker `leader` leads, or null.
func led_by(leader: WgWalker) -> WgWalker:
	var follower: Variant = _led.get(leader)
	return follower as WgWalker if is_instance_valid(follower) else null


func _on_leader_stepped(_from: Vector2i, _to: Vector2i, leader: WgWalker) -> void:
	var follower := led_by(leader)
	if follower == null:
		let_go(leader)
		return
	if follower.is_moving:
		# Its step under way ends first: it follows then.
		if not _late.has(follower):
			follower.step_finished.connect(_on_late_follower.bind(follower), CONNECT_ONE_SHOT)
		_late[follower] = leader
		return
	_follow(leader, follower)


func _on_late_follower(_cell: Vector2i, follower: WgWalker) -> void:
	var leader: Variant = _late.get(follower)
	_late.erase(follower)
	if (
		is_instance_valid(leader)
		and led_by(leader as WgWalker) == follower
		and not follower.is_moving
	):
		_follow(leader as WgWalker, follower)


func _on_leader_placed(at: Vector2i, leader: WgWalker) -> void:
	var follower := led_by(leader)
	if follower != null:
		follower.place_at(at, leader.level, leader.facing)


## `follower`'s step after `leader`'s, as the reference's cases: by the way
## `leader` faces, the axis apart first, then along it when two cells or
## more apart, back when on the same line.
func _follow(leader: WgWalker, follower: WgWalker) -> void:
	var heading := leader.heading
	var direction := Vector2i.ZERO
	if heading.x != 0 and heading.y != 0:
		direction = heading
	else:
		var apart := leader.destination - follower.cell
		match leader.facing:
			Vector2i.DOWN:
				direction = (
					Vector2i.LEFT
					if apart.x < 0
					else (
						Vector2i.RIGHT
						if apart.x > 0
						else (
							Vector2i.DOWN
							if apart.y > 1
							else Vector2i.UP if apart.y == 0 else Vector2i.ZERO
						)
					)
				)
			Vector2i.LEFT:
				direction = (
					Vector2i.UP
					if apart.y < 0
					else (
						Vector2i.DOWN
						if apart.y > 0
						else (
							Vector2i.LEFT
							if apart.x < -1
							else Vector2i.RIGHT if apart.x == 0 else Vector2i.ZERO
						)
					)
				)
			Vector2i.RIGHT:
				direction = (
					Vector2i.UP
					if apart.y < 0
					else (
						Vector2i.DOWN
						if apart.y > 0
						else (
							Vector2i.RIGHT
							if apart.x > 1
							else Vector2i.LEFT if apart.x == 0 else Vector2i.ZERO
						)
					)
				)
			Vector2i.UP:
				direction = (
					Vector2i.LEFT
					if apart.x < 0
					else (
						Vector2i.RIGHT
						if apart.x > 0
						else (
							Vector2i.UP
							if apart.y < -1
							else Vector2i.DOWN if apart.y == 0 else Vector2i.ZERO
						)
					)
				)
	if direction == Vector2i.ZERO:
		return
	var kept := follower.pace
	if not leader.is_jumping and leader.step_pace > 0.0:
		follower.pace = leader.step_pace
	follower.led_step = true
	follower.step(direction)
	follower.led_step = false
	follower.pace = kept


## Keeps `walker`'s controller from acting, while it talks say.
## Holds `walker`, the traveller, for `owner` until `release()` with the
## number returned: it reads no input meanwhile. A later hold takes over.
## `owner` is held weakly, as every hold's (a service holding this one would
## never be freed): freed, it lets go.
func occupy(walker: WgWalker, owner: Object) -> int:
	_interactions += 1
	_busy[walker] = [weakref(owner), _interactions]
	return _interactions


## Ends the hold numbered `number`, if it is still the one.
func release(walker: WgWalker, number: int) -> void:
	if _busy.has(walker) and _busy[walker][1] == number:
		_busy.erase(walker)


func set_still(walker: WgWalker, still: bool) -> void:
	if still:
		_still[walker] = true
	else:
		_still.erase(walker)


## True if `walker`'s controller may act now: not while kept still. The
## traveller's otherwise always may: its input keeps track of the keys. Others
## stand still under a battle; and while a screen is open, a warp runs, or the
## player is held, unless the config says otherwise.
func may_act(walker: WgWalker) -> bool:
	if _still.has(walker):
		return false
	if walker == maps.traveller:
		return true
	if in_battle.call():
		return false
	if not movement().still_during_dialogue:
		return true
	if maps.is_changing or not screens.stack().is_empty():
		return false
	var player := maps.traveller as WgWalker
	return player == null or not is_busy(player)


## The map `node` belongs to, or null.
static func map_of(node: Node) -> WgMap:
	var parent := node.get_parent()
	while parent != null and not parent is WgMap:
		parent = parent.get_parent()
	return parent as WgMap


## The world cell of `local`, a cell of `map`.
func world_cell(map: WgMap, local: Vector2i) -> Vector2i:
	return tiles.cell_of(maps.rect(map).position) + local


## Puts under `walker` the `movement` config's shadow (`shadow`, a
## `WgWornShadow`) while its `shadow_flag` is on, else takes it away: as it
## enters, and the walkers kept from map to map (the player, its line) as
## each map is built, as the reference makes its characters' sprites. A
## picture missing is logged once.
func dress(walker: WgWalker) -> void:
	# No movement config given: no shadow, the config left unread until used.
	var settings := movement() if config != null and config.is_given(&"movement") else null
	var picture: Texture2D = null
	if (
		settings != null
		and not settings.shadow.is_empty()
		and (settings.shadow_flag.is_empty() or (story != null and story.has(settings.shadow_flag)))
	):
		picture = _shadow_picture(settings.shadow)
	if picture == null:
		WgWornShadow.put_on(walker, null)
	else:
		WgWornShadow.put_on(walker, picture, settings.shadow_grid, settings.shadow_drop)


func _shadow_picture(path: String) -> Texture2D:
	if not _shadow_pictures.has(path):
		var found: Texture2D = null
		if ResourceLoader.exists(path):
			found = load(path) as Texture2D
		if found == null:
			log.warn(&"walkers", "the movement config's shadow %s is no picture" % path)
		_shadow_pictures[path] = found
	return _shadow_pictures[path]


func _on_map_built(_map: Node, _map_id: StringName = &"") -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for walker: Node in tree.get_nodes_in_group(GROUP):
		if walker is WgWalker:
			dress(walker as WgWalker)


func movement() -> WgMovementConfig:
	return config.get_config(&"movement") as WgMovementConfig


## True while an input action is held. An action missing from the input map is
## logged once and never held.
func is_held(action_key: String) -> bool:
	return _known(action_key) and Input.is_action_pressed(movement().actions[action_key])


## True in the frame an input action is pressed.
func is_pressed(action_key: String) -> bool:
	return _known(action_key) and Input.is_action_just_pressed(movement().actions[action_key])


func _known(action_key: String) -> bool:
	var action: String = movement().actions[action_key]
	if action.is_empty():
		return false
	if InputMap.has_action(action):
		return true
	if action not in _missing_actions:
		_missing_actions.append(action)
		log.warn(
			&"walking", "no input action '%s' (movement config, actions.%s)" % [action, action_key]
		)
	return false


## The `map` part of a saved game: the current map, the traveller's cell,
## level and facing on it, and every walker's of that map, by its path in it,
## followers aside.
## Cells are the map's own, from its corner. Empty with no map or traveller.
func map_state() -> Dictionary:
	var map := maps.current
	if map == null or maps.traveller == null:
		return {}
	var state := {"map": str(maps.current_id)}
	state.merge(_place_of(maps.traveller, map))
	var traveller := maps.traveller as WgWalker
	if traveller != null:
		state["look"] = {
			"offset": [traveller.look_offset.x, traveller.look_offset.y],
			"shadow": [traveller.shadow_offset.x, traveller.shadow_offset.y],
			"shadow_shown": traveller.shadow_shown
		}
	var others := {}
	for walker: WgWalker in _held:
		if (
			walker != maps.traveller
			and is_instance_valid(walker)
			and not walker is WgFollower
			and map.is_ancestor_of(walker)
		):
			others[str(map.get_path_to(walker))] = _place_of(walker, map)
	state["walkers"] = others
	return state


## Refuses a game whose map no longer exists, unless the filter hook
## `save_lost_map(map_id, state)` names one that does: the traveller then
## starts at its first spawn point.
func check_map(state: Dictionary) -> bool:
	if state.is_empty() or maps.has_map(StringName(str(state.get("map", "")))):
		return true
	var lost := str(state.get("map", ""))
	var instead := StringName(str(hooks.filter(&"save_lost_map", &"", [lost, state])))
	if not maps.has_map(instead):
		log.error(&"walking", "the saved map '%s' no longer exists" % lost)
		return false
	state["map"] = str(instead)
	state.erase("cell")
	state.erase("walkers")
	return true


## Puts the traveller and the walkers back where `map_state()` saw them.
func restore_map(state: Dictionary) -> void:
	if state.is_empty():
		return
	var map_id := StringName(str(state["map"]))
	if not state.has("cell"):
		await maps.go_to(map_id, &"")
		return
	var place := _read_place(state)
	if not await maps.go_to_cell(map_id, place["cell"], place["facing"]):
		return
	var traveller := maps.traveller as WgWalker
	if traveller != null:
		traveller.place_at(place["cell"], place["level"], place["facing"])
		var found: Variant = state.get("look", {})
		if found is Dictionary:
			var look: Dictionary = found
			traveller.look_offset = _read_vector(look.get("offset"))
			traveller.shadow_offset = _read_vector(look.get("shadow"))
			traveller.shadow_shown = bool(look.get("shadow_shown", true))
	var others: Variant = state.get("walkers", {})
	if not others is Dictionary:
		return
	for path: Variant in others:
		var walker := maps.current.get_node_or_null(NodePath(str(path))) as WgWalker
		if walker != null and walker != traveller and others[path] is Dictionary:
			var at := _read_place(others[path])
			walker.place_at(at["cell"], at["level"], at["facing"])


## A new game: the game warps to its first map itself; the traveller shows
## as it stands, its shadow allowed.
func reset_map() -> void:
	var traveller := maps.traveller as WgWalker
	if traveller != null:
		traveller.look_offset = Vector2.ZERO
		traveller.shadow_offset = Vector2.ZERO
		traveller.shadow_shown = true


## The `save_summary` hook: a game's card shows where it was left.
func map_summary(summary: Dictionary, _slot: int) -> Dictionary:
	summary["map"] = str(maps.current_id)
	summary["zone"] = str(maps.current.zone) if maps.current != null else ""
	return summary


func _place_of(node: Node2D, map: WgMap) -> Dictionary:
	var walker := node as WgWalker
	var cell := tiles.cell_of(node.global_position - map.global_position)
	if walker != null:
		cell = walker.cell - tiles.cell_of(map.global_position)
	var facing := walker.facing if walker != null else Vector2i.DOWN
	return {
		"cell": [cell.x, cell.y],
		"level": walker.level if walker != null else 0,
		"facing": [facing.x, facing.y]
	}


static func _read_place(saved: Dictionary) -> Dictionary:
	return {
		"cell": _read_cell(saved.get("cell")),
		"level": int(saved.get("level", 0)),
		"facing": _read_cell(saved.get("facing"))
	}


static func _read_vector(value: Variant) -> Vector2:
	var pair: Array = value if value is Array else []
	if pair.size() == 2:
		return Vector2(float(pair[0]), float(pair[1]))
	return Vector2.ZERO


static func _read_cell(value: Variant) -> Vector2i:
	var pair: Array = value if value is Array else []
	if pair.size() == 2:
		return Vector2i(int(pair[0]), int(pair[1]))
	return Vector2i.ZERO


## A warp or a reload ends every interaction and scripted walk; crossing a
## seam does not.
func _on_map_changed(_map: WgMap) -> void:
	if not maps.is_crossing:
		_end_all()


## Every interaction and scripted walk ends: a warp, back to the title.
func _end_all() -> void:
	_busy.clear()
	for walker: WgWalker in _scripts.keys():
		_end_walk(walker, false)


## Walkers block each other, except going through, or stepping into a cell
## another is leaving; an interactable that blocks blocks them all.
func _keep_walkers_apart(
	allowed: bool, cell: Vector2i, direction: Vector2i, level: int, walker: Node
) -> bool:
	if not allowed:
		return false
	if (
		walker != null
		and walker.is_inside_tree()
		and _blocked(walker.get_tree(), cell + direction, tiles.level_after(cell, direction, level))
	):
		return false
	if _searching or (walker is WgWalker and (walker as WgWalker).through):
		return allowed
	var other := at(cell + direction, tiles.level_after(cell, direction, level))
	return other == null or other == walker or (other.is_moving and other.cell == cell + direction)
