## The pointer on the map (feature 44): a left click on the player's
## drawing opens the pause menu, as the menu key does, and only when the
## key would: the player standing still, held by no event, no map
## changing; the menu's `open()`, no screen open, the menu not shut. A
## click elsewhere does nothing: it does not move the player. Holds nothing.
extends RefCounted


## True if `event` is a left press on `walker`, the player's, that opened
## the menu.
static func click(event: InputEvent, walker: WgWalker) -> bool:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	var walkers := walker.walkers
	if (
		walkers == null
		or walkers.menu == null
		or walker.is_moving
		or walkers.maps.is_changing
		or walkers.is_busy(walker)
		or not is_on(walker, button.position)
	):
		return false
	return walkers.menu.open() != null


## True if `point`, in the viewport's pixels, is on the drawing `walker`
## shows now (its frame's whole cell); false with no drawing.
static func is_on(walker: WgWalker, point: Vector2) -> bool:
	var sprite := walker.get_node_or_null(walker.sprite) as AnimatedSprite2D
	if sprite == null or not sprite.is_visible_in_tree() or sprite.sprite_frames == null:
		return false
	if not sprite.sprite_frames.has_animation(sprite.animation):
		return false
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if texture == null:
		return false
	var size := texture.get_size()
	var corner := sprite.offset - (size / 2.0 if sprite.centered else Vector2.ZERO)
	var local := sprite.get_global_transform_with_canvas().affine_inverse() * point
	return Rect2(corner, size).has_point(local)
