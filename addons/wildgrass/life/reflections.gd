## Reflections: a walker that `reflects` shows its current picture flipped
## below it, drawn as the `reflections` config's `style` says.
## - `over_water`: over water one sees oneself in (tile data `reflects`, the
##   topmost tile deciding), below its ground line, cut to the water it
##   falls in, tinted, swaying.
## - `under_tiles`, the reference's: turned upside down about the bottom of
##   its picture, a cell lower for each level it stands on, under every tile
##   of its map: seen only through the clear pixels of the tiles above.
## Both are off on a map entered while the config's `off_condition` holds.
class_name WgReflectionsService
extends RefCounted

const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _TileReader := preload("res://addons/wildgrass/life/tile_reader.gd")

## The sway of a reflection, in pixels, one value each quarter of a second.
const SWAY: Array[float] = [0.0, 1.0, 0.0, -1.0]
const SWAYS_PER_SECOND := 4.0

## Reads `off_condition`; none: never off.
var story: WgStoryService
var _config: _ConfigRegistry
var _walkers: WgWalkersService
var _tiles: WgTilesService
var _clock := 0.0
## Each walker's reflection, by the walker's instance id.
var _glasses: Dictionary[int, Sprite2D] = {}
## The water layer of each holder of reflections.
var _holders: Dictionary[TileMapLayer, Node2D] = {}
## The tile layers of each map, by its instance id, gathered once a frame.
var _layers: Dictionary[int, Array] = {}
## The holder of reflections under the tiles of each map, by its instance id.
var _unders: Dictionary[int, Node2D] = {}
## The map the player was last seen on, by its instance id, and whether
## reflections are off there.
var _entered := 0
var _off := false


func _init(
	config_registry: _ConfigRegistry, walkers: WgWalkersService, tiles: WgTilesService
) -> void:
	_config = config_registry
	_walkers = walkers
	_tiles = tiles


func config() -> WgReflectionsConfig:
	return _config.get_config(&"reflections") as WgReflectionsConfig


## Moves the water on by `delta` seconds.
func advance(delta: float) -> void:
	_clock += delta


## The reflection of `walker`, or null if it has none yet.
func of(walker: WgWalker) -> Sprite2D:
	var glass: Variant = _glasses.get(walker.get_instance_id())
	return glass as Sprite2D if is_instance_valid(glass) else null


## Draws every walker's reflection as it stands now: after the walkers moved,
## before the frame is drawn.
func show_all() -> void:
	for id: int in _glasses.keys():
		if not is_instance_id_valid(id):
			if is_instance_valid(_glasses[id]):
				_glasses[id].queue_free()
			_glasses.erase(id)
	_layers.clear()
	_enter()
	for walker: WgWalker in _walkers.all():
		_show(walker)
	_layers.clear()


## On a map just entered, reads whether its reflections are off.
func _enter() -> void:
	var current: WgMap = _walkers.maps.current if _walkers.maps != null else null
	var id := current.get_instance_id() if current != null else 0
	if id == _entered:
		return
	_entered = id
	var condition := config().off_condition
	_off = not condition.is_empty() and story != null and story.check(condition)


func _show(walker: WgWalker) -> void:
	var glass := of(walker)
	var picture := _picture(walker)
	var map := _map_of(walker)
	if _off or not walker.reflects or picture.is_empty() or map == null:
		if glass != null:
			glass.hide()
		return
	if config().style == "under_tiles":
		_draw_under(walker, glass, picture, map)
	else:
		_draw_over(walker, glass, picture, map)


## The reference's: upside down about the bottom of its picture, a cell lower
## for each level, under every tile of `map`.
func _draw_under(walker: WgWalker, glass: Sprite2D, picture: Dictionary, map: WgMap) -> void:
	var sprite: Node2D = picture["sprite"]
	var frame: Rect2 = picture["frame"]
	var scale := sprite.global_scale
	var size := frame.size * scale.abs()
	var centre := _centre(sprite, frame.size)
	var bottom := centre.y + size.y / 2.0 + walker.level * _tiles.tile_size()
	glass = _glass_in(walker, glass, _under(map))
	glass.texture = picture["texture"]
	glass.modulate = Color.WHITE
	glass.flip_v = true
	glass.flip_h = picture["flip_h"]
	glass.scale = scale.abs()
	glass.region_enabled = true
	glass.region_rect = frame
	glass.global_position = Vector2(centre.x, bottom + size.y / 2.0)


## Over the water it falls in, cut to it, tinted, swaying.
func _draw_over(walker: WgWalker, glass: Sprite2D, picture: Dictionary, map: WgMap) -> void:
	var sprite: Node2D = picture["sprite"]
	var frame: Rect2 = picture["frame"]
	var scale := sprite.global_scale
	var size := frame.size * scale.abs()
	var centre := _centre(sprite, frame.size)
	var tick := int(floor(_clock * SWAYS_PER_SECOND))
	var axis := centre.x + SWAY[tick % SWAY.size()]
	# Mirrored about the ground line: a point at y goes to 2 * ground - y.
	var middle := 2.0 * (walker.global_position.y + walker.ground_line()) - centre.y - config().lift
	var top := middle - size.y / 2.0
	var left := axis - size.x / 2.0
	if not _layers.has(map.get_instance_id()):
		_layers[map.get_instance_id()] = _TileReader.layers_under(map)
	var layers: Array[TileMapLayer] = []
	layers.assign(_layers[map.get_instance_id()])
	var pool := _pool(layers, left, left + size.x, top, top + size.y)
	if pool.is_empty() or pool["rect"].size.x <= 1.0 or pool["rect"].size.y <= 1.0:
		if glass != null:
			glass.hide()
		return
	var rect: Rect2 = pool["rect"]
	glass = _glass_in(walker, glass, _holder(pool["layer"]))
	glass.texture = picture["texture"]
	glass.modulate = config().tint
	glass.flip_v = true
	glass.flip_h = picture["flip_h"]
	glass.scale = scale.abs()
	glass.region_enabled = true
	# Flipped: the slice shown at the top of the reflection is the bottom of
	# the picture.
	var near := (rect.position.y - top) / scale.y
	var far := (rect.end.y - top) / scale.y
	var from_left := (rect.position.x - left) / absf(scale.x)
	var width := rect.size.x / absf(scale.x)
	if glass.flip_h:
		from_left = frame.size.x - from_left - width
	glass.region_rect = Rect2(frame.position.x + from_left, frame.end.y - far, width, far - near)
	glass.global_position = rect.get_center()


## `walker`'s reflection in `holder`, shown: `glass` if it is there, else a
## new one.
func _glass_in(walker: WgWalker, glass: Sprite2D, holder: Node2D) -> Sprite2D:
	if glass == null or glass.get_parent() != holder:
		if glass != null:
			glass.queue_free()
		glass = Sprite2D.new()
		holder.add_child(glass)
		_glasses[walker.get_instance_id()] = glass
	glass.show()
	return glass


## The picture `walker` shows now: {sprite, texture, frame, flip_h}, or {}.
func _picture(walker: WgWalker) -> Dictionary:
	var sprite := walker.get_node_or_null(walker.sprite)
	if sprite is AnimatedSprite2D:
		var animated := sprite as AnimatedSprite2D
		if (
			animated.sprite_frames == null
			or not animated.sprite_frames.has_animation(animated.animation)
		):
			return {}
		var texture := animated.sprite_frames.get_frame_texture(animated.animation, animated.frame)
		if texture == null or not animated.is_visible_in_tree():
			return {}
		return {
			"sprite": animated,
			"texture": texture,
			"frame": Rect2(Vector2.ZERO, texture.get_size()),
			"flip_h": animated.flip_h
		}
	if sprite is Sprite2D:
		var still := sprite as Sprite2D
		if still.texture == null or not still.is_visible_in_tree():
			return {}
		var frame := still.get_rect()
		frame.position = still.region_rect.position if still.region_enabled else Vector2.ZERO
		if not still.region_enabled and (still.hframes > 1 or still.vframes > 1):
			frame.position = Vector2(still.frame_coords) * frame.size
		return {"sprite": still, "texture": still.texture, "frame": frame, "flip_h": still.flip_h}
	return {}


## Where the middle of a picture of `size` is drawn.
func _centre(sprite: Node2D, size: Vector2) -> Vector2:
	var local: Vector2 = sprite.get(&"offset")
	if not sprite.get(&"centered"):
		local += size / 2.0
	return sprite.to_global(local)


func _map_of(walker: WgWalker) -> WgMap:
	var node: Node = walker.get_parent()
	while node != null and not node is WgMap:
		node = node.get_parent()
	return node as WgMap


## The water under a picture spanning `left` to `right` and `top` to
## `bottom`: the widest run of columns of cells where water starts below,
## sharing some height, and the height they share. {rect, layer}, or {}.
func _pool(
	layers: Array[TileMapLayer], left: float, right: float, top: float, bottom: float
) -> Dictionary:
	var cell_size: float = _tiles.tile_size()
	var best := {}
	var run := {}
	var x := left
	while x < right:
		var column := floorf((x + 0.01) / cell_size)
		var edge := minf(right, (column + 1.0) * cell_size)
		var span := _span(layers, (column + 0.5) * cell_size, top, bottom, cell_size)
		if span.is_empty():
			run = {}
		elif run.is_empty() or maxf(run["top"], span["top"]) >= minf(run["bottom"], span["bottom"]):
			# A column whose water shares no height with the run starts its own.
			run = {
				"left": x,
				"right": edge,
				"top": span["top"],
				"bottom": span["bottom"],
				"layer": span["layer"]
			}
		else:
			run = {
				"left": run["left"],
				"right": edge,
				"top": maxf(run["top"], span["top"]),
				"bottom": minf(run["bottom"], span["bottom"]),
				"layer": run["layer"]
			}
		if (
			not run.is_empty()
			and (best.is_empty() or run["right"] - run["left"] > best["right"] - best["left"])
		):
			best = run
		x = edge
	if best.is_empty():
		return {}
	return {
		"rect":
		Rect2(
			best["left"], best["top"], best["right"] - best["left"], best["bottom"] - best["top"]
		),
		"layer": best["layer"]
	}


## The first stretch of water going down at `x` from `top` to `bottom`, cell
## by cell: {top, bottom, layer}, or {}. A dry cell after water ends it: a
## bank cuts a reflection, never takes it up again lower.
func _span(
	layers: Array[TileMapLayer], x: float, top: float, bottom: float, cell_size: float
) -> Dictionary:
	var found := {}
	var y := top + 0.5
	while y < bottom:
		var row := floorf(y / cell_size)
		var point := Vector2(x, y)
		var layer := _TileReader.top_in(layers, point)
		if (
			layer != null
			and (
				_TileReader.read(
					layer, layer.local_to_map(layer.to_local(point)), "reflects", false
				)
				== true
			)
		):
			if found.is_empty():
				found = {"top": maxf(top, row * cell_size), "layer": layer}
			found["bottom"] = minf(bottom, (row + 1.0) * cell_size)
		elif not found.is_empty():
			break
		y = (row + 1.0) * cell_size + 0.5
	return found


## The holder of reflections just above `water`, under the rest of the map.
func _holder(water: TileMapLayer) -> Node2D:
	if _holders.has(water) and is_instance_valid(_holders[water]):
		return _holders[water]
	var holder := Node2D.new()
	holder.z_index = water.z_index
	water.add_sibling(holder)
	_holders[water] = holder
	return holder


## The holder of reflections under every tile layer of `map`: its first
## child, drawn one below the lowest of them.
func _under(map: WgMap) -> Node2D:
	var id := map.get_instance_id()
	if _unders.has(id) and is_instance_valid(_unders[id]):
		return _unders[id]
	for gone: int in _unders.keys():
		if not is_instance_valid(_unders[gone]):
			_unders.erase(gone)
	var lowest := 0
	var layers := _TileReader.layers_under(map)
	for index in layers.size():
		var z := _absolute_z(layers[index])
		lowest = z if index == 0 else mini(lowest, z)
	var holder := Node2D.new()
	holder.name = "Reflections"
	holder.z_as_relative = false
	holder.z_index = lowest - 1
	map.add_child(holder)
	map.move_child(holder, 0)
	_unders[id] = holder
	return holder


## The depth `item` is drawn at, its parents' added while it is relative.
static func _absolute_z(item: CanvasItem) -> int:
	var z := 0
	var node: Node = item
	while node is CanvasItem:
		z += (node as CanvasItem).z_index
		if not (node as CanvasItem).z_as_relative:
			break
		node = node.get_parent()
	return z
