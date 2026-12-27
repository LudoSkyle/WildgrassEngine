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
const _WalkerHeight := preload("res://addons/wildgrass/walking/walker_height.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Story := preload("res://addons/wildgrass/story/story.gd")
const _Bag := preload("res://addons/wildgrass/bag/bag.gd")
const _Menu := preload("res://addons/wildgrass/menu/menu.gd")
const _WalkerFollowing := preload("res://addons/wildgrass/walking/walker_following.gd")
const _WalkerPaths := preload("res://addons/wildgrass/walking/walker_paths.gd")
const _Doorways := preload("res://addons/wildgrass/walking/doorways.gd")
const _MapSavePart := preload("res://addons/wildgrass/walking/map_save_part.gd")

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
## The traveller going through the doors that open.
var doorways: _Doorways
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
## Plays what poison did on a step (`Wildgrass.field_steps`); null: nothing.
var field_steps: WgFieldSteps
## Plays a Safari visit's end at its last step; null: nothing.
var safari: WgSafariService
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
## Every level a walker held a cell on: where `at()` looks for raised ones.
var _levels: Dictionary[int, bool] = {}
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
	maps.traveller_placed.connect(_on_traveller_placed)
	maps.cleared.connect(_end_all)
	doorways = _Doorways.new(self)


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
## going `through` are never found. With `asker`, the one `asker` meets
## there on `level` (`WgWalker.height`), raised ones of any level too.
func at(cell: Vector2i, level := 0, asker: WgWalker = null) -> WgWalker:
	for other_level: int in _levels if asker != null else [level]:
		for walker: Variant in _by_cell.get(Vector3i(cell.x, cell.y, other_level), []):
			if (
				is_instance_valid(walker)
				and not (walker as WgWalker).through
				and (
					asker == null
					or _WalkerHeight.meets(tiles, asker, cell, level, walker, other_level)
				)
			):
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
	_levels[level] = true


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
		walker.interacted.emit()
		await target.interact(walker)
		handled = true
	elif events != null and events.start_by_action(walker):
		walker.interacted.emit()
		handled = true
	else:
		var message: Variant = tiles.data(cell, &"message")
		if message is String and not (message as String).is_empty() and dialogue != null:
			walker.interacted.emit()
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
## first, then what poison did (`play()` of the field steps), then the eggs
## hatched play (`play_hatched()` of the party), as the reference's. The
## player blacked out by poison, no battle starts; nor at a Safari visit's
## last step, its end then playing.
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
	var poisoned := field_steps != null and field_steps.has_news()
	var over := safari != null and safari.has_ended()
	if pokemon.is_empty() and not (repel_ended or hatched or poisoned or over):
		return
	walker.is_sliding = false
	_interactions += 1
	var number := _interactions
	_busy[walker] = [weakref(walker), number]
	# The Repel wore off on this step: said first, as the reference's.
	if repel_ended:
		await encounters.end_repel()
	var blacked_out := false
	if poisoned:
		blacked_out = await field_steps.play()
	if hatched:
		await party.play_hatched()
	if over:
		await safari.play()
	# Blacked out by poison and sent back: no battle on that step.
	elif not pokemon.is_empty() and not blacked_out:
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
	var path: Variant = await _WalkerPaths.find(self, walker, cell)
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
		if _WalkerFollowing.catch_up(leader, follower):
			return
		# Its step under way ends first: it follows then.
		if not _late.has(follower):
			follower.step_finished.connect(_on_late_follower.bind(follower), CONNECT_ONE_SHOT)
		_late[follower] = leader
		return
	_WalkerFollowing.step_after(leader, follower)


func _on_late_follower(_cell: Vector2i, follower: WgWalker) -> void:
	var leader: Variant = _late.get(follower)
	_late.erase(follower)
	if (
		is_instance_valid(leader)
		and led_by(leader as WgWalker) == follower
		and not follower.is_moving
	):
		_WalkerFollowing.step_after(leader as WgWalker, follower)


func _on_leader_placed(at: Vector2i, leader: WgWalker) -> void:
	var follower := led_by(leader)
	if follower != null:
		follower.place_at(at, leader.level, leader.facing)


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


## The `map` part of a saved game (`map_save_part.gd`): the current map, the
## traveller's place on it, and every walker's of that map, followers aside.
func map_state() -> Dictionary:
	return _MapSavePart.state(self)


## Refuses a game whose map no longer exists, unless the filter hook
## `save_lost_map(map_id, state)` names one that does.
func check_map(state: Dictionary) -> bool:
	return _MapSavePart.check(self, state)


## Puts the traveller and the walkers back where `map_state()` saw them.
func restore_map(state: Dictionary) -> void:
	await _MapSavePart.restore(self, state)


## A new game: the traveller shows as it stands, its shadow allowed.
func reset_map() -> void:
	_MapSavePart.reset(self)


## The `save_summary` hook: a game's card shows where it was left.
func map_summary(summary: Dictionary, _slot: int) -> Dictionary:
	return _MapSavePart.summary(self, summary)


## The traveller stands on `level` where a warp put it, its own if
## `KEEP_LEVEL`; on the ground where no deck of that level is, said if the
## warp asked for it.
func _on_traveller_placed(level: int) -> void:
	var walker := maps.traveller as WgWalker
	if walker == null:
		return
	var wanted := walker.level if level == WgMapsService.KEEP_LEVEL else level
	var cell := tiles.cell_of(walker.global_position)
	if wanted != 0 and tiles.data(cell, &"floor") != wanted:
		if level != WgMapsService.KEEP_LEVEL:
			log.warn(
				&"walking",
				(
					"%s: no deck of level %d at %s to arrive on: on the ground"
					% [maps.current_id, wanted, cell]
				)
			)
		wanted = 0
	walker.level = wanted


## A warp or a reload ends every interaction and scripted walk; crossing a
## seam does not.
func _on_map_changed(_map: WgMap) -> void:
	if not maps.is_crossing:
		_end_all()
		doorways.come_out()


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
	var other := at(cell + direction, tiles.level_after(cell, direction, level), walker as WgWalker)
	return other == null or other == walker or (other.is_moving and other.cell == cell + direction)
