## The shadow the walkers service puts under a walker, its child (the
## `movement` config's `shadow`): the reference's character shadow, at rest
## and in the air. It follows its walker each frame: its bottom centre
## `drop` pixels under the walker's ground line, moved by its
## `shadow_offset`; a quarter smaller each cell of a jump's height, none
## from four up; shown while the walker's sprite shows (none without one,
## as an event with no picture) and a shadow may (it
## casts one, no script hides it, it neither swims nor sinks in a swamp),
## as faint as its sprite.
class_name WgWornShadow
extends Sprite2D

## Pixels from the walker's ground line down to its bottom.
var drop := 0.0


## Puts `picture` under `walker`, its first cell of `grid`, `drop` pixels
## under its ground line, under its sprite; null: takes its shadow away.
static func put_on(walker: WgWalker, picture: Texture2D, grid := Vector2i.ONE, drop := 0.0) -> void:
	var worn := walker.get_node_or_null(^"WornShadow") as WgWornShadow
	if picture == null:
		if worn != null:
			walker.remove_child(worn)
			worn.queue_free()
		return
	if worn == null:
		worn = WgWornShadow.new()
		walker.add_child(worn)
		walker.move_child(worn, 0)
	worn.texture = picture
	worn.hframes = maxi(grid.x, 1)
	worn.vframes = maxi(grid.y, 1)
	worn.frame = 0
	worn.drop = drop
	worn.follow()


func _init() -> void:
	name = "WornShadow"


func _process(_delta: float) -> void:
	follow()


## Takes its walker's place, size and look now.
func follow() -> void:
	var walker := get_parent() as WgWalker
	if walker == null or texture == null or walker.walkers == null:
		return
	# Its origin its bottom centre: smaller, it stays on the ground.
	offset = Vector2(0.0, -float(texture.get_height()) / vframes / 2.0)
	position = Vector2(0.0, walker.ground_line() + drop) + walker.shadow_offset
	var height := (walker.look_offset + walker.bob_offset - walker.lifted).y
	var cells := floori(height / walker.walkers.tiles.tile_size())
	# None from four cells up (a scale cannot be 0).
	scale = Vector2.ONE * (1.0 - 0.25 * mini(cells, 3))
	var sprite := walker.get_node_or_null(walker.sprite) as CanvasItem
	visible = (
		cells < 4
		and sprite != null
		and sprite.visible
		and walker.casts_shadow
		and walker.shadow_shown
		and not walker.swims
		and walker.swamp == 0
	)
	if sprite != null:
		modulate.a = sprite.modulate.a
