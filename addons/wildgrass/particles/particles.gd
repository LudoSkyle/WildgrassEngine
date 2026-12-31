## Particles over characters (feature 22, step 6), as the reference's: what
## a `WgParticle` says, tick by tick, at RPG Maker's 60 a second, drawn on a
## character's cell among the walkers. `show()` starts one; it enters, stays
## while its character stays on that cell, then leaves; a state over that
## does not loop ends it. Gone with its map; not saved. A ground may have
## its own particles: those of the set its tile data `particles` names
## (`res://particles/<set>/<id>.tres`) win there, as a marsh's muddy
## puddles; the ground's particles show by themselves (`ground_particles.gd`).
## A particle the game lacks may be one of the engine's own, drawn in code
## (`prints.gd`): its prints in sand.
## A particle whose character is gone leaves, then ends. `show_at()` shows one
## on a cell, no character's: it stays until `let_go()`.
class_name WgParticlesService
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Walkers := preload("res://addons/wildgrass/walking/walkers.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _GroundParticles := preload("res://addons/wildgrass/particles/ground_particles.gd")
const _Prints := preload("res://addons/wildgrass/particles/prints.gd")

## A tick: RPG Maker's 60 a second.
const TICK := 1.0 / 60.0
## The keys of an action, in the order the reference does them.
const ORDER: Array[String] = [
	"state",
	"zoom",
	"texture",
	"ground_tile",
	"tile",
	"place",
	"angle",
	"z",
	"z_index",
	"offset_y",
	"offset_x",
	"opacity",
	"color",
	"sound",
	"player_sound",
	"wait",
	"chara",
	"rect",
]
const ROWS: Array[String] = ["down", "left", "right", "up"]


## One particle shown.
class Shown:
	extends RefCounted
	## Its character; null once gone, or if `rooted`.
	var walker: WgWalker
	## On a cell, no character's: it stays until let go.
	var rooted := false
	var particle: WgParticle
	## The tile layer whose tile named it, and that tile's cell in it; null:
	## none.
	var layer: TileMapLayer
	var layer_cell := Vector2i.ZERO
	## Its picture a tile of `layer`'s TileSet (action `tile`): its source
	## (-1: the cell's own) and how far from the cell's tile, followed.
	var shows_tile := false
	var tile_source := -1
	var tile_offset := Vector2i.ZERO
	## Its character's depth, kept once its character is gone.
	var walker_z := 0
	## The tile it turns (`ground_tile`), its key; empty: none. Refused once,
	## it turns none: another particle turns it.
	var turned := ""
	var turn_refused := false
	## The id it was shown by; empty if shown as a `WgParticle`.
	var id := &""
	var options: Dictionary
	## Holds it among the walkers, at the depth it sorts at.
	var node: Node2D
	var sprite: Sprite2D
	## The cell it was shown on.
	var cell := Vector2i.ZERO
	var state: StringName = &"enter"
	var counter := 0
	var wait := 0
	var place: StringName = &"center"
	var z := 0.0
	## The canvas depth an action set, in place of its character's; null: none.
	var z_index: Variant = null
	## Its foot in its picture, and the offset an action set.
	var foot := Vector2.ZERO
	var offset := Vector2.ZERO
	var ended := false


var log: _Log
## Plays the particles' sounds; set once the audio service exists.
var audio: WgAudioService
## Reads the story value naming the default set; set as the services are built.
var story: WgStoryService
## Every particle shown, oldest first.
var shown: Array[Shown] = []

var _paths: _Paths
var _walkers: _Walkers
var _config: _ConfigRegistry
var _ground: _GroundParticles
## Each particle by its id, or `<set>/<id>`, loaded once; null: none.
var _loaded: Dictionary[String, WgParticle] = {}
var _time := 0.0
## Each tile turned by a particle's `ground_tile`, by "<layer id>:<cell>":
## [the particle turning it, its own atlas coordinates].
var _turned: Dictionary[String, Array] = {}
## The holder of the particles drawn on a ground, by its layer's id: just
## above it, under the rest of the map.
var _grounds: Dictionary[int, Node2D] = {}


func _init(
	paths: _Paths, logger: _Log, walkers: _Walkers, hooks: _Hooks, config_registry: _ConfigRegistry
) -> void:
	_paths = paths
	log = logger
	_config = config_registry
	_walkers = walkers
	_ground = _GroundParticles.new(self, hooks, walkers)


## The particle `id`: the set `set_name`'s if it has one
## (`res://particles/<set>/<id>.tres`), else `default_set()`'s, else the plain
## one (`res://particles/<id>.tres`), else the engine's own prints; each
## loaded once. Null, reported, if none.
func particle(id: StringName, set_name := "") -> WgParticle:
	for named: String in [set_name, default_set()]:
		if not named.is_empty():
			var found := _load("%s/%s" % [named, id])
			if found != null:
				return found
	var key := String(id)
	if not _loaded.has(key):
		_load(key)
		if _loaded[key] == null and key.begins_with("footprint_"):
			_own_prints()
		if _loaded[key] == null:
			log.error(
				&"particles",
				"no particle '%s' (%s)" % [id, _paths.resolve(&"particles", key + ".tres")]
			)
	return _loaded[key]


## The set read where the ground names none, or lacks the particle: the
## `particles` config's, from its story value; empty: none.
func default_set() -> String:
	var settings := _config.get_config(&"particles") as WgParticlesConfig
	var number: Variant = story.value(StringName(settings.set_value))
	return settings.set_format % number if number is int and number > 0 else ""


## Shows `what` (a `WgParticle`, or its id) on `walker`'s cell, its first
## tick at once. Options: `offset_y`, `offset_x` (added to the offsets its
## actions set), `state` (the one it starts in: `&"enter"`), `layer` (the
## tile layer whose tile names it, which its `ground` place and its tiles
## are of). Null for a walker that shows nothing, a particle missing.
func show(walker: WgWalker, what: Variant, options := {}) -> Shown:
	var made := (
		what as WgParticle
		if what is WgParticle
		else (
			particle(
				StringName(str(what)),
				_set_at(walker.destination if walker != null else Vector2i.ZERO)
			)
			if what != null
			else null
		)
	)
	if (
		made == null
		or walker == null
		or not walker.is_inside_tree()
		or not _shows_something(walker)
	):
		return null
	var map := _Walkers.map_of(walker)
	var item := Shown.new()
	item.walker = walker
	item.id = StringName(str(what)) if not what is WgParticle else &""
	item.cell = walker.destination
	item.walker_z = walker.z_index
	return _start(item, made, options, map.entities_node() if map != null else walker.get_parent())


## Shows `what` as `show()`, on `cell` of the current map and no character's:
## it enters, then stays until `let_go()`, or its map leaves. Null with no
## map, a particle missing.
func show_at(cell: Vector2i, what: Variant, options := {}) -> Shown:
	var made := (
		what as WgParticle
		if what is WgParticle
		else (particle(StringName(str(what)), _set_at(cell)) if what != null else null)
	)
	var map := _walkers.maps.current
	if made == null or map == null:
		return null
	var item := Shown.new()
	item.rooted = true
	item.id = StringName(str(what)) if not what is WgParticle else &""
	item.cell = cell
	return _start(item, made, options, map.entities_node())


## A particle `show_at()` showed leaves; ended at once if it has no `leave`.
func let_go(item: Shown) -> void:
	if item == null or item.ended:
		return
	if item.particle.leave == null:
		_end(item)
		return
	item.state = &"leave"
	item.counter = 0
	item.wait = 0


## True if the game has the particle `id`: its own `.tres`, plain or in the
## set of the ground at `cell` or the default one. Nothing reported.
func has_own(id: StringName, cell: Vector2i) -> bool:
	for named: String in [_set_at(cell), default_set()]:
		if not named.is_empty() and _load("%s/%s" % [named, id]) != null:
			return true
	return _load(String(id)) != null


func _start(item: Shown, made: WgParticle, options: Dictionary, holder: Node) -> Shown:
	item.particle = made
	item.options = options
	item.state = StringName(str(options.get("state", &"enter")))
	var layer: Variant = options.get("layer")
	if layer is TileMapLayer and is_instance_valid(layer):
		item.layer = layer
		item.layer_cell = item.layer.local_to_map(
			item.layer.to_local(_walkers.tiles.center_of(item.cell))
		)
	item.node = Node2D.new()
	item.node.name = "Particle"
	item.sprite = Sprite2D.new()
	item.sprite.centered = false
	item.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item.node.add_child(item.sprite)
	holder.add_child(item.node)
	shown.append(item)
	_tick(item)
	return item


## Every particle on, by `delta` seconds.
func advance(delta: float) -> void:
	if shown.is_empty():
		_time = 0.0
		return
	_time += delta
	while _time >= TICK * 0.999:
		_time -= TICK
		for item: Shown in shown.duplicate():
			_tick(item)
	shown = shown.filter(func(item: Shown) -> bool: return not item.ended)


## Ends every particle: back at the title.
func clear() -> void:
	for item in shown:
		_end(item)
	shown.clear()


## A tick, as the reference's particle: still while it waits; else its
## state's action of this tick, or, its state over, the next one.
func _tick(item: Shown) -> void:
	if item.ended:
		return
	if not is_instance_valid(item.node):
		_end(item)
		return
	if not item.rooted and not is_instance_valid(item.walker):
		# Its character gone: it leaves where it was, unless it followed it.
		item.walker = null
		if item.place == &"character":
			_end(item)
			return
		if item.state != &"leave":
			item.state = &"leave"
			item.counter = 0
	if item.wait > 0:
		item.wait -= 1
		_place(item)
		return
	var data := item.particle.state(item.state)
	if data == null:
		_end(item)
		return
	if item.counter < data.ticks:
		var action: Variant = (
			data.actions[item.counter] if item.counter < data.actions.size() else null
		)
		if action is Dictionary:
			_do(item, action)
		item.counter += 1
	elif _flow(item):
		pass
	elif not data.loop:
		_end(item)
		return
	else:
		item.counter = 0
	_place(item)


## Its next state, its state over: `enter` stays; `stay` goes on, or leaves
## once its character left its cell; false after `leave`.
func _flow(item: Shown) -> bool:
	match item.state:
		&"enter":
			item.state = &"stay"
		&"stay":
			if (
				not item.rooted
				and (not is_instance_valid(item.walker) or item.walker.destination != item.cell)
			):
				item.state = &"leave"
		_:
			return false
	item.counter = 0
	return true


func _do(item: Shown, action: Dictionary) -> void:
	for key in ORDER:
		var value: Variant = action.get(key)
		if value == null or value is bool and not value:
			continue
		match key:
			"state":
				item.state = StringName(str(value))
			"zoom":
				item.sprite.scale = Vector2.ONE * float(value)
			"texture":
				var texture := value as Texture2D
				item.shows_tile = false
				item.sprite.texture = texture
				item.sprite.region_enabled = false
				if texture != null:
					item.foot = Vector2(floorf(texture.get_width() / 2.0), texture.get_height())
			"place":
				item.place = StringName(str(value))
			"angle":
				item.sprite.rotation_degrees = -float(value)
			"z":
				item.z = float(value)
			"z_index":
				item.z_index = int(value)
			"offset_y":
				item.offset.y = float(value) + float(item.options.get("offset_y", 0))
			"offset_x":
				item.offset.x = float(value) + float(item.options.get("offset_x", 0))
			"opacity":
				item.sprite.modulate.a = clampf(float(value) / 255.0, 0.0, 1.0)
			"color":
				item.sprite.self_modulate = value
			"ground_tile":
				_turn(item, value)
			"tile":
				var tile: Dictionary = value
				item.shows_tile = true
				item.tile_source = int(tile.get("source", -1))
				item.tile_offset = tile.get("offset", Vector2i.ZERO)
			"sound":
				_play(value)
			"player_sound":
				if item.walker == _walkers.maps.traveller:
					_play(value)
			"wait":
				item.wait = int(value)
			"chara":
				_show_chara(item)
			"rect":
				var rect: Rect2i = value
				item.sprite.region_enabled = true
				item.sprite.region_rect = Rect2(rect)
				item.foot = Vector2(floorf(rect.size.x / 2.0), rect.size.y)


## The engine's own prints, drawn once for the map's cells, where the game
## has none of its own.
func _own_prints() -> void:
	var size := 16 if _walkers.maps == null else _walkers.maps.tile_size()
	var own := _Prints.make({}, size)
	for print_name in own:
		if not _loaded.has(print_name):
			_load(print_name)
		if _loaded[print_name] == null:
			_loaded[print_name] = own[print_name]


## Its picture as a character sheet: the cell its character shows.
func _show_chara(item: Shown) -> void:
	var texture := item.sprite.texture
	if texture == null or item.walker == null:
		return
	var size := Vector2i(floori(texture.get_width() / 4.0), floori(texture.get_height() / 4.0))
	var column := (item.walker as WgEvent).pattern if item.walker is WgEvent else 0
	var row := maxi(ROWS.find(WgWalker.DIRECTION_NAMES[item.walker.facing]), 0)
	item.sprite.region_enabled = true
	item.sprite.region_rect = Rect2(Vector2(column * size.x, row * size.y), Vector2(size))
	item.foot = Vector2(floorf(size.x / 2.0), floorf(size.y / 2.0))


## Where it shows: its foot on its place, sorted among the walkers at its
## character's depth (or the `z_index` an action set) and `z` lower; on a
## `ground` place, its middle on its cell's, just above the ground layer
## that named it.
func _place(item: Shown) -> void:
	var tiles := _walkers.tiles
	var half := float(_walkers.maps.tile_size()) / 2.0
	var anchor: Vector2
	var sort_y: float
	if item.walker != null:
		item.walker_z = item.walker.z_index
	if item.shows_tile:
		_show_tile(item)
	if item.place == &"ground" and is_instance_valid(item.layer):
		var holder := _holder(item.layer)
		if item.node.get_parent() != holder:
			item.node.reparent(holder, false)
		item.node.global_position = tiles.center_of(item.cell)
		item.sprite.position = Vector2.ZERO
		item.sprite.offset = -(_size(item.sprite) / 2.0).floor() - item.offset
		return
	if item.place == &"character" and item.walker != null:
		var at := item.walker.global_position
		anchor = at + item.walker.look_offset + Vector2(0.0, half)
		sort_y = at.y + item.z
	else:
		var center := tiles.center_of(item.cell)
		anchor = center + Vector2(0.0, half)
		var z := item.z
		if (
			item.place == &"grass"
			and item.walker != null
			and anchor.y < item.walker.global_position.y + item.walker.look_offset.y + half
		):
			z = -1.0
		sort_y = center.y + z
	item.node.z_index = item.walker_z if item.z_index == null else int(item.z_index)
	item.node.global_position = Vector2(anchor.x, sort_y)
	item.sprite.position = anchor - item.node.global_position
	item.sprite.offset = -(item.foot + item.offset)


func _play(sound: Variant) -> void:
	if audio == null:
		return
	if sound is Array and not (sound as Array).is_empty():
		var listed: Array = sound
		audio.effect(
			StringName(str(listed[0])),
			float(listed[1]) / 100.0 if listed.size() > 1 else 1.0,
			float(listed[2]) / 100.0 if listed.size() > 2 else 1.0
		)
	else:
		audio.effect(StringName(str(sound)))


## The particle `key` (an id, or `<set>/<id>`), loaded once; null if none.
func _load(key: String) -> WgParticle:
	if not _loaded.has(key):
		var full := _paths.resolve(&"particles", key + ".tres")
		_loaded[key] = load(full) as WgParticle if ResourceLoader.exists(full) else null
	return _loaded[key]


## The set of particles the ground at `cell` names (tile data `particles`);
## empty if none.
func _set_at(cell: Vector2i) -> String:
	var named: Variant = _walkers.tiles.data(cell, &"particles") if _walkers.tiles != null else null
	return named if named is String else ""


func _end(item: Shown) -> void:
	item.ended = true
	if not item.turned.is_empty():
		if is_instance_valid(item.layer):
			_turn(item, Vector2i.ZERO)
		_turned.erase(item.turned)
	if is_instance_valid(item.node):
		item.node.queue_free()


## The tile that named `item` shows its own coordinates moved by `offset`
## (zero: its own again), unless another particle turns it.
func _turn(item: Shown, offset: Vector2i) -> void:
	if not is_instance_valid(item.layer) or item.turn_refused:
		return
	var key := "%d:%s" % [item.layer.get_instance_id(), item.layer_cell]
	var held: Array = _turned.get(key, [])
	if not held.is_empty() and held[0] != item:
		item.turn_refused = true
		return
	var layer := item.layer
	var own: Vector2i = (
		held[1] if not held.is_empty() else layer.get_cell_atlas_coords(item.layer_cell)
	)
	if offset == Vector2i.ZERO:
		_turned.erase(key)
		item.turned = ""
	else:
		_turned[key] = [item, own]
		item.turned = key
	var source := layer.get_cell_source_id(item.layer_cell)
	if source != -1:
		layer.set_cell(
			item.layer_cell, source, own + offset, layer.get_cell_alternative_tile(item.layer_cell)
		)


## Its picture, the tile of its layer's TileSet its `tile` action names,
## from the tile its cell shows now; none if there is no such tile.
func _show_tile(item: Shown) -> void:
	item.sprite.texture = null
	if not is_instance_valid(item.layer):
		return
	var layer := item.layer
	var source_id := (
		item.tile_source if item.tile_source != -1 else layer.get_cell_source_id(item.layer_cell)
	)
	var coords := layer.get_cell_atlas_coords(item.layer_cell) + item.tile_offset
	if source_id == -1 or not layer.tile_set.has_source(source_id):
		return
	var source := layer.tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null or not source.has_tile(coords):
		return
	var region := source.get_tile_texture_region(coords)
	item.sprite.texture = source.texture
	item.sprite.region_enabled = true
	item.sprite.region_rect = Rect2(region)
	item.foot = Vector2(floorf(region.size.x / 2.0), region.size.y)


## The holder of the particles on `layer`'s ground: a sibling just after it,
## at its depth.
func _holder(layer: TileMapLayer) -> Node2D:
	var id := layer.get_instance_id()
	if _grounds.has(id) and is_instance_valid(_grounds[id]):
		return _grounds[id]
	for gone: int in _grounds.keys():
		if not is_instance_valid(_grounds[gone]):
			_grounds.erase(gone)
	var holder := Node2D.new()
	holder.name = "GroundParticles"
	holder.z_index = layer.z_index
	layer.add_sibling(holder)
	_grounds[id] = holder
	return holder


## The size of the picture `sprite` shows.
static func _size(sprite: Sprite2D) -> Vector2:
	if sprite.region_enabled:
		return sprite.region_rect.size
	return sprite.texture.get_size() if sprite.texture != null else Vector2.ZERO


## The reference shows no particle on a character with no picture.
static func _shows_something(walker: WgWalker) -> bool:
	var sprite := walker.get_node_or_null(walker.sprite) as CanvasItem
	return sprite != null and sprite.visible
