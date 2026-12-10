## The player's ride (feature 36): on foot, surfing, on a bike or on the
## Acro Bike. It owns the state and its moments, nothing else: the walkers
## keep walking, the look drawing, the audio playing; the ride tells them
## through their hooks.
##
## Water is the tile data `water`. A walker never steps onto it unless it
## swims (`WgWalker.swims`, the player while surfing); a swimmer never steps
## off it, but onto a ledge it jumps or the land it was let onto. One rule,
## in the `can_step` filter hook, for every walker and every way of walking.
## The rule is the ground's: a walker ending its step on a deck walks over.
class_name WgRideService
extends RefCounted

## The ride is now `mode`.
signal changed(mode: StringName)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _Tiles := preload("res://addons/wildgrass/tiles/tiles.gd")
const _Walkers := preload("res://addons/wildgrass/walking/walkers.gd")

## Every ride: on foot, surfing, the bike, the Acro Bike.
const MODES: Array[StringName] = [&"", &"surf", &"bike", &"acro_bike"]
## The rides on a bike.
const BIKES: Array[StringName] = [&"bike", &"acro_bike"]

## Keeps the player on its bike: `get_off()` is refused (the reference's
## switch 76).
var held := false
## Runs a moment's common event by its number (`Wildgrass.events`'
## `start_common`): a callable, so the events, which hold the ride, are not
## held back.
var start_common: Callable
## Reads `surf_on_bump`.
var story: WgStoryService
## Plays the ride's music (its `map_role`): the audio holds no ride.
var audio: WgAudioService

## The ride: `&""` on foot, `&"surf"`, `&"bike"` or `&"acro_bike"`. Changed
## through `surf()`, `land()`, `ride()` and `get_off()`.
var mode: StringName:
	get:
		return _mode

var _log: _Log
var _config: _ConfigRegistry
var _maps: _Maps
var _tiles: _Tiles
var _walkers: _Walkers
var _mode := &""
## The ride before surfing: a bike is kept across the water.
var _before := &""
## The traveller whose steps are watched.
var _traveller: WgWalker
## The land cell the surfing player was let onto, while `_way_open`.
var _way_out := Vector2i.ZERO
var _way_open := false
## True while the tiles are asked with the water rule set aside.
var _rule_off := false
## True when the engine lands the player at its next free frame.
var _landing := false
## Seconds counted for the bob.
var _bob_time := 0.0


func _init(
	logger: _Log,
	config_registry: _ConfigRegistry,
	hooks: _Hooks,
	maps: _Maps,
	tiles: _Tiles,
	walkers: _Walkers
) -> void:
	_log = logger
	_config = config_registry
	_maps = maps
	_tiles = tiles
	_walkers = walkers
	hooks.add(&"can_step", &"wildgrass_ride", _water_rule)
	hooks.add(&"bump", &"wildgrass_ride", _on_bump)
	hooks.add(&"interact", &"wildgrass_ride", _on_interact)
	hooks.add(&"story_term", &"wildgrass_ride", _read_term)
	hooks.add(&"map_move_usable", &"wildgrass_ride", _move_usable)
	hooks.add(&"step_pace", &"wildgrass_ride", _pace)
	hooks.add(&"hold_seconds", &"wildgrass_ride", _hold)
	hooks.add(&"can_run", &"wildgrass_ride", _can_run)
	hooks.add(&"followers_shown", &"wildgrass_ride", _followers_shown)
	hooks.add(&"slide_facing", &"wildgrass_ride", _slide_facing)
	maps.traveller_arrived.connect(_on_traveller_arrived)


func config() -> WgRideConfig:
	return _config.get_config(&"ride") as WgRideConfig


## True while the player surfs.
func surfing() -> bool:
	return _mode == &"surf"


## True while the player rides a bike, the Acro Bike too.
func riding() -> bool:
	return _mode in BIKES


## True if the player could start surfing now: not surfing, on the ground,
## facing water it could step onto (the tiles and the walkers let it).
func can_surf() -> bool:
	var player := _player()
	return (
		player != null
		and not surfing()
		and player.level == 0
		and _is_water(player.cell + player.facing)
		and _tiles.level_after(player.cell, player.facing, 0) == 0
		and _passable(player, player.facing)
	)


## Starts surfing: the player, facing water it can reach (`can_surf()`),
## steps onto it; one standing on water already just surfs. A bike ridden is
## kept for the way back. Refused, logged: no player, surfing already, no
## water ahead, or the step refused (nothing changed).
func surf() -> bool:
	var player := _player()
	if player == null:
		_log.warn(&"ride", "surf: no player")
		return false
	if surfing():
		_log.warn(&"ride", "surf: surfing already")
		return false
	var before := _mode if riding() else &""
	if player.level == 0 and _is_water(player.cell):
		_before = before
		_set_mode(&"surf")
		return true
	if not can_surf():
		_log.warn(&"ride", "surf: no water the player can reach ahead")
		return false
	_before = before
	_set_mode(&"surf")
	if not player.step(player.facing):
		_set_mode(_before)
		_before = &""
		return false
	return true


## Ends surfing: the player steps onto the land ahead, still surfing, and is
## back on foot (or its bike) once there. On land already, or on foot: back
## on foot at once, true. Refused, logged: no land it could stand on ahead,
## or the step refused (still surfing).
func land() -> bool:
	_landing = false
	if not surfing():
		return true
	var player := _player()
	if player == null or player.level != 0 or not _is_water(player.cell):
		_leave_surf()
		return true
	var ahead := player.cell + player.facing
	if _is_water(ahead) or not _passable(player, player.facing):
		_log.warn(&"ride", "land: no land the player can stand on ahead")
		return false
	_open_way(ahead)
	if not player.step(player.facing):
		_way_open = false
		return false
	return true


## Gets on bike `bike` (`&"bike"` or `&"acro_bike"`), from foot or the other
## bike. Refused, logged: not a bike, or surfing.
func ride(bike: StringName) -> bool:
	if bike not in BIKES:
		_log.warn(&"ride", "ride: '%s' is no bike (%s)" % [bike, ", ".join(BIKES)])
		return false
	if surfing():
		_log.warn(&"ride", "ride: surfing; land first")
		return false
	_set_mode(bike)
	return true


## Gets off the bike, back on foot. Refused, logged: surfing (`land()`), or
## `held` on a bike.
func get_off() -> bool:
	if surfing():
		_log.warn(&"ride", "get_off: surfing; land instead")
		return false
	if held and riding():
		_log.warn(&"ride", "get_off: held on the bike")
		return false
	_set_mode(&"")
	return true


## Each frame: the surfing player's bob; the engine's landing at the
## player's first free frame.
func advance(delta: float) -> void:
	var player := _player()
	if player == null:
		return
	_bob_time += delta
	var bob := Vector2(0.0, _bob())
	if player.bob_offset != bob:
		player.bob_offset = bob
	if _landing and not player.is_moving and not _walkers.is_busy(player):
		land()


## The `ride` part of a saved game: the ride, the one before surfing, held.
func state() -> Dictionary:
	return {"mode": String(_mode), "before": String(_before), "held": held}


## Puts back a ride `state()` gave; an unknown one is logged, on foot.
func restore(saved: Dictionary) -> void:
	reset()
	held = bool(saved.get("held", false))
	var saved_mode := StringName(str(saved.get("mode", "")))
	if saved_mode not in MODES:
		_log.warn(&"ride", "the saved ride '%s' is unknown; on foot" % saved_mode)
		return
	var before := StringName(str(saved.get("before", "")))
	_before = before if before in BIKES and saved_mode == &"surf" else &""
	_set_mode(saved_mode)


## On foot, not held: a new game.
func reset() -> void:
	held = false
	_before = &""
	_way_open = false
	_landing = false
	_set_mode(&"")


func _start(number: int) -> void:
	if start_common.is_valid():
		start_common.call(number)


func _player() -> WgWalker:
	return _maps.traveller as WgWalker


func _set_mode(wanted: StringName) -> void:
	var player := _player()
	if player != null:
		player.swims = wanted == &"surf"
	if wanted == _mode:
		return
	_mode = wanted
	if audio != null:
		audio.map_role = wanted
	changed.emit(wanted)


## The bob now, in game pixels: surfing, not stepping ashore.
func _bob() -> float:
	var bob := config().surf_bob
	if not surfing() or _way_open or bob.is_empty():
		return 0.0
	return bob[int(_bob_time / config().bob_seconds) % bob.size()]


func _leave_surf() -> void:
	_way_open = false
	_landing = false
	var back := _before
	_before = &""
	_set_mode(back)


func _open_way(cell: Vector2i) -> void:
	_way_out = cell
	_way_open = true


func _is_water(cell: Vector2i) -> bool:
	return _tiles.data(cell, &"water") == true


## The cell's `water_event` tile data, or "".
func _water_event(cell: Vector2i) -> String:
	var found: Variant = _tiles.data(cell, &"water_event")
	return found if found is String else ""


## True if `walker` could step `direction` were it not for the water rule:
## the tiles and the other walkers let it.
func _passable(walker: WgWalker, direction: Vector2i) -> bool:
	_rule_off = true
	var passable := _tiles.can_step(walker.cell, direction, walker.level, walker)
	_rule_off = false
	return passable


## True if the traveller walks by its own input now: no script walks it,
## nothing holds it, no warp under way, not going through walls.
func _free(walker: WgWalker) -> bool:
	return (
		not _walkers.is_scripted(walker)
		and not _walkers.is_busy(walker)
		and not _maps.is_changing
		and not walker.passes_walls
	)


## The `can_step` filter: the water rule, for a step ending on the ground.
func _water_rule(
	allowed: bool, cell: Vector2i, direction: Vector2i, level: int, walker: Node
) -> bool:
	if not allowed or _rule_off or _tiles.level_after(cell, direction, level) != 0:
		return allowed
	var target := cell + direction
	var swimmer := walker is WgWalker and (walker as WgWalker).swims
	if _is_water(target):
		return swimmer and _water_event(target).is_empty()
	if not swimmer:
		return true
	if _way_open and target == _way_out and walker == _maps.traveller:
		return true
	return _tiles.data(target, &"jump") == direction


## The `bump` filter: the player's refused step starts a moment, taking the
## bump (no sound). Into water: `surf_event`, while `surf_on_bump` holds.
## Surfing, into a `water_event` cell: its common event; into land it may
## stand on: the way opened, `land_event` or the engine lands.
func _on_bump(taken: bool, walker: WgWalker, direction: Vector2i) -> bool:
	if taken or walker != _player() or walker.level != 0 or not _free(walker):
		return taken
	return _surfer_bump(walker, direction) if surfing() else _walker_bump(walker, direction)


func _surfer_bump(walker: WgWalker, direction: Vector2i) -> bool:
	var target := walker.cell + direction
	var settings := config()
	if _is_water(target):
		var number: int = settings.water_events.get(_water_event(target), 0)
		if number <= 0 or not _passable(walker, direction):
			return false
		_start(number)
		return true
	if not _passable(walker, direction):
		return false
	_open_way(target)
	if settings.land_event > 0:
		_start(settings.land_event)
	else:
		_landing = true
	return true


func _walker_bump(walker: WgWalker, direction: Vector2i) -> bool:
	var settings := config()
	if (
		settings.surf_event <= 0
		or settings.surf_on_bump.is_empty()
		or story == null
		or not story.check(settings.surf_on_bump)
		or direction != walker.facing
		or not can_surf()
	):
		return false
	_start(settings.surf_event)
	return true


## The `interact` filter: the action key facing water, nothing else
## answering, runs `surf_event`.
func _on_interact(handled: bool, _cell: Vector2i, walker: WgWalker) -> bool:
	if handled or walker != _player():
		return handled
	if config().surf_event <= 0 or not can_surf():
		return handled
	_start(config().surf_event)
	return true


## `ride:<mode>` in a story condition: the ride is that one (`ride:` on
## foot, `ride:surf`, `ride:bike`, `ride:acro_bike`).
func _read_term(read: Variant, term: String, _node: Node) -> Variant:
	if read != null or not term.begins_with("ride:"):
		return read
	return String(_mode) == term.substr(5).strip_edges()


## The `map_move_usable` filter: a move whose map use is `surf_event` is
## usable only when the player could start surfing.
func _move_usable(usable: bool, _pokemon: WgPokemon, common_event: int) -> bool:
	var surf_event := config().surf_event
	if not usable or surf_event <= 0 or common_event != surf_event:
		return usable
	return can_surf()


## The `step_pace` filter: the player riding goes at its ride's pace.
func _pace(pace: float, walker: WgWalker, _direction: Vector2i, _running: bool) -> float:
	if walker != _player():
		return pace
	return config().paces.get(String(_mode), pace)


## The `hold_seconds` filter: the player riding waits its ride's hold.
func _hold(seconds: float, walker: WgWalker) -> float:
	if walker != _player():
		return seconds
	return config().hold_seconds.get(String(_mode), seconds)


## The `slide_facing` filter: the player pushed by a current turns a
## quarter left at each cell while `current_turns` holds.
func _slide_facing(facing: Vector2i, walker: WgWalker) -> Vector2i:
	var turns := config().current_turns
	if walker != _player() or turns.is_empty() or story == null or not story.check(turns):
		return facing
	return Vector2i(walker.facing.y, -walker.facing.x)


## The `can_run` filter: no running while riding or surfing.
func _can_run(can: bool, walker: WgWalker) -> bool:
	return can and (_mode.is_empty() or walker != _player())


## The `followers_shown` filter: the line hides while riding or surfing.
func _followers_shown(shown: bool, _map: WgMap) -> bool:
	return shown and _mode.is_empty()


func _on_traveller_arrived(_direction: Vector2i, _point: Node2D) -> void:
	var player := _player()
	if player == null:
		return
	if player != _traveller:
		var gone := _traveller
		if is_instance_valid(gone) and gone.step_finished.is_connected(_on_step_finished):
			gone.step_finished.disconnect(_on_step_finished)
		_traveller = player
		player.step_finished.connect(_on_step_finished)
	_way_open = false
	_landing = false
	player.swims = surfing()
	if surfing() and (player.level != 0 or not _is_water(player.cell)):
		_leave_surf()


## A step of the player ended on `cell`: the way out closes; surfing, on
## land, it is back on foot (or its bike).
func _on_step_finished(cell: Vector2i) -> void:
	_way_open = false
	if surfing() and (_traveller.level != 0 or not _is_water(cell)):
		_leave_surf()
