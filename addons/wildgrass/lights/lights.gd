## Dynamic lights (feature 40), as the reference's: the map goes dark, and
## lights follow the player, a follower or the map's events, each one
## animated a tick at a time (60 a second). The state only: its view
## (`lights_view.gd`) draws it. Kept by the save.
class_name WgLightsService
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

## One of the reference's frames.
const TICK := 1.0 / 60.0
## What `add()` gives for a kind, an animation or a character that does
## not exist, and while the lights are not started.
const NOT_FOUND := -1
const NOT_STARTED := -2

@warning_ignore("shadowed_global_identifier") var log: _Log
## True while the map stands still (a battle played, a screen of its own
## open, given by the engine): the lights wait.
var paused: Callable = func() -> bool: return false
## The story, whose `flash_flag` grows the player's lights (feature 42);
## none: Flash grows nothing.
var story: WgStoryService:
	set(value):
		if story != null:
			story.changed.disconnect(_on_story_changed)
			story.restored.disconnect(_on_story_restored)
		story = value
		if story != null:
			# Methods, not functions of their own: the story keeps no hold on
			# the lights.
			story.changed.connect(_on_story_changed)
			story.restored.connect(_on_story_restored)

var _paths: _Paths
var _config: _ConfigRegistry
var _maps: WgMapsService
var _followers: WgFollowersService
## The events service, held weakly: it holds the lights for scripts' words.
var _events_ref: WeakRef
var _events: WgEventsService:
	get:
		return _events_ref.get_ref()
var _lights: Array[WgLight] = []
## The map Flash lit, by id: leaving it for another clears the flag; empty
## after a load, until the arrival on the map loaded.
var _flash_map := &""
var _started := false
## The dark shows: from `start()` (or the end of the warp after
## `start_after_warp()`) to `stop()`.
var _shown := false
## Started by `start_after_warp()`, the warp not over yet.
var _waiting := false
var _then := Callable()
## Stopped by `stop_after_warp()`, the warp not over yet: still.
var _stopping := false
var _time := 0.0
var _textures: Dictionary[String, Texture2D] = {}
## The current map's events by id, read again when one is not found and
## after each change of map.
var _events_by_id: Dictionary[int, Object] = {}


func _init(
	logger: _Log,
	paths: _Paths,
	config_registry: _ConfigRegistry,
	maps: WgMapsService,
	followers: WgFollowersService,
	events: WgEventsService
) -> void:
	log = logger
	_paths = paths
	_config = config_registry
	_maps = maps
	_followers = followers
	_events_ref = weakref(events)
	_maps.map_changed.connect(_on_map_changed.unbind(1))


func config() -> WgLightsConfig:
	return _config.get_config(&"lights") as WgLightsConfig


## Starts the lights now, the map dark: what was running is cleared.
func start() -> void:
	stop()
	_started = true
	_shown = true


## Starts the lights at the end of the next warp, then calls `then`, which
## adds them. Started from now on; lights shown already hold still
## meanwhile.
func start_after_warp(then := Callable()) -> void:
	_started = true
	_waiting = true
	_then = then


## Clears the lights and lifts the dark.
func stop() -> void:
	_lights.clear()
	_started = false
	_shown = false
	_waiting = false
	_then = Callable()
	_stopping = false


## Holds the lights still where they are, then stops them at the end of
## the next warp.
func stop_after_warp() -> void:
	if _started:
		_stopping = true


## True from `start()` or `start_after_warp()` on, until `stop()`.
func is_started() -> bool:
	return _started


## True while the dark shows.
func is_shown() -> bool:
	return _shown


## True while the lights hold still: waiting for a warp to start or stop.
func is_still() -> bool:
	return _waiting or _stopping


## Adds a light on `character` (0 the player, -n the n-th follower, n the
## event of id n on the current map), of kind `kind` and animation
## `animation` of the config, its ticks starting at `zoom_tick` and
## `opacity_tick`, its scale `scale`. Gives its number, from 0, or
## `NOT_FOUND`, or `NOT_STARTED` while the dark does not show.
func add(
	character: int, kind: int, animation := 0, zoom_tick := 0, opacity_tick := 0, scale := 1.0
) -> int:
	if not _shown or _waiting:
		return NOT_STARTED
	if not _exists(kind, animation) or walker_of(character) == null:
		return NOT_FOUND
	_lights.append(_made(character, kind, animation, zoom_tick, opacity_tick, scale))
	return _lights.size() - 1


## Shows or hides light `number`.
func switch(number: int, shown: bool) -> void:
	var found := light(number)
	if found != null:
		found.on = shown


## Light `number`, or null.
func light(number: int) -> WgLight:
	return _lights[number] if number >= 0 and number < _lights.size() else null


## The lights, by their numbers.
func lights() -> Array[WgLight]:
	return _lights


## The character a light's number names, on the map now; null if there is
## none (an event of another map, a follower not shown).
func walker_of(character: int) -> WgWalker:
	var found: WgWalker = null
	if character == 0:
		found = _maps.traveller as WgWalker
	elif character < 0:
		found = _followers.at(-character - 1)
	else:
		found = _event(character)
	return found if found != null and found.is_inside_tree() else null


## Where `walker`'s light stands, in the map: the bottom middle of its
## cell, lifted with it (a jump, a bob), as the reference's character.
func foot_of(walker: WgWalker) -> Vector2:
	return walker.global_position + walker.lifted + Vector2(0.0, _maps.tile_size() / 2.0)


## The picture at `path` under the graphics folder, read once; null, and
## reported, if there is none.
func texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _textures.has(path):
		var full := _paths.resolve(&"graphics", path)
		_textures[path] = _paths.texture(full)
		if _textures[path] == null:
			_paths.report_missing(full, "lights")
	return _textures[path]


## Moves the lights on by `delta` seconds, a tick at a time, unless the
## map stands still or they hold still.
func advance(delta: float) -> void:
	if paused.call() or is_still():
		_time = 0.0
		return
	_time += delta
	while _time >= TICK * 0.999:
		_time -= TICK
		for each in _lights:
			each.step()


## The `lights` part of a saved game: each light as it was added, shown
## or not, and the scale it grows to.
func state() -> Dictionary:
	var saved: Array = []
	for each in _lights:
		var entry := {
			"character": each.character,
			"kind": each.kind,
			"animation": each.animation,
			"zoom_tick": each.first_zoom_tick,
			"opacity_tick": each.first_opacity_tick,
			"on": each.on,
			"scale": each.target_scale,
		}
		saved.append(entry)
	return {"lights": saved}


## Starts the lights saved again, if any, as the reference does as its
## map starts; a light of a kind or an animation the config lacks is left.
## Each keeps its number otherwise, its character there or not.
func restore(saved: Dictionary) -> void:
	reset()
	var listed: Variant = saved.get("lights", [])
	for entry: Variant in listed as Array if listed is Array else []:
		if not entry is Dictionary:
			continue
		var kept := entry as Dictionary
		var kind := int(kept.get("kind", -1))
		var animation := int(kept.get("animation", -1))
		if not _exists(kind, animation):
			continue
		var made := _made(
			int(kept.get("character", 0)),
			kind,
			animation,
			int(kept.get("zoom_tick", 0)),
			int(kept.get("opacity_tick", 0)),
			float(kept.get("scale", 1.0))
		)
		made.on = bool(kept.get("on", true))
		_lights.append(made)
	_started = not _lights.is_empty()
	_shown = _started


## A new game, or back to the title: no light, no dark.
func reset() -> void:
	stop()


## The end of a warp or a reload, not of a crossing: the reference's
## lights start or stop there, then take a tick.
func _on_map_changed() -> void:
	var here := _maps.current_id
	if _maps.is_crossing:
		# Into a neighbour, as the main games' caves: Flash lights it too.
		if is_flashing():
			_flash_map = here
		return
	if is_flashing():
		if _flash_map.is_empty():
			_flash_map = here
		elif here != _flash_map:
			story.clear_flag(StringName(config().flash_flag))
	_events_by_id.clear()
	if _waiting:
		var then := _then
		start()
		if then.is_valid():
			then.call()
	elif _stopping:
		stop()
	for each in _lights:
		each.step()


func _exists(kind: int, animation: int) -> bool:
	var found := config()
	return (
		kind >= 0
		and kind < found.kinds.size()
		and animation >= 0
		and animation < found.animations.size()
	)


func _made(
	character: int, kind: int, animation: int, zoom_tick: int, opacity_tick: int, scale: float
) -> WgLight:
	var animated := config().animations[animation]
	var made := WgLight.new(animated["zoom"], animated["opacity"], zoom_tick, opacity_tick, scale)
	made.character = character
	made.kind = kind
	made.animation = animation
	if character == 0 and is_flashing():
		made.flash_to(config().flash_scale)
	return made


## True while the story's `flash_flag` holds (feature 42).
func is_flashing() -> bool:
	return story != null and story.has(StringName(config().flash_flag))


## The player's lights grow to the config's `flash_scale` in its
## `flash_ticks` as the flag turns on; back at once as it turns off.
func _on_story_changed(name: StringName) -> void:
	if name == StringName(config().flash_flag):
		_flash_map = _maps.current_id
		_flash(config().flash_ticks)


## A load, or a new game: the player's lights as the flag holds, at once.
func _on_story_restored() -> void:
	_flash_map = &""
	_flash(0)


func _flash(ticks: int) -> void:
	var on := is_flashing()
	for each in _lights:
		if each.character == 0:
			each.flash_to(config().flash_scale if on else 1.0, ticks if on else 0)


## The event of id `number` on the current map, or null; the map's events
## read again when it is not known.
func _event(number: int) -> WgEvent:
	if not _is_on_map(_events_by_id.get(number)):
		_events_by_id.clear()
		for each: WgEvent in _events.events_of(_maps.current):
			_events_by_id[each.event_id] = each
	return _events_by_id[number] as WgEvent if _is_on_map(_events_by_id.get(number)) else null


## True for an event still on a map (not freed).
static func _is_on_map(found: Variant) -> bool:
	return is_instance_valid(found) and (found as WgEvent).is_inside_tree()
