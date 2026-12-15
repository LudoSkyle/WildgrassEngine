## Studio's map tiles as its scripts read and write them (`gm.data`,
## feature 22): the reference's tile id on each cell and z layer (0 to 2),
## as its map file holds them, kept by the importer in the map's scene with
## what each id draws; the map shown changes them, not kept, as the
## reference reloads its map. The Studio layer's; nothing of the engine
## reads it.
##
## Studio compiles a Tiled map into its own tiles (`tileMetadata`): each,
## the Tiled tiles drawn together and its passage, priority and tags; each
## cell, up to three of them. The reference numbers them from 384 (the
## animated ones below), its map file's table giving each cell's.
extends RefCounted

## Where the importer keeps it, on the map's root.
const META := &"studio_tiles"
## Where a map shown keeps its ids as its scripts changed them.
const NOW := &"studio_tiles_now"
## The special layers' nodes an id's passage and tags are drawn on.
const PASSAGES := "Passages"
const SYSTEM_TAGS := "SystemTags"
const TERRAIN_TAGS := "TerrainTags"
## Studio's first system tag, "empty": the systemtags tileset's first tile.
const TAG_BASE := 384
## A table's header: its dimension count, its three sizes, its cell count.
const HEADER := 20
## An id's fields before its pictures: passage, priority, system tag,
## terrain tag; then four ints a picture (source, atlas x and y, alternative).
const FIELDS := 4


## What the importer keeps of map `symbol`: its table (`table`, the bytes
## of its map file's Table), what each id of it draws (Studio's
## `tileMetadata`, paired with the table cell by cell), `tile_of` giving a
## Tiled gid (its flips in the top nibble) as the engine's tile (a Vector4i,
## as `WgTilesService.tile_of()`), `specials` each special node's (source,
## columns). {} with a line in `problems` if they disagree.
static func build(
	symbol: String,
	table: PackedByteArray,
	metadata: Dictionary,
	tile_of: Callable,
	specials: Dictionary,
	problems: Array[String]
) -> Dictionary:
	var size := _size_of(table)
	var cells: Variant = metadata.get("layerData")
	var listed: Variant = metadata.get("tileByTileId")
	if size == Vector3i.ZERO or not cells is Array or not listed is Array:
		problems.append("%s: Studio's tiles cannot be read; gm.data reads 0" % symbol)
		return {}
	var layers: Array = cells
	var studio_tiles: Array = listed
	var plane := size.x * size.y
	if layers.size() != plane:
		problems.append("%s: Studio's tiles are not the map's size; gm.data reads 0" % symbol)
		return {}
	var tiles: Dictionary[int, PackedInt32Array] = {}
	var index_of: Dictionary[int, int] = {}
	for at in plane:
		var stack: Array = layers[at] if layers[at] is Array else []
		for z in size.z:
			var id := table.decode_s16(HEADER + 2 * (at + z * plane))
			var index := int(stack[z]) if z < stack.size() else -1
			if index < 0 or index >= studio_tiles.size():
				if id != 0:
					problems.append("%s: id %d on no Studio tile" % [symbol, id])
					return {}
				continue
			if index_of.get(id, index) != index:
				problems.append("%s: id %d is two of Studio's tiles" % [symbol, id])
				return {}
			index_of[id] = index
			if not tiles.has(id):
				tiles[id] = _entry(studio_tiles[index], tile_of)
	return {
		"size": size,
		"ids": table.slice(HEADER).compress(FileAccess.COMPRESSION_DEFLATE),
		"tiles": tiles,
		"specials": specials,
	}


## The ids of `map` as shown now, x + width × (y + height × z); empty for a
## map imported without them.
static func ids_of(map: Node) -> PackedInt32Array:
	if map == null:
		return PackedInt32Array()
	if map.has_meta(NOW):
		return map.get_meta(NOW)
	var kept: Variant = map.get_meta(META, {})
	var ids := PackedInt32Array()
	if kept is Dictionary and not (kept as Dictionary).is_empty():
		var size: Vector3i = kept["size"]
		var count := size.x * size.y * size.z
		var raw: PackedByteArray = (kept["ids"] as PackedByteArray).decompress(
			count * 2, FileAccess.COMPRESSION_DEFLATE
		)
		ids.resize(count)
		for at in mini(count, raw.size() / 2):
			ids[at] = raw.decode_s16(at * 2)
	map.set_meta(NOW, ids)
	return ids


## `map`'s width, height and z layers; zero without a table.
static func size_of(map: Node) -> Vector3i:
	var kept: Variant = map.get_meta(META, {}) if map != null else {}
	return (kept as Dictionary).get("size", Vector3i.ZERO) if kept is Dictionary else Vector3i.ZERO


## What id `id` of `map` draws: its passage, priority, system tag, terrain
## tag, then its pictures; empty for an id the map has not. Id 0 draws
## nothing.
static func tile_of(map: Node, id: int) -> PackedInt32Array:
	if id == 0:
		return PackedInt32Array([0, 0, 0, 0])
	var kept: Variant = map.get_meta(META, {})
	var tiles: Variant = (kept as Dictionary).get("tiles") if kept is Dictionary else null
	if not tiles is Dictionary:
		return PackedInt32Array()
	return (tiles as Dictionary).get(id, PackedInt32Array())


## The pictures of an id's entry, bottom first.
static func pictures_of(entry: PackedInt32Array) -> Array[Vector4i]:
	var found: Array[Vector4i] = []
	for at in range(FIELDS, entry.size() - 3, 4):
		found.append(Vector4i(entry[at], entry[at + 1], entry[at + 2], entry[at + 3]))
	return found


## The special node `node`'s (source, columns) on `map`; (-1, 0) if none.
static func special_of(map: Node, node: String) -> Vector2i:
	var kept: Variant = map.get_meta(META, {})
	var specials: Variant = (kept as Dictionary).get("specials") if kept is Dictionary else null
	if not specials is Dictionary:
		return Vector2i(-1, 0)
	return (specials as Dictionary).get(node, Vector2i(-1, 0))


## A table's sizes, zero if `table` is no Table of three dimensions.
static func _size_of(table: PackedByteArray) -> Vector3i:
	if table.size() < HEADER or table.decode_s32(0) != 3:
		return Vector3i.ZERO
	var size := Vector3i(table.decode_s32(4), table.decode_s32(8), table.decode_s32(12))
	if size.x * size.y * size.z * 2 + HEADER > table.size():
		return Vector3i.ZERO
	return size


static func _entry(studio_tile: Variant, tile_of: Callable) -> PackedInt32Array:
	var entry := PackedInt32Array([0, 0, 0, 0])
	for part: Variant in studio_tile as Array if studio_tile is Array else []:
		if not part is Dictionary:
			continue
		var fields: Dictionary = part
		entry[0] = int(fields.get("passage", entry[0]))
		entry[1] = int(fields.get("priority", entry[1]))
		entry[2] = int(fields.get("systemTag", entry[2]))
		entry[3] = int(fields.get("terrainTag", entry[3]))
		if fields.has("globalId"):
			var raw := int(fields["globalId"]) | (int(fields.get("transformId", 0)) << 28)
			var tile: Vector4i = tile_of.call(raw)
			entry.append_array([tile.x, tile.y, tile.z, tile.w])
	return entry
