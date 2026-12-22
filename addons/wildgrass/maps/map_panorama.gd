## A map's `panorama` drawn: one sprite, its picture repeated over the map's
## cells, under every other thing drawn on the canvas.
extends RefCounted

## The panorama's node, a child of its map.
const NODE := &"Panorama"


## Adds the panorama of `map` over its `size` cells of `tile_size` pixels;
## nothing for a map with no panorama or no size. Returns the node or null.
static func add(map: WgMap, tile_size: int) -> Sprite2D:
	if map.panorama == null or map.size.x <= 0 or map.size.y <= 0:
		return null
	var sprite := Sprite2D.new()
	sprite.name = NODE
	sprite.texture = map.panorama
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2.ZERO, Vector2(map.size * tile_size))
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# Under the tiles and what is drawn under them (the reflections).
	sprite.z_as_relative = false
	sprite.z_index = RenderingServer.CANVAS_ITEM_Z_MIN
	map.add_child(sprite)
	map.move_child(sprite, 0)
	return sprite


## Shows `picture` as the panorama of `map` in place of its own (null: none),
## until `show()` again; the node is made if the map had none. Returns it,
## or null for no picture.
static func show(map: WgMap, picture: Texture2D, tile_size: int) -> Sprite2D:
	var sprite := map.get_node_or_null(NodePath(NODE)) as Sprite2D
	if sprite == null and picture != null:
		var own := map.panorama
		map.panorama = picture
		sprite = add(map, tile_size)
		map.panorama = own
		return sprite
	if sprite != null:
		sprite.texture = picture
		sprite.visible = picture != null
	return sprite if picture != null else null
