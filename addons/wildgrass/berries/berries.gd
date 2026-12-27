## Berry trees (feature 28): a berry planted on a place of a map grows
## through four stages on the game's time (`Wildgrass.daytime.minutes()`),
## may be watered once a stage, and gives berries once grown. A tree keeps
## the minute it was set at: its stage is worked out when read, nothing runs
## for the trees of other maps. The trees of the maps shown show their stage
## on their place's event, looked at once a second.
class_name WgBerriesService
extends RefCounted

## A tree was set, planted, watered or taken.
signal changed(map_id: StringName, place: String)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

## The last stage: berries to take.
const GROWN := 4
## A tree's row of its sheet by stage, as the reference's.
const ROWS: Dictionary[int, Vector2i] = {
	0: Vector2i.DOWN, 1: Vector2i.DOWN, 2: Vector2i.LEFT, 3: Vector2i.RIGHT, 4: Vector2i.UP
}
## Seconds of the game clock between two looks at the trees shown.
const LOOK_SECONDS := 1.0

@warning_ignore("shadowed_global_identifier") var log: _Log
## Said facing a tree already damp, asked facing a dry one, said once
## watered: the words of a watering can.
var damp_text := "wg.berries.damp"
var dry_text := "wg.berries.dry"
var watered_text := "wg.berries.watered"
## Said when a watering can is used facing no tree that grows.
var no_effect_text := "wg.bag.no_effect"
## Gives the texture of a sheet by its path; default: Godot's `load()`.
var texture_of := Callable()

var _config: _ConfigRegistry
var _items: WgItemsService
var _bag: WgBagService
var _daytime: WgDaytimeService
## The services it follows, held weakly: the events service holds it.
var _maps_ref: WeakRef
var _events_ref: WeakRef
var _dialogue_ref: WeakRef
var _maps: WgMapsService:
	get:
		return _maps_ref.get_ref() if _maps_ref != null else null
var _events: WgEventsService:
	get:
		return _events_ref.get_ref() if _events_ref != null else null
var _dialogue: WgDialogueService:
	get:
		return _dialogue_ref.get_ref() if _dialogue_ref != null else null
## map id -> place -> {berry, stage, at, watered_at, watered}.
var _trees: Dictionary = {}
## The events shown with a tree's look: [event, map id, place, stage shown].
var _shown: Array = []
var _since_look := 0.0
var _sheets: Dictionary[String, Texture2D] = {}
var _missing: Dictionary[String, bool] = {}


func _init(
	logger: _Log,
	config_registry: _ConfigRegistry,
	items: WgItemsService,
	bag: WgBagService,
	daytime: WgDaytimeService
) -> void:
	log = logger
	_config = config_registry
	_items = items
	_bag = bag
	_daytime = daytime


func config() -> WgBerriesConfig:
	return _config.get_config(&"berries") as WgBerriesConfig


## Shows the trees on the maps shown, and lets a watering can water the tree
## faced: `maps`, `events` and `dialogue` are the engine's services.
func follow(maps: WgMapsService, events: WgEventsService, dialogue: WgDialogueService) -> void:
	_maps_ref = weakref(maps)
	_events_ref = weakref(events)
	_dialogue_ref = weakref(dialogue)
	maps.map_changed.connect(_on_map_changed)
	maps.neighbours_loaded.connect(show_maps)


func _on_map_changed(_map: WgMap) -> void:
	show_maps()


## Sets a tree of `berry` at `stage` (0 planted to 4 grown) on `place` of
## map `map_id`, from now; false, logged, if `berry` is not a berry.
func set_tree(map_id: StringName, place: String, berry: StringName, stage := GROWN) -> bool:
	if _berry_data(berry).is_empty():
		log.warn(
			&"berries", "%s is not a berry: nothing planted on %s of %s" % [berry, place, map_id]
		)
		return false
	var trees: Dictionary = _trees.get_or_add(map_id, {})
	trees[place] = {
		"berry": berry,
		"stage": clampi(stage, 0, GROWN),
		"at": _now(),
		"watered_at": -1.0,
		"watered": []
	}
	_changed(map_id, place)
	return true


## Plants `berry` on `place` of map `map_id`: a tree at stage 0.
func plant(map_id: StringName, place: String, berry: StringName) -> bool:
	return set_tree(map_id, place, berry, 0)


## The berry growing on `place`, or `&""` for soil.
func berry(map_id: StringName, place: String) -> StringName:
	return StringName(_tree(map_id, place).get("berry", &""))


## The stage of the tree on `place`: 0 planted, 1 sprouting, 2 taller, 3 in
## bloom, 4 grown; -1 for soil. A stage lasts a quarter of the berry's
## growth, from the stage it was set at.
func stage(map_id: StringName, place: String) -> int:
	var tree := _tree(map_id, place)
	if tree.is_empty() or str(tree["berry"]).is_empty():
		return -1
	var per_stage := float(_berry_data(tree["berry"]).get("growth_hours", 0.0)) * 15.0
	if per_stage <= 0.0:
		return GROWN
	var gone := maxf(_now() - float(tree["at"]), 0.0)
	return mini(GROWN, int(tree["stage"]) + int(gone / per_stage))


## True if the tree on `place` is dry: never watered, or watered longer ago
## than its berry's drain time. False for soil.
func is_dry(map_id: StringName, place: String) -> bool:
	var tree := _tree(map_id, place)
	if tree.is_empty() or str(tree["berry"]).is_empty():
		return false
	var at := float(tree["watered_at"])
	return (
		at < 0.0 or _now() - at >= float(_berry_data(tree["berry"]).get("drain_hours", 0.0)) * 60.0
	)


## Waters the tree on `place`: damp again, its stage counted once. False if
## there is no tree that grows there or it is damp.
func water(map_id: StringName, place: String) -> bool:
	var now := stage(map_id, place)
	if now < 0 or now >= GROWN or not is_dry(map_id, place):
		return false
	var tree := _tree(map_id, place)
	tree["watered_at"] = _now()
	if now not in tree["watered"]:
		(tree["watered"] as Array).append(now)
	_changed(map_id, place)
	return true


## How many berries the grown tree on `place` gives: its berry's least,
## plus a quarter of the difference to its most for each stage watered.
func yield_of(map_id: StringName, place: String) -> int:
	var tree := _tree(map_id, place)
	if tree.is_empty() or str(tree["berry"]).is_empty():
		return 0
	var data := _berry_data(tree["berry"])
	var low := int(data.get("min_yield", 1))
	var high := maxi(int(data.get("max_yield", low)), low)
	return low + (high - low) * mini((tree["watered"] as Array).size(), GROWN) / GROWN


## Takes the berries of the grown tree on `place` into the bag, the soil left
## empty: how many. 0 if it is not grown; -1 if the bag cannot hold them
## all: nothing taken, the tree left.
func take(map_id: StringName, place: String) -> int:
	if stage(map_id, place) < GROWN:
		return 0
	var id := berry(map_id, place)
	var count := yield_of(map_id, place)
	if not _bag.add(id, count):
		return -1
	# The soil stays: faced and solid, saved, as the reference's.
	(_trees[map_id] as Dictionary)[place] = {
		"berry": &"", "stage": 0, "at": _now(), "watered_at": -1.0, "watered": []
	}
	_changed(map_id, place)
	return count


## Every tree: a part of the saved game.
func state() -> Dictionary:
	var saved := {}
	for map_id: StringName in _trees:
		var trees := {}
		for place: String in _trees[map_id]:
			var tree: Dictionary = _trees[map_id][place]
			trees[place] = {
				"berry": str(tree["berry"]),
				"stage": tree["stage"],
				"at": tree["at"],
				"watered_at": tree["watered_at"],
				"watered": (tree["watered"] as Array).duplicate()
			}
		if not trees.is_empty():
			saved[str(map_id)] = trees
	return {"trees": saved}


func restore(saved: Dictionary) -> void:
	_trees.clear()
	var trees: Variant = saved.get("trees", {})
	for map_id: Variant in trees if trees is Dictionary else {}:
		var places: Variant = trees[map_id]
		for place: Variant in places if places is Dictionary else {}:
			var tree: Dictionary = places[place] if places[place] is Dictionary else {}
			# A soil left by a harvest has no berry.
			if not tree.has("berry"):
				continue
			var watered: Array = []
			for counted: Variant in tree.get("watered", []):
				watered.append(int(counted))
			(_trees.get_or_add(StringName(str(map_id)), {}) as Dictionary)[str(place)] = {
				"berry": StringName(str(tree["berry"])),
				"stage": clampi(int(tree.get("stage", 0)), 0, GROWN),
				"at": float(tree.get("at", _now())),
				"watered_at": float(tree.get("watered_at", -1.0)),
				"watered": watered
			}
	show_maps()


## A new game: no tree.
func reset() -> void:
	_trees.clear()
	show_maps()


## Shows every tree on the maps shown, and the soil of the places that had
## one; then they are looked at once a second.
func show_maps() -> void:
	_shown.clear()
	if _maps == null or _events == null:
		return
	var maps: Array = [_maps.current] + _maps.neighbours
	for map: Variant in maps:
		if map == null or not is_instance_valid(map):
			continue
		var map_id: StringName = _maps.id_of(map)
		var trees: Dictionary = _trees.get(map_id, {})
		for event: WgEvent in _events.events_of(map):
			var place := str(event.name)
			if trees.has(place) or not event.look_over.is_empty():
				_show(event, map_id, place)


## Looks at the trees shown once a second of the game clock: a stage
## reached changes their look.
func advance(delta: float) -> void:
	_since_look += delta
	if _since_look < LOOK_SECONDS:
		return
	_since_look = 0.0
	# A copy: _show() moves the entry of a tree that changed.
	for shown: Array in _shown.duplicate():
		# Checked before it is typed: freed with its map, it cannot be.
		if is_instance_valid(shown[0]) and stage(shown[1], shown[2]) != shown[3]:
			_show(shown[0], shown[1], shown[2])


## The watering can's use from the bag: waters the tree the player faces,
## asking first, or says it is damp; else that it does nothing. Never used
## up.
func use_watering_can(_id: StringName) -> bool:
	var faced := _faced_tree()
	if faced.is_empty():
		await _dialogue.say(no_effect_text)
		return false
	if not is_dry(faced[0], faced[1]):
		await _dialogue.say(damp_text)
		return false
	if not await _dialogue.confirm(dry_text):
		return false
	water(faced[0], faced[1])
	await _dialogue.say(watered_text)
	return false


## [map id, place] of the tree that grows the player faces; empty if none.
func _faced_tree() -> Array:
	if _maps == null or _events == null:
		return []
	var player := _maps.traveller as WgWalker
	if player == null or _maps.current == null:
		return []
	var cell := player.cell + player.facing
	var map_id: StringName = _maps.current_id
	for event: WgEvent in _events.events_of(_maps.current):
		var now := stage(map_id, str(event.name))
		if event.cell == cell and now >= 0 and now < GROWN:
			return [map_id, str(event.name)]
	return []


## Shows the tree on `place` on `event`: its stage's look, or the event's
## own for soil.
func _show(event: WgEvent, map_id: StringName, place: String) -> void:
	var now := stage(map_id, place)
	for at in range(_shown.size() - 1, -1, -1):
		if _shown[at][0] == event:
			_shown.remove_at(at)
	if now < 0:
		if _tree(map_id, place).is_empty():
			event.clear_look()
		else:
			event.set_look(null, Vector2i.DOWN, true)
		return
	_shown.append([event, map_id, place, now])
	event.set_look(_sheet(berry(map_id, place), now), ROWS[now])


## The sheet of `berry` at `now`: the config's `planted_sheet` at stage 0,
## its `sheets` after; null, logged once, if missing.
func _sheet(id: StringName, now: int) -> Texture2D:
	var path := config().planted_sheet if now == 0 else config().sheets
	if path.is_empty():
		return null
	var item: WgItem = _items.find(id, false)
	path = path.replace("{id}", str(id)).replace(
		"{number}", str(item.data.get("number", "")) if item != null else ""
	)
	if not _sheets.has(path):
		var found: Texture2D = (
			texture_of.call(path)
			if texture_of.is_valid()
			else (load(path) as Texture2D if ResourceLoader.exists(path) else null)
		)
		if found != null:
			_sheets[path] = found
		else:
			if not _missing.has(path):
				_missing[path] = true
				log.warn(&"berries", "no sheet %s" % path)
			return null
	return _sheets[path]


## A tree's data; empty for soil.
func _tree(map_id: StringName, place: String) -> Dictionary:
	return (_trees.get(map_id, {}) as Dictionary).get(place, {})


## `berry`'s `data.berry`: `growth_hours`, `drain_hours`, `min_yield`,
## `max_yield`; empty if it is not a berry.
func _berry_data(id: StringName) -> Dictionary:
	var item: WgItem = _items.find(id, false) if _items != null else null
	var data: Variant = item.data.get("berry", {}) if item != null else {}
	return data if data is Dictionary else {}


func _now() -> float:
	return _daytime.minutes()


func _changed(map_id: StringName, place: String) -> void:
	changed.emit(map_id, place)
	if _maps == null or _events == null:
		return
	for map: Variant in [_maps.current] + _maps.neighbours:
		if map != null and is_instance_valid(map) and _maps.id_of(map) == map_id:
			for event: WgEvent in _events.events_of(map):
				if str(event.name) == place:
					_show(event, map_id, place)
